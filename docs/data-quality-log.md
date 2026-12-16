# Data Quality Log: SBA 7(a) Loan Portfolio

Every data-quality issue found during profiling is logged here with its impact, the decision taken and who approved it. Issues are only added once found in the data.

**Table profiled:** `UrbanNestDW.stg.Loan7a_Clean` (cleaned copy; raw `stg.Loan7a` stays untouched)

| ID | Description | Rows affected | Impact | Decision | Approved by (manager) | Status | Date |
|---|---|---|---|---|---|---|---|
| DQ-001 | Exact duplicate rows (identical across all 42 columns) | 309 duplicate groups, 710 rows in groups, 401 extra rows | Double-counts loans and $ in every KPI (loan count, gross approval, charge-off rate) | Delete extra copies, keep one per group (CTE + ROW_NUMBER, `sql/02_remove_duplicates.sql`) | Head of Lending Analytics | Resolved | 2 Dec 2026 |
| DQ-002 | NULLs in 7 columns: BankNCUANumber, FranchiseCode, FranchiseName, FirstDisbursementDate, PaidInFullDate, ChargeOffDate, SoldSecMrktInd | See counts below (403,243 rows, after dedupe) | To be assessed per column | Rows are NOT deleted just because they contain NULLs. Each column still to be classified as expected vs problem, then handled (leave / replace with "Unknown" / flag) | Pending | Open, under investigation | 2 Dec 2026 |
| DQ-003 | 45 loans with NULL BusinessType | 45 | Business-type visuals and slicers would show a blank category; deleting would understate portfolio count and $ | Keep as NULL in the warehouse; never delete or filter out of totals. In Power BI either label as "Unknown / Not recorded" or exclude in that one visual with the note "Excludes 45 loans with no business type recorded" | Head of Lending Analytics (either option approved) | Resolved (decision made) | 2 Dec 2026 |
| DQ-004 | NULLs in BusinessAge (192) and FixedorVariableInterestInd (2) | 192 + 2 | Small blank categories in business-age and fixed/variable visuals | Keep NULL in the warehouse; map to the "Unknown" member (key -1) in the dimension (D-018) | Manager | Decision made | 2 Dec 2026 |
| DQ-005 | State columns (BorrState, ProjectState, BankState) have 54 values each: 50 states + DC, PR, VI, GU | 4,424 loans outside the 50 states | All values valid, but RLS by region needs every value mapped to a region, or these loans fall out of every regional view | Keep all values; mapped in dw.DimState: DC, PR, VI -> South; GU -> West; IsTerritory flag (D-021) | Abubacarr | Fixed in script (3 Dec), confirm with check 8g | 2 Dec 2026 |
| DQ-006 | LoanStatus value "P I F" has spaces inside the value | All PIF loans | Status visuals and charge-off/paid-in-full logic need one clean code; TRIM only removes spaces at the start and end, so it can't fix this | Replace Values in Power Query: "P I F" -> "PIF" | Abubacarr | Fixed in Power Query 4 Dec (LoanStatusName) | 2 Dec 2026 |
| DQ-007 | InitialInterestRate unrealistically low: 87 loans at 0%, 59 loans above 0% but under 1% (lowest non-zero 0.01%) | 146 | Would pull down average interest rate measures | Set rate to NULL (D-011). Applied 3 Dec; row count not confirmed yet | Abubacarr | Fixed (count to confirm) | 3 Dec 2026 |
| DQ-008 | TermInMonths = 0 | 18 | A 0-month term is not possible; would pull down average term measures | Set to NULL (D-012). Applied 3 Dec; row count not confirmed yet | Abubacarr | Fixed (count to confirm) | 3 Dec 2026 |
| DQ-009 | JobsSupported = 0 | 47,288 (about 11.7%) | Affects "jobs supported per $1M lent" (Dashboard 1); if 0 means "not reported", the measure is understated | Set 0 to NULL (D-010). Applied 3 Dec: 47,288 rows affected (confirmed) | Abubacarr | Fixed | 3 Dec 2026 |
| DQ-010 | SBAGuaranteedApproval = $0 | 1 | A 7(a) loan should carry an SBA guarantee; tiny effect on guaranteed $ and average guarantee % | Set to NULL (D-013). Applied 3 Dec; row count not confirmed yet | Abubacarr | Fixed (count to confirm) | 3 Dec 2026 |
| DQ-011 | FirstDisbursementDate in the future (2027-04-05) | 1 | Payout date that hasn't happened yet; would put a loan in a future period on any disbursement trend | Set FirstDisbursementDate to NULL (D-014, Fix 5). Applied 3 Dec; row count not confirmed yet | Abubacarr | Fixed (count to confirm) | 3 Dec 2026 |
| DQ-012 | FirstDisbursementDate before the earliest approval (before 2019-10-01) | 8 loans (1 per date, confirmed) | A loan can't be paid out before it's approved; would put loans in years outside FY2020-FY2026 on disbursement trends | Covered by DQ-014 fix: FirstDisbursementDate set to NULL (D-014, Fix 5). Applied 3 Dec | Abubacarr | Fixed (count to confirm) | 3 Dec 2026 |
| DQ-013 | PaidInFullDate earlier than ApprovalDate | 2 | A loan can't be paid back before it's approved; gives negative "days to payoff" | Set PaidInFullDate to NULL (D-015). Applied 3 Dec; row count not confirmed yet | Abubacarr | Fixed (count to confirm) | 3 Dec 2026 |
| DQ-014 | FirstDisbursementDate earlier than ApprovalDate | 44 total (includes the 8 in DQ-012: 36 new) | A loan can't be paid out before it's approved; gives negative "days to payout" | Set FirstDisbursementDate to NULL (D-014, Fix 5). Applied 3 Dec; row count not confirmed yet | Abubacarr | Fixed (count to confirm) | 3 Dec 2026 |
| DQ-015 | GrossChargeOffAmount bigger than GrossApproval | 430 | Charge-off rate ($) could go above 100% for these loans | Open: differences often 1.5x-2.5x the loan (max ~2x on $1.075M, ~3.8x on $50k). Can't prove an error (loan may have been increased after approval). **Keep unchanged and flag** (`IsChargeOffAboveLoan` in the fact table). See D-009 | Proposed by manager, accepted | Decision made | 3 Dec 2026 |
| DQ-016 | LoanStatus = CHGOFF but ChargeOffDate is NULL | 11 | These charged-off loans drop out of "charge-offs per year" and time-to-charge-off | Keep the loans and flag them; don't invent a date (D-016) | Manager | Decision made | 3 Dec 2026 |
| DQ-017 | ChargeOffDate and GrossChargeOffAmount disagree (ChargeOffDate NULL = 395,052 vs amount $0 = 395,053) | 1 | One loan's charge-off date and amount tell different stories | Keep and flag (D-017) | Manager | Decision made | 3 Dec 2026 |

