USE UrbanNestDW;
GO

IF SCHEMA_ID('dw') IS NULL EXEC ('CREATE SCHEMA dw');
GO

DROP TABLE IF EXISTS dw.FactLoan;
GO
DROP TABLE IF EXISTS dw.DimDate;
DROP TABLE IF EXISTS dw.DimLoanStatus;
DROP TABLE IF EXISTS dw.DimState;
DROP TABLE IF EXISTS dw.DimIndustry;
DROP TABLE IF EXISTS dw.DimBank;
DROP TABLE IF EXISTS dw.DimBusiness;
GO

CREATE TABLE dw.DimDate (
    DateKey            INT          NOT NULL CONSTRAINT PK_DimDate PRIMARY KEY,
    FullDate           DATE         NOT NULL,
    CalendarYear       INT          NOT NULL,
    CalendarQuarter    TINYINT      NOT NULL,
    MonthNumber        TINYINT      NOT NULL,
    MonthName          NVARCHAR(10) NOT NULL,
    MonthShort         NCHAR(3)     NOT NULL,
    YearMonth          INT          NOT NULL,
    DayOfMonth         TINYINT      NOT NULL,
    DayName            NVARCHAR(10) NOT NULL,
    DayOfWeekNumber    TINYINT      NOT NULL,
    IsWeekend          BIT          NOT NULL,
    FiscalYear         INT          NOT NULL,
    FiscalQuarter      TINYINT      NOT NULL,
    FiscalMonthNumber  TINYINT      NOT NULL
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
    DATEDIFF(DAY, '19000101', d) % 7 + 1            AS DayOfWeekNumber,
    CASE WHEN DATEDIFF(DAY, '19000101', d) % 7 >= 5
         THEN 1 ELSE 0 END                          AS IsWeekend,
    YEAR(DATEADD(MONTH, 3, d))                      AS FiscalYear,
    DATEPART(QUARTER, DATEADD(MONTH, 3, d))         AS FiscalQuarter,
    MONTH(DATEADD(MONTH, 3, d))                     AS FiscalMonthNumber
FROM Days
OPTION (MAXRECURSION 0);
GO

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
('CT','Connecticut','Northeast','New England',0),('ME','Maine','Northeast','New England',0),
('MA','Massachusetts','Northeast','New England',0),('NH','New Hampshire','Northeast','New England',0),
('RI','Rhode Island','Northeast','New England',0),('VT','Vermont','Northeast','New England',0),
('NJ','New Jersey','Northeast','Middle Atlantic',0),('NY','New York','Northeast','Middle Atlantic',0),
('PA','Pennsylvania','Northeast','Middle Atlantic',0),
('IL','Illinois','Midwest','East North Central',0),('IN','Indiana','Midwest','East North Central',0),
('MI','Michigan','Midwest','East North Central',0),('OH','Ohio','Midwest','East North Central',0),
('WI','Wisconsin','Midwest','East North Central',0),
('IA','Iowa','Midwest','West North Central',0),('KS','Kansas','Midwest','West North Central',0),
('MN','Minnesota','Midwest','West North Central',0),('MO','Missouri','Midwest','West North Central',0),
('NE','Nebraska','Midwest','West North Central',0),('ND','North Dakota','Midwest','West North Central',0),
('SD','South Dakota','Midwest','West North Central',0),
('DE','Delaware','South','South Atlantic',0),('DC','District of Columbia','South','South Atlantic',0),
('FL','Florida','South','South Atlantic',0),('GA','Georgia','South','South Atlantic',0),
('MD','Maryland','South','South Atlantic',0),('NC','North Carolina','South','South Atlantic',0),
('SC','South Carolina','South','South Atlantic',0),('VA','Virginia','South','South Atlantic',0),
('WV','West Virginia','South','South Atlantic',0),
('AL','Alabama','South','East South Central',0),('KY','Kentucky','South','East South Central',0),
('MS','Mississippi','South','East South Central',0),('TN','Tennessee','South','East South Central',0),
('AR','Arkansas','South','West South Central',0),('LA','Louisiana','South','West South Central',0),
('OK','Oklahoma','South','West South Central',0),('TX','Texas','South','West South Central',0),
('AZ','Arizona','West','Mountain',0),('CO','Colorado','West','Mountain',0),('ID','Idaho','West','Mountain',0),
('MT','Montana','West','Mountain',0),('NV','Nevada','West','Mountain',0),('NM','New Mexico','West','Mountain',0),
('UT','Utah','West','Mountain',0),('WY','Wyoming','West','Mountain',0),
('AK','Alaska','West','Pacific',0),('CA','California','West','Pacific',0),('HI','Hawaii','West','Pacific',0),
('OR','Oregon','West','Pacific',0),('WA','Washington','West','Pacific',0),
('PR','Puerto Rico','South','Territories',1),
('VI','U.S. Virgin Islands','South','Territories',1),
('GU','Guam','West','Territories',1);
GO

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

CREATE TABLE dw.DimBank (
    BankKey         INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_DimBank PRIMARY KEY,
    LocationID      NVARCHAR(10)  NOT NULL,
    BankName        NVARCHAR(100) NOT NULL,
    BankFDICNumber  NVARCHAR(10)  NULL,
    BankNCUANumber  NVARCHAR(10)  NULL,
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
WHERE NOT (BusinessType IS NULL AND BusinessAge IS NULL);
GO

CREATE TABLE dw.FactLoan (
    LoanKey                     INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_FactLoan PRIMARY KEY,

    ApprovalDateKey             INT NOT NULL,
    FirstDisbursementDateKey    INT NULL,
    PaidInFullDateKey           INT NULL,
    ChargeOffDateKey            INT NULL,
    LoanStatusKey               INT NOT NULL,
    StateKey                    INT NOT NULL,
    IndustryKey                 INT NOT NULL,
    BankKey                     INT NOT NULL,
    BusinessKey                 INT NOT NULL,

    ApprovalFY                  INT          NULL,
    ProcessingMethod            NVARCHAR(50) NULL,
    FixedorVariableInterestInd  NCHAR(1)     NULL,
    RevolverStatus              NCHAR(1)     NULL,
    CollateralInd               NCHAR(1)     NULL,
    SoldSecMrktInd              NCHAR(1)     NULL,

    GrossApproval               DECIMAL(18,2) NOT NULL,
    SBAGuaranteedApproval       DECIMAL(18,2) NULL,
    GrossChargeOffAmount        DECIMAL(18,2) NULL,
    InitialInterestRate         DECIMAL(9,4)  NULL,
    TermInMonths                INT           NULL,
    JobsSupported               INT           NULL,

    IsChargeOffAboveLoan        BIT NOT NULL,
    IsChargeOffNoDate           BIT NOT NULL,
    IsChargeOffDateNoAmount     BIT NOT NULL,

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
         THEN 1 ELSE 0 END,
    CASE WHEN c.LoanStatus = 'CHGOFF' AND c.ChargeOffDate IS NULL
         THEN 1 ELSE 0 END,
    CASE WHEN c.ChargeOffDate IS NOT NULL
          AND ISNULL(c.GrossChargeOffAmount, 0) = 0
         THEN 1 ELSE 0 END
FROM stg.Loan7a_Clean AS c
LEFT JOIN dw.DimLoanStatus AS ls  ON ls.LoanStatusCode = c.LoanStatus
LEFT JOIN dw.DimState      AS st  ON st.StateCode      = c.BorrState
LEFT JOIN dw.DimIndustry   AS ind ON ind.NaicsCode     = c.NaicsCode
LEFT JOIN dw.DimBank       AS b   ON b.LocationID      = c.LocationID
LEFT JOIN dw.DimBusiness   AS bus ON bus.BusinessType  = ISNULL(c.BusinessType, N'Unknown')
                                 AND bus.BusinessAge   = ISNULL(c.BusinessAge,  N'Unknown');
GO
