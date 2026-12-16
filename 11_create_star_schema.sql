/* =====================================================================
   11_create_star_schema.sql
   Project : SBA 7(a) Loan Portfolio
   Database: UrbanNestDW
   Date    : 3 Dec 2026
   Purpose : Build and load the whole star schema in the dw schema
             from stg.Loan7a_Clean (403,243 loans).

   GRAIN   : dw.FactLoan = one row per SBA 7(a) loan.

   TABLES  : 6 dimensions + 1 fact
     1 dw.DimDate        calendar + SBA fiscal year (Oct-Sep)
     2 dw.DimLoanStatus  loan status codes
     3 dw.DimState       borrower state + Region (for RLS)
     4 dw.DimIndustry    NAICS code, description, sector
     5 dw.DimBank        lender branch (LocationID)
     6 dw.DimBusiness    business type + business age
     7 dw.FactLoan       one row per loan: keys, amounts, flags

   HOW TO RUN
     Run the whole file top to bottom (F5). It is SAFE TO RE-RUN:
     PART 0 drops the old tables first, then everything is rebuilt.

   ORDER (D-019, lesson from Step 18)
     DROP   : fact first, then dims (the fact holds the foreign keys)
     CREATE : dims first, then the fact (the fact points to the dims)

   UNKNOWN MEMBER (D-007, D-018)
     Every dim except DimDate has a row with key -1 = "Unknown".
     A loan with a NULL or unmatched value points to -1, so no loan
     is ever lost from totals.

   DATES (D-020)
     ApprovalDateKey is always filled. The other 3 date keys can be
     NULL: a NULL PaidInFullDate means "not paid off yet", not an
     error. We don't add a fake "unknown date" row to DimDate,
     because Power BI needs a clean, gap-free date table.
   ===================================================================== */

USE UrbanNestDW;
GO

IF SCHEMA_ID('dw') IS NULL EXEC ('CREATE SCHEMA dw');
GO


/* =====================================================================
   PART 0: DROP OLD TABLES (fact first, then dims)
   IF EXISTS = no error if the table isn't there yet.
   ===================================================================== */
DROP TABLE IF EXISTS dw.FactLoan;
GO
DROP TABLE IF EXISTS dw.DimDate;
DROP TABLE IF EXISTS dw.DimLoanStatus;
DROP TABLE IF EXISTS dw.DimState;
DROP TABLE IF EXISTS dw.DimIndustry;
DROP TABLE IF EXISTS dw.DimBank;
DROP TABLE IF EXISTS dw.DimBusiness;
GO


/* =====================================================================
   TABLE 1: dw.DimDate
   - One row per day, 1 Jan 2019 to 31 Dec 2027 (3,287 days).
     Covers every approval (FY2020 starts 1 Oct 2019) and every
     payout / paid-off / charge-off date, in full calendar years.
   - DateKey = the date as a number, e.g. 2026-12-03 -> 20261203.
     The fact stores this number (small and fast to join).
   - SBA fiscal year runs Oct-Sep: Oct 2019 is FY2020.
     Trick: add 3 months to the date, then take the year.
     2019-10-01 + 3 months = 2020-01-01 -> FY2020.
   - Built with a recursive CTE: start at the first date and keep
     adding 1 day until the last date.
   Expected: 3,287 rows.
   ===================================================================== */
CREATE TABLE dw.DimDate (
    DateKey            INT          NOT NULL CONSTRAINT PK_DimDate PRIMARY KEY,
    FullDate           DATE         NOT NULL,
    CalendarYear       INT          NOT NULL,
    CalendarQuarter    TINYINT      NOT NULL,   -- 1-4
    MonthNumber        TINYINT      NOT NULL,   -- 1-12
    MonthName          NVARCHAR(10) NOT NULL,   -- January
    MonthShort         NCHAR(3)     NOT NULL,   -- Jan
    YearMonth          INT          NOT NULL,   -- 202612 (sorts months in order)
    DayOfMonth         TINYINT      NOT NULL,
    DayName            NVARCHAR(10) NOT NULL,   -- Monday
    DayOfWeekNumber    TINYINT      NOT NULL,   -- Monday = 1 ... Sunday = 7
    IsWeekend          BIT          NOT NULL,
    FiscalYear         INT          NOT NULL,   -- SBA FY, Oct-Sep
    FiscalQuarter      TINYINT      NOT NULL,   -- Oct-Dec = Q1
    FiscalMonthNumber  TINYINT      NOT NULL    -- Oct = 1 ... Sep = 12
);
GO