---

## DQ-001: Exact duplicates (Resolved)
- **How found:** GROUP BY all 42 columns HAVING COUNT(*) > 1 → 309 groups.
- **Groups vs extra rows:** 309 groups contain 710 rows. Keeping one row per group means 710 − 309 = **401 extra rows** to remove.
- **Why Power Query showed 705 not 710:** SQL Server's default collation compares text case-insensitively and ignores trailing spaces, so SQL groups some rows that Power Query (case- and space-sensitive) treats as different.
- **Fix:** `sql/02_remove_duplicates.sql` (CTE + ROW_NUMBER() partitioned by all 42 columns, DELETE WHERE rn > 1).
- **Verification:** COUNT(*) before 403,644 → after **403,243** (403,644 − 401). Re-running the duplicate check returns 0 groups.
- **Screenshot:** `screenshots/05-profiling/01-exact-duplicates-309-groups.png`

## DQ-002: NULLs in 7 columns (Open)
NULL counts after dedupe (total rows 403,243), from `sql/03_null_profiling.sql` Query 1:

| Column | NULL count | % of rows | Pre-dedupe count | Expected or problem? | Handling |
|---|---|---|---|---|---|
| BankNCUANumber | 391,607 | 97.1% | 391,990 | TBD | TBD |
| FranchiseCode | 354,569 | 87.9% | 354,926 | TBD | TBD |
| FranchiseName | 354,744 | 88.0% | 355,101 | TBD | TBD |
| FirstDisbursementDate | 74,132 | 18.4% | 74,423 | TBD | TBD |
| PaidInFullDate | 328,685 | 81.5% | 329,043 | TBD | TBD |
| ChargeOffDate | 395,052 | 98.0% | 395,453 | TBD | TBD |
| SoldSecMrktInd | 281,605 | 69.8% | 281,994 | TBD: does NULL mean "missing" or carry a meaning (e.g. not sold)? Still to decide | TBD |

