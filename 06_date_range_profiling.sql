/* =====================================================================
   06_date_range_profiling.sql
   Project : SBA 7(a) Loan Portfolio
   Database: UrbanNestDW
   Table   : stg.Loan7a_Clean (403,243 rows)
   Date    : 3 Dec 2026
   Purpose : Check the earliest and latest date in each date column.
             Look for: dates outside the expected period, dates in the
             future, and (later, cross-column step) dates in the wrong order.
   ===================================================================== */

USE UrbanNestDW;
GO

/* ---------------------------------------------------------------------
   MY EXACT QUERIES (3 Dec 2026)

   ---2026-09-30
   select
   Max(ApprovalDate) as Maxdate
   from [stg].[Loan7a_Clean]
   order by Maxdate DESC;

   --2019-10-01
   select
   Min(ApprovalDate) as MinDate
   from [stg].[Loan7a_Clean]
   order by MinDate DESC;

   LESSON (same as number ranges): one SELECT is enough, and no ORDER BY
   for a 1-row result.
   --------------------------------------------------------------------- */

/* ---------------------------------------------------------------------
   Query 1: ApprovalDate range
   RESULT: 2019-10-01 to 2026-09-30
     = exactly FY2020 to FY2026 (US federal / SBA fiscal year runs
       1 Oct to 30 Sep). Complete and valid. No finding.
   --------------------------------------------------------------------- */
SELECT
      MIN(ApprovalDate) AS Min_ApprovalDate
    , MAX(ApprovalDate) AS Max_ApprovalDate
FROM stg.Loan7a_Clean;
GO

/* ---------------------------------------------------------------------
   MY EXACT QUERIES: FirstDisbursementDate (3 Dec 2026)

   --2027-04-05
   select
         Max ( FirstDisbursementDate) as MaxDate
   	  from [stg].[Loan7a_Clean]
   	  order by MaxDate DESC;

   	 --- 1996-10-04
   	  select
         Min( FirstDisbursementDate) as MinDate
   	  from [stg].[Loan7a_Clean]
   	  order by MinDate DESC;

   I noticed: "it said 2027?"
   --------------------------------------------------------------------- */

/* Query 2: FirstDisbursementDate range
   RESULT: 1996-10-04 to 2027-04-05. SUSPECT AT BOTH ENDS:
     - 2027-04-05 is in the future (today 3 Dec 2026)
     - 1996-10-04 is 23 years before the earliest approval (2019-10-01) */
SELECT
      MIN(FirstDisbursementDate) AS Min_FirstDisbursementDate
    , MAX(FirstDisbursementDate) AS Max_FirstDisbursementDate
FROM stg.Loan7a_Clean;
GO

-- 2a. Payouts in the future? Which dates and how many?
--     RESULT: 1 loan, 2027-04-05 (DQ-011, likely typo)
--     My exact query (alias should have been LoanCount, not MinDate):
--       select
--       FirstDisbursementDate, count (*) as MinDate
--       from [stg].[Loan7a_Clean]
--       where FirstDisbursementDate > '2026-12-03'
--       group by FirstDisbursementDate
--       order by MinDate DESC;
SELECT FirstDisbursementDate, COUNT(*) AS LoanCount
FROM stg.Loan7a_Clean
WHERE FirstDisbursementDate > '2026-12-03'
GROUP BY FirstDisbursementDate
ORDER BY LoanCount DESC;
GO

-- 2b. Payouts before the earliest approval? Which dates and how many?
--     RESULT: 8 dates (DQ-012): 1996-10-04, 2003-03-23, 2004-05-01,
--     2012-12-18, 2013-12-22, 2017-09-11, 2018-08-07, 2018-08-14.
--     LoanCount = 1 for each date -> 8 loans in total (confirmed).
SELECT FirstDisbursementDate, COUNT(*) AS LoanCount
FROM stg.Loan7a_Clean
WHERE FirstDisbursementDate < '2019-10-01'
GROUP BY FirstDisbursementDate
ORDER BY FirstDisbursementDate;
GO

/* ---------------------------------------------------------------------
   MY EXACT QUERIES: PaidInFullDate and ChargeOffDate (3 Dec 2026)
   (one MAX and one MIN query each, with ORDER BY, results:)
     PaidInFullDate : --2026-08-31 (max)  ---2019-12-31 (min)
     ChargeOffDate  : --2026-10-01 (max)  --- 2020-07-06 (min)
   Full text in docs/project-journal.md Step 14.
   --------------------------------------------------------------------- */

/* Query 3: PaidInFullDate and ChargeOffDate ranges, one SELECT
   RESULT: PaidInFullDate 2019-12-31 to 2026-08-31  -> clean
           ChargeOffDate  2020-07-06 to 2026-10-01  -> clean
   (no future dates, none before 2019-10-01) */
SELECT
      MIN(PaidInFullDate) AS Min_PaidInFullDate
    , MAX(PaidInFullDate) AS Max_PaidInFullDate
    , MIN(ChargeOffDate)  AS Min_ChargeOffDate
    , MAX(ChargeOffDate)  AS Max_ChargeOffDate
FROM stg.Loan7a_Clean;
GO

/* Date range step complete (3 Dec 2026). Findings: DQ-011, DQ-012.
   Next: cross-column checks (e.g. payout before the loan's own approval). */
