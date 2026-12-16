/* =====================================================================
   05_number_range_profiling.sql
   Project : SBA 7(a) Loan Portfolio
   Database: UrbanNestDW
   Table   : stg.Loan7a_Clean (403,243 rows)
   Date    : 3 Dec 2026
   Purpose : Check the range (lowest and highest value) of the 6 number
             columns. MIN/MAX only shows the range, not how many rows.
             If an edge value looks wrong, drill in with WHERE + COUNT(*).
   Lesson  : One SELECT is enough for all MIN/MAX (not 12 queries).
             No ORDER BY needed when the result is 1 row.
             Give each alias the column name (Min_GrossApproval...).
   Logged  : data-quality-log.md DQ-007 to DQ-010.
   ===================================================================== */

USE UrbanNestDW;
GO

/* ---------------------------------------------------------------------
   Query 1: range of every number column, in one SELECT
   RESULTS (3 Dec 2026):
     GrossApproval          1,000      to 5,000,000
     SBAGuaranteedApproval  0          to 4,500,000
     InitialInterestRate    0.000      to 16.500
     TermInMonths           0          to 420
     JobsSupported          0          to 650
     GrossChargeOffAmount   0.00       to 4,632,999.92
   --------------------------------------------------------------------- */
SELECT
      MIN(GrossApproval)          AS Min_GrossApproval
    , MAX(GrossApproval)          AS Max_GrossApproval
    , MIN(SBAGuaranteedApproval)  AS Min_SBAGuaranteedApproval
    , MAX(SBAGuaranteedApproval)  AS Max_SBAGuaranteedApproval
    , MIN(InitialInterestRate)    AS Min_InitialInterestRate
    , MAX(InitialInterestRate)    AS Max_InitialInterestRate
    , MIN(TermInMonths)           AS Min_TermInMonths
    , MAX(TermInMonths)           AS Max_TermInMonths
    , MIN(JobsSupported)          AS Min_JobsSupported
    , MAX(JobsSupported)          AS Max_JobsSupported
    , MIN(GrossChargeOffAmount)   AS Min_GrossChargeOffAmount
    , MAX(GrossChargeOffAmount)   AS Max_GrossChargeOffAmount
FROM stg.Loan7a_Clean;
GO

/* ---------------------------------------------------------------------
   MY FIRST ATTEMPTS (exact text, kept as a record of what I learned;
   full versions in docs/project-journal.md Step 13)

   Attempt 1 - WRONG: GROUP BY on the same column (7:06 AM)
       select GrossApproval,
       Max (GrossApproval) as salesGros
       from [stg].[Loan7a_Clean]
       group by GrossApproval
       order by salesGros DESC;
     -> every record came back, one row per amount.
     LESSON: GROUP BY splits the table into groups, which defeats
     MIN/MAX. Leave it out to get one answer for the whole table.

   Attempt 2 - 12 separate MIN/MAX queries (7:52 AM), e.g.
       select
       Max (GrossApproval) as MaxGros
       from [stg].[Loan7a_Clean]
       order by MaxGros DESC;
     LESSON: one SELECT (Query 1 above), commas between columns,
     no ORDER BY for a 1-row result, aliases named after the column
     (every alias was MaxGros/MinGros, even for rate, term, jobs).

   Attempt 3 - listed the rows instead of counting (8:27 AM):
       select
       InitialInterestRate,
       from [stg].[Loan7a_Clean]
       where InitialInterestRate = 0;          -> 87 rows in the grid
     LESSON: COUNT(*) gives the answer as one number (2a below).
     The comma before FROM is a syntax error: no comma after the
     last column.

   Attempt 4 - used COUNT when I wanted the lowest value -> 403,242
     (a number of loans, not a rate).
     LESSON: COUNT = how many rows. MIN = lowest value (2b below).

   Also: commas go between columns in SELECT; AND / OR join
   conditions in WHERE.
   Reasoning: would a bank lend at 0%? No -> suspect -> count it.
   --------------------------------------------------------------------- */

/* ---------------------------------------------------------------------
   Query 2: drill into InitialInterestRate (lowest value looked wrong)
   --------------------------------------------------------------------- */

-- 2a. How many loans have a 0% rate?            RESULT: 87
SELECT COUNT(*) AS Loans_Rate_Zero
FROM stg.Loan7a_Clean
WHERE InitialInterestRate = 0;
GO