**Decision (2 Dec 2026, Abubacarr):** rows are not deleted just because they contain NULLs. Each column is classified individually first.
**Screenshot:** `screenshots/05-profiling/02-null-counts-after-dedupe.png`

**Investigation method:**
1. Count NULLs per column (`COUNT(*) - COUNT(col)`).
2. Check NULLs against a related column (e.g. date columns vs LoanStatus).
3. Read the SBA data dictionary for each column's meaning.
4. Ask the stakeholder when the business meaning is unclear.
5. Decide per column: leave as NULL / replace with "Unknown" / add a flag / delete rows. Record the decision and approval here.

## DQ-003: NULL BusinessType (Decision made)
- **How found:** value counts on BusinessType (`sql/04_category_profiling.sql`) → 45 loans with NULL.
- **Likely cause:** blanks in the source converted to NULL by the SSIS clean load (to confirm against raw `stg.Loan7a`).
- **Decision:** keep as NULL in the warehouse. Never delete these loans or filter them out of totals.
- **Reporting:** in Power BI either label them "Unknown / Not recorded", or exclude them in that one visual with the note "Excludes 45 loans with no business type recorded". Manager approved either option.
- **For the model:** DimBusinessType needs an Unknown member (key -1) so these loans still join to the dimension.

## DQ-004: NULLs in BusinessAge and FixedorVariableInterestInd (Open)
- **How found:** value counts per category column (`sql/04_category_profiling.sql`).
- **Counts:** BusinessAge 192 NULLs, FixedorVariableInterestInd 2 NULLs.
- **Next:** decide handling. Never delete the loans; most likely keep NULL and label "Unknown" like DQ-003.

## DQ-005: Non-state values in state columns (Open)
- **How found:** value counts on BorrState, ProjectState, BankState (54 values each), then a `NOT IN` query against the 50 states.
- **Values outside the 50 states:** DC, PR, VI, GU (District of Columbia, Puerto Rico, US Virgin Islands, Guam). All are valid US locations, not errors.
- **Rows affected:** 4,424 loans.
- **Why it matters:** RLS will filter by region. A state with no region mapping means those loans appear in no regional manager's view.
- **Next:** add DC, PR, VI, GU to the state-to-region mapping table before building RLS.

## DQ-006: "P I F" in LoanStatus (Fix planned)
- **How found:** value counts on LoanStatus.
- **Problem:** the paid-in-full code is stored as "P I F" with spaces inside the value.
- **Why TRIM can't fix it:** TRIM only removes spaces at the start and end of a value, not in the middle.
- **Fix:** Replace Values in Power Query, "P I F" -> "PIF" (simple fix, see decision D-008).

## Clean category columns (no issues)
ProcessingMethod, CollateralInd and RevolverStatus: all values valid, no NULLs, no values written two ways.

## DQ-007: Interest rates that are too low (Fixed)
- **How found:** MIN/MAX on the 6 number columns (`sql/05_number_range_profiling.sql`). InitialInterestRate went down to 0.000, which is not a realistic loan rate.
- **Drill-in (WHERE + COUNT):**
  - 87 loans at exactly 0%.
  - Lowest rate above zero: 0.01%.
  - 59 loans above 0% but under 1%.
  - **Total: 146 suspect loans.**
