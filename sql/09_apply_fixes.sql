/* =====================================================================
   09_apply_fixes.sql
   Project : SBA 7(a) Loan Portfolio
   Database: UrbanNestDW
   Table   : stg.Loan7a_Clean
   Started : 3 Dec 2026
   Purpose : Apply the approved fix for each data-quality finding.
   RULES   : 1. Check first: run SELECT COUNT(*) with the same WHERE
                and confirm the number matches the DQ log.
             2. Never run UPDATE or DELETE without a WHERE.
             3. After the UPDATE, check "(N rows affected)" in Messages
                matches step 1, then re-run the check (should be 0).
   ===================================================================== */

USE UrbanNestDW;
GO

/* =====================================================================
   FIX 1: DQ-009 / D-010  JobsSupported = 0 means "not reported"
   Options: A delete the loans | B set 0 to NULL | C leave 0
   Chosen : B. Deleting loses 47,288 real loans and their money;
            leaving 0 drags the average jobs down; NULL = unknown,
            and averages skip NULL.
   Status : APPLIED 3 Dec 2026 04:27 (Chicago).
            RESULT: (47288 rows affected) - matches the check.
   ===================================================================== */

-- 1a. Check first                       expected: 47,288
SELECT COUNT(*) AS JobsZero
FROM stg.Loan7a_Clean
WHERE JobsSupported = 0;
GO

-- 1b. Apply the fix                     RESULT: (47288 rows affected)
UPDATE stg.Loan7a_Clean
SET JobsSupported = NULL
WHERE JobsSupported = 0;
GO

-- 1c. Verify                            expected: 0
SELECT COUNT(*) AS JobsZeroAfterFix
FROM stg.Loan7a_Clean
WHERE JobsSupported = 0;
GO

/* =====================================================================
   FIX 2: DQ-007 / D-011  InitialInterestRate under 1%
   Options: A delete the loans | B set rate to NULL | C leave as is
   Chosen : B. Rate most likely not recorded. Deleting loses real loans
            and their money; leaving it drags the average rate down;
            averages skip NULL.
   Note   : < 1 covers the 87 at 0% and the 59 between 0% and 1%.
   Status : APPLIED 3 Dec 2026. Row count not confirmed yet
            (expected 146 rows affected).
   ===================================================================== */

-- 2a. Check first                       expected: 146
SELECT COUNT(*) AS RateUnder1
FROM stg.Loan7a_Clean
WHERE InitialInterestRate < 1;
GO

-- 2b. Apply the fix                     expected: (146 rows affected)
UPDATE stg.Loan7a_Clean
SET InitialInterestRate = NULL
WHERE InitialInterestRate < 1;
GO

-- 2c. Verify                            expected: 0
SELECT COUNT(*) AS RateUnder1AfterFix
FROM stg.Loan7a_Clean
WHERE InitialInterestRate < 1;
GO

/* =====================================================================
   FIX 3: DQ-008 / D-012  TermInMonths = 0
   Chosen : set to NULL. A 0-month loan isn't possible (not recorded).
            Deleting loses real loans; leaving 0 drags average term down.
   Status : APPLIED 3 Dec 2026. Row count not confirmed yet
            (expected 18 rows affected).
   ===================================================================== */

-- 3a. Check first                       expected: 18
SELECT COUNT(*) AS TermZero
FROM stg.Loan7a_Clean
WHERE TermInMonths = 0;
GO

-- 3b. Apply the fix                     expected: (18 rows affected)
UPDATE stg.Loan7a_Clean
SET TermInMonths = NULL
WHERE TermInMonths = 0;
GO

-- 3c. Verify                            expected: 0
SELECT COUNT(*) AS TermZeroAfterFix
FROM stg.Loan7a_Clean
WHERE TermInMonths = 0;
GO

/* =====================================================================
   FIXES 4-6: keep the loan (its money is real), set the impossible
   value to unknown (NULL). Status: APPLIED 3 Dec 2026.
   Row counts not confirmed yet.
   LESSON: OR = either condition is true; AND = both must be true.
   ===================================================================== */

-- FIX 4: DQ-010 / D-013  $0 SBA guarantee            expected: 1
SELECT COUNT(*) AS GuaranteeZero
FROM stg.Loan7a_Clean
WHERE SBAGuaranteedApproval = 0;
GO
UPDATE stg.Loan7a_Clean
SET SBAGuaranteedApproval = NULL
WHERE SBAGuaranteedApproval = 0;
GO

-- FIX 5: DQ-011 + DQ-014 (includes DQ-012) / D-014   expected: 45
--   44 paid out before approval + 1 paid out in the future (2027-04-05)
SELECT COUNT(*) AS BadDisbursementDates
FROM stg.Loan7a_Clean
WHERE FirstDisbursementDate < ApprovalDate
   OR FirstDisbursementDate > '2026-12-03';
GO
UPDATE stg.Loan7a_Clean
SET FirstDisbursementDate = NULL
WHERE FirstDisbursementDate < ApprovalDate
   OR FirstDisbursementDate > '2026-12-03';
GO

-- FIX 6: DQ-013 / D-015  paid in full before approved  expected: 2
SELECT COUNT(*) AS PaidBeforeApproved
FROM stg.Loan7a_Clean
WHERE PaidInFullDate < ApprovalDate;
GO
UPDATE stg.Loan7a_Clean
SET PaidInFullDate = NULL
WHERE PaidInFullDate < ApprovalDate;
GO
