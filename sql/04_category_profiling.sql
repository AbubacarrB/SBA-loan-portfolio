/* =====================================================================
   04_category_profiling.sql
   Project : SBA 7(a) Loan Portfolio
   Database: UrbanNestDW
   Table   : stg.Loan7a_Clean (403,243 rows after dedupe)
   Date    : 2 Dec 2026
   Purpose : Profile category columns that drive slicers, charts or RLS.
             For each column, list every value with its count and check:
               1. are all values valid?
               2. is anything written two different ways?
               3. are any values missing (NULL)?
   Logged  : data-quality-log.md DQ-003 to DQ-006.
   ===================================================================== */

USE UrbanNestDW;
GO

/* 1. BusinessType -- RESULT: 45 NULLs (DQ-003). Keep, label "Unknown". */
SELECT BusinessType, COUNT(*) AS Loans
FROM stg.Loan7a_Clean
GROUP BY BusinessType
ORDER BY Loans DESC;
GO

/* 2. BusinessAge -- RESULT: 192 NULLs (DQ-004). */
SELECT BusinessAge, COUNT(*) AS Loans
FROM stg.Loan7a_Clean
GROUP BY BusinessAge
ORDER BY Loans DESC;
GO

/* 3. FixedorVariableInterestInd -- RESULT: 2 NULLs (DQ-004). */
SELECT FixedorVariableInterestInd, COUNT(*) AS Loans
FROM stg.Loan7a_Clean
GROUP BY FixedorVariableInterestInd
ORDER BY Loans DESC;
GO

/* 4. SoldSecMrktInd -- RESULT: 281,605 NULLs (about 70%) (DQ-002).
      Still to decide: does NULL mean "missing" or carry a meaning? */
SELECT SoldSecMrktInd, COUNT(*) AS Loans
FROM stg.Loan7a_Clean
GROUP BY SoldSecMrktInd
ORDER BY Loans DESC;
GO

/* 5. LoanStatus -- RESULT: "P I F" has spaces INSIDE the value (DQ-006).
      TRIM can't fix it (only trims the ends). Fix in Power Query:
      Replace Values "P I F" -> "PIF". */
SELECT LoanStatus, COUNT(*) AS Loans
FROM stg.Loan7a_Clean
GROUP BY LoanStatus
ORDER BY Loans DESC;
GO

/* 6. ProcessingMethod -- RESULT: clean. */
SELECT ProcessingMethod, COUNT(*) AS Loans
FROM stg.Loan7a_Clean
GROUP BY ProcessingMethod
ORDER BY Loans DESC;
GO

/* 7. CollateralInd -- RESULT: clean. */
SELECT CollateralInd, COUNT(*) AS Loans
FROM stg.Loan7a_Clean
GROUP BY CollateralInd
ORDER BY Loans DESC;
GO

/* 8. RevolverStatus -- RESULT: clean. */
SELECT RevolverStatus, COUNT(*) AS Loans
FROM stg.Loan7a_Clean
GROUP BY RevolverStatus
ORDER BY Loans DESC;
GO

/* 9-11. BorrState, ProjectState, BankState
   RESULT: 54 distinct values each = 50 states + DC, PR, VI, GU (DQ-005).
   All valid. They need a region mapping for RLS. */
SELECT BorrState, COUNT(*) AS Loans
FROM stg.Loan7a_Clean
GROUP BY BorrState
ORDER BY BorrState;
GO

SELECT ProjectState, COUNT(*) AS Loans
FROM stg.Loan7a_Clean
GROUP BY ProjectState
ORDER BY ProjectState;
GO

SELECT BankState, COUNT(*) AS Loans
FROM stg.Loan7a_Clean
GROUP BY BankState
ORDER BY BankState;
GO

/* Which values are NOT one of the 50 states?
   RESULT: DC, PR, VI, GU -- 4,424 loans in total (DQ-005).
   Change the column name to check each state column. */
SELECT BorrState, COUNT(*) AS Loans
FROM stg.Loan7a_Clean
WHERE BorrState NOT IN (
    'AL','AK','AZ','AR','CA','CO','CT','DE','FL','GA',
    'HI','ID','IL','IN','IA','KS','KY','LA','ME','MD',
    'MA','MI','MN','MS','MO','MT','NE','NV','NH','NJ',
    'NM','NY','NC','ND','OH','OK','OR','PA','RI','SC',
    'SD','TN','TX','UT','VT','VA','WA','WV','WI','WY'
)
GROUP BY BorrState
ORDER BY Loans DESC;
GO
