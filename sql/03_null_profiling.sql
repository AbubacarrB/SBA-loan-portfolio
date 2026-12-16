/* =====================================================================
   03_null_profiling.sql
   Project : SBA 7(a) Loan Portfolio
   Database: UrbanNestDW
   Table   : stg.Loan7a_Clean
   Date    : 2 Dec 2026
   Purpose : Profile NULLs in 7 columns (DQ-002, open).
             COUNT(*) counts all rows; COUNT(col) skips NULLs,
             so COUNT(*) - COUNT(col) = number of NULLs.
   Status  : Counts were first taken BEFORE dedupe. Re-run on the
             deduplicated table (403,243 rows) and update the DQ log.
   ===================================================================== */

USE UrbanNestDW;
GO

/* ---------------------------------------------------------------------
   Query 1: NULL count per column
   --------------------------------------------------------------------- */
SELECT
      COUNT(*)                                   AS TotalRows
    , COUNT(*) - COUNT(BankNCUANumber)           AS Null_BankNCUANumber
    , COUNT(*) - COUNT(FranchiseCode)            AS Null_FranchiseCode
    , COUNT(*) - COUNT(FranchiseName)            AS Null_FranchiseName
    , COUNT(*) - COUNT(FirstDisbursementDate)    AS Null_FirstDisbursementDate
    , COUNT(*) - COUNT(PaidInFullDate)           AS Null_PaidInFullDate
    , COUNT(*) - COUNT(ChargeOffDate)            AS Null_ChargeOffDate
    , COUNT(*) - COUNT(SoldSecMrktInd)           AS Null_SoldSecMrktInd
FROM stg.Loan7a_Clean;
GO

/* ---------------------------------------------------------------------
   Query 2: NULLs broken down by LoanStatus
   Checks NULLs against a related column to see whether the NULL
   follows a business pattern. Aggregated, so it returns a few rows
   instead of 403k.
   --------------------------------------------------------------------- */
SELECT
      LoanStatus
    , COUNT(*)                                   AS Loans
    , COUNT(*) - COUNT(FirstDisbursementDate)    AS Null_FirstDisbursementDate
    , COUNT(*) - COUNT(PaidInFullDate)           AS Null_PaidInFullDate
    , COUNT(*) - COUNT(ChargeOffDate)            AS Null_ChargeOffDate
FROM stg.Loan7a_Clean
GROUP BY LoanStatus
ORDER BY Loans DESC;
GO