WITH Days AS (
    SELECT CAST('2019-01-01' AS DATE) AS d
    UNION ALL
    SELECT DATEADD(DAY, 1, d) FROM Days WHERE d < '2027-12-31'
)
INSERT INTO dw.DimDate
SELECT
    CONVERT(INT, CONVERT(CHAR(8), d, 112))          AS DateKey,
    d                                               AS FullDate,
    YEAR(d)                                         AS CalendarYear,
    DATEPART(QUARTER, d)                            AS CalendarQuarter,
    MONTH(d)                                        AS MonthNumber,
    DATENAME(MONTH, d)                              AS MonthName,
    LEFT(DATENAME(MONTH, d), 3)                     AS MonthShort,
    YEAR(d) * 100 + MONTH(d)                        AS YearMonth,
    DAY(d)                                          AS DayOfMonth,
    DATENAME(WEEKDAY, d)                            AS DayName,
    DATEDIFF(DAY, '19000101', d) % 7 + 1            AS DayOfWeekNumber,  -- 1900-01-01 was a Monday
    CASE WHEN DATEDIFF(DAY, '19000101', d) % 7 >= 5
         THEN 1 ELSE 0 END                          AS IsWeekend,
    YEAR(DATEADD(MONTH, 3, d))                      AS FiscalYear,
    DATEPART(QUARTER, DATEADD(MONTH, 3, d))         AS FiscalQuarter,
    MONTH(DATEADD(MONTH, 3, d))                     AS FiscalMonthNumber
FROM Days
OPTION (MAXRECURSION 0);   -- allow more than the default 100 loops
GO

-- Check                                expected: 3287 | 2019-01-01 | 2027-12-31
SELECT COUNT(*) AS DaysLoaded, MIN(FullDate) AS FirstDay, MAX(FullDate) AS LastDay
FROM dw.DimDate;
-- Check FY: 2019-09-30 should be FY2019, 2019-10-01 should be FY2020
SELECT FullDate, FiscalYear, FiscalQuarter, FiscalMonthNumber
FROM dw.DimDate
WHERE FullDate IN ('2019-09-30', '2019-10-01');
GO


/* =====================================================================
   TABLE 2: dw.DimLoanStatus
   - LoanStatusKey : surrogate key (made-up number the fact points to).
   - IDENTITY(1,1) : SQL Server fills it in: 1, 2, 3...
   - Row -1 "Unknown" is added by hand first. IDENTITY_INSERT ON lets
     us type our own key value; we switch it OFF straight after.
   - "P I F" stays as-is here; it's fixed in Power Query (D-008).
   Expected: 5 statuses + 1 Unknown = 6 rows.
   ===================================================================== */
CREATE TABLE dw.DimLoanStatus (
    LoanStatusKey   INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_DimLoanStatus PRIMARY KEY,
    LoanStatusCode  NVARCHAR(20) NOT NULL
);
GO

SET IDENTITY_INSERT dw.DimLoanStatus ON;
INSERT INTO dw.DimLoanStatus (LoanStatusKey, LoanStatusCode) VALUES (-1, N'Unknown');
SET IDENTITY_INSERT dw.DimLoanStatus OFF;

INSERT INTO dw.DimLoanStatus (LoanStatusCode)
SELECT DISTINCT LoanStatus
FROM stg.Loan7a_Clean
WHERE LoanStatus IS NOT NULL;
GO

-- Check                                expected: 6 rows
SELECT * FROM dw.DimLoanStatus ORDER BY LoanStatusKey;
GO


