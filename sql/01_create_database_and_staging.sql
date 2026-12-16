/* =====================================================================
   SBA 7(a) Loan Portfolio BI  |  01 - Database, schemas, staging, reference
   Source: "FOIA - 7(a) (FY2020-Present)" CSV from data.sba.gov
   Target: SQL Server 2019+

   Schemas
     stg  : raw landing table, one column per CSV column, all text
     ref  : reference data we own (state -> region, NAICS sectors)
     dw   : star schema
     sec  : row-level security mapping for Power BI
     etl  : SSIS audit + rejected rows
   ===================================================================== */

IF DB_ID(N'SBALoanDW') IS NULL
    CREATE DATABASE SBALoanDW;
GO
USE SBALoanDW;
GO

IF SCHEMA_ID(N'stg') IS NULL EXEC (N'CREATE SCHEMA stg');
IF SCHEMA_ID(N'ref') IS NULL EXEC (N'CREATE SCHEMA ref');
IF SCHEMA_ID(N'dw')  IS NULL EXEC (N'CREATE SCHEMA dw');
IF SCHEMA_ID(N'sec') IS NULL EXEC (N'CREATE SCHEMA sec');
IF SCHEMA_ID(N'etl') IS NULL EXEC (N'CREATE SCHEMA etl');
GO

/* ------------------------------ ETL audit ----------------------------- */
CREATE TABLE etl.LoadBatch (
    LoadBatchId   int IDENTITY(1,1) NOT NULL CONSTRAINT PK_LoadBatch PRIMARY KEY,
    PackageName   nvarchar(200)  NOT NULL,
    SourceFile    nvarchar(400)  NULL,
    StartedAt     datetime2(0)   NOT NULL CONSTRAINT DF_LoadBatch_Started DEFAULT SYSDATETIME(),
    FinishedAt    datetime2(0)   NULL,
    Status        varchar(20)    NOT NULL CONSTRAINT DF_LoadBatch_Status DEFAULT 'Running',
    RowsRead      int            NULL,
    RowsInserted  int            NULL,
    RowsUpdated   int            NULL,
    RowsRejected  int            NULL,
    ErrorMessage  nvarchar(4000) NULL
);

/* Rows SSIS could not convert (bad date, bad number) are redirected here
   with the reason instead of failing the whole load. */
CREATE TABLE etl.RejectedRow (
    RejectedRowId  bigint IDENTITY(1,1) NOT NULL CONSTRAINT PK_RejectedRow PRIMARY KEY,
    LoadBatchId    int            NOT NULL,
    StageRowId     bigint         NULL,
    ColumnName     nvarchar(128)  NULL,
    ErrorReason    nvarchar(400)  NOT NULL,
    RawValue       nvarchar(4000) NULL,
    RejectedAt     datetime2(0)   NOT NULL CONSTRAINT DF_RejectedRow_At DEFAULT SYSDATETIME()
);
GO

/* ------------------------------- Staging ------------------------------
   Column names follow the SBA FOIA file header as I expect it to be.
   >>> Check against the header row of your downloaded CSV and adjust. <<<
   Everything is nvarchar on purpose: the raw text lands untouched, and
   SSIS does conversion + cleaning on the way to dw.
   ---------------------------------------------------------------------- */
CREATE TABLE stg.Loan7a (
    StageRowId                  bigint IDENTITY(1,1) NOT NULL CONSTRAINT PK_stg_Loan7a PRIMARY KEY,
    AsOfDate                    nvarchar(30)  NULL,
    Program                     nvarchar(20)  NULL,
    BorrName                    nvarchar(300) NULL,
    BorrStreet                  nvarchar(300) NULL,
    BorrCity                    nvarchar(100) NULL,
    BorrState                   nvarchar(10)  NULL,
    BorrZip                     nvarchar(20)  NULL,
    LocationID                  nvarchar(30)  NULL,
    BankName                    nvarchar(300) NULL,
    BankFDICNumber              nvarchar(30)  NULL,
    BankNCUANumber              nvarchar(30)  NULL,
    BankStreet                  nvarchar(300) NULL,
    BankCity                    nvarchar(100) NULL,
    BankState                   nvarchar(10)  NULL,
    BankZip                     nvarchar(20)  NULL,
    GrossApproval               nvarchar(40)  NULL,
    SBAGuaranteedApproval       nvarchar(40)  NULL,
    ApprovalDate                nvarchar(30)  NULL,
    ApprovalFiscalYear          nvarchar(10)  NULL,
    FirstDisbursementDate       nvarchar(30)  NULL,
    DeliveryMethod              nvarchar(50)  NULL,
    subpgmdesc                  nvarchar(200) NULL,
    InitialInterestRate         nvarchar(20)  NULL,
    FixedOrVariableInterestInd  nvarchar(10)  NULL,
    TermInMonths                nvarchar(10)  NULL,
    NaicsCode                   nvarchar(20)  NULL,
    NaicsDescription            nvarchar(300) NULL,
    FranchiseCode               nvarchar(30)  NULL,
    FranchiseName               nvarchar(300) NULL,
    ProjectCounty               nvarchar(100) NULL,
    ProjectState                nvarchar(10)  NULL,
    SBADistrictOffice           nvarchar(200) NULL,
    CongressionalDistrict       nvarchar(10)  NULL,
    BusinessType                nvarchar(50)  NULL,
    BusinessAge                 nvarchar(100) NULL,
    LoanStatus                  nvarchar(20)  NULL,
    PaidInFullDate              nvarchar(30)  NULL,
    ChargeOffDate               nvarchar(30)  NULL,
    GrossChargeOffAmount        nvarchar(40)  NULL,
    RevolverStatus              nvarchar(10)  NULL,
    JobsSupported               nvarchar(20)  NULL,
    CollateralInd               nvarchar(10)  NULL,
    SoldSecMrktInd              nvarchar(10)  NULL
);
GO

