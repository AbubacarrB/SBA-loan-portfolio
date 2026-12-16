/* =====================================================================
   02_remove_duplicates.sql
   Project : SBA 7(a) Loan Portfolio
   Database: UrbanNestDW
   Table   : stg.Loan7a_Clean
   Date    : 2 Dec 2026
   Purpose : Remove exact duplicate rows (identical in all 42 columns).
   Result  : 309 duplicate groups, 401 extra rows removed,
             403,644 -> 403,243 rows. Logged as DQ-001.
   Note    : A CTE only lives for the ONE statement that follows it,
             so the preview and the delete each declare their own CTE.
   ===================================================================== */

USE UrbanNestDW;
GO

/* ---------------------------------------------------------------------
   Step 0: Row count before
   --------------------------------------------------------------------- */
SELECT COUNT(*) AS RowsBefore FROM stg.Loan7a_Clean;   -- 403,644
GO

/* ---------------------------------------------------------------------
   Step 1: Preview - how many extra rows would be deleted?
   ROW_NUMBER() numbers rows 1,2,3... inside each group of identical rows
   (PARTITION BY all 42 columns). rn = 1 is the copy we keep; rn > 1 are
   the extra copies. ORDER BY (SELECT NULL) = rows are identical, so
   which copy is kept does not matter.
   --------------------------------------------------------------------- */
WITH Dupes AS (
    SELECT
        ROW_NUMBER() OVER (
            PARTITION BY
                 [AsOfDate], [Program], [LocationID], [BorrName], [BorrStreet]
               , [BorrCity], [BorrState], [BorrZip], [BankName], [BankFDICNumber]
               , [BankNCUANumber], [BankStreet], [BankCity], [BankState], [BankZip]
               , [GrossApproval], [SBAGuaranteedApproval], [ApprovalDate], [ApprovalFY]
               , [FirstDisbursementDate], [ProcessingMethod], [InitialInterestRate]
               , [FixedorVariableInterestInd], [TermInMonths], [NaicsCode], [NaicsDescription]
               , [FranchiseCode], [FranchiseName], [ProjectCounty], [ProjectState]
               , [SBADistrictOffice], [CongressionalDistrict], [BusinessType], [BusinessAge]
               , [LoanStatus], [PaidInFullDate], [ChargeOffDate], [GrossChargeOffAmount]
               , [RevolverStatus], [JobsSupported], [CollateralInd], [SoldSecMrktInd]
            ORDER BY (SELECT NULL)
        ) AS rn
    FROM stg.Loan7a_Clean
)
SELECT COUNT(*) AS ExtraRowsToDelete    -- expected 401
FROM Dupes
WHERE rn > 1;
GO

/* ---------------------------------------------------------------------
   Step 2: Delete the extra copies (keep rn = 1)
   Deleting from the CTE deletes from the underlying table.
   --------------------------------------------------------------------- */
WITH Dupes AS (
    SELECT
        ROW_NUMBER() OVER (
            PARTITION BY
                 [AsOfDate], [Program], [LocationID], [BorrName], [BorrStreet]
               , [BorrCity], [BorrState], [BorrZip], [BankName], [BankFDICNumber]
               , [BankNCUANumber], [BankStreet], [BankCity], [BankState], [BankZip]
               , [GrossApproval], [SBAGuaranteedApproval], [ApprovalDate], [ApprovalFY]
               , [FirstDisbursementDate], [ProcessingMethod], [InitialInterestRate]
               , [FixedorVariableInterestInd], [TermInMonths], [NaicsCode], [NaicsDescription]
               , [FranchiseCode], [FranchiseName], [ProjectCounty], [ProjectState]
               , [SBADistrictOffice], [CongressionalDistrict], [BusinessType], [BusinessAge]
               , [LoanStatus], [PaidInFullDate], [ChargeOffDate], [GrossChargeOffAmount]
               , [RevolverStatus], [JobsSupported], [CollateralInd], [SoldSecMrktInd]
            ORDER BY (SELECT NULL)
        ) AS rn
    FROM stg.Loan7a_Clean
)
DELETE FROM Dupes
WHERE rn > 1;                          -- (401 rows affected)
GO

/* ---------------------------------------------------------------------
   Step 3: Verify
   403,644 - 401 = 403,243
   --------------------------------------------------------------------- */
SELECT COUNT(*) AS RowsAfter FROM stg.Loan7a_Clean;    -- 403,243
GO