/* =====================================================================
   TABLE 3: dw.DimState  (drives RLS by Region)
   - One row per BORROWER state (kickoff: location = borrower state).
   - Region = the 4 US Census regions from the kickoff meeting:
     Northeast, Midwest, South, West.
   - The list is typed in here, so this script doesn't depend on any
     other table.
   - DQ-005: DC, PR, VI, GU (4,424 loans) MUST have a region, or
     those loans show up in no regional manager's view (D-021):
       DC -> South  (US Census already puts DC in the South Atlantic)
       PR -> South  (Caribbean, nearest to the South Atlantic states)
       VI -> South  (same reason as PR)
       GU -> West   (Pacific, grouped with Hawaii and Alaska)
     To move a territory, just change its Region text below.
   - IsTerritory lets a report show or hide PR, VI, GU on purpose.
   Expected: 54 states + 1 Unknown = 55 rows.
   ===================================================================== */
CREATE TABLE dw.DimState (
    StateKey     INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_DimState PRIMARY KEY,
    StateCode    NCHAR(2)      NOT NULL,
    StateName    NVARCHAR(50)  NOT NULL,
    Region       NVARCHAR(20)  NOT NULL,
    Division     NVARCHAR(30)  NOT NULL,
    IsTerritory  BIT           NOT NULL
);
GO

SET IDENTITY_INSERT dw.DimState ON;
INSERT INTO dw.DimState (StateKey, StateCode, StateName, Region, Division, IsTerritory)
VALUES (-1, N'??', N'Unknown', N'Unknown', N'Unknown', 0);
SET IDENTITY_INSERT dw.DimState OFF;

INSERT INTO dw.DimState (StateCode, StateName, Region, Division, IsTerritory) VALUES
-- Northeast
('CT','Connecticut','Northeast','New England',0),('ME','Maine','Northeast','New England',0),
('MA','Massachusetts','Northeast','New England',0),('NH','New Hampshire','Northeast','New England',0),
('RI','Rhode Island','Northeast','New England',0),('VT','Vermont','Northeast','New England',0),
('NJ','New Jersey','Northeast','Middle Atlantic',0),('NY','New York','Northeast','Middle Atlantic',0),
('PA','Pennsylvania','Northeast','Middle Atlantic',0),
-- Midwest
('IL','Illinois','Midwest','East North Central',0),('IN','Indiana','Midwest','East North Central',0),
('MI','Michigan','Midwest','East North Central',0),('OH','Ohio','Midwest','East North Central',0),
('WI','Wisconsin','Midwest','East North Central',0),
('IA','Iowa','Midwest','West North Central',0),('KS','Kansas','Midwest','West North Central',0),
('MN','Minnesota','Midwest','West North Central',0),('MO','Missouri','Midwest','West North Central',0),
('NE','Nebraska','Midwest','West North Central',0),('ND','North Dakota','Midwest','West North Central',0),
('SD','South Dakota','Midwest','West North Central',0),
-- South
('DE','Delaware','South','South Atlantic',0),('DC','District of Columbia','South','South Atlantic',0),
('FL','Florida','South','South Atlantic',0),('GA','Georgia','South','South Atlantic',0),
('MD','Maryland','South','South Atlantic',0),('NC','North Carolina','South','South Atlantic',0),
('SC','South Carolina','South','South Atlantic',0),('VA','Virginia','South','South Atlantic',0),
('WV','West Virginia','South','South Atlantic',0),
('AL','Alabama','South','East South Central',0),('KY','Kentucky','South','East South Central',0),
('MS','Mississippi','South','East South Central',0),('TN','Tennessee','South','East South Central',0),
('AR','Arkansas','South','West South Central',0),('LA','Louisiana','South','West South Central',0),
('OK','Oklahoma','South','West South Central',0),('TX','Texas','South','West South Central',0),
-- West
('AZ','Arizona','West','Mountain',0),('CO','Colorado','West','Mountain',0),('ID','Idaho','West','Mountain',0),
('MT','Montana','West','Mountain',0),('NV','Nevada','West','Mountain',0),('NM','New Mexico','West','Mountain',0),
('UT','Utah','West','Mountain',0),('WY','Wyoming','West','Mountain',0),
('AK','Alaska','West','Pacific',0),('CA','California','West','Pacific',0),('HI','Hawaii','West','Pacific',0),
('OR','Oregon','West','Pacific',0),('WA','Washington','West','Pacific',0),
-- Territories (DQ-005, D-021)
('PR','Puerto Rico','South','Territories',1),
('VI','U.S. Virgin Islands','South','Territories',1),
('GU','Guam','West','Territories',1);
GO