/* ------------------------------ Reference ----------------------------- */
/* US state -> Census region. RLS keys on Region. */
CREATE TABLE ref.StateRegion (
    StateCode  char(2)      NOT NULL CONSTRAINT PK_StateRegion PRIMARY KEY,
    StateName  nvarchar(50) NOT NULL,
    Region     nvarchar(20) NOT NULL,   -- Northeast / Midwest / South / West / Territories
    Division   nvarchar(30) NOT NULL
);

INSERT ref.StateRegion (StateCode, StateName, Region, Division) VALUES
('CT','Connecticut','Northeast','New England'),('ME','Maine','Northeast','New England'),
('MA','Massachusetts','Northeast','New England'),('NH','New Hampshire','Northeast','New England'),
('RI','Rhode Island','Northeast','New England'),('VT','Vermont','Northeast','New England'),
('NJ','New Jersey','Northeast','Middle Atlantic'),('NY','New York','Northeast','Middle Atlantic'),
('PA','Pennsylvania','Northeast','Middle Atlantic'),
('IL','Illinois','Midwest','East North Central'),('IN','Indiana','Midwest','East North Central'),
('MI','Michigan','Midwest','East North Central'),('OH','Ohio','Midwest','East North Central'),
('WI','Wisconsin','Midwest','East North Central'),
('IA','Iowa','Midwest','West North Central'),('KS','Kansas','Midwest','West North Central'),
('MN','Minnesota','Midwest','West North Central'),('MO','Missouri','Midwest','West North Central'),
('NE','Nebraska','Midwest','West North Central'),('ND','North Dakota','Midwest','West North Central'),
('SD','South Dakota','Midwest','West North Central'),
('DE','Delaware','South','South Atlantic'),('DC','District of Columbia','South','South Atlantic'),
('FL','Florida','South','South Atlantic'),('GA','Georgia','South','South Atlantic'),
('MD','Maryland','South','South Atlantic'),('NC','North Carolina','South','South Atlantic'),
('SC','South Carolina','South','South Atlantic'),('VA','Virginia','South','South Atlantic'),
('WV','West Virginia','South','South Atlantic'),
('AL','Alabama','South','East South Central'),('KY','Kentucky','South','East South Central'),
('MS','Mississippi','South','East South Central'),('TN','Tennessee','South','East South Central'),
('AR','Arkansas','South','West South Central'),('LA','Louisiana','South','West South Central'),
('OK','Oklahoma','South','West South Central'),('TX','Texas','South','West South Central'),
('AZ','Arizona','West','Mountain'),('CO','Colorado','West','Mountain'),('ID','Idaho','West','Mountain'),
('MT','Montana','West','Mountain'),('NV','Nevada','West','Mountain'),('NM','New Mexico','West','Mountain'),
('UT','Utah','West','Mountain'),('WY','Wyoming','West','Mountain'),
('AK','Alaska','West','Pacific'),('CA','California','West','Pacific'),('HI','Hawaii','West','Pacific'),
('OR','Oregon','West','Pacific'),('WA','Washington','West','Pacific'),
('PR','Puerto Rico','Territories','Territories'),('VI','U.S. Virgin Islands','Territories','Territories'),
('GU','Guam','Territories','Territories'),('AS','American Samoa','Territories','Territories'),
('MP','Northern Mariana Islands','Territories','Territories');

/* NAICS 2-digit sector names (2-digit codes 31-33, 44-45, 48-49 share a sector). */
CREATE TABLE ref.NaicsSector (
    Naics2      char(2)       NOT NULL CONSTRAINT PK_NaicsSector PRIMARY KEY,
    SectorCode  varchar(5)    NOT NULL,
    SectorName  nvarchar(100) NOT NULL
);

INSERT ref.NaicsSector (Naics2, SectorCode, SectorName) VALUES
('11','11','Agriculture, Forestry, Fishing and Hunting'),
('21','21','Mining, Quarrying, and Oil and Gas Extraction'),
('22','22','Utilities'),
('23','23','Construction'),
('31','31-33','Manufacturing'),('32','31-33','Manufacturing'),('33','31-33','Manufacturing'),
('42','42','Wholesale Trade'),
('44','44-45','Retail Trade'),('45','44-45','Retail Trade'),
('48','48-49','Transportation and Warehousing'),('49','48-49','Transportation and Warehousing'),
('51','51','Information'),
('52','52','Finance and Insurance'),
('53','53','Real Estate and Rental and Leasing'),
('54','54','Professional, Scientific, and Technical Services'),
('55','55','Management of Companies and Enterprises'),
('56','56','Administrative and Support and Waste Management and Remediation Services'),
('61','61','Educational Services'),
('62','62','Health Care and Social Assistance'),
('71','71','Arts, Entertainment, and Recreation'),
('72','72','Accommodation and Food Services'),
('81','81','Other Services (except Public Administration)'),
('92','92','Public Administration');
GO
