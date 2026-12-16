# Progress Log: SBA Loan Portfolio

## Phase 1.1: Staging load (25 Nov 2026)
**Problem:** The raw SBA FOIA CSV is quote-qualified. Loading it as-is left quotes in every value and header, and business names containing commas (e.g. "Moor, Inc.") split across columns, shifting rows.
**Fix:** Set the Flat File connection's text qualifier to `"`, clicked Reset Columns so headers were re-parsed, and widened all staging columns to 500 so nothing truncates in staging.
**Also hit:** truncation errors (default width 50) and an "Invalid object name" error from a stale destination mapping. Fixed by widening source and table columns, then remapping to stg.Loan7a.
**Screenshots:** screenshots/01-staging-load/01-before-text-qualifier.png, 02-after-text-qualifier.png
**Interview line:** "The source file was quote-qualified, so I set the text qualifier and reset the column metadata so the headers and comma-containing names parsed correctly."

**Result:** 403,644 rows loaded into SBALoanDW.stg.Loan7a (pending reconciliation against the source file's row count).
**Screenshot:** screenshots/01-staging-load/03-data-loaded-sql.png
**Reconciled:** SSIS data flow shows 403,644 rows source → destination, matching SQL COUNT(*). 42 columns. Checkpoint 1 signed off.
**Screenshot:** screenshots/01-staging-load/04-ssis-dataflow-403644-rows.png

## 02 - Trim clean step (SSIS Derived Column) - 26 Nov
- Problem: raw SBA text fields can carry leading/trailing spaces, which break joins, grouping and type conversion.
- Fix: Derived Column transformation applying TRIM() to all 42 columns, replacing in place, before type conversion.
- Interview line: "I standardised whitespace on every column in the pipeline before converting types, so a stray space could never split one bank or state into two."
- Screenshots: screenshots/02-trim-clean/
- Update 26 Nov: added blank-to-NULL handling. First attempt failed validation (red) because TRIM returns DT_WSTR and NULL(DT_STR) is DT_STR, and the two branches of ? : must match. Fixed by explicitly casting both branches with (DT_STR,500,1252) (error 0xC00470ED). Expressions: ssis/02-trim-blank-to-null-expressions.md
- Interview line: "I converted blank strings to NULL in SSIS and handled the DT_STR/DT_WSTR type mismatch with an explicit cast."

## 03 - Data Conversion (SSIS) - 26 Nov
- Problem: all 42 columns were text; dates and amounts can't be filtered, summed or used in a date table.
- Fix: Data Conversion on 12 columns (5 DT_DBDATE, 3 DT_NUMERIC(18,2), rate DT_NUMERIC, 3 DT_I4); other 30 kept as text by design. Error and truncation set to Redirect row into stg.Loan7a_ConversionErrors; good rows to stg.Loan7a_Clean.
- Interview line: see docs/interview-answers.md ("typed columns by business use, not appearance").
- Screenshots: screenshots/03-data-conversion/

## Checkpoint 2: SSIS clean load (26 Nov)
- **Problem:** First run failed out of memory (42 cols x varchar(500) made ~25 KB rows); then destination mapping/type mismatches.
- **Fix:** Profiled MAX(LEN) per column, right-sized via CASTs in an OLE DB Source SQL command, mapped converted "Copy of" columns, redirected conversion errors to an error table.
- **Result:** stg.Loan7a 403,644 = Loan7a_Clean 403,644 + ConversionErrors 0. Screenshots: screenshots/04-clean-load/.
- **Interview line:** "My first load failed on memory, so I profiled column lengths and right-sized the pipeline about 10x, then reconciled source vs clean + error rows to prove nothing was lost."

## 05 - Remove exact duplicates in SQL (2 Dec)
- **Problem:** Removing duplicates in Power Query on the full 403k-row table took 25+ minutes.
- **Fix:** Moved the dedupe into SQL: a CTE with ROW_NUMBER() partitioned by all 42 columns, deleting every row where the row number is greater than 1 in stg.Loan7a_Clean.
- **Result:** 309 duplicate groups, 401 extra rows removed. stg.Loan7a_Clean went from 403,644 to 403,243 rows.
- **Screenshot:** screenshots/05-profiling/01-exact-duplicates-309-groups.png
- **Interview line:** "Power Query's dedupe on 403k rows took over 25 minutes, so I tested it on a 16k-row sample to confirm the step itself was the bottleneck, then moved the dedupe into SQL with a CTE and ROW_NUMBER, which removed 401 extra rows across 309 duplicate groups."

## 06 - NULL profiling after dedupe (2 Dec)
- **Result:** Re-ran NULL counts on 403,243 rows: BankNCUANumber 391,607; FranchiseCode 354,569; FranchiseName 354,744; FirstDisbursementDate 74,132; PaidInFullDate 328,685; ChargeOffDate 395,052; SoldSecMrktInd 281,605. Logged in docs/data-quality-log.md (DQ-002, open).
- **Decision:** rows are not deleted just because they contain NULLs; each column is classified (expected vs problem) before handling.
- **Screenshot:** screenshots/05-profiling/02-null-counts-after-dedupe.png
- **Interview line:** "After deduping I re-profiled NULLs on the clean table. I didn't delete rows just because they had NULLs, because a NULL can carry business meaning, so I classify each column before deciding how to handle it."

## 07 - Category profiling (2 Dec)
- **What I did:** listed every value with its count for 11 category columns: BusinessType, BusinessAge, FixedorVariableInterestInd, SoldSecMrktInd, LoanStatus, ProcessingMethod, CollateralInd, RevolverStatus, BorrState, ProjectState, BankState. Checked: valid values, same value written two ways, missing values.
- **Found:**
  - BusinessType 45 NULLs (DQ-003): keep, label "Unknown" in Power BI.
  - BusinessAge 192 NULLs, FixedorVariableInterestInd 2 NULLs (DQ-004): open.
  - SoldSecMrktInd 281,605 NULLs (about 70%): meaning still to decide (DQ-002).
  - State columns: 54 values = 50 states + DC, PR, VI, GU; 4,424 loans; valid but need a region mapping for RLS (DQ-005).
  - LoanStatus "P I F" has spaces inside; TRIM can't fix it; Replace Values in Power Query to "PIF" (DQ-006).
  - ProcessingMethod, CollateralInd, RevolverStatus: clean.
- **Decision:** heavy cleaning in SQL, simple fixes in Power Query (D-008).
- **Queries:** sql/04_category_profiling.sql
- **Interview line:** "I profiled every category column that drives a slicer, chart or RLS. I found blanks I kept and labelled, territories that needed a region mapping for security, and a status code with spaces inside it that TRIM couldn't fix."

## 08 - Number range profiling (3 Dec)
- **What I did:** MIN/MAX on 6 number columns. GrossApproval 1,000 to 5,000,000; SBAGuaranteedApproval 0 to 4,500,000; InitialInterestRate 0.000 to 16.500; TermInMonths 0 to 420; JobsSupported 0 to 650; GrossChargeOffAmount 0.00 to 4,632,999.92.
- **Feedback:** one SELECT instead of 12 queries; no ORDER BY for a 1-row result; aliases should name the column.
- **Found:** 146 loans with unrealistic interest rates: 87 at 0%, 59 between 0% and 1% (lowest non-zero 0.01%). Logged as DQ-007 (open).
- **Still to review:** guarantee $0, term 0 and 420 months, jobs 0, charge-off $0.
- **Queries:** sql/05_number_range_profiling.sql
- **Interview line:** "MIN and MAX show me the range. If an edge value looks wrong, I filter for it to see how many rows have it and whether it's a real problem."
- **Update (3 Dec):** TermInMonths drill-in: 18 loans with a 0-month term (DQ-008, open); lowest non-zero term 1 month. A "> 0 AND < 1" test returned 0 because TermInMonths is a whole number. Lesson: know the data type before choosing a test. Still to count zeros: SBAGuaranteedApproval, JobsSupported, GrossChargeOffAmount.
- **Update (3 Dec):** JobsSupported: 47,288 loans with 0 jobs (about 11.7%), lowest above zero 1 (DQ-009, open: does 0 mean "not reported"?). GrossChargeOffAmount: lowest above zero $93.06 (believable); $0 count not reported yet. Still to run: SBAGuaranteedApproval = 0.
- **Update (3 Dec):** DQ-009 reasoning: 0 jobs most likely means "not reported". Likely fix: treat 0 as NULL so averages skip it (not yet approved).
- **Update (3 Dec):** GrossChargeOffAmount = 0 for 395,053 loans: normal (most loans never charged off). ChargeOffDate NULL is 395,052, so 1 loan where date and amount disagree; parked for cross-column checks. Still to run: SBAGuaranteedApproval = 0.
- **Update (3 Dec):** SBAGuaranteedApproval = 0 for 1 loan (DQ-010, open). **Number range step complete.** Findings: DQ-007 rates under 1% (146), DQ-008 term 0 (18), DQ-009 jobs 0 (47,288), DQ-010 guarantee $0 (1). Charge-off $0 normal. 1 date/amount mismatch parked for cross-column. Next: date ranges.
- **Update (3 Dec):** full interest-rate walk-through (every attempt, mistake, fix and lesson) saved in project-journal.md Step 13 and as comments in sql/05.

## 09 - Date range profiling (3 Dec)
- **What I did:** MIN/MAX on ApprovalDate.
- **Result:** 2019-10-01 to 2026-09-30 = exactly FY2020 to FY2026 (SBA fiscal year 1 Oct to 30 Sep). Clean, no finding.
- **Still to do:** FirstDisbursementDate, PaidInFullDate, ChargeOffDate.
- **Queries:** sql/06_date_range_profiling.sql
- **Interview line:** "Approval dates ran exactly from 1 Oct 2019 to 30 Sep 2026, which matches the SBA fiscal years FY2020 to FY2026, so the date range was complete and valid."
- **Update (3 Dec):** FirstDisbursementDate 1996-10-04 to 2027-04-05. I spotted the 2027 future date myself. Both ends suspect (future payout; payout 23 years before the earliest approval). Counts pending.
- **Update (3 Dec):** FirstDisbursementDate > 2026-12-03 = 1 loan (2027-04-05), likely typo (DQ-011, open). Grouped by date to see which dates and how many. Before-2019 count pending.
- **Update (3 Dec):** FirstDisbursementDate < 2019-10-01: 8 dates from 1996-10-04 to 2018-08-14, all before the earliest approval (DQ-012, open; loan count per date to confirm). Next: PaidInFullDate.
- **Update (3 Dec):** confirmed each of the 8 pre-2019 payout dates has 1 loan: 8 loans total (DQ-012).
- **Update (3 Dec):** PaidInFullDate 2019-12-31 to 2026-08-31 and ChargeOffDate 2020-07-06 to 2026-10-01: both clean. **Date range step complete.** Findings: DQ-011 (1 future payout), DQ-012 (8 payouts before approval). Learned the 3-part business answer: number, meaning, action. Next: cross-column checks.

## 10 - Cross-column checks (3 Dec)
- **What it means:** two columns on the same loan must agree.
- **Check 1:** SBAGuaranteedApproval > GrossApproval → 0 loans. Clean.
- **Next:** PaidInFullDate < ApprovalDate; ChargeOffDate vs amount (1 loan); LoanStatus vs NULL dates (15 rows).
- **Queries:** sql/07_cross_column_checks.sql
- **Interview line:** "No loan has an SBA guarantee bigger than the loan, so the two money columns agree."
- **Update (3 Dec):** PaidInFullDate < ApprovalDate = 2 (DQ-013); FirstDisbursementDate < ApprovalDate = 44 (DQ-014, includes DQ-012's 8, so ~36 new); ChargeOffDate < ApprovalDate = 0 (clean). Why: each loan's dates must follow the story approved → paid out → paid back or went bad. Next: charge-off > loan; CHGOFF with no ChargeOffDate.
- **Update (3 Dec):** GrossChargeOffAmount > GrossApproval = 430 (DQ-015, open: may be interest/fees, check the difference). CHGOFF with NULL ChargeOffDate = 11 (DQ-016), the same 11 parked on 2 Dec. DQ-014 total confirmed 44 (8 from DQ-012 + 36 new). Lesson: IS NULL, not = NULL.
- **Update (3 Dec):** DQ-015 drill-in: 430 loans, charge-off often 1.5x-2.5x the loan (max ~2x on $1.075M). Can't prove an error; principle: keep it and flag it. Decision pending.
- **Update (3 Dec):** DQ-015 decision (D-009): keep the 430 loans unchanged and flag them (IsChargeOffAboveLoan in the fact table). **Cross-column step complete.** Next: text/ID formats (ZIP length first).

## 11 - Text / ID formats (3 Dec)
- **Checks:** LEN(BorrZip) <> 5 → 0; LEN(BankZip) <> 5 → 0. Clean. (No ProjectZip column.)
- **Queries:** sql/08_text_id_format_checks.sql
- **PROFILING COMPLETE.** Summary of all findings (DQ-001 to DQ-016, plus 1 charge-off date/amount mismatch) is in project-journal.md under "Profiling complete". Next: decide fixes.

## 12 - Applying fixes (3 Dec)
- **Fix 1 (DQ-009, D-010):** JobsSupported 0 → NULL with UPDATE ... WHERE JobsSupported = 0. Chose NULL over delete (keeps real loans and $) and over leaving 0 (would drag averages down). Applied: (47288 rows affected), matches the check. Confirmed.
- **Lesson:** check with SELECT COUNT(*) first; never UPDATE without WHERE.
- **Script:** sql/09_apply_fixes.sql
- **Fix 2 (DQ-007, D-011):** InitialInterestRate < 1 → NULL (87 at 0% + 59 under 1% = 146). Applied; row count not confirmed yet. Next: Fix 3, DQ-008 term 0.
- **Fix 3 (DQ-008, D-012):** TermInMonths 0 → NULL (18 loans). Applied; row count not confirmed yet. Next: Fix 4, DQ-010 guarantee $0.
- **Fixes 4-6 (D-013 to D-015):** guarantee $0 → NULL (1); FirstDisbursementDate before approval OR in the future → NULL (45 = 44 + 1); PaidInFullDate before approval → NULL (2). Keep loans, null the impossible value. Lesson: OR = either condition. Row counts for fixes 2-6 not confirmed yet.
- **Update (3 Dec):** No-SQL decisions: DQ-016 (11 CHGOFF, no date) keep + flag (D-016); DQ-017 (1 charge-off date/amount mismatch) keep + flag (D-017); DQ-004 NULL categories → "Unknown" member (D-018); "P I F" in Power Query; DC/PR/VI/GU mapped at star schema; SoldSecMrktInd NULL meaning raised at star schema. **All SQL fixes done.** Row counts for fixes 2-6 still to confirm. Next: star schema.

## 13 - Clean-up before star schema (3 Dec)
- **What I did:** dropped 8 old, empty retail dim/fact tables in dbo (DimDate, DimProduct, DimStore, DimSupplier, FactInventory, FactPayment, FactReturns, FactSales).
- **Problem:** Msg 3726 "Could not drop object 'dbo.DimDate' because it is referenced by a FOREIGN KEY constraint" (dropped dims first).
- **Fix:** sys.foreign_keys showed FactPayment and FactReturns point to DimDate; dropped facts first, then dims.
- **Script:** sql/10_drop_old_tables.sql. Screenshot: screenshots/08-cleanup/01-foreign-key-check-dimdate.png
- **Interview line:** "A foreign key stops you from deleting a dimension while a fact table still points to it, so you drop facts first and create dims first."

## 14 - Star schema (3 Dec)
- **Grain:** one row per SBA 7(a) loan (403,243). Decision D-019.
- **Script written:** sql/11_create_star_schema.sql builds all 7 tables in dw: DimDate (2019-2027, SBA fiscal year), DimLoanStatus, DimState (Region for RLS), DimIndustry (NAICS + sector), DimBank (LocationID), DimBusiness (type + age), FactLoan. Safe to re-run: drops fact first, then dims; creates dims first, then fact; foreign keys on every key.
- **Unknown member -1** in every dim except DimDate; fact loaded with LEFT JOIN + ISNULL(key, -1), so no loan is lost.
- **New decisions:** D-020 (optional date keys can be NULL, no fake date row), D-021 (DC/PR/VI -> South, GU -> West, IsTerritory flag; closes DQ-005), D-022 (fact design, 3 flags), D-023 (dim grains, GROUP BY + MAX).
- **Status (3 Dec, ~5:30 AM CST):** ran sql/11b_star_schema_create_and_load_only.sql (copy of script 11 without comments and checks). All tables created. Stopped here for the night.
- **Explained tonight:** DimState typed by hand (data has only codes; Region needed for RLS and regional analysis); recursive CTE for DimDate; CASE for labels and flags; LEFT JOIN + ISNULL(-1) so no loan is lost; one fact because one event at one grain.
- **Interview line:** "Every dimension has an Unknown member with key -1 and I load the fact with LEFT JOINs, so no loan is ever lost. I proved it by matching the fact's loan count and dollar total to the source."
- **Validation (4 Dec):** FactLoan = **403,243** rows (matches the source, nothing lost or doubled). Flags: ChargeOffAboveLoan **430**, ChargeOffNoDate **11**, ChargeOffDateNoAmount **1**. All match profiling. Screenshot: screenshots/09-star-schema/01-factloan-validation.png
- **Q: change the -1 "Unknown" rows to NULL?** No, keep them. The -1 row keeps loans with blank values in the totals and shows "Unknown" in reports instead of "(Blank)".
- **STAR SCHEMA STEP COMPLETE.**

## 15 - Power BI: load + Power Query cleanup (4 Dec)
- **Problem:** first Navigator load ran out of memory (tables added 3 times + relationship columns). **Fix:** FactLoan loaded with `SELECT * FROM dw.FactLoan`, dims via Navigator; queries renamed without "dw." (D-026).
- **Table/Value columns** = relationship columns from the SQL foreign keys; display only, not loaded.
- BIT columns show as TRUE/FALSE. Rule: never change key types (DateKey stays Whole Number; FullDate for display).
- **DimLoanStatus:** conditional column LoanStatusName (P I F → Paid in Full, CANCLD → Cancelled, COMMIT → Committed, EXEMPT → Exempt, CHGOFF → Charged Off, else Unknown), Text. Closes DQ-006.
- **DimBusiness:** Capitalize Each Word on BusinessType, BusinessAge; "Unanswered" → "Unknown" (D-024).
- **DimBank:** Capitalize Each Word on BankName, BankStreet, BankCity; codes stay CAPS (trade-off: "Fcu", "Cnb").
- **DimIndustry:** Capitalize Each Word on NaicsDescription.
- **FactLoan:** 3 flags → Whole Number so DAX can sum them (430 / 11 / 1).
- **Rule (D-025):** readable text → Capitalize Each Word; codes, keys, IDs untouched.
- **Result:** FactLoan = **403,243** rows after Close & Apply. Confirmed.
- **Manager Q:** "What are the Unknown rows?" Real loans with one missing detail, kept so totals are complete.
- **Interview line:** "I loaded the fact with a SQL statement after the first load ran out of memory, cleaned only labels in Power Query, never keys, and confirmed all 403,243 loans arrived."


## 16 - Power BI: model + first DAX (7 Dec)
- **Relationships:** FactLoan → 6 dims, many-to-one, single direction (D-027).
- **Role-playing date:** 4 links to DimDate. Active = ApprovalDateKey; inactive (dotted) = ChargeOffDateKey, FirstDisbursementDateKey, PaidInFullDateKey. Switch on with USERELATIONSHIP.
- **Types:** keys stay Whole Number (both sides must match); YearMonth stays a number (label, sorts right).
- **Date table:** FullDate → Date; DimDate marked as date table (D-028).
- **Sort by:** MonthName/MonthShort by MonthNumber; DayName by DayOfWeekNumber. Learned: sorting a column by itself does nothing.
- **Summarize by:** None for years/months/keys/labels; Average for rate and term; Sum for money and jobs. Rule: "total, typical or label?" (D-029).
- **Hidden:** all *Key columns + ApprovalFY (D-030). **Measures table** created.
- **DAX:** `Total Approved = SUM('FactLoan'[GrossApproval])`, `Loan Count = COUNTROWS('FactLoan')` (D-031).
- **Cards:** $213.01bn and 403K.
- **SQL check:** `SELECT COUNT(*), SUM(GrossApproval) FROM dw.FactLoan` → 403,243 and 213,009,293,318.00. **Matches.**
- **Business answer:** 403,243 loans worth $213bn since FY2020 (~$528k per loan); the baseline for every breakdown.
- **Interview line:** "I built the headline KPIs, reconciled them to SQL, and used them as the baseline for every drill-down."
- **Screenshots:** screenshots/10-data-model/ (to add).

## 17 - Charge-off rate + first chart (7 Dec)
- **Measures (written from hints):** `Total ChargeOff = SUM('FactLoan'[GrossChargeOffAmount])` = **$1.10bn**; `ChargeOff Rate % = DIVIDE([Total ChargeOff],[Total Approved])` = **0.52%** (D-032).
- Card showed **0.01** until the measure was formatted as Percentage.
- **SQL check:** SUM(GrossChargeOffAmount) = **1,099,161,613.40**; `SUM*100.0/NULLIF(SUM(GrossApproval),0)` = **0.516015**. **Matches.** (100.0 = decimal math; NULLIF = safe divide.)
- **Chart:** ChargeOff Rate % by DimDate[FiscalYear]: FY2020 and FY2022 ~1.0%, FY2021 ~0.7%, FY2023 ~0.85%, FY2024 ~0.25%, FY2025/26 near 0.
- **Insight (found by me):** recent loans are younger, not safer (loan seasoning) (D-033).
- **Business answer:** 0.52% overall; low recent rates are about loan age, not quality; compare at same age and watch FY2023–24.
- **Interview line:** "Recent years looked low-risk, but I recognised that was loan seasoning. Newer loans simply hadn't had time to default, so I warned against reading the low rate as improved quality."
- **Preference:** for new measures, hints only, no code until I ask.

## 18 - Averages + YoY growth (7 Dec)
- **Measures (written from hints):** Avg Loan Size = AVERAGE(GrossApproval) **≈ $528.24K**; Avg Interest Rate = AVERAGE(InitialInterestRate) **8.84** (not % formatted: rates stored as 7.5); Avg Term = AVERAGE(TermInMonths) **138.17 months (~11.5 yrs)** (D-034).
- AVERAGE skips blanks, so the term/rate 0 → NULL fixes keep the averages honest. **All reconciled in SQL.**
- **Time intelligence:** Total Approved PY = CALCULATE + SAMEPERIODLASTYEAR(DimDate[FullDate]); YoY Growth % = DIVIDE(current − PY, PY) (D-035).
- **Chart:** line and clustered column by FiscalYear; YoY on secondary axis; filter "Total Approved is not blank" removes empty FY2027 (−100%) (D-036).
- **Results (approx.):** FY20 $22bn, FY21 $36bn (+62%, COVID), FY22 $26bn (−30%), FY23 $27bn, FY24 $31bn, FY25 $37bn peak, FY26 $32bn (−13%).
- **So what:** drill into the FY2026 drop by state, industry and bank.
- **Study guide written:** docs/study-guide.md.

## 19 - Dashboard 1, part 1: Loan Portfolio Overview (7–8 Dec)
- **New habit:** before every visual: WHY (what decision?), GUESS, then READ (number / meaning / so what).
- **YoY chart finished:** line as %, FY2027 filtered out; measure renamed **Total Approved YoY %** (D-041).
- **USERELATIONSHIP:** `ChargeOff by ChargeOff Year = CALCULATE([Total ChargeOff], USERELATIONSHIP(FactLoan[ChargeOffDateKey], DimDate[DateKey]))`. By approval year charge-offs fall; by charge-off year they rise to ~$0.47bn in FY2026 = loan seasoning.
- **Top 10 states:** Approved: CA ~$29.5bn, TX ~$23bn, FL ~$17bn. ChargeOff: TX ~$155M, CA ~$142M, FL ~$127M.
- **Mistake found by me:** StateName in Top N "By value" ranked alphabetically (T–W states). Fixed: measure in By value (D-037).
- **Rate by state:** HI 1.19% (1,000 loans), DC 1.16% (873), DE 0.75%, FL 0.74% (30,211), TX 0.67% (30,967); average 0.52%. Small states look risky by chance; real risk = big AND above average = FL, TX. Loan Count added to tooltip (D-038).
- **Pages:** Loan Portfolio Overview + Credit Risk (D-039).
- **Map:** Azure Map needs sign-in (free licence); bubble Map worked (StateName in Location); final = Filled map, gradient on Total Approved, Auto zoom off. Data category = State or Province (D-040).
- **Side panel:** title, page navigator (Portfolio Overview, Risk Analysis), dropdown slicers FiscalYear, Region (incl. Unknown), LoanStatusName.
- **KPI cards:** Card (new) with "vs Last Year" reference labels. New measures: Loan Count PY / YoY %, Avg Loan Size PY / YoY %, Avg Interest Rate PY / Change, Avg Term PY / Change (D-041).
- **Trap:** no year selected → YoY 0%. Fix: FiscalYear single select, 2026 saved as default; 2027/2028 filtered out (D-042).
- **Edit interactions:** year slicer → None on the YoY trend chart, so it always shows all years (D-043).
- **FY2026:** $32.41bn (−13.05%), 56K loans (−28.10%), avg size $577.78K (+20.93%), avg term 136.92 mo (+4.03), avg rate 9.48 (−0.84 pts).
- **Business answer:** fewer but bigger loans, so fewer small businesses reached. Next: check whether small loans dropped most.
- **Interview line:** "Every KPI compares this year with last year. FY2026 lending fell 13% but loan count fell 28%, so loans got bigger and fewer small businesses were reached."
- **Screenshots:** screenshots/11-dax-yoy/01–05, screenshots/12-dashboard1/01–09.
- **Still to do (D1):** guarantee $/%, industry, top lenders, jobs per $1M, franchise, new vs existing, business-worded titles.

## 20 - Dashboard 1, part 2: finished (9–10 Dec)
- **Scope:** Dashboard 1 = 7 visuals (6 KPI cards, YoY trend, Top 10 States, Top 10 Industries, filled map). Dropped banks, jobs per $1M, franchise, new vs existing (D-045).
- **Format strings (9 Dec):** `"$#,0.00"` on Total Approved / Avg Loan Size / PY (first try `,,,"bn"` showed bn twice); Avg Interest Rate `"0.00\%"` = 9.48%; Avg Term Change `+0.00" mo"`; Avg Interest Rate Change `+0.00" pts"`; Avg Loan Size YoY % `+0.00%;-0.00%` (D-044). Map half width, Auto zoom off; slicer titles renamed.
- **Top 10 Industries:** horizontal bar, Top N 10 by Total Approved, sorted by amount (first came out A–Z). All years: Hotels ~$15bn, Full-Service Restaurants ~$10bn. 2026: Hotels $2.33bn, Restaurants $1.75bn (−11.93%). So what: hospitality concentration risk (D-046).
- **Guarantee:** `Total Guaranteed = SUM(FactLoan[SBAGuaranteedApproval])` $160.32bn; `Guarantee % = DIVIDE(SUM(FactLoan[SBAGuaranteedApproval]),[Total Approved])` 75.26% (first 0.75 until % format). Card "Total Approved Guaranteed", Guarantee % as reference label (first had Total Approved as value: $213.01bn twice). 2026: $23.83bn, 73.53% (D-047).
- **Titles:** Approved Amount by Year vs Last Year, Top 10 States by Loan Amount, Top 10 Industries by Loan Amount, Loan Amount by State. Map turned bubble by accident, set back to Filled map.
- **Year Label** (DimDate calculated column, MAXX + RELATED): newest year shows "2026 (Latest)"; slicer saved on it, moves by itself on refresh. First made as a measure → "single value cannot be determined" (D-048).
- **Colors:** Approved YoY Color, Loan Count YoY Color (red if down), Interest Rate Color (green if down). Applied via reference label Value → fx → Field value. Term and loan size grey. First colored the callout by mistake. Moved into "Color Measures" table (D-049). Layout 2x2 grid, aligned and distributed (D-050).
- **Taught:** PY/PM pattern: CALCULATE + SAMEPERIODLASTYEAR or DATEADD(…, −1, MONTH); DIVIDE for %, subtract for difference.
- **Manager walkthrough:** done; weak spot = the "so what". Corrected: it's loan money approved, not revenue; 2025 (~$37bn) was the peak, not 2026.
- **Interview line:** "Dashboard 1 shows FY2026 lending fell 13% to $32.4bn with fewer, bigger loans; the SBA backs about 74%; and the money is concentrated in CA/TX/FL and in hotels and restaurants."
- **Screenshots:** screenshots/12-dashboard1/10–13.
- **Next:** Dashboard 2 (Credit Risk, built by me alone), then RLS, then testing/publish.

## 21 - GitHub, LinkedIn and RLS docs drafted (10 Dec)
- **README draft:** docs/README.md (move to repo root when the GitHub repo is made). Overview, business problem, dataset, architecture, star schema, data-quality highlights, key DAX, Dashboard 1 insights, screenshots. Dashboard 2, RLS and publishing marked "in progress".
- **LinkedIn drafts:** docs/linkedin-post-draft.md: one "building in public" post for now, two posts for when the project is finished.
- **RLS plan:** docs/rls-plan.md: business questions to answer first, then steps: security table sec.UserRegionAccess (email → Region), Regional Manager role with USERPRINCIPALNAME() on DimState, Leadership role, View as testing, free-licence limits (no sharing, no Publish to web with RLS), access plan. Full DAX hidden in an "if stuck" section.
- **Not touched:** Dashboard 2 (I build it alone).
- **Next:** Dashboard 2, then RLS using the plan, then publish.

## 22 - Dashboard 2 (Risk Analysis): built (10–11 Dec)
- **Built by me alone.** Manager questions given one at a time: losses + rate, are losses rising, riskiest states / industries / lenders, do bigger loans go bad more, how many loans went bad. Full guide: docs/dashboard2-how-to.md; journal Step 26; D-051 to D-058.
- **First draft:** 3 cards + 6 charts with default titles (screenshot 01, 02).
- **Cards:** Total Losses (Charge-Offs) **$1.10bn** (was $1.0991616134bn until Currency, 2 decimals), Loss Rate **0.52%** (52 cents per $100 = low/healthy; I first called it "bad"), Loans Charged Off **8K** with new measure `ChargeOff Loan Count = CALCULATE([Loan Count], FactLoan[GrossChargeOffAmount] > 0)` (first showed $8.19K; fix Whole number).
- **Losses by Year They Happened:** FiscalYear + ChargeOff by ChargeOff Year (USERELATIONSHIP); visual filter removes (Blank) (the 11 charge-offs with no date, DQ-016), 2027, 2028. Rises to ~$0.47bn FY2026 (loan seasoning). First used rate by approval year (falls); a color measure leaked into the values.
- **Top 10 Riskiest States:** ranked by ChargeOff Rate % (first by dollars: Texas top only because it lends most; then Top N by StateName: T–W states). Hawaii, DC ~1.2%. Turned into a waterfall by accident; back to clustered bar. State table declined (duplicate).
- **Top 10 Riskiest Industries / Lenders:** 100% rates from 1–2 loan groups. Loan Count > 100 visual filter left 1 bar (Top N picks before other filters). Fix: `Loss Rate (100+ Loans) = IF([Loan Count] > 100, [ChargeOff Rate %])` on axis and Top N, filter removed. Appraisers ~11%, car rental ~6%; worst lenders ~8% (~15x average).
- **Loss Rate by Loan Size:** calculated column `Loan Size Band` (SWITCH(TRUE()), 4 bands). Donut first (wrong: rates aren't parts of a whole), changed to column chart. Under $150K 2.37%, $150K–500K 1.20%, $500K–1M 0.44%, Over $1M 0.23%: small loans ~10x riskier.
- **Titles** renamed to business words; **side panel** copied from Dashboard 1 (title, 2 page buttons, Fiscal Year / Region / Loan Status slicers).
- **Interview line:** "We lost $1.10bn, only 0.52% of what we lent, but losses rise as loans age and sit in small loans, a few industries and a few lenders."
- **Screenshots:** screenshots/13-dashboard2/01-first-draft, 02-all-visuals-default-titles, 03-titles-and-format-mistakes, 04-loan-count-filter-one-bar, 05-loss-rate-100plus-column-chart, 06-side-panel-states-waterfall-mistake.
- **Still to do:** "vs Last Year" + color on the loss cards (losses up = red), synced year slicer, states chart back to bar + final screenshot, my own page walkthrough.
- **Next:** RLS (Step 27), testing/publish (Step 28), final mock interview.

## 23 - Docs polished for GitHub (12 Dec)
- **Consistency pass:** key numbers checked across all docs (403,243 loans, $213.01bn, $1.10bn, 0.52%, 75.26%): all match. Journal timeline brought up to date (Steps 25-26 + docs); RLS screenshot folder renamed to `screenshots/14-rls/` (13 is Dashboard 2).
- **New:** docs/data-dictionary.md (every dw table and column, every DAX measure, number formats).
- **README:** project status table, Dashboard 2 marked built, data dictionary and how-to links, Dashboard 2 screenshot.
- **New:** docs/next-session-checklist.md (what's left: D2 polish, RLS, publish, GitHub, final mock interview).
- **Still missing:** screenshots/10-data-model/.

## 24 - Dashboard 2 polish + static RLS (14 Dec, ~1–5 am)
- **Problem the manager raised:** with FY = 2026 the loss cards showed **$80.06K lost, 3 loans, 0.00%**, but the Losses by Year chart showed **~$0.47bn** for 2026. Cards used the approval date (active relationship); new loans haven't had time to go bad (loan seasoning). I hadn't caught it.
- **Fix:** cards now use the charge-off date. New/changed measures: ChargeOff PY + ChargeOff YoY % (based on ChargeOff by ChargeOff Year), Loans Charged Off (by ChargeOff Year) (USERELATIONSHIP), ChargeOff Loan Count PY + YoY %, ChargeOff Rate PY + Change (not used on a card). Full DAX: journal Step 27.
- **Colors:** new table **Color Measures** = `ROW("Temp", BLANK())`; Loss Color, Loss Rate Color, Loans Charged Off Color (losses up = red `#D64550`, down = green `#2E9E5B`).
- **Edit interactions:** Fiscal Year slicer → None on Overall Loss Rate card, Top 10 Industries / Lenders / States, Loss Rate by Loan Size, Losses by Year (lifetime risk). Region + Loan Status still filter all. Loss Rate card reference label removed.
- **FY2026 result:** Total Losses **$471.15M, +34.87%** (red); Loans Charged Off **3,889, +63.40%** (red); Overall Loss Rate **0.52%** (all years). Titles renamed "Overall Loss Rate", "YOY".
- **Mistakes:** New measure instead of editing (name already used); pasted a formula over the wrong measure (renamed ChargeOff by ChargeOff Year, recreated it); card 3.889K (count format); YoY 0.63 until % format; YoY 0.00% with slicer on All; "Failed to resolve name" making an empty table (use ROW() or Enter data); too many measures at once → went one step at a time.
- **Static RLS:** Modeling → Manage roles, rule on DimState[Region]: West Manager, Midwest, Northeast, South (`[Region] == "West"` etc.) + Leadership (no rule). Mistakes: 3 rules in one role; role names typed as values → blank page; fixed in DAX editor; Exempt Loan Status slicer blanked the page while testing. Tested with **View as**: West = **$9.05bn**.
- **Docs:** journal Steps 27–28, D-059 to D-064, dashboard2-how-to Parts 9–13 (mistakes 13–20), new docs/rls-how-to.md, data dictionary, study guide topics 28–30, interview answers.
- **Screenshots:** 13-dashboard2/07-final-dashboard2.png, 14-rls/01-view-as-west-manager-d1.png.
- **Next:** dynamic RLS (Step 29), D2 walkthrough, testing + publish (Step 30), final mock interview.

## 25 - Synced year slicer + dynamic RLS (15 Dec)
- **Year slicer synced:** copied the Dashboard 1 Fiscal Year slicer, pasted on Dashboard 2, chose **Sync** (D-065). Pick a year on one page = same year on the other.
- **Security table (SQL):** `sql/12_security_table.sql`: new schema **sec**; `sec.UserRegionAccess` (UserEmail PK, Region); 4 fake managers (midwest/northeast/south/west.manager@sbaloans.com) + my own work account → South (D-066).
- **Power BI:** loaded as **'sec UserRegionAccess'**, hidden, **no relationship** (D-067).
- **Role Regional Manager** on DimState: `[Region] IN CALCULATETABLE(VALUES('sec UserRegionAccess'[Region]), 'sec UserRegionAccess'[UserEmail] = USERPRINCIPALNAME())`. Leadership = no rule (not a row "All", D-068). Static roles kept.
- **Test:** View as → Other user west.manager@sbaloans.com + Regional Manager → Dashboard 2: losses **$281.16M** (vs $1.10bn), loss rate **0.46%**, **1,916** loans charged off, only West states.
- **Mistakes:** role name typed in the GUI Value box again; rule not saved (no filter icon → all data); View as with Other user but role not ticked (no filter).
- **Learned:** USERPRINCIPALNAME (hotel key card), 3 dynamic RLS designs, static vs dynamic, Service roles need Pro, why Leadership isn't "All".
- **Licence:** Pro trial expired; the work account still signs in on free. To try: Publish to My workspace.
- **Docs:** journal Step 29, D-065 to D-068, rls-how-to Parts 5–9 (mistakes 6–8), study guide topic 31, data dictionary 10c, interview answers, README 7b.
- **Screenshot:** screenshots/14-rls/02-dynamic-rls-west-manager-d2.png
- **Next:** test South / my own account / someone not in the table / Leadership + test log; D2 walkthrough; publish (Step 30); final mock interview.

## 26 - Published: internal (RLS) + public copy (15 Dec)
- **Live dashboard:** [SBA Loan Portfolio - Public](https://app.powerbi.com/view?r=eyJrIjoiYTc4YjRjYjYtNGFhYy00MWY2LWJmNTYtNmY1MTcyZjBjNTA4IiwidCI6ImQzMGYxYmFjLWE1MmQtNGQxMy1hYWIyLThmZjEyNjAzYWEzOCJ9) (link + iframe in `docs/live-links.md`).
- **Maps:** signed in with the work account → "not enabled for your org" → as tenant admin turned on **Map and filled map visuals** (tenant setting) + Desktop Options → Security → **Use Map and Filled Map visuals**.
- **Azure Maps:** Bing retirement banner → backup .pbix → **Upgrade map**. Night style, bubbles (smaller), location labels, Auto zoom off, mainland zoom; map moved **full width at the bottom** of D1. Top 10 States bar kept (bar ranks, map shows where) (D-069).
- **Internal report** (all 6 roles + security table) published to **My workspace**.
- **Public copy:** Save as "SBA Loan Portfolio - Public"; deleted all 6 roles and 'sec UserRegionAccess' (emails) (D-070). Extra copies cleaned up; tip: same name + Publish = Replace.
- **Publish to web:** "contact admin" → enabled **Publish to web** (allow new codes) + disabled **Block Public Internet Access** → embed code. Anyone with the link, read-only; manage in Admin portal → Embed codes (D-071).
- **Service RLS test:** not possible on free (Viewing mode, Manage roles greyed); RLS proven in Desktop (D-072).
- **Docs:** journal Step 30, D-069 to D-072, live-links.md, README live link, rls-how-to Part 10, dashboard1-how-to Part 20.
- **Next:** GitHub repo + LinkedIn, RLS test log, D2 walkthrough (Step 31), final mock interview (Step 32).