-- Check                                expected: 55 rows
SELECT COUNT(*) AS StateRows FROM dw.DimState;
-- Check: borrower states with NO match   expected: 0 rows
SELECT c.BorrState, COUNT(*) AS Loans
FROM stg.Loan7a_Clean AS c
LEFT JOIN dw.DimState AS s ON s.StateCode = c.BorrState
WHERE s.StateKey IS NULL
GROUP BY c.BorrState;
GO


/* =====================================================================
   TABLE 4: dw.DimIndustry
   - One row per NAICS code (6 digits) with its description.
   - GROUP BY NaicsCode + MAX(NaicsDescription): if one code ever has
     two spellings of its description, we still get ONE row per
     code, so the fact can't double up.
   - Sector = the first 2 digits, named with CASE. Some sectors span
     several 2-digit codes (31-33 Manufacturing, 44-45 Retail,
     48-49 Transportation).
   Expected: (number of distinct NAICS codes) + 1 Unknown.
   ===================================================================== */
CREATE TABLE dw.DimIndustry (
    IndustryKey       INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_DimIndustry PRIMARY KEY,
    NaicsCode         NVARCHAR(6)   NOT NULL,
    NaicsDescription  NVARCHAR(150) NOT NULL,
    SectorCode        NVARCHAR(5)   NOT NULL,
    SectorName        NVARCHAR(100) NOT NULL
);
GO

SET IDENTITY_INSERT dw.DimIndustry ON;
INSERT INTO dw.DimIndustry (IndustryKey, NaicsCode, NaicsDescription, SectorCode, SectorName)
VALUES (-1, N'??', N'Unknown', N'??', N'Unknown');
SET IDENTITY_INSERT dw.DimIndustry OFF;

INSERT INTO dw.DimIndustry (NaicsCode, NaicsDescription, SectorCode, SectorName)
SELECT
    n.NaicsCode,
    ISNULL(n.NaicsDescription, N'Unknown'),
    CASE
        WHEN LEFT(n.NaicsCode, 2) IN ('31','32','33') THEN '31-33'
        WHEN LEFT(n.NaicsCode, 2) IN ('44','45')      THEN '44-45'
        WHEN LEFT(n.NaicsCode, 2) IN ('48','49')      THEN '48-49'
        ELSE LEFT(n.NaicsCode, 2)
    END,
    CASE LEFT(n.NaicsCode, 2)
        WHEN '11' THEN 'Agriculture, Forestry, Fishing and Hunting'
        WHEN '21' THEN 'Mining, Quarrying, and Oil and Gas Extraction'
        WHEN '22' THEN 'Utilities'
        WHEN '23' THEN 'Construction'
        WHEN '31' THEN 'Manufacturing'
        WHEN '32' THEN 'Manufacturing'
        WHEN '33' THEN 'Manufacturing'
        WHEN '42' THEN 'Wholesale Trade'
        WHEN '44' THEN 'Retail Trade'
        WHEN '45' THEN 'Retail Trade'
        WHEN '48' THEN 'Transportation and Warehousing'
        WHEN '49' THEN 'Transportation and Warehousing'
        WHEN '51' THEN 'Information'
        WHEN '52' THEN 'Finance and Insurance'
        WHEN '53' THEN 'Real Estate and Rental and Leasing'
        WHEN '54' THEN 'Professional, Scientific, and Technical Services'
        WHEN '55' THEN 'Management of Companies and Enterprises'
        WHEN '56' THEN 'Administrative and Support and Waste Management'
        WHEN '61' THEN 'Educational Services'
        WHEN '62' THEN 'Health Care and Social Assistance'
        WHEN '71' THEN 'Arts, Entertainment, and Recreation'
        WHEN '72' THEN 'Accommodation and Food Services'
        WHEN '81' THEN 'Other Services (except Public Administration)'
        WHEN '92' THEN 'Public Administration'
        ELSE 'Unknown'
    END
FROM (
    SELECT NaicsCode, MAX(NaicsDescription) AS NaicsDescription
    FROM stg.Loan7a_Clean
    WHERE NaicsCode IS NOT NULL
    GROUP BY NaicsCode
) AS n;
GO