- **Likely cause:** rate not recorded, or entry errors.
- **Impact:** would drag down any average interest rate measure.
- **Fix (3 Dec, D-011):** `UPDATE stg.Loan7a_Clean SET InitialInterestRate = NULL WHERE InitialInterestRate < 1;` (`sql/09_apply_fixes.sql`). Expected 146 rows affected; count not confirmed yet. Loans kept; their $ still count.

## DQ-008: 0-month loan terms (Fixed)
- **How found:** MIN(TermInMonths) = 0, then `COUNT(*) WHERE TermInMonths = 0` → **18 loans**.
- **Lowest term above zero:** 1 month.
- **Likely cause:** term not recorded.
- **Impact:** would pull down any average term measure.
- **Fix (3 Dec, D-012):** `UPDATE stg.Loan7a_Clean SET TermInMonths = NULL WHERE TermInMonths = 0;` (`sql/09_apply_fixes.sql`). Expected 18 rows affected; count not confirmed yet.
- **Note:** a "between 0 and 1" check returns 0 here because TermInMonths is a whole number. Pick the test that fits the data type.

## DQ-009: 0 jobs supported (Fixed)
- **How found:** MIN(JobsSupported) = 0, then `COUNT(*) WHERE JobsSupported = 0` → **47,288 loans** (about 11.7% of 403,243).
- **Lowest value above zero:** 1 job.
- **My reasoning (3 Dec):** a real business loan almost always supports some jobs, so 0 most likely means **"not reported"**: a missing value disguised as a zero.
- **Likely fix (not yet approved):** treat 0 as NULL, so averages and "jobs per $1M" skip these loans instead of being pulled down.
- **Impact:** the "jobs supported per $1M lent" KPI.
- **Fix (3 Dec, D-010):** `UPDATE stg.Loan7a_Clean SET JobsSupported = NULL WHERE JobsSupported = 0;` (`sql/09_apply_fixes.sql`). **Result: (47288 rows affected)**, completed 3 Dec 2026 04:27 Chicago time. Matches the count exactly.

## DQ-010: $0 SBA guarantee (Fixed)
- **How found:** MIN(SBAGuaranteedApproval) = 0, then `COUNT(*) WHERE SBAGuaranteedApproval = 0` → **1 loan**.
- **Impact:** tiny, but it affects average guarantee %.
- **Next:** look at the loan and decide the fix. Never delete it.

## DQ-011: Future payout date (Fixed)
- **How found:** MAX(FirstDisbursementDate) = 2027-04-05, after today (3 Dec 2026). I spotted it myself ("it said 2027?").
- **Drill-in:** `WHERE FirstDisbursementDate > '2026-12-03'`, grouped by date → **1 loan**, dated 2027-04-05.
- **Likely cause:** typo (for example 2017 or 2024 typed as 2027).
- **Next:** decide the fix. Never delete the loan.
- **Screenshot:** `screenshots/06-date-profiling/01-future-disbursement-1-loan.png`

