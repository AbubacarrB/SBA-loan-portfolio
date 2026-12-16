/* =====================================================================
   08_text_id_format_checks.sql
   Project : SBA 7(a) Loan Portfolio
   Database: UrbanNestDW
   Table   : stg.Loan7a_Clean (403,243 rows)
   Date    : 3 Dec 2026
   Purpose : Check text / ID columns have the right format (length).
             US ZIP codes are 5 characters.
   ===================================================================== */

USE UrbanNestDW;
GO

-- Borrower ZIP not 5 characters?      RESULT: 0 (clean)
SELECT COUNT(*) AS BorrZipNot5
FROM stg.Loan7a_Clean
WHERE LEN(BorrZip) <> 5;
GO

-- Bank ZIP not 5 characters?          RESULT: 0 (clean)
SELECT COUNT(*) AS BankZipNot5
FROM stg.Loan7a_Clean
WHERE LEN(BankZip) <> 5;
GO

/* Note: the table has no ProjectZip column.
   PROFILING COMPLETE (3 Dec 2026). */