-- Check: rows, and any sector left "Unknown"  (look, then decide)
SELECT COUNT(*) AS IndustryRows FROM dw.DimIndustry;
SELECT SectorName, COUNT(*) AS NaicsCodes
FROM dw.DimIndustry
GROUP BY SectorName
ORDER BY NaicsCodes DESC;
GO


/* =====================================================================
   TABLE 5: dw.DimBank
   - One row per lender branch, keyed on LocationID (the lender
     location ID in the SBA file; it sits with the Bank columns).
   - GROUP BY LocationID + MAX(...) for the details: guarantees ONE
     row per LocationID, so joining the fact can never create extra
     loan rows, even if a branch's name was typed two ways.
   - Lender-level reports group by BankName in Power BI.
   Expected: (number of distinct LocationIDs) + 1 Unknown.
   ===================================================================== */
CREATE TABLE dw.DimBank (
    BankKey         INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_DimBank PRIMARY KEY,
    LocationID      NVARCHAR(10)  NOT NULL,
    BankName        NVARCHAR(100) NOT NULL,
    BankFDICNumber  NVARCHAR(10)  NULL,      -- banks have this
    BankNCUANumber  NVARCHAR(10)  NULL,      -- credit unions have this
    BankStreet      NVARCHAR(100) NULL,
    BankCity        NVARCHAR(50)  NULL,
    BankState       NCHAR(2)      NULL,
    BankZip         NVARCHAR(10)  NULL
);
GO

SET IDENTITY_INSERT dw.DimBank ON;
INSERT INTO dw.DimBank (BankKey, LocationID, BankName)
VALUES (-1, N'??', N'Unknown');
SET IDENTITY_INSERT dw.DimBank OFF;

INSERT INTO dw.DimBank
    (LocationID, BankName, BankFDICNumber, BankNCUANumber,
     BankStreet, BankCity, BankState, BankZip)
SELECT
    LocationID,
    ISNULL(MAX(BankName), N'Unknown'),
    MAX(BankFDICNumber),
    MAX(BankNCUANumber),
    MAX(BankStreet),
    MAX(BankCity),
    MAX(BankState),
    MAX(BankZip)
FROM stg.Loan7a_Clean
WHERE LocationID IS NOT NULL
GROUP BY LocationID;
GO

-- Check: rows                          (note the number)
SELECT COUNT(*) AS BankRows FROM dw.DimBank;
-- Check: LocationIDs with more than one bank name  (look, then decide)
SELECT LocationID, COUNT(DISTINCT BankName) AS NameVersions
FROM stg.Loan7a_Clean
GROUP BY LocationID
HAVING COUNT(DISTINCT BankName) > 1;
GO


/* =====================================================================
   TABLE 6: dw.DimBusiness
   - One row per mix of BusinessType + BusinessAge that appears.
   - NULL type or age becomes the word 'Unknown' (D-018), so a loan
     with a known type but unknown age still finds its row.
   - Row -1 = both unknown.
   - The fact joins with the SAME ISNULL(..., 'Unknown') rule, so
     both sides match.
   Expected: (number of type/age mixes) + 1.
   ===================================================================== */
CREATE TABLE dw.DimBusiness (
    BusinessKey   INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_DimBusiness PRIMARY KEY,
    BusinessType  NVARCHAR(20) NOT NULL,
    BusinessAge   NVARCHAR(50) NOT NULL
);
GO

SET IDENTITY_INSERT dw.DimBusiness ON;
INSERT INTO dw.DimBusiness (BusinessKey, BusinessType, BusinessAge)
VALUES (-1, N'Unknown', N'Unknown');
SET IDENTITY_INSERT dw.DimBusiness OFF;

INSERT INTO dw.DimBusiness (BusinessType, BusinessAge)
SELECT DISTINCT
    ISNULL(BusinessType, N'Unknown'),
    ISNULL(BusinessAge,  N'Unknown')
FROM stg.Loan7a_Clean
WHERE NOT (BusinessType IS NULL AND BusinessAge IS NULL);   -- that mix is row -1
GO

-- Check
SELECT * FROM dw.DimBusiness ORDER BY BusinessType, BusinessAge;
GO


