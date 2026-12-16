/* =====================================================================
   07_cross_column_checks.sql
   Project : SBA 7(a) Loan Portfolio
   Database: UrbanNestDW
   Table   : stg.Loan7a_Clean (403,243 rows)
   Date    : 3 Dec 2026
   Purpose : Cross-column checks: two columns on the SAME loan must
             agree with each other (like a receipt: the total can't be
             smaller than one of the items on it).
   ===================================================================== */

USE UrbanNestDW;
GO

/* ---------------------------------------------------------------------
   Check 1: SBA guarantee can't be bigger than the loan itself
   RESULT: 0 -> clean.
   Business answer: "No loan has an SBA guarantee bigger than the loan,
   so the two money columns agree."
   --------------------------------------------------------------------- */
SELECT COUNT(*) AS GuaranteeBiggerThanLoan
FROM stg.Loan7a_Clean
WHERE SBAGuaranteedApproval > GrossApproval;
GO

/* ---------------------------------------------------------------------
   MY EXACT QUERIES for checks 2-4 (3 Dec 2026)
   (alias "coulmnsnumber" -> should name the rule; stray "\" at the end)

   --2
    select count (*) as coulmnsnumber
    FROM stg.Loan7a_Clean
   where PaidInFullDate < ApprovalDate

   --44
    select count (*) as coulmnsnumber
    FROM stg.Loan7a_Clean
   where FirstDisbursementDate < ApprovalDate

   --0
    select count (*) as coulmnsnumber
    FROM stg.Loan7a_Clean
   where ChargeOffDate < ApprovalDate\
   --------------------------------------------------------------------- */

-- Check 2: paid in full before approved          RESULT: 2  (DQ-013)
SELECT COUNT(*) AS PaidBeforeApproved
FROM stg.Loan7a_Clean
WHERE PaidInFullDate < ApprovalDate;
GO

-- Check 3: paid out before approved              RESULT: 44 (DQ-014)
--   includes the 8 loans in DQ-012 -> total 44 (36 new), don't add 8 + 44
SELECT COUNT(*) AS DisbursedBeforeApproved
FROM stg.Loan7a_Clean
WHERE FirstDisbursementDate < ApprovalDate;
GO

-- Check 4: charged off before approved           RESULT: 0 (clean)
SELECT COUNT(*) AS ChargedOffBeforeApproved
FROM stg.Loan7a_Clean
WHERE ChargeOffDate < ApprovalDate;
GO

-- Check 5: charge-off bigger than the loan       RESULT: 430 (DQ-015)
--   Might be real (unpaid interest and fees). Check the size of the
--   difference before deciding.
SELECT COUNT(*) AS ChargeOffBiggerThanLoan
FROM stg.Loan7a_Clean
WHERE GrossChargeOffAmount > GrossApproval;
GO

-- Check 6: status CHGOFF but no charge-off date   RESULT: 11 (DQ-016)
--   Same 11 parked from the 2 Dec NULL-by-status check.
--   LESSON: IS NULL, not = NULL (= NULL is never true).
SELECT COUNT(*) AS ChgOffNoDate
FROM stg.Loan7a_Clean
WHERE LoanStatus = 'CHGOFF'
  AND ChargeOffDate IS NULL;
GO

-- Check 5b: how big is the difference?           RESULT: 430 rows
--   Biggest: 1,075,000 approved vs 2,088,401.18 charged off (~2x).
--   50,000 vs 188,558.33 (~3.8x). Many ~1.5x-2.5x.
--   Can't prove an error (loan may be increased after approval).
--   PRINCIPLE: can't prove it's wrong -> keep it and flag it.
--   DECISION (D-009): keep unchanged; add flag IsChargeOffAboveLoan
--   in the fact table.
SELECT GrossApproval,
       GrossChargeOffAmount,
       GrossChargeOffAmount - GrossApproval AS Difference
FROM stg.Loan7a_Clean
WHERE GrossChargeOffAmount > GrossApproval
ORDER BY Difference DESC;
GO

/* Cross-column step complete (3 Dec 2026).
   Carried over:
   - 1 loan where ChargeOffDate and GrossChargeOffAmount disagree
     (ChargeOffDate NULL = 395,052 vs amount $0 = 395,053) */