-- 2b. Lowest rate that is not zero?              RESULT: 0.01%
SELECT MIN(InitialInterestRate) AS Min_NonZero_Rate
FROM stg.Loan7a_Clean
WHERE InitialInterestRate > 0;
GO

-- 2c. How many loans are above 0% but under 1%?  RESULT: 59
SELECT COUNT(*) AS Loans_Rate_Under_1
FROM stg.Loan7a_Clean
WHERE InitialInterestRate > 0
  AND InitialInterestRate < 1;
GO

-- Total suspect loans: 87 + 59 = 146 (DQ-007)

/* ---------------------------------------------------------------------
   Query 3: drill into TermInMonths (lowest value was 0)
   --------------------------------------------------------------------- */

-- 3a. How many loans have a 0-month term?        RESULT: 18 (DQ-008)
SELECT COUNT(*) AS Loans_Term_Zero
FROM stg.Loan7a_Clean
WHERE TermInMonths = 0;
GO

-- 3b. Lowest term that is not zero?              RESULT: 1 month
SELECT MIN(TermInMonths) AS Min_NonZero_Term
FROM stg.Loan7a_Clean
WHERE TermInMonths > 0;
GO

-- 3c. Terms above 0 but under 1?                 RESULT: 0
-- LESSON: this can never return rows. TermInMonths is a whole number
-- (INT), so nothing sits between 0 and 1. Know the column's data type
-- before choosing a test. (This test only made sense for the rate.)
SELECT COUNT(*) AS Loans_Term_Under_1
FROM stg.Loan7a_Clean
WHERE TermInMonths > 0
  AND TermInMonths < 1;
GO

/* ---------------------------------------------------------------------
   Query 4: drill into JobsSupported (lowest value was 0)
   --------------------------------------------------------------------- */

-- 4a. Loans with 0 jobs?                         RESULT: 47,288 (~11.7%) (DQ-009)
SELECT COUNT(*) AS Loans_Jobs_Zero
FROM stg.Loan7a_Clean
WHERE JobsSupported = 0;
GO

-- 4b. Lowest value above zero?                   RESULT: 1
SELECT MIN(JobsSupported) AS Min_NonZero_Jobs
FROM stg.Loan7a_Clean
WHERE JobsSupported > 0;
GO
-- (A "> 0 AND < 1" check returned 0: JobsSupported is a whole number,
--  so that test can never find rows.)

/* ---------------------------------------------------------------------
   Query 5: drill into GrossChargeOffAmount (lowest value was 0)
   --------------------------------------------------------------------- */

-- 5a. Loans with $0 charge-off?                  RESULT: 395,053
--     Normal: most loans are never charged off. Not a DQ issue.
--     Cross-check for later: ChargeOffDate NULL = 395,052, so 1 loan
--     where date and amount disagree (cross-column step).
SELECT COUNT(*) AS Loans_ChargeOff_Zero
FROM stg.Loan7a_Clean
WHERE GrossChargeOffAmount = 0;
GO

-- 5b. Lowest charge-off above zero?              RESULT: $93.06 (believable)
SELECT MIN(GrossChargeOffAmount) AS Min_NonZero_ChargeOff
FROM stg.Loan7a_Clean
WHERE GrossChargeOffAmount > 0;
GO

-- 5c. Charge-offs above $0 but under $1?         RESULT: 0
SELECT COUNT(*) AS Loans_ChargeOff_Under_1
FROM stg.Loan7a_Clean
WHERE GrossChargeOffAmount > 0
  AND GrossChargeOffAmount < 1;
GO

/* ---------------------------------------------------------------------
   Query 6: SBAGuaranteedApproval (lowest value was 0)
   --------------------------------------------------------------------- */

-- 6a. Loans with a $0 guarantee?                 RESULT: 1 (DQ-010)
SELECT COUNT(*) AS Loans_Guarantee_Zero
FROM stg.Loan7a_Clean
WHERE SBAGuaranteedApproval = 0;
GO

/* Number range step complete (3 Dec 2026). Findings: DQ-007, DQ-008,
   DQ-009, DQ-010. Charge-off $0 is normal. 1 charge-off date/amount
   mismatch parked for cross-column checks. */