/* =====================================================================
   TABLE 7: dw.FactLoan  (built LAST: it points to all 6 dims)
   - LoanKey       : surrogate key for the loan (the SBA file has no
                     loan number).
   - ...Key columns: point to a dim. FOREIGN KEY = SQL Server refuses
                     a key that doesn't exist in that dim.
   - 4 date keys   : DimDate is a "role-playing" dimension: one date
                     table used for 4 different dates. Only Approval
                     is required; the other 3 can be NULL (D-020).
   - Measures      : the numbers we add up / average.
   - Codes kept as-is (degenerate columns): ApprovalFY,
     ProcessingMethod, FixedorVariableInterestInd, RevolverStatus,
     CollateralInd, SoldSecMrktInd. Labels ("F" -> "Fixed",
     NULL -> "Unknown") are done in Power Query (D-008).
   - Flags (1 = yes, 0 = no). Keep + flag, never delete:
       IsChargeOffAboveLoan     D-009  charge-off > loan    expect 430
       IsChargeOffNoDate        D-016  CHGOFF, no date      expect 11
       IsChargeOffDateNoAmount  D-017  date but $0 amount   expect 1
   Expected: 403,243 rows.
   ===================================================================== */
CREATE TABLE dw.FactLoan (
    LoanKey                     INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_FactLoan PRIMARY KEY,

    -- keys to the dims
    ApprovalDateKey             INT NOT NULL,
    FirstDisbursementDateKey    INT NULL,
    PaidInFullDateKey           INT NULL,
    ChargeOffDateKey            INT NULL,
    LoanStatusKey               INT NOT NULL,
    StateKey                    INT NOT NULL,
    IndustryKey                 INT NOT NULL,
    BankKey                     INT NOT NULL,
    BusinessKey                 INT NOT NULL,

    -- codes kept on the loan row
    ApprovalFY                  INT          NULL,
    ProcessingMethod            NVARCHAR(50) NULL,
    FixedorVariableInterestInd  NCHAR(1)     NULL,
    RevolverStatus              NCHAR(1)     NULL,
    CollateralInd               NCHAR(1)     NULL,
    SoldSecMrktInd              NCHAR(1)     NULL,

    -- measures
    GrossApproval               DECIMAL(18,2) NOT NULL,
    SBAGuaranteedApproval       DECIMAL(18,2) NULL,
    GrossChargeOffAmount        DECIMAL(18,2) NULL,
    InitialInterestRate         DECIMAL(9,4)  NULL,
    TermInMonths                INT           NULL,
    JobsSupported               INT           NULL,

    -- flags
    IsChargeOffAboveLoan        BIT NOT NULL,
    IsChargeOffNoDate           BIT NOT NULL,
    IsChargeOffDateNoAmount     BIT NOT NULL,

    -- foreign keys (the "lines" of the star)
    CONSTRAINT FK_FactLoan_ApprovalDate     FOREIGN KEY (ApprovalDateKey)          REFERENCES dw.DimDate (DateKey),
    CONSTRAINT FK_FactLoan_DisbursementDate FOREIGN KEY (FirstDisbursementDateKey) REFERENCES dw.DimDate (DateKey),
    CONSTRAINT FK_FactLoan_PaidInFullDate   FOREIGN KEY (PaidInFullDateKey)        REFERENCES dw.DimDate (DateKey),
    CONSTRAINT FK_FactLoan_ChargeOffDate    FOREIGN KEY (ChargeOffDateKey)         REFERENCES dw.DimDate (DateKey),
    CONSTRAINT FK_FactLoan_LoanStatus       FOREIGN KEY (LoanStatusKey)            REFERENCES dw.DimLoanStatus (LoanStatusKey),
    CONSTRAINT FK_FactLoan_State            FOREIGN KEY (StateKey)                 REFERENCES dw.DimState (StateKey),
    CONSTRAINT FK_FactLoan_Industry         FOREIGN KEY (IndustryKey)              REFERENCES dw.DimIndustry (IndustryKey),
    CONSTRAINT FK_FactLoan_Bank             FOREIGN KEY (BankKey)                  REFERENCES dw.DimBank (BankKey),
    CONSTRAINT FK_FactLoan_Business         FOREIGN KEY (BusinessKey)              REFERENCES dw.DimBusiness (BusinessKey)
);
GO