## DQ-012: Payout before approval (Fixed)
- **How found:** MIN(FirstDisbursementDate) = 1996-10-04, but the earliest ApprovalDate is 2019-10-01.
- **Drill-in:** `WHERE FirstDisbursementDate < '2019-10-01'`, grouped by date → **8 dates**: 1996-10-04, 2003-03-23, 2004-05-01, 2012-12-18, 2013-12-22, 2017-09-11, 2018-08-07, 2018-08-14.
- **Rows affected:** **8 loans** (each date has a count of 1, confirmed).
- **Why it's a problem:** a loan can't be paid out before it's approved.
- **Next:** decide the fix. Never delete the loans. (The cross-column check, payout date earlier than the loan's own approval date, will also cover this.)

## DQ-013: Paid in full before approved (Fixed)
- **How found:** cross-column check `WHERE PaidInFullDate < ApprovalDate` → **2 loans**.
- **Impact:** negative "days from approval to payoff" on the dashboard.
- **Next:** decide the fix. Never delete the loans.

## DQ-014: Paid out before approved (Fixed)
- **How found:** cross-column check `WHERE FirstDisbursementDate < ApprovalDate` → **44 loans**.
- **Overlap:** the 8 loans in DQ-012 (paid out before 1 Oct 2019) are part of these 44. **Total = 44 (8 + 36 new).** Don't count them twice.
- **Impact:** negative "days from approval to payout".
- **Next:** confirm the overlap, then decide the fix (one fix can cover DQ-012 and DQ-014 together).

## DQ-015: Charge-off bigger than the loan (Decision made)
- **How found:** `WHERE GrossChargeOffAmount > GrossApproval` → **430 loans**.
- **Might be real:** a charge-off can include unpaid interest and fees on top of the loan amount.
- **Drill-in:** listed GrossApproval, GrossChargeOffAmount and the difference, biggest first (430 rows). Biggest: $1,075,000 approved vs $2,088,401.18 charged off (about 2x). $50,000 vs $188,558.33 (about 3.8x). Many around 1.5x-2.5x.
- **Reading:** more than interest and fees alone, but not obviously impossible. GrossApproval is the amount at approval; a loan may be increased later. This data can't prove it's wrong.
- **Principle:** if you can't prove a value is wrong, keep it and flag it. Don't delete or change it.
- **Decision (3 Dec, D-009):** keep the 430 loans unchanged; add a flag column `IsChargeOffAboveLoan` at the fact-table stage so reports can show or exclude them on purpose.
- **Screenshot:** `screenshots/07-cross-column/01-chargeoff-bigger-than-loan-430.png`

## DQ-016: Charged off with no charge-off date (Decision made)
- **How found:** `WHERE LoanStatus = 'CHGOFF' AND ChargeOffDate IS NULL` → **11 loans**. These are the same 11 I parked from the 2 Dec NULL-by-status check.
- **Impact:** they count as charged off but drop out of "charge-offs per year" and "time from approval to charge-off".
- **Decision (3 Dec, D-016):** keep the 11 loans and flag them. We can't invent a date, so they stay in charge-off counts and $, and the flag explains why they're missing from "charge-offs per year".
- **Lesson:** use `IS NULL`, not `= NULL` (= NULL never matches).

## DQ-017: Charge-off date and amount disagree (Decision made)
- **How found:** ChargeOffDate is NULL for 395,052 loans but GrossChargeOffAmount is $0 for 395,053, so 1 loan disagrees.
- **Decision (3 Dec, D-017):** keep and flag. No SQL change.

## Remaining items (no SQL change)
- **DQ-002 SoldSecMrktInd:** what NULL means is still undecided. Raise it at the star schema step.
- **DQ-005:** add DC, PR, VI, GU to the state-to-region mapping when building the RLS tables.
- **DQ-006:** Replace Values "P I F" -> "PIF" in Power Query (D-008).

## Fixes 4-6 (3 Dec 2026)
- **Fix 4 (DQ-010, D-013):** `SET SBAGuaranteedApproval = NULL WHERE SBAGuaranteedApproval = 0` → expected 1 row.
- **Fix 5 (DQ-011 + DQ-014, which includes DQ-012, D-014):** `SET FirstDisbursementDate = NULL WHERE FirstDisbursementDate < ApprovalDate OR FirstDisbursementDate > '2026-12-03'` → expected 45 rows (44 before approval + 1 in the future).
- **Fix 6 (DQ-013, D-015):** `SET PaidInFullDate = NULL WHERE PaidInFullDate < ApprovalDate` → expected 2 rows.
- Reason for all: keep the loans (their money is real); set only the impossible value to unknown (NULL).
- Row counts for Fixes 2-6 still to confirm.

## Cross-column checks that passed
- SBAGuaranteedApproval > GrossApproval: 0.
- ChargeOffDate < ApprovalDate: 0.

## Number ranges: other notes
- GrossChargeOffAmount: 395,053 loans at $0. **Normal, not an issue** (most loans are never charged off). Lowest above zero $93.06 (believable).
- **Parked for cross-column step:** ChargeOffDate NULL = 395,052 but amount $0 = 395,053, so 1 loan where date and amount disagree.
- SBAGuaranteedApproval: 1 loan at $0 → DQ-010.
- TermInMonths = 420: still to check.