/* LOAD THE FACT
   - LEFT JOIN keeps EVERY loan, even if a dim has no match.
   - ISNULL(key, -1) sends "no match" to the Unknown row.
     (An INNER JOIN would silently DROP those loans.)
   - Date -> DateKey: CONVERT(CHAR(8), date, 112) gives '20261203',
     then CONVERT to INT. A NULL date stays NULL. */
INSERT INTO dw.FactLoan (
    ApprovalDateKey, FirstDisbursementDateKey, PaidInFullDateKey, ChargeOffDateKey,
    LoanStatusKey, StateKey, IndustryKey, BankKey, BusinessKey,
    ApprovalFY, ProcessingMethod, FixedorVariableInterestInd,
    RevolverStatus, CollateralInd, SoldSecMrktInd,
    GrossApproval, SBAGuaranteedApproval, GrossChargeOffAmount,
    InitialInterestRate, TermInMonths, JobsSupported,
    IsChargeOffAboveLoan, IsChargeOffNoDate, IsChargeOffDateNoAmount
)
SELECT
    CONVERT(INT, CONVERT(CHAR(8), c.ApprovalDate,          112)),
    CONVERT(INT, CONVERT(CHAR(8), c.FirstDisbursementDate, 112)),
    CONVERT(INT, CONVERT(CHAR(8), c.PaidInFullDate,        112)),
    CONVERT(INT, CONVERT(CHAR(8), c.ChargeOffDate,         112)),

    ISNULL(ls.LoanStatusKey, -1),
    ISNULL(st.StateKey,      -1),
    ISNULL(ind.IndustryKey,  -1),
    ISNULL(b.BankKey,        -1),
    ISNULL(bus.BusinessKey,  -1),

    c.ApprovalFY,
    c.ProcessingMethod,
    c.FixedorVariableInterestInd,
    c.RevolverStatus,
    c.CollateralInd,
    c.SoldSecMrktInd,

    c.GrossApproval,
    c.SBAGuaranteedApproval,
    c.GrossChargeOffAmount,
    c.InitialInterestRate,
    c.TermInMonths,
    c.JobsSupported,

    CASE WHEN c.GrossChargeOffAmount > c.GrossApproval
         THEN 1 ELSE 0 END,                                         -- D-009
    CASE WHEN c.LoanStatus = 'CHGOFF' AND c.ChargeOffDate IS NULL
         THEN 1 ELSE 0 END,                                         -- D-016
    CASE WHEN c.ChargeOffDate IS NOT NULL
          AND ISNULL(c.GrossChargeOffAmount, 0) = 0
         THEN 1 ELSE 0 END                                          -- D-017
FROM stg.Loan7a_Clean AS c
LEFT JOIN dw.DimLoanStatus AS ls  ON ls.LoanStatusCode = c.LoanStatus
LEFT JOIN dw.DimState      AS st  ON st.StateCode      = c.BorrState
LEFT JOIN dw.DimIndustry   AS ind ON ind.NaicsCode     = c.NaicsCode
LEFT JOIN dw.DimBank       AS b   ON b.LocationID      = c.LocationID
LEFT JOIN dw.DimBusiness   AS bus ON bus.BusinessType  = ISNULL(c.BusinessType, N'Unknown')
                                 AND bus.BusinessAge   = ISNULL(c.BusinessAge,  N'Unknown');
GO
-- Messages tab should say: (403243 rows affected)


/* =====================================================================
   PART 8: CHECKS  (run after the load; write the results in the docs)
   ===================================================================== */

-- 8a. Row count per table
SELECT 'DimDate'       AS TableName, COUNT(*) AS RowsLoaded FROM dw.DimDate       UNION ALL
SELECT 'DimLoanStatus',              COUNT(*)               FROM dw.DimLoanStatus UNION ALL
SELECT 'DimState',                   COUNT(*)               FROM dw.DimState      UNION ALL
SELECT 'DimIndustry',                COUNT(*)               FROM dw.DimIndustry   UNION ALL
SELECT 'DimBank',                    COUNT(*)               FROM dw.DimBank       UNION ALL
SELECT 'DimBusiness',                COUNT(*)               FROM dw.DimBusiness   UNION ALL
SELECT 'FactLoan',                   COUNT(*)               FROM dw.FactLoan;
GO

-- 8b. Nothing lost: fact vs source            expected: both 403,243 and $ equal
SELECT
    (SELECT COUNT(*)           FROM stg.Loan7a_Clean) AS SourceLoans,
    (SELECT COUNT(*)           FROM dw.FactLoan)      AS FactLoans,
    (SELECT SUM(GrossApproval) FROM stg.Loan7a_Clean) AS SourceDollars,
    (SELECT SUM(GrossApproval) FROM dw.FactLoan)      AS FactDollars;
GO

-- 8c. No NULL keys on the required keys      expected: all 0
SELECT
    SUM(CASE WHEN ApprovalDateKey IS NULL THEN 1 ELSE 0 END) AS NullApprovalDate,
    SUM(CASE WHEN LoanStatusKey   IS NULL THEN 1 ELSE 0 END) AS NullStatus,
    SUM(CASE WHEN StateKey        IS NULL THEN 1 ELSE 0 END) AS NullState,
    SUM(CASE WHEN IndustryKey     IS NULL THEN 1 ELSE 0 END) AS NullIndustry,
    SUM(CASE WHEN BankKey         IS NULL THEN 1 ELSE 0 END) AS NullBank,
    SUM(CASE WHEN BusinessKey     IS NULL THEN 1 ELSE 0 END) AS NullBusiness
FROM dw.FactLoan;
GO

-- 8d. How many loans went to "Unknown" (-1)?  (record each number)
SELECT
    SUM(CASE WHEN LoanStatusKey = -1 THEN 1 ELSE 0 END) AS UnknownStatus,
    SUM(CASE WHEN StateKey      = -1 THEN 1 ELSE 0 END) AS UnknownState,     -- expect 0
    SUM(CASE WHEN IndustryKey   = -1 THEN 1 ELSE 0 END) AS UnknownIndustry,
    SUM(CASE WHEN BankKey       = -1 THEN 1 ELSE 0 END) AS UnknownBank,
    SUM(CASE WHEN BusinessKey   = -1 THEN 1 ELSE 0 END) AS UnknownBusiness
FROM dw.FactLoan;
GO

-- 8e. Flags                                   expected: 430 | 11 | 1
SELECT
    SUM(CAST(IsChargeOffAboveLoan    AS INT)) AS ChargeOffAboveLoan,
    SUM(CAST(IsChargeOffNoDate       AS INT)) AS ChargeOffNoDate,
    SUM(CAST(IsChargeOffDateNoAmount AS INT)) AS ChargeOffDateNoAmount
FROM dw.FactLoan;
GO

-- 8f. Optional dates left empty = NULL in source?  (each pair should match)
SELECT
    (SELECT COUNT(*) FROM stg.Loan7a_Clean WHERE FirstDisbursementDate IS NULL)    AS SrcNoPayout,
    (SELECT COUNT(*) FROM dw.FactLoan      WHERE FirstDisbursementDateKey IS NULL) AS FactNoPayout,
    (SELECT COUNT(*) FROM stg.Loan7a_Clean WHERE PaidInFullDate IS NULL)           AS SrcNotPaidOff,
    (SELECT COUNT(*) FROM dw.FactLoan      WHERE PaidInFullDateKey IS NULL)        AS FactNotPaidOff,
    (SELECT COUNT(*) FROM stg.Loan7a_Clean WHERE ChargeOffDate IS NULL)            AS SrcNoChargeOff,
    (SELECT COUNT(*) FROM dw.FactLoan      WHERE ChargeOffDateKey IS NULL)         AS FactNoChargeOff;
GO

-- 8g. RLS sanity: loans and $ by Region      (no "Unknown" region expected)
SELECT s.Region, COUNT(*) AS Loans, SUM(f.GrossApproval) AS Dollars
FROM dw.FactLoan AS f
JOIN dw.DimState AS s ON s.StateKey = f.StateKey
GROUP BY s.Region
ORDER BY Loans DESC;
GO
