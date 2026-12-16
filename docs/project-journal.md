# Project Journal: SBA 7(a) Loan Portfolio

This is the full story of the project, from start to finish, in order. For each step it says **what I did**, **why**, and **the result**, and lists the **interview questions to expect**.

Detailed records live in other files:
- `docs/business-requirements.md`: the project brief (phases 0 to 11)
- `docs/kickoff-meeting-notes.md`: stakeholder answers
- `docs/progress-log.md`: short log of each step
- `docs/data-quality-log.md`: every data problem found (DQ-001, DQ-002...)
- `docs/decision-log.md`: every decision and why (D-001, D-002...)
- `docs/interview-answers.md`: practice answers
- `docs/dashboard1-how-to.md`: click-by-click rebuild guide for Dashboard 1
- `docs/dashboard2-how-to.md`: click-by-click rebuild guide for Dashboard 2
- `docs/data-dictionary.md`: every table, column and DAX measure in plain words
- `docs/next-session-checklist.md`: what is left to do
- `sql/`, `ssis/`: the code
- `screenshots/`: proof of each step

**Tools:** SQL Server Express (`localhost\SQLEXPRESS`), SSIS (Visual Studio), Power BI Desktop (free licence), Git/GitHub.
**Database:** `UrbanNestDW`. Raw table `stg.Loan7a`, cleaned table `stg.Loan7a_Clean`.

---

## Timeline at a glance

| Date | Step | Result |
|---|---|---|
| 24 Nov 2026 | Project set up, dataset chosen | SBA 7(a) loans FY2020 to present |
| 25 Nov 2026 | Kickoff meeting, requirements, licence | Brief v2.0, Power BI Free |
| 25 Nov 2026 | Staging load (SSIS) | 403,644 rows, 42 columns |
| 26 Nov 2026 | Clean load (SSIS): trim, blank to NULL, data conversion, error output | 403,644 clean + 0 errors |
| 27 Nov 2026 | Quiz 1 on staging and SSIS | Answers saved |
| 2 Dec 2026 | Tried Olist, came back to SBA | Stayed on SBA |
| 2 Dec 2026 | Removed duplicates (SQL) | 403,644 to 403,243 rows |
| 2 Dec 2026 | NULL profiling | 7 columns logged (DQ-002) |
| 2 Dec 2026 | Category profiling | DQ-003 to DQ-006 |
| 3 Dec 2026 | Number ranges (MIN/MAX) | DQ-007: 146 loans with suspect interest rates; DQ-008: 18 loans with 0-month term; DQ-009: 47,288 loans with 0 jobs; DQ-010: 1 loan with $0 guarantee |
| 3 Dec 2026 | Date ranges | ApprovalDate 1 Oct 2019 to 30 Sep 2026 = FY2020 to FY2026, clean |
| 3 Dec 2026 | Other date columns | PaidInFull and ChargeOff clean; payout dates: DQ-011 (1 future), DQ-012 (8 before approval) |
| 3 Dec 2026 | Cross-column checks | Guarantee and charge-off dates clean; DQ-013 (2 paid before approval), DQ-014 (44 paid out before approval), DQ-015 (430 charge-off > loan), DQ-016 (11 CHGOFF with no date) |
| 3 Dec 2026 | Text / ID formats | ZIP codes all 5 characters: clean. **Profiling complete** |
| 3 Dec 2026 | Fixes started | Fix 1: DQ-009 jobs 0 → NULL (D-010); Fix 2: DQ-007 rates under 1% → NULL (D-011); Fix 3: DQ-008 term 0 → NULL (D-012); Fixes 4-6: guarantee $0, bad payout dates, bad payoff dates → NULL (D-013 to D-015) |
| 3 Dec 2026 | Fixes done | All SQL fixes applied; keep-and-flag decisions D-016 to D-018 |
| 3 Dec 2026 | Clean-up | Dropped 8 old empty retail dim/fact tables (facts first) |
| 3 Dec 2026 | Star schema started | Grain: one row per loan; DimLoanStatus built |
| 3–4 Dec 2026 | Star schema built and validated (Step 19) | 6 dims + FactLoan, 403,243 rows |
| 4 Dec 2026 | Power BI load + Power Query labels (Step 20) | 403,243 loans loaded |
| 7 Dec 2026 | Model, date table, first DAX (Steps 21–23) | $213.01bn, 0.52% charge-off rate, YoY chart; all reconciled to SQL |
| 7–8 Dec 2026 | Dashboard 1 part 1 (Step 24) | Map, side panel, 5 KPI cards vs last year; FY2026 $32.41bn (−13%) |
| 9–10 Dec 2026 | Dashboard 1 finished (Step 25) | 7 visuals: 6 KPI cards, YoY trend, Top 10 States, Top 10 Industries, map; guarantee 75.26% |
| 10 Dec 2026 | README, LinkedIn and RLS plan drafted | docs/README.md, linkedin-post-draft.md, rls-plan.md |
| 10–11 Dec 2026 | Dashboard 2 built alone (Step 26) | 9 visuals; $1.10bn losses, 0.52% loss rate, ~8K loans charged off |
| 12 Dec 2026 | Docs polished | Data dictionary, README refresh, next-session checklist |
| 14 Dec 2026 | Dashboard 2 polish (Step 27) | Loss cards by charge-off year: FY2026 $471.15M (+34.87%), 3,889 loans (+63.40%); red/green; lifetime risk charts |
| 14 Dec 2026 | Static RLS (Step 28) | 4 region roles + Leadership on DimState[Region]; View as West = $9.05bn |
| 15 Dec 2026 | Dynamic RLS + synced year slicer (Step 29) | sec.UserRegionAccess + Regional Manager role (USERPRINCIPALNAME); View as West manager: losses $281.16M, 0.46%, 1,916 loans |
| 15 Dec 2026 | Published (Step 30) | Internal report (RLS) in My workspace; [public copy](https://app.powerbi.com/view?r=eyJrIjoiYTc4YjRjYjYtNGFhYy00MWY2LWJmNTYtNmY1MTcyZjBjNTA4IiwidCI6ImQzMGYxYmFjLWE1MmQtNGQxMy1hYWIyLThmZjEyNjAzYWEzOCJ9) on Publish to web (no RLS); Azure Maps |
| Next | GitHub + LinkedIn, RLS test log, D2 walkthrough (Step 31), final mock interview (Step 32) | |

---

## Step 1: Project goal and role-play setup (24 Nov 2026)

**What I did:** Started a flagship BI project for my interviews, GitHub and LinkedIn. The project runs like a real job: Claude plays my manager and business stakeholder. The manager gives requirements, reviews my work and signs off each phase.

**Why:** Interviewers ask about real work. Running it like a job (requirements, data quality log, sign-offs, testing) gives me real stories to tell, not just "I followed a tutorial".

**Rules I set:**
- The manager does **not** tell me what is wrong with the data. I find the problems myself, like in a real job.
- Hints first, no full code by default. If I'm stuck and ask for the code, I get it with an explanation.

**Interview questions to expect:**
- Tell me about a project you're proud of.
- Why did you build this project?
- What business problem does it solve?

---

## Step 2: Choosing the dataset (24 Nov 2026, confirmed 2 Dec 2026)

**What I did:** Chose the **SBA 7(a) FOIA loan file, FY2020 to present**, from data.sba.gov. One CSV, about 144 MB, 403,644 rows, 42 columns.

**Why:**
- It is **real** public data, not a clean practice dataset.
- It is **financial** (loans, guarantees, charge-offs), which suits BI jobs in banking and finance.
- It is **under 1 million rows**, so it runs on my laptop.
- It is **messy**, so there is real cleaning to talk about.
- Rejected: Olist e-commerce, Iowa liquor sales, flights, NYC taxi, CFPB complaints, HMDA mortgages.

**The switch and back (2 Dec 2026):** Cleaning was slow, so I briefly switched to the Olist e-commerce dataset. The same night, the dedupe worked in SQL, so I **stayed on SBA**. The Olist files are archived in `archive/olist/`.

**Interview questions to expect:**
- Why did you pick this dataset?
- Where does the data come from, and who owns it?
- How big is it?
- Did you ever think about changing approach? Why did you stay?

---

## Step 3: Kickoff meeting and requirements (25 Nov 2026)

**What I did:** Ran a kickoff meeting with the stakeholder (Head of Lending Analytics) and asked my own questions. Answers are in `docs/kickoff-meeting-notes.md`. The full brief is `docs/business-requirements.md` (v2.0).

**Business problem:** Leadership answers loan questions from a raw extract nobody trusts. Every analyst gets different numbers, especially for **total lending** (different date fields) and **charge-off rate** (different formulas).

**What the business wants:**
1. One trusted source of truth (a data warehouse).
2. Two Power BI dashboards:
   - **Dashboard 1: Loan Portfolio Overview** (lending by year, industry, state, lender, loan size, jobs supported, franchise, new vs existing business).
   - **Dashboard 2: Credit Risk & Lender Performance** (charge-off rate, risky industries/states/lenders, time to charge-off, portfolio mix).
3. **Row-level security:** regional managers see only their region; leadership sees everything.
4. Quarterly refresh with no manual steps.

**Key definitions agreed:**
- "How much we're lending" = **total gross approved $**, plus loan count and SBA-guaranteed $. Growth by **approval date** on the **SBA fiscal year (1 Oct to 30 Sep)**.
- A loan "goes bad" when it is **charged off**. Charge-off rate (count) = charged-off loans / loans that are finished or active (cancelled loans excluded). Charge-off rate ($) = charge-off $ / approved $ of the same loans.
- Regions: **Northeast, Midwest, South, West** (US Census). Territories go to a region I propose, with a reason.
- Industry: NAICS 2-digit sector, drill down to full code.
- Include every loan unless I bring a reason to exclude it.
- Deadline: 6 weeks for v1.0.

**Licence (25 Nov 2026):** Power BI **Free**. RLS and "View as" testing work in Desktop. Workspaces, Apps and pipelines will be delivered as a written deployment and access plan.

**Interview questions to expect:**
- How do you gather requirements?
- What questions did you ask the stakeholder?
- What happens when two teams calculate the same number differently?
- How did you define charge-off rate, and why exclude cancelled loans?
- What would you do with a free licence vs Pro?

---

## Step 4: Database and staging setup (25 Nov 2026)

**What I did:** Created the database and a staging schema `stg`. Created the raw table `stg.Loan7a` with all 42 columns as **text (varchar)**.
Script: `sql/01_create_database_and_staging.sql` (the first draft names the database `SBALoanDW`; the real database is `UrbanNestDW`).

**Why load everything as text first?**
- The load never fails because of a bad date or number.
- I keep an untouched copy of the source.
- I convert types later in SSIS, with error handling.

**Planned schemas:** `stg` (raw), `ref` (state to region, NAICS sectors), `dw` (star schema), `sec` (RLS table), `etl` (load logging and rejected rows).

**Interview questions to expect:**
- What is a staging table and why use one?
- Why load as text first?
- Why separate schemas?

---

## Step 5: SSIS staging load (25 Nov 2026)

**What I did:** Built an SSIS package: Flat File Source (the CSV) to OLE DB Destination (`stg.Loan7a`).

**Problems and fixes:**
1. **Quotes everywhere, columns shifting.** The CSV wraps values in double quotes. Business names with commas (like "Moor, Inc.") split into two columns and pushed every value along.
   **Fix:** set the **text qualifier** to `"` and clicked **Reset Columns** so the headers were read again.
2. **Truncation errors.** SSIS gives text columns a default width of 50.
   **Fix:** widened all staging columns to 500.
3. **"Invalid object name" error.** The destination was mapped to an old table name.
   **Fix:** remapped to `stg.Loan7a`.

**Result:** **403,644 rows, 42 columns** loaded. SSIS data flow count = SQL `COUNT(*)`. Checkpoint 1 signed off.
**Screenshots:** `screenshots/01-staging-load/` (before and after text qualifier, data in SQL, SSIS 403,644 rows, SQL 403,644 rows).

**Interview questions to expect:**
- What problems did you hit loading the CSV?
- What is a text qualifier?
- How did you prove every row loaded?

---

## Step 6: SSIS clean load: trim and blank to NULL (26 Nov 2026)

**What I did:** Added a **Derived Column** step that applies `TRIM()` to all 42 columns and turns empty text into `NULL`.

```
TRIM([Col]) == "" ? (DT_STR,500,1252)NULL(DT_STR,500,1252) : (DT_STR,500,1252)TRIM([Col])
```
In plain words: trim the value; if nothing is left, make it NULL; otherwise keep the trimmed value.

**Why:**
- A space at the start or end makes "Texas" and "Texas " two different values. That breaks joins, grouping and type conversion.
- Blank and NULL both mean "missing". Turning blanks into NULL makes missing data consistent, and stops type conversion failing on empty text.

**Problem and fix:** The first version failed validation (error **0xC00470ED**). `TRIM` returns DT_WSTR (Unicode) but `NULL(DT_STR)` is DT_STR, and both sides of `? :` must be the same type. **Fix:** cast both sides to `(DT_STR,500,1252)`.

**Files:** `ssis/02-trim-blank-to-null-expressions.md`. Screenshots: `screenshots/02-trim-clean/`.

**Interview questions to expect:**
- Why trim every column?
- What's the difference between blank and NULL?
- What does the `? :` operator do in SSIS?
- Tell me about an error you fixed in SSIS.

---

## Step 7: SSIS data conversion and error output (26 Nov 2026)

**What I did:** Added a **Data Conversion** step for **12 of the 42 columns**:
- 5 dates (DT_DBDATE): AsOfDate, ApprovalDate, FirstDisbursementDate, PaidInFullDate, ChargeOffDate
- 3 money (DECIMAL 18,2): GrossApproval, SBAGuaranteedApproval, GrossChargeOffAmount
- 1 rate (DECIMAL): InitialInterestRate
- 3 whole numbers (INT): ApprovalFY, TermInMonths, JobsSupported

The other 30 stayed text on purpose.

**Why only 12?** I typed columns by how the business **uses** them, not how they look. Dates need date logic, money needs maths. Codes like ZIP, NAICS and FDIC look like numbers but are IDs: you never add them up, and converting them drops leading zeros (02134 becomes 2134).

**Why DECIMAL for money, not FLOAT?** DECIMAL is exact to the cent. FLOAT is approximate and can make totals drift.

**Error output:** set errors and truncations to **Redirect row** into `stg.Loan7a_ConversionErrors`. Good rows go to `stg.Loan7a_Clean`.
- *Fail component* stops the whole load for one bad value.
- *Ignore failure* quietly turns bad values into NULL, so loans vanish from totals.
- *Redirect row* loads good rows and keeps bad rows in an error table, so every row is accounted for.

**Screenshots:** `screenshots/03-data-conversion/`.

**Interview questions to expect:**
- Why did you only convert 12 columns?
- Why not convert ZIP code to a number?
- Fail vs Ignore vs Redirect: which and why?
- What are ErrorCode and ErrorColumn?

---

## Step 8: Clean load checkpoint (26 Nov 2026)

**Problem 1: out of memory.** 42 columns × varchar(500) made each row about 25 KB, so SSIS ran out of memory.
**Fix:** profiled the real longest value in each column (`MAX(LEN(col))`), then **right-sized** the columns in the source query with `CAST` (for example BorrState 2, BorrName 255). Rows became about **10x smaller**. The raw table stays untouched.
Files: `ssis/02b-right-sized-expressions.md`, `ssis/03-source-query-right-sized.sql`.

**Problem 2:** mapping and type mismatches at the destination. **Fix:** mapped the converted "Copy of" columns, not the original text ones.

**Result:** reconciled **source 403,644 = clean 403,644 + errors 0**. Nothing lost. Checkpoint 2 signed off.
**Screenshots:** `screenshots/04-clean-load/`.

**Interview questions to expect:**
- Your load failed. What did you do?
- How did you prove no rows were lost?
- Why use a SQL command as the source instead of picking the table?

---

## Step 9: Quiz 1 (27 Nov 2026)

Ten questions on staging and the SSIS clean load. Answers in `docs/interview-answers.md` ("Quiz 1").

---

## Step 10: Removing duplicates (2 Dec 2026)

**What I tried first:** **Power Query** Remove Duplicates on 403,644 rows × 42 columns. It took **20 to 25+ minutes**. A "Kept Duplicates" step placed before it also made the result wrong (only duplicates were left), and the steps couldn't fold back to SQL.

**How I found the cause:** ran the same query on a **16k-row table**: instant. So the logic was fine and the problem was **volume**. I checked SQL Server's max server memory (default, unlimited) and ruled it out.

**Decision (D-001):** do cleaning in **SQL**, not Power Query. Power BI reads the cleaned table.

**What I did in SQL:**
- Found **309 duplicate groups** (rows identical in all 42 columns) holding **710 rows**. Keep one per group, so **401 extra rows**.
- Removed them with a **CTE + ROW_NUMBER()** partitioned by all 42 columns, deleting rows where the row number is above 1.
- Checked: **403,644 to 403,243** rows (403,644 − 401).

**Why Power Query said 705, not 710:** SQL Server compares text case-insensitively and ignores trailing spaces by default, so it groups a few more rows together than Power Query does.

**Why CTE + ROW_NUMBER (D-002)?** Deletes in place (no table swap), I can preview with a SELECT first, ORDER BY controls which copy is kept, and it's a standard pattern. Other ways: SELECT DISTINCT INTO + swap, GROUP BY INTO, SSIS Sort, Power Query, or stop duplicates at load with a unique key.

**Order rule (D-003):** dedupe **before** dropping any columns. Rows that look the same on fewer columns might be different loans.

**Columns (D-004):** keep all 42 for now. To decide later, map each column to a business question, a key, RLS, or a calculated field; drop columns that map to none. Revisit at performance tuning.

**Files:** `sql/02_remove_duplicates.sql`. Screenshot: `screenshots/05-profiling/01-exact-duplicates-309-groups.png`. Logged as **DQ-001** (resolved).

**Interview questions to expect:**
- How do you deal with a slow query? (my Power Query story)
- How do you find and remove duplicates?
- Why CTE + ROW_NUMBER instead of DISTINCT?
- What's the difference between duplicate groups and extra rows?
- Why did two tools give different duplicate counts?
- How long does a CTE live? (only for the one statement after it)
- Where should cleaning happen: SQL or Power Query?

---

## Step 11: NULL profiling (2 Dec 2026)

**What I did:** counted NULLs in every column with `COUNT(*) - COUNT(col)` (COUNT(col) skips NULLs). Seven columns have many NULLs. Counts after dedupe (403,243 rows):

| Column | NULLs | % |
|---|---|---|
| BankNCUANumber | 391,607 | 97.1% |
| FranchiseCode | 354,569 | 87.9% |
| FranchiseName | 354,744 | 88.0% |
| FirstDisbursementDate | 74,132 | 18.4% |
| PaidInFullDate | 328,685 | 81.5% |
| ChargeOffDate | 395,052 | 98.0% |
| SoldSecMrktInd | 281,605 | 69.8% |

**Decision (D-006):** I do **not** delete rows just because they have NULLs. That would drop real loans and make totals wrong.

**How I decide if a NULL is a problem:** count it, compare it with a related column (like LoanStatus), read the SBA data dictionary, ask the stakeholder. Then for each column: leave it, label it "Unknown", flag it, or (rarely) remove it. Logged as **DQ-002** (open, each column still to classify).

**Files:** `sql/03_null_profiling.sql`. Screenshot: `screenshots/05-profiling/02-null-counts-after-dedupe.png`.

**Interview questions to expect:**
- How do you count NULLs in SQL?
- Is a NULL always a problem? How do you decide?
- Would you delete rows with NULLs? Why not?

---

## Step 12: Category profiling (2 Dec 2026)

**What I did:** for each category column that drives a slicer, chart or RLS filter, I listed **every value with its count** and checked three things: are all values valid, is anything written two ways, is anything missing.

**Findings:**

| Column(s) | What I found | Decision | Log |
|---|---|---|---|
| BusinessType | 45 NULLs | Keep. Label "Unknown / Not recorded" in Power BI (or exclude in that one visual with a note). DimBusinessType gets an Unknown row, key -1. | DQ-003, D-007 |
| BusinessAge | 192 NULLs | Open | DQ-004 |
| FixedorVariableInterestInd | 2 NULLs | Open | DQ-004 |
| SoldSecMrktInd | 281,605 NULLs (about 70%) | Still to decide: missing, or does NULL mean something? | DQ-002 |
| BorrState, ProjectState, BankState | 54 values each: 50 states + DC, PR, VI, GU. 4,424 loans outside the 50 states | All valid. Add them to the region mapping so RLS doesn't lose them. | DQ-005 |
| LoanStatus | "P I F" has spaces **inside** the value | TRIM can't fix it (only trims the ends). Replace Values in Power Query to "PIF". | DQ-006 |
| ProcessingMethod, CollateralInd, RevolverStatus | Clean | None | |

**Cleaning split (D-008):** heavy cleaning (many rows or columns, like dedupe) in **SQL**; simple one-column fixes (like "P I F" to "PIF") in **Power Query**.

**Files:** `sql/04_category_profiling.sql`.

**Interview questions to expect:**
- How did you check your category columns?
- What did you find?
- Why keep the 45 loans with no business type?
- Why does a territory like Puerto Rico matter for security?
- Why can't TRIM fix "P I F"?
- Why do some cleaning in SQL and some in Power Query?

---

## Step 13: Number ranges (3 Dec 2026)

**What I did:** ran MIN and MAX on the 6 number columns to see the lowest and highest value of each.

| Column | Lowest | Highest |
|---|---|---|
| GrossApproval | 1,000 | 5,000,000 |
| SBAGuaranteedApproval | 0 | 4,500,000 |
| InitialInterestRate | 0.000 | 16.500 |
| TermInMonths | 0 | 420 |
| JobsSupported | 0 | 650 |
| GrossChargeOffAmount | 0.00 | 4,632,999.92 |

**What I learned about writing the query:** I first wrote 12 separate queries. One SELECT with all 12 MIN/MAX is enough. ORDER BY isn't needed when the result is one row. Each alias should name its column (Min_GrossApproval).

**Method:** MIN/MAX shows only the **range**, not how many rows sit at each end. If an edge value looks wrong, I **drill in** with `WHERE` + `COUNT(*)`.

**Finding (DQ-007):** interest rates that are too low.
- 87 loans at exactly 0%.
- Lowest rate above zero is 0.01%.
- 59 loans above 0% but under 1%.
- **146 suspect loans in total.** Probably not recorded or entry errors. They would pull down the average interest rate. Fix not decided yet.

### Number ranges: everything I tried, with my exact queries

**Attempt 1 (7:06 AM): MIN/MAX with GROUP BY. Wrong.**
My exact query:
```sql
select GrossApproval, 
Max (GrossApproval) as salesGros
from [stg].[Loan7a_Clean]
group by GrossApproval
order by salesGros DESC;
```
- Result: **every record came back**, one row per different amount.
- Why it's wrong: GROUP BY splits the table into one group per amount, so each group's MAX is just that amount. **GROUP BY on the same column defeats MIN/MAX.** To get one answer for the whole table, leave out GROUP BY (and don't put the column itself in SELECT).

**Attempt 2 (7:52 AM): 12 separate queries.** They worked. My exact queries, with my results as comments:
```sql
--chacking the money and the nymbers

--5000000.00
select 
Max (GrossApproval) as MaxGros
from [stg].[Loan7a_Clean]
order by MaxGros DESC;

--1000.00
select
MIN (GrossApproval) as minGros
from [stg].[Loan7a_Clean]
Order by minGros DESC;

---4500000.00
select 
Max (SBAGuaranteedApproval) AS MaxGros
from [stg].[Loan7a_Clean]
Order by MaxGros DESC;

---0.00
select 
MIN(SBAGuaranteedApproval) AS MinGros
from [stg].[Loan7a_Clean]
Order by MinGros DESC;

---16.500
select 
Max (InitialInterestRate) as MaxGros
from [stg].[Loan7a_Clean]
order by MaxGros DESC;

---0.000
select 
Min (InitialInterestRate) as MinGros
from [stg].[Loan7a_Clean]
order by minGros DESC;

---420
select
Max (TermInMonths) as MaxGros
from [stg].[Loan7a_Clean]
order by MaxGros DESC;

---0
select
Min (TermInMonths) as MinGros
from [stg].[Loan7a_Clean]
order by MinGros DESC;

--650
select 
Max (JobsSupported) as Maxgros
from [stg].[Loan7a_Clean]
order by MaxGros DESC;

--0
select
Min(JobsSupported) as MinGros
from [stg].[Loan7a_Clean]
order by MinGros DESC;

---4632999.92
select 
Max(GrossChargeOffAmount) as MaxGros
from [stg].[Loan7a_Clean]
order by MaxGros DESC;

----0.00
select 
Min(GrossChargeOffAmount) as MinGros
from [stg].[Loan7a_Clean]
order by MinGros DESC;
```
Feedback:
- **One SELECT is enough** for all 12, separated by commas (corrected version: Query 1 in `sql/05_number_range_profiling.sql`).
- **ORDER BY isn't needed:** each query returns only one row.
- **Name each alias after its column.** Every alias here is `MaxGros` / `MinGros` ("Gros" = GrossApproval), even for the rate, term and jobs. Better: `Max_InitialInterestRate`, `Min_TermInMonths`.

**My reasoning on the rate:** the lowest rate is 0.000. Would a bank lend a business money at 0%? **No.** So it's suspect. Next step: see how many.

**Attempt 3 (8:27 AM): listed the rows instead of counting them.**
My exact query:
```sql
select 
InitialInterestRate,
from [stg].[Loan7a_Clean]
where InitialInterestRate = 0;
```
- Result: **87 rows** (read from the bottom of the grid). Screenshot: `screenshots/05-profiling/03-interest-rate-zero-87-rows.png`.
- Note: the comma after `InitialInterestRate` causes a syntax error as written. A comma means "another column is coming"; the last column before FROM has no comma.
- Better: `SELECT COUNT(*) ... WHERE InitialInterestRate = 0` gives the answer as one number: **87**.

**Attempt 4: mixed up COUNT and MIN.** I wanted the lowest rate above zero but used COUNT, and got **403,242**: a number of loans, not a rate. (Exact query not saved.)
- **COUNT = how many rows. MIN = the lowest value.**
- Corrected: `SELECT MIN(InitialInterestRate) ... WHERE InitialInterestRate > 0` → **0.01%**.
- Then `COUNT(*) WHERE InitialInterestRate > 0 AND InitialInterestRate < 1` → **59**.
- **Commas go between columns in SELECT. AND / OR join conditions in WHERE.**
- **Total suspect rates: 87 + 59 = 146 loans** (DQ-007).

**Attempt 5 (8:49 AM): same 3 checks on TermInMonths.** My exact queries:
```sql
--18
select count (*) as Rrowcount 
from [stg].[Loan7a_Clean]
where TermInMonths =0;

--1
SELECT MIN(TermInMonths) AS LowestRealRate
FROM stg.Loan7a_Clean
WHERE TermInMonths > 0;

--0
SELECT COUNT(*) AS TinyRateLoans
FROM stg.Loan7a_Clean
WHERE TermInMonths > 0
  AND TermInMonths < 1;
```
- 18 loans at 0 months (DQ-008). Lowest above 0 is 1 month.
- The last query can never find rows: TermInMonths is a **whole number**, so nothing sits between 0 and 1. **Know the data type before choosing a test.**
- Aliases `LowestRealRate` / `TinyRateLoans` were copied from the rate query. Better: `Min_NonZero_Term`, `Loans_Term_Under_1`.

**Attempt 6 (8:59 to 9:02 AM): same checks on GrossChargeOffAmount and JobsSupported.** My exact queries:
```sql
--rowcount 395053
select count (*) as Rrowcount 
from [stg].[Loan7a_Clean]
where GrossChargeOffAmount =0;

--93.06
SELECT MIN(GrossChargeOffAmount) AS LowestRealRate
FROM stg.Loan7a_Clean
WHERE GrossChargeOffAmount > 0;

--0
SELECT COUNT(*) AS TinyRateLoans
FROM stg.Loan7a_Clean
WHERE GrossChargeOffAmount > 0
  AND GrossChargeOffAmount < 1;

-- 47288
select count (*) as Rrowcount 
from [stg].[Loan7a_Clean]
where JobsSupported =0;

--1
SELECT MIN(JobsSupported) AS LowestRealRate
FROM stg.Loan7a_Clean
WHERE JobsSupported > 0;

--0
SELECT COUNT(*) AS TinyRateLoans
FROM stg.Loan7a_Clean
WHERE JobsSupported > 0
  AND JobsSupported < 1;
```
- Charge-off: 395,053 at $0 (normal, most loans aren't charged off). Lowest above 0 is $93.06. None between $0 and $1.
- Jobs: 47,288 at 0 (DQ-009, most likely "not reported"). Lowest above 0 is 1. The "between 0 and 1" test can't find anything in a whole-number column.

**Attempt 7 (9:09 AM): SBAGuaranteedApproval = 0** → **1 loan** (DQ-010).

### Lessons from this step
1. **GROUP BY on the same column defeats MIN/MAX.** Leave GROUP BY out to get one answer for the whole table.
2. **One SELECT** can hold many MIN/MAX, separated by commas. No ORDER BY for a one-row result. Name aliases after the column.
3. **Commas in SELECT, AND / OR in WHERE.**
4. **COUNT = how many. MIN = lowest value.** Pick the one that answers the question.
5. **COUNT(*) beats listing rows:** one number instead of a grid.
6. **MIN/MAX shows the range, not how many.** If an edge looks wrong, drill in with WHERE + COUNT(*).
7. **Ask "is this realistic?"** Would a bank lend at 0%? No, so it's suspect, so count it.
8. **Know the data type** before choosing a test.

**Finding (DQ-008):** loans with a term of 0 months.
- 18 loans have TermInMonths = 0. A loan can't last 0 months, so the term was probably not recorded. Fix not decided yet.
- Lowest term above zero is 1 month.
- I also ran `WHERE TermInMonths > 0 AND TermInMonths < 1` and got 0. That test can never find anything, because TermInMonths is a **whole number** (INT): there is nothing between 0 and 1. **Lesson:** know the column's data type before choosing a test. The "between 0 and 1" test made sense for the interest rate (a decimal), not for the term.

**Finding (DQ-009):** loans with 0 jobs supported.
- 47,288 loans (about 11.7%) have JobsSupported = 0. Lowest value above zero is 1 job.
- My reasoning: a real business loan almost always supports some jobs, so 0 most likely means **"not reported"** (a missing value disguised as zero).
- Likely fix (not yet approved): treat 0 as NULL so averages skip it.
- **Interview line:** "47,288 loans showed 0 jobs. A real business loan almost always supports some jobs, so I treated those zeros as missing data, not real values, so they wouldn't pull the averages down."
- A "between 0 and 1" check returned 0, same lesson as the term: JobsSupported is a whole number.

**GrossChargeOffAmount:** 395,053 loans have $0. That's **normal**: most loans are never charged off, so they have no loss. Not a data problem. Lowest value above zero is $93.06, which is believable for a small charge-off.
- **Parked for the cross-column step:** ChargeOffDate is NULL for 395,052 loans, but the amount is $0 for 395,053. That's 1 loan where the date and the amount disagree (a charge-off date with $0 loss, or the other way round). I'll find it in the cross-column checks.

**Finding (DQ-010):** 1 loan has SBAGuaranteedApproval = $0. A 7(a) loan should carry an SBA guarantee, so this one loan looks wrong. Fix not decided yet.

**Step 13 summary (done):**
| Column | Finding | Log |
|---|---|---|
| InitialInterestRate | 146 loans under 1% (87 at 0%) | DQ-007 |
| TermInMonths | 18 loans with 0 months | DQ-008 |
| JobsSupported | 47,288 loans with 0 jobs, most likely "not reported" | DQ-009 |
| SBAGuaranteedApproval | 1 loan with $0 guarantee | DQ-010 |
| GrossChargeOffAmount | 395,053 at $0: normal | none |
| GrossApproval | 1,000 to 5,000,000: no issue found | none |

Parked for cross-column checks: 1 loan where ChargeOffDate and GrossChargeOffAmount disagree. Not drilled into: the 420-month maximum term.

**Files:** `sql/05_number_range_profiling.sql`.

**Interview questions to expect:**
- How do you check number columns?
- What does MIN/MAX tell you, and what doesn't it tell you?
- You see a 0% interest rate. What do you do next?
- Why would a query return 0 rows even though the data has a problem? (wrong test for the data type)
- Would you delete loans with a bad interest rate? (No: their $ still count. Fix only how the rate is used.)
- How would bad rates affect your DAX measures?
- What's the difference between a real 0 and a missing value shown as 0?

**Interview lines:**
- "MIN and MAX show me the range. If an edge value looks wrong, I filter for it to see how many rows have it and whether it's a real problem."
- "I checked whether each edge value was realistic. Would a bank lend at 0%? No, so I counted those loans and found 146 with rates under 1%, and logged them instead of letting them pull the average rate down."
- "My first MIN/MAX query used GROUP BY on the same column, which returned every row. I learned that GROUP BY splits the table into groups, so I removed it to get one answer for the whole table."

---

## Step 14: Date ranges (3 Dec 2026)

**What I did:** checked the earliest and latest date in each date column with MIN and MAX.

**My exact queries:**
```sql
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
```
**Feedback:** same as the number step: one SELECT with MIN and MAX is enough, and ORDER BY isn't needed for a one-row result. Corrected version: `sql/06_date_range_profiling.sql`.

**Result:**
| Column | Earliest | Latest | Verdict |
|---|---|---|---|
| ApprovalDate | 2019-10-01 | 2026-09-30 | Clean |
| FirstDisbursementDate | 1996-10-04 | 2027-04-05 | **Suspect at both ends**: 1 future loan (DQ-011); 8 loans before 2019-10-01 (DQ-012) |

**Why it's clean:** the US federal (and SBA) fiscal year runs **1 October to 30 September**. FY2020 starts 1 Oct 2019 and FY2026 ends 30 Sep 2026. So the approval dates cover **exactly FY2020 to FY2026**: nothing missing at either end, nothing outside the period, no future dates. This also matches the file name, "FY2020-Present".

**FirstDisbursementDate (the date the money was first paid out):** my exact queries:
```sql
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
```
- **I spotted it myself: "it said 2027?"** The latest payout date is **5 Apr 2027**, which is in the **future** (today is 3 Dec 2026). Money can't have been paid out on a date that hasn't happened yet.
- The earliest payout date is **4 Oct 1996**. That's **23 years before the earliest approval** (1 Oct 2019). A loan can't be paid out before it's approved.
- **Next:** count how many loans sit at each end: `> '2026-12-03'` (future) and `< '2019-10-01'` (before any approval).

**Future payouts: my exact query:**
```sql
select 

FirstDisbursementDate, count (*) as MinDate
from [stg].[Loan7a_Clean]
where FirstDisbursementDate > '2026-12-03'
group by FirstDisbursementDate
order by MinDate DESC;
```
- Result: **1 loan**, dated **2027-04-05**. Likely a typo. Logged as **DQ-011**. Screenshot: `screenshots/06-date-profiling/01-future-disbursement-1-loan.png`.
- Feedback: grouping by the date is a good choice here: it shows **which** dates and **how many** in one result. (Here GROUP BY is right, because I want one row per date, not one answer for the whole table.) The alias should say what it counts: `LoanCount`, not `MinDate`.

**Payouts before 2019-10-01:** same grouped query with `< '2019-10-01'`. Result: **8 dates**, all before the earliest approval:

| FirstDisbursementDate |
|---|
| 1996-10-04 |
| 2003-03-23 |
| 2004-05-01 |
| 2012-12-18 |
| 2013-12-22 |
| 2017-09-11 |
| 2018-08-07 |
| 2018-08-14 |

- Each date has a count of **1**, so **8 loans** in total (confirmed).
- A loan **can't be paid out before it's approved**, so these are errors. Logged as **DQ-012**. Fix not decided yet.

**PaidInFullDate and ChargeOffDate: my exact queries:**
```sql
--2026-08-31

select 

      Max (PaidInFullDate ) as MaxDate 
	  from [stg].[Loan7a_Clean]
	  order by MaxDate DESC;

	 ---2019-12-31

	  select 

      Min( PaidInFullDate) as MinDate 
	  from [stg].[Loan7a_Clean]
	  order by MinDate DESC;

	  --------------------------------------------------------------------------------------

	  --2026-10-01

	  select 

      Max ( ChargeOffDate) as MaxDate 
	  from [stg].[Loan7a_Clean]
	  order by MaxDate DESC;

	 --- 2020-07-06

	  select 

      Min( ChargeOffDate) as MinDate 
	  from [stg].[Loan7a_Clean]
	  order by MinDate DESC;
```
- Both are **clean**: no dates in the future and none before 1 Oct 2019.
- It makes sense that the earliest charge-off (Jul 2020) is later than the earliest payoff (Dec 2019): a loan usually takes months to go bad.

**Step 14 summary (done):**
| Column | Earliest | Latest | Verdict |
|---|---|---|---|
| ApprovalDate | 2019-10-01 | 2026-09-30 | Clean (exactly FY2020 to FY2026) |
| FirstDisbursementDate | 1996-10-04 | 2027-04-05 | 1 future date (DQ-011), 8 before any approval (DQ-012) |
| PaidInFullDate | 2019-12-31 | 2026-08-31 | Clean |
| ChargeOffDate | 2020-07-06 | 2026-10-01 | Clean |

**Method learned: give a business answer in 3 parts**
1. **The number:** what I found.
2. **What it means:** why it matters in business terms.
3. **So what:** the action.

Example: "**8 loans** show a payout before approval, **which is impossible**, **so those dates are errors we need to fix.**"

**Files:** `sql/06_date_range_profiling.sql`.

**Interview questions to expect:**
- How do you check date columns?
- What is a fiscal year, and when does the SBA's start?
- How did you know the date range was complete?
- What date problems would you look for? (outside the period, in the future, in the wrong order)
- You found a payout date in 2027. What did you do next?
- Tell me about a data problem you found, and what it meant for the business. (Answer in 3 parts: number, meaning, action.)

**Interview line:** "Approval dates ran exactly from 1 Oct 2019 to 30 Sep 2026, which matches the SBA fiscal years FY2020 to FY2026, so the date range was complete and valid."

---

## Step 15: Cross-column checks (3 Dec 2026)

**What it means:** two columns on the **same loan** must agree with each other. Like a receipt: the total can't be smaller than one of the items on it.

**How I check it:** write a WHERE that describes the impossible case, then COUNT(*). 0 means clean.

**Check 1: the SBA guarantee can't be bigger than the loan.**
```sql
SELECT COUNT(*) AS GuaranteeBiggerThanLoan
FROM stg.Loan7a_Clean
WHERE SBAGuaranteedApproval > GrossApproval;
```
- Result: **0**. Clean.
- Business answer: "No loan has an SBA guarantee bigger than the loan, so the two money columns agree."

**Why these checks matter:** each loan tells a story **in order**: approved → paid out → paid back or went bad. If the order is broken, the dashboard shows wrong numbers, like a **negative** "days from approval to payoff", or losses that go missing.

**Checks 2 to 4: my exact queries (results as comments):**
```sql
---0
	  SELECT COUNT(*) AS GuaranteeBiggerThanLoan
FROM stg.Loan7a_Clean
WHERE SBAGuaranteedApproval > GrossApproval;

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
```

| Check | Rule (the impossible case) | Loans | Verdict |
|---|---|---|---|
| 1 | Guarantee bigger than the loan | 0 | Clean |
| 2 | Paid in full **before** approved | **2** | Problem: DQ-013 |
| 3 | Paid out **before** approved | **44** | Problem: DQ-014 |
| 4 | Charged off **before** approved | 0 | Clean |
| 5 | Charge-off **bigger** than the loan | 430 | Open: DQ-015 |
| 6 | Status CHGOFF, **no** charge-off date | 11 | Problem: DQ-016 |

**About the 44:** DQ-012 already found 8 loans paid out before 1 Oct 2019, the earliest approval date. Those 8 must also be paid out before their own approval, so they are **inside** the 44. **Total = 44 loans (8 already known + 36 new).** Don't add 8 + 44.

**Feedback:**
- The alias `coulmnsnumber` doesn't say what it counts. Name it after the rule: `PaidBeforeApproved`, `DisbursedBeforeApproved`, `ChargedOffBeforeApproved`.
- The `\` at the end of the last query is a stray character; remove it.

**Checks 5 and 6:**
```sql
-- Check 5: charge-off bigger than the loan
SELECT COUNT(*) AS ChargeOffBiggerThanLoan
FROM stg.Loan7a_Clean
WHERE GrossChargeOffAmount > GrossApproval;

-- Check 6: status says charged off, but no charge-off date
SELECT COUNT(*) AS ChgOffNoDate
FROM stg.Loan7a_Clean
WHERE LoanStatus = 'CHGOFF'
  AND ChargeOffDate IS NULL;
```
| Check | Rule | Loans | Verdict |
|---|---|---|---|
| 5 | Charge-off amount bigger than the loan | **430** | Open: DQ-015. Often 1.5x to 2.5x the loan, biggest about 2x on $1.075M. Can't prove it's wrong (loan may have been increased later). Leaning keep and flag. |
| 6 | Status CHGOFF but ChargeOffDate is NULL | **11** | Problem: DQ-016. Same 11 loans I parked from the 2 Dec NULL-by-status check. With no date, they drop out of "charge-offs per year". |

**Lesson: `IS NULL`, not `= NULL`.** NULL means "unknown", so `= NULL` is never true and returns 0 rows. Always write `IS NULL` / `IS NOT NULL`.

**DQ-015 drill-in: how big is the difference?**
```sql
SELECT GrossApproval,
       GrossChargeOffAmount,
       GrossChargeOffAmount - GrossApproval AS Difference
FROM stg.Loan7a_Clean
WHERE GrossChargeOffAmount > GrossApproval
ORDER BY Difference DESC;
```
- Result: **430 rows**. Screenshot: `screenshots/07-cross-column/01-chargeoff-bigger-than-loan-430.png`.
- Biggest: approved **$1,075,000**, charged off **$2,088,401.18** (difference $1,013,401.18, about **2x**).
- Another: approved $50,000, charged off $188,558.33 (about **3.8x**).
- Many are about **1.5x to 2.5x** the approved amount.
- **What it means:** more than interest and fees alone would explain, but not obviously impossible. One possible reason: GrossApproval is the amount **at approval**, and a loan can be increased later. This data can't prove they're wrong.

**Principle learned: if you can't prove a value is wrong, keep it and flag it.** Don't delete it or change it. Flag it so reports can show or exclude it on purpose, and ask the business.

**Decision (D-009, proposed by my manager, I agreed):** keep the 430 loans **unchanged** and **flag** them. At the fact-table stage, add a flag column such as `IsChargeOffAboveLoan` (1 = charge-off bigger than the loan), so reports can show or exclude them on purpose.
- Simple way to explain it: "If I lend a friend $50 and my notebook says I lost $188, I don't cross it out. I put a **?** next to it and ask."

**Step 15 summary (done):**
| Check | Loans | Result |
|---|---|---|
| Guarantee > loan | 0 | Clean |
| Paid in full before approved | 2 | DQ-013 |
| Paid out before approved | 44 (8 already in DQ-012 + 36 new) | DQ-014 |
| Charged off before approved | 0 | Clean |
| Charge-off > loan | 430 | DQ-015: keep and flag (D-009) |
| CHGOFF with no charge-off date | 11 | DQ-016 |

Carried over (not yet checked): the 1 loan where ChargeOffDate and GrossChargeOffAmount disagree (from Step 13).

**Files:** `sql/07_cross_column_checks.sql`.

**Interview questions to expect:**
- What is a cross-column check? Give an example.
- How do you write a query to find rows that break a business rule?
- What does a result of 0 tell you?
- Why do the dates on one loan need to be in order? What would break on the dashboard?
- Two checks overlap (8 and 44). How do you avoid counting the same loan twice?
- Can a charge-off be bigger than the loan? (Maybe: interest and fees. Check before calling it an error.)
- Why IS NULL and not = NULL?
- You find a value that looks wrong but you can't prove it. What do you do? (Keep it, flag it, ask the business.)

**Interview lines:**
- "I wrote each business rule as a WHERE clause for the impossible case and counted the rows. For example, no loan had an SBA guarantee bigger than the loan itself, so the two money columns agreed."
- "I ran cross-column checks to make sure each loan's data told a logical story, like no payoff before approval, because broken records would give wrong numbers like negative durations or missing losses."

---

## Step 16: Text / ID formats (3 Dec 2026)

**What I did:** checked that ZIP codes have the right format. A US ZIP code is **5 characters**, so I counted the ones that aren't.
```sql
SELECT COUNT(*) AS BorrZipNot5
FROM stg.Loan7a_Clean
WHERE LEN(BorrZip) <> 5;

SELECT COUNT(*) AS BankZipNot5
FROM stg.Loan7a_Clean
WHERE LEN(BankZip) <> 5;
```
- Result: **0** for both. Clean. (The table has no ProjectZip column.)
- Why ZIP is text, not a number: it's an ID, and as a number 02134 would lose its leading zero (see Step 7).

**Files:** `sql/08_text_id_format_checks.sql`.

**Interview questions to expect:**
- How do you check an ID or code column?
- Why keep ZIP codes as text?

**Interview line:** "I checked ID columns by format: every borrower and bank ZIP code was exactly 5 characters, so the codes were clean and would join correctly."

---

## Profiling complete (3 Dec 2026)

All profiling steps are done: duplicates, NULLs, categories, numbers, dates, cross-column checks and text/ID formats. This is the list of findings to fix in the next step.

| ID | Finding | Loans | Status |
|---|---|---|---|
| DQ-001 | Exact duplicate rows | 401 removed | **Resolved** |
| DQ-002 | NULLs in 7 columns (BankNCUANumber, FranchiseCode, FranchiseName, FirstDisbursementDate, PaidInFullDate, ChargeOffDate, SoldSecMrktInd) | See Step 11 | Open: classify each column |
| DQ-003 | BusinessType is NULL | 45 | **Decided**: keep, label "Unknown" |
| DQ-004 | BusinessAge NULL / FixedorVariableInterestInd NULL | 192 / 2 | **Decided**: keep NULL, "Unknown" member (D-018) |
| DQ-005 | DC, PR, VI, GU need a region for RLS | 4,424 | Open: map at star schema step |
| DQ-006 | LoanStatus "P I F" has spaces inside | All PIF loans | **Fix planned**: Replace Values to "PIF" |
| DQ-007 | Interest rate 0% or under 1% | 146 | **Fixed**: set to NULL (D-011) |
| DQ-008 | Term of 0 months | 18 | **Fixed**: set to NULL (D-012) |
| DQ-009 | 0 jobs supported (likely "not reported") | 47,288 | **Fixed**: set to NULL (D-010) |
| DQ-010 | SBA guarantee of $0 | 1 | **Fixed**: set to NULL (D-013) |
| DQ-011 | Payout date in the future (2027-04-05) | 1 | **Fixed**: date set to NULL (D-014) |
| DQ-012 | Payout before 1 Oct 2019 (before any approval) | 8 | **Fixed** via DQ-014 (D-014) |
| DQ-013 | Paid in full before approved | 2 | **Fixed**: date set to NULL (D-015) |
| DQ-014 | Paid out before approved (includes DQ-012's 8) | 44 | **Fixed**: date set to NULL (D-014) |
| DQ-015 | Charge-off bigger than the loan | 430 | **Decided**: keep and flag (D-009) |
| DQ-016 | Status CHGOFF but no charge-off date | 11 | **Decided**: keep and flag (D-016) |
| DQ-017 | ChargeOffDate and GrossChargeOffAmount disagree (date NULL 395,052 vs amount $0 395,053) | 1 | **Decided**: keep and flag (D-017) |

**Next step: decide the fix for each open finding,** get approval, and record it in the decision log.

**Interview line:** "I profiled the whole table in a fixed order and logged 16 findings, each with a row count, impact and decision, before building anything. That way every fix was deliberate and approved."

---

## Step 17: Deciding and applying fixes (3 Dec 2026)

For each open finding: list the options, pick one with a reason, apply it in SQL, check the result, and record it in the decision log. All fixes are saved in `sql/09_apply_fixes.sql`.

**Safety rules for changing data:**
1. **Check first:** run `SELECT COUNT(*)` with the same WHERE, and confirm the number.
2. **Never run UPDATE (or DELETE) without a WHERE.** Without one, it changes every row in the table.
3. After the UPDATE, check "(N rows affected)" matches step 1, then run the check again (it should be 0).

### Fix 1: DQ-009, 0 jobs supported (47,288 loans)
| Option | What happens | Verdict |
|---|---|---|
| A. Delete the loans | Lose 47,288 real loans and all their money | No |
| **B. Set 0 to NULL** | NULL means "unknown"; averages skip it | **Chosen** |
| C. Leave as 0 | Average jobs and "jobs per $1M" get dragged down | No |

```sql
SELECT COUNT(*) FROM stg.Loan7a_Clean WHERE JobsSupported = 0;   -- check first

UPDATE stg.Loan7a_Clean
SET JobsSupported = NULL
WHERE JobsSupported = 0;
```
- Status: **applied and confirmed**. SQL said **(47288 rows affected)** at 04:27 on 3 Dec 2026, exactly the 47,288 the check found.
- Decision: **D-010**.

### Fix 2: DQ-007, interest rate 0% or under 1% (146 loans)
| Option | What happens | Verdict |
|---|---|---|
| A. Delete the loans | Lose 146 real loans and their money | No |
| **B. Set the rate to NULL** | The rate was most likely not recorded; NULL = unknown, so average rate skips it | **Chosen** |
| C. Leave as is | Average interest rate gets dragged down | No |

```sql
SELECT COUNT(*) FROM stg.Loan7a_Clean WHERE InitialInterestRate < 1;   -- check first: 146

UPDATE stg.Loan7a_Clean
SET InitialInterestRate = NULL
WHERE InitialInterestRate < 1;
```
- `< 1` covers both groups: the 87 at exactly 0% and the 59 between 0% and 1%.
- Status: **applied**. Expected 146 rows affected; **row count not confirmed yet**.
- Decision: **D-011**.

### Fix 3: DQ-008, term of 0 months (18 loans)
- Same reasoning as Fixes 1 and 2: a 0-month loan isn't possible, so the term was most likely not recorded. Deleting loses real loans and their money; leaving 0 drags the average term down. **Set to NULL.**

```sql
SELECT COUNT(*) FROM stg.Loan7a_Clean WHERE TermInMonths = 0;   -- check first: 18

UPDATE stg.Loan7a_Clean
SET TermInMonths = NULL
WHERE TermInMonths = 0;
```
- Status: **applied**. Expected 18 rows affected; **row count not confirmed yet**.
- Decision: **D-012**.

### Fixes 4 to 6: same rule, keep the loan, set the impossible value to unknown
The money on these loans is real, so I keep every loan and only set the impossible value to NULL.

```sql
-- Fix 4: DQ-010, $0 SBA guarantee                      expected: 1
UPDATE stg.Loan7a_Clean
SET SBAGuaranteedApproval = NULL
WHERE SBAGuaranteedApproval = 0;

-- Fix 5: DQ-011 + DQ-014 (includes DQ-012)            expected: 45
UPDATE stg.Loan7a_Clean
SET FirstDisbursementDate = NULL
WHERE FirstDisbursementDate < ApprovalDate
   OR FirstDisbursementDate > '2026-12-03';

-- Fix 6: DQ-013, paid in full before approved          expected: 2
UPDATE stg.Loan7a_Clean
SET PaidInFullDate = NULL
WHERE PaidInFullDate < ApprovalDate;
```
- **Fix 5 handles two problems in one UPDATE.** `OR` means **either** condition: paid out before approval (44 loans, including the 8 from before 2019) **or** a future date (1 loan). 44 + 1 = **45**.
- Decisions: **D-013**, **D-014**, **D-015**.
- Status: **applied**. Row counts for Fixes 2 to 6 **not confirmed yet** (expected 146, 18, 1, 45, 2).

**Lesson: OR = either condition is true. AND = both must be true.**

### Decisions with no SQL change
| Finding | Loans | Decision | Log |
|---|---|---|---|
| DQ-016: status CHGOFF, no charge-off date | 11 | Keep and flag. We can't invent a date. | D-016 |
| DQ-017: charge-off date and amount disagree | 1 | Keep and flag. | D-017 |
| DQ-015: charge-off bigger than the loan | 430 | Keep and flag (already decided). | D-009 |
| DQ-003 / DQ-004: BusinessType, BusinessAge, FixedorVariableInterestInd NULL | 45 / 192 / 2 | Keep NULL; map to an "Unknown" member (key -1) in the dimension. | D-007, D-018 |
| DQ-006: "P I F" | All PIF loans | Replace Values to "PIF" in Power Query. | D-008 |
| DQ-005: DC, PR, VI, GU | 4,424 | Map to a region when building the RLS tables. | Star schema step |
| DQ-002: SoldSecMrktInd NULL | 281,605 | Meaning still undecided. Raise at the star schema step. | Open |

**All SQL fixes are done.** Row counts for Fixes 2 to 6 are still to confirm (expected 146, 18, 1, 45, 2).

**Interview questions to expect:**
- How did you decide how to fix each problem?
- Why NULL instead of 0 or deleting?
- How do you make sure an UPDATE doesn't change the wrong rows?
- What's the difference between AND and OR in a WHERE?
- Why set a bad date to NULL instead of guessing the right one?

**Interview line:** "47,288 loans showed 0 jobs, which really meant 'not reported'. I didn't delete them because their money is real, and I didn't leave 0 because it would drag the average down. I set them to NULL, so averages skip them. Before the UPDATE I ran a COUNT with the same WHERE to confirm exactly which rows would change."

---

## Step 18: Clean-up before the star schema (3 Dec 2026)

**What I did:** dropped 8 old, **empty** dim and fact tables in the `dbo` schema from an earlier retail practice project: DimDate, DimProduct, DimStore, DimSupplier, FactInventory, FactPayment, FactReturns, FactSales. They had nothing to do with SBA, and would clash with the new star schema names.

**Problem:** my first try dropped the dims first and failed:
```
Msg 3726, Level 16, State 1, Line 1354
Could not drop object 'dbo.DimDate' because it is referenced by a FOREIGN KEY constraint.
```
**How I found the cause:** asked SQL Server which tables point to DimDate:
```sql
SELECT OBJECT_NAME(parent_object_id) AS TableThatPointsToIt
FROM sys.foreign_keys
WHERE referenced_object_id = OBJECT_ID('dbo.DimDate');
```
Result: **FactPayment** and **FactReturns**. Screenshot: `screenshots/08-cleanup/01-foreign-key-check-dimdate.png`.

**Fix:** drop the **facts first** (they hold the foreign keys), **then** the dims, using `DROP TABLE IF EXISTS`. Script: `sql/10_drop_old_tables.sql`.

**Lesson:** a foreign key protects the link from fact to dimension. You can't delete a dimension while a fact still points to it. **Drop facts first; create dims first.**

**Interview questions to expect:**
- What is a foreign key, and why does it matter in a star schema?
- You get "referenced by a FOREIGN KEY constraint". What do you do?
- In what order do you create and drop dims and facts?

**Interview line:** "A foreign key stops you from deleting a dimension while a fact table still points to it, so you drop facts first and create dims first."

---

## Step 19: Star schema design and build (3 Dec 2026)

**Grain (decided first):** **one row per SBA 7(a) loan** (403,243 rows in FactLoan).
- Why: every measure (loan amount, guarantee, charge-off) belongs to a single loan.

**The star (schema `dw`): 6 dimensions around 1 fact.**
| # | Table | Type | One row per | What it holds |
|---|---|---|---|---|
| 1 | DimDate | Dimension | day (1 Jan 2019 to 31 Dec 2027, 3,287 rows) | Calendar year/quarter/month, day name, weekend flag, **SBA fiscal year (Oct-Sep)** |
| 2 | DimLoanStatus | Dimension | status code (5 + Unknown) | Loan status ("P I F" stays as-is, fixed in Power Query) |
| 3 | DimState | Dimension | borrower state (54 + Unknown) | State name, **Region** (for RLS), Division, IsTerritory |
| 4 | DimIndustry | Dimension | NAICS code | NAICS description, 2-digit sector code and name |
| 5 | DimBank | Dimension | lender branch (LocationID) | Bank name, FDIC/NCUA number, address |
| 6 | DimBusiness | Dimension | business type + age mix | BusinessType, BusinessAge (NULL -> "Unknown") |
| 7 | FactLoan | Fact | loan | 4 date keys + 5 dim keys, 6 small codes, 6 measures, 3 flags |

**Script:** `sql/11_create_star_schema.sql`, one file, safe to re-run (F5 runs it all).

**How the script works, step by step:**
1. **Part 0: drop old tables:** fact first, then dims, with `DROP TABLE IF EXISTS` (lesson from Step 18).
2. **Create and load each dim** (dims first, because the fact points to them).
3. **Create FactLoan** with a **foreign key** to every dim, then load it.
4. **Checks** at the end (Part 8).

**Key ideas used:**
- **Surrogate key** (`...Key INT IDENTITY(1,1)`): made-up number SQL Server fills in (1, 2, 3...). The fact stores this small number instead of the text.
- **Unknown member (key -1):** every dim except DimDate has a row -1 = "Unknown". `SET IDENTITY_INSERT ... ON` lets me type -1 myself. A loan with a NULL or unmatched value points to -1, so **no loan is lost from totals** (D-007, D-018).
- **LEFT JOIN + ISNULL(key, -1)** when loading the fact. An INNER JOIN would silently drop any loan with no match.
- **GROUP BY + MAX** for DimBank and DimIndustry: guarantees one row per key. If a dim had two rows for one key, the join would double those loans (D-023).
- **Same ISNULL rule on both sides** for DimBusiness: the dim stores 'Unknown' for NULL, and the fact join uses `ISNULL(c.BusinessType, 'Unknown')`, so they match.
- **DateKey = YYYYMMDD integer** (`CONVERT(INT, CONVERT(CHAR(8), date, 112))`), e.g. 20261203.
- **Fiscal year trick:** SBA FY runs Oct-Sep. Add 3 months, take the year: 1 Oct 2019 + 3 months = 1 Jan 2020 -> FY2020.
- **Recursive CTE** builds the dates: start on 1 Jan 2019, keep adding 1 day. `OPTION (MAXRECURSION 0)` lifts the default 100-loop limit.
- **Role-playing date:** one DimDate used for 4 dates (approval, payout, paid in full, charge-off). In Power BI one relationship is active, the others are switched on with `USERELATIONSHIP`.
- **Optional dates stay NULL** (D-020): NULL PaidInFullDate means "not paid off yet". No fake date row, because Power BI's date table must be gap-free.
- **Region for RLS** (D-021): DC, PR, VI -> South; GU -> West; IsTerritory flag. Closes DQ-005.
- **Flags, not deletes** (D-022): IsChargeOffAboveLoan (430), IsChargeOffNoDate (11), IsChargeOffDateNoAmount (1).
- **Degenerate columns:** small codes (ProcessingMethod, FixedorVariableInterestInd, RevolverStatus, CollateralInd, SoldSecMrktInd, ApprovalFY) stay on the fact; labels are done in Power Query.

**What I ran (3 Dec, ~5:30 AM CST):** `sql/11b_star_schema_create_and_load_only.sql`, a copy of `11_create_star_schema.sql` with the comments and check queries removed (create + load only). **Result: all tables created.** The Part 8 checks were run on 4 Dec (results below).

**Explanations from tonight (in simple words):**
- **Why DimState rows are typed by hand:** the data only has state codes (TX, CA...). It has no state names or regions. I need **Region** for RLS (regional managers see only their region) and for regional analysis, so I typed the 54 states with their region myself.
- **Why a CTE for DimDate:** the loan data doesn't have a row for every day. A recursive CTE makes every day from 2019 to 2027: start on day 1 and keep adding 1 day.
- **Why CASE:** CASE turns a rule into a value. I used it for labels (NAICS 2-digit code to sector name) and for the 1/0 flags (e.g. charge-off bigger than the loan = 1).
- **Why LEFT JOIN + ISNULL(key, -1):** the LEFT JOIN keeps every loan. If a loan has no match in a dim, ISNULL gives it key -1 (Unknown), so no loan is lost from the totals.
- **Why one fact table:** there is one business event (a loan being approved) at one grain (one row per loan). All the measures belong to that same loan, so one fact is enough.

**Checks (Part 8) and what I expect:**
| Check | Expected | Result |
|---|---|---|
| 8a. Rows per table | DimDate 3,287; DimLoanStatus 6; DimState 55; FactLoan 403,243 | pending |
| 8b. Fact vs source, loans and $ | 403,243 = 403,243, $ equal | **FactLoan = 403,243 ✓** (4 Dec) |
| 8c. NULL required keys | all 0 | pending |
| 8d. Loans on Unknown (-1) | State 0; Business = loans with both type and age NULL | pending |
| 8e. Flags | 430 / 11 / 1 | **430 / 11 / 1 ✓** (4 Dec) |
| 8f. Empty optional dates match source NULLs | each pair equal | pending |
| 8g. Loans by Region | 4 regions, no Unknown | pending |

**Validation result (4 Dec):** FactLoan has **403,243 rows**, the same as the clean source, so no loan was lost or doubled. Flags: **IsChargeOffAboveLoan 430, IsChargeOffNoDate 11, IsChargeOffDateNoAmount 1**, all exactly what profiling found. Screenshot: `screenshots/09-star-schema/01-factloan-validation.png`.

**Question I asked: should I change the -1 "Unknown" rows to NULL?** **No, keep them.**
- Real-life story: a shop sorts receipts into boxes by product. A receipt with no product name goes in a box labelled "Unknown". If you throw that box away, the day's total is wrong.
- The -1 row is that box. A loan with a blank business type points to -1, so it still counts in totals, and the report shows "Unknown" instead of a blank.
- If the fact key were NULL instead, Power BI shows a "(Blank)" group and some visuals or filters can leave those loans out.
- The -1 is never a real value: real keys start at 1, so it can't clash.

**Interview line:** "I kept a -1 Unknown row in every dimension instead of NULL keys, so loans with missing values still count in totals and show up clearly labelled as Unknown."

**Interview questions to expect:**
- What is the grain of your fact table, and why?
- What's a surrogate key, and why not just use the status code?
- Why build dimensions before the fact table? Why drop the fact first?
- What is an Unknown member, and why -1?
- Why LEFT JOIN and not INNER JOIN when loading the fact?
- How did you make sure the fact table didn't gain or lose rows?
- What is a role-playing dimension?
- Why can some date keys be NULL?
- How did you handle Puerto Rico, Guam and DC for security?
- What is a degenerate dimension?
- Why flag questionable loans instead of deleting them?

**Interview line:** "I built a star schema with one fact table at the grain of one row per loan and six dimensions. Every dimension has an Unknown member with key -1, and I load the fact with LEFT JOINs, so no loan is ever lost. I proved it by checking that the fact has the same 403,243 loans and the same dollar total as the source."

---

## Step 20: Power BI: load + Power Query cleanup (4 Dec 2026)

**What I did:** loaded the star schema from SQL Server into Power BI Desktop, then made the text readable in Power Query.

**Problem 1: out of memory on the first load.**
- I had added the tables 3 times in the Navigator, so Power BI tried to load everything 3 times.
- The relationship columns (see below) made it heavier.
- **Fix:** removed the extra copies. Loaded **FactLoan with a SQL statement** (`SELECT * FROM dw.FactLoan`) and the **dims through the Navigator**. Renamed the queries to `FactLoan`, `DimDate`, etc. (no `dw.` in front).

**Problem 2: strange "Table" / "Value" columns.**
- These are **relationship columns**. Power Query creates them from the foreign keys I built in SQL. They let you click through to the linked table.
- They are display only and are **not loaded** into the model, so I left them alone.

**Things I noticed:**
- SQL **BIT** columns show as **TRUE/FALSE** in Power Query.
- **Rule: never change the type of a key.** DateKey stays a Whole Number (20261203). For showing dates in visuals I use **FullDate**.

**Cleanup per table:**
| Table | What I changed | Why |
|---|---|---|
| DimLoanStatus | Added a conditional column **LoanStatusName** (type Text): P I F → Paid in Full, CANCLD → Cancelled, COMMIT → Committed, EXEMPT → Exempt, CHGOFF → Charged Off, else → Unknown | Managers read "Paid in Full", not "P I F". Simple label fix belongs in Power Query (D-008). Fixes DQ-006. |
| DimBusiness | Capitalize Each Word on BusinessType and BusinessAge, then Replace Values "Unanswered" → "Unknown" | "Unanswered" and "Unknown" both mean the age isn't known. Two labels would split one group into two in the totals (D-024). |
| DimBank | Capitalize Each Word on BankName, BankStreet, BankCity. BankState and other codes stay in CAPS | Names read better. Trade-off: acronyms become "Fcu", "Cnb" (accepted). |
| DimIndustry | Capitalize Each Word on NaicsDescription | Readable in visuals. |
| FactLoan | The 3 flags changed to **Whole Number** | TRUE/FALSE can't be added up. As 1/0, DAX `SUM` gives 430 / 11 / 1. |

**Rule I followed:** readable text gets **Capitalize Each Word**; **codes, keys and IDs are never touched** (D-025).

**Result:** after Close & Apply, FactLoan has **403,243 rows**, confirmed. Nothing lost on the way into Power BI.

**Manager question: "What are these Unknown rows?"**
- Answer: they are **real loans with one missing detail** (e.g. no business type). The loan and its money are real, so I kept them. Without them the totals would be too low.

**Interview questions to expect:**
- Your first load ran out of memory. What did you do?
- What are the Table/Value columns in Power Query?
- Why did you change the flags to Whole Number?
- Why did you merge "Unanswered" into "Unknown"?
- Which columns do you change in Power Query, and which do you never touch?
- What are the Unknown rows in your report?

**Interview line:** "When the first load ran out of memory, I found I had added the tables three times. I loaded the fact table with a SQL statement and the dimensions through the Navigator, then cleaned only the labels in Power Query, never the keys. FactLoan still had all 403,243 loans after loading."

---

## Step 21: Power BI model + first DAX measures (7 Dec 2026)

**What I did:** connected the tables in Model view, set up the date table, tidied the columns, then wrote my first two DAX measures and checked them against SQL.

### 1. Relationships (Model view)
- I linked **FactLoan** to all 6 dims: DimBusiness, DimState, DimIndustry, DimBank, DimLoanStatus, DimDate.
- Every link is **many-to-one** (many loans → one dim row) with **single** cross-filter direction (the dim filters the fact, not the other way).
- **Why:** this is the star schema. Single direction is simple, fast and avoids confusing filter loops.

### 2. Role-playing date dimension
- FactLoan has **4 dates**, so I drew **4 links** to DimDate[DateKey]:

| Fact column | Link | Used for |
|---|---|---|
| ApprovalDateKey | **Active** (solid line) | Default: loans by approval date |
| ChargeOffDateKey | Inactive (dotted) | Charge-offs by charge-off date |
| FirstDisbursementDateKey | Inactive (dotted) | Money paid out by disbursement date |
| PaidInFullDateKey | Inactive (dotted) | Loans paid off by payoff date |

- **Why:** Power BI allows only **one active link** between two tables. One DimDate "plays" 4 roles. The inactive links are switched on inside a measure with `USERELATIONSHIP`, e.g. charge-offs by charge-off year.
- **Real-life story:** one calendar on the wall, but you can read it for "day I got the loan" or "day I paid it off".

### 3. Key types
- All key columns stay **Whole Number**. **Why:** both sides of a relationship must have the same type.
- **YearMonth** (e.g. 201901) stays a number. **Why:** it's a month label, not a real date, and as a number it already sorts in the right order.

### 4. Date table
- DimDate[FullDate] changed from Date/time to **Date**.
- DimDate **marked as date table** on FullDate.
- **Why:** gives Power BI one official calendar for time intelligence (YTD, last year). It also removes the hidden auto date tables, so the model is smaller and faster.

### 5. Sort by column
- MonthName and MonthShort → sorted by **MonthNumber**. DayName → sorted by **DayOfWeekNumber**.
- **Why:** text sorts A to Z (April, August, December...). Sorting by the number gives Jan, Feb, Mar.
- **Mistake I made:** I first sorted a column by itself. That does nothing, because it's still sorting text alphabetically. You must sort by a **different, numeric** column.

### 6. Summarize by
- **Rule:** "Is it a total, a typical value, or just a label?" → **Sum / Average / None**.

| Setting | Columns | Why |
|---|---|---|
| None | Years, quarters, month numbers, YearMonth, ApprovalFY, all keys incl. LoanKey | Adding up years or IDs makes no sense (2020 + 2021 is not a number anyone wants) |
| Average | InitialInterestRate, TermInMonths | You want the typical rate or term, not the total |
| Sum | GrossApproval, GrossChargeOffAmount, SBAGuaranteedApproval, JobsSupported | These are amounts you add up |

### 7. Hid columns
- Hid every ***Key** column (fact and dims) and **ApprovalFY** (use DimDate[FiscalYear] instead).
- **Why:** report users should only see business-friendly fields. Slicing by a meaningless ID gives nonsense. Hiding does **not** delete: the relationships still work.

### 8. Measures table
- Created a table called **Measures** (could rename to `_Measures` so it sits at the top).
- **Why:** all measures in one place, easy to find, not mixed in with columns.

### 9. First DAX measures
```DAX
Total Approved = SUM('FactLoan'[GrossApproval])
Loan Count     = COUNTROWS('FactLoan')
```
- **Why COUNTROWS:** one row = one loan, so I just count rows. No column needed.
- **SQL comparison:** COUNTROWS is like `COUNT(*)`. Counting a column is like `COUNT(column)`, which **skips NULLs** and could undercount.

### 10. KPI cards
- Two cards: **Total Approved = $213.01bn**, **Loan Count = 403K**.

### 11. Reconciliation in SSMS
```sql
SELECT COUNT(*) AS LoanCount, SUM(GrossApproval) AS TotalApproved
FROM dw.FactLoan;
```
- Result: **403,243** loans and **213,009,293,318.00** dollars. **Matches Power BI exactly.**
- **Why:** before building any chart, prove the headline numbers are right. If the total is wrong, every breakdown is wrong.

### Business answer (number / meaning / so what)
- **Manager question:** "How big is the SBA 7(a) portfolio since FY2020?"
- **Number:** 403,243 loans worth $213.0bn (about $528k per loan on average).
- **Meaning:** this is the full portfolio, checked against the database.
- **So what:** it's the baseline. Every breakdown by state, industry, bank and risk must add back up to these two numbers.

### Interview questions to expect
- Why do you have 4 relationships between FactLoan and DimDate, and why are 3 dotted?
- What does USERELATIONSHIP do?
- Why mark a date table?
- Why sort MonthName by MonthNumber?
- How do you decide Sum, Average or None?
- Why hide key columns?
- Why COUNTROWS instead of COUNT?
- How do you know your numbers are right?

**Interview line:** "I built the headline KPIs, reconciled them to SQL, and used them as the baseline for every drill-down."

**Screenshots:** screenshots/10-data-model/ (to add: model view, KPI cards, SSMS check).

---

## Step 22: Charge-off rate measure + first chart (7 Dec 2026)

**Manager question:** "How much of the money we approved did we lose, and is it getting better or worse?"

### 1. Two new measures (I wrote them from hints)
```DAX
Total ChargeOff  = SUM('FactLoan'[GrossChargeOffAmount])
ChargeOff Rate % = DIVIDE([Total ChargeOff], [Total Approved])
```
- **Total ChargeOff = $1.10bn.** The money written off as lost.
- **ChargeOff Rate % = 0.52%.** Lost money divided by approved money.
- **Why DIVIDE and not "/":** DIVIDE is a safe divide. If the bottom number is 0 or blank, it returns blank instead of an error.
- **Why reuse [Total Approved]:** the measure is written once and reused, so if it ever changes, every measure that uses it changes too.
- **Formatting:** the card first showed **0.01**. That's the raw number (0.0052 rounded). I set the measure's format to **Percentage**, and it showed 0.52%. Lesson: format the measure itself, not just the visual.

### 2. Reconciliation in SSMS
```sql
SELECT SUM(GrossChargeOffAmount) AS TotalChargeOff,
       SUM(GrossChargeOffAmount) * 100.0 / NULLIF(SUM(GrossApproval), 0) AS ChargeOffRatePct
FROM dw.FactLoan;
```
- Result: **1,099,161,613.40** and **0.516015**. **Matches Power BI.**
- **Why 100.0 and not 100:** with whole numbers SQL does integer math and can cut off the decimals. 100.0 forces decimal math.
- **Why NULLIF:** it's SQL's safe divide. If the total is 0, NULLIF turns it into NULL, so you get NULL instead of a divide-by-zero error. Same job as DIVIDE in DAX.

### 3. First chart: ChargeOff Rate % by fiscal year
- Column chart, axis = **DimDate[FiscalYear]**, value = **ChargeOff Rate %**.

| Fiscal year | Charge-off rate (approx.) |
|---|---|
| FY2020 | ~1.0% (highest) |
| FY2021 | ~0.7% |
| FY2022 | ~1.0% (highest) |
| FY2023 | ~0.85% |
| FY2024 | ~0.25% |
| FY2025 / FY2026 | near 0% |

### 4. The insight: loan seasoning
- At first the chart looks like **recent loans are much safer**.
- **Real-life question that unlocked it:** "If you got a loan last month, have you had time to fail to pay it back yet?" **No.**
- So recent loans are not safer, they are just **younger**. A loan usually takes a few years before it goes bad. This is called **loan seasoning**.

### Business answer (number / meaning / so what)
- **Number:** 0.52% of approved dollars charged off overall ($1.10bn of $213bn). Older years ~0.7–1.0%; FY2024 onward near 0.
- **Meaning:** the low recent rate is because those loans are young, not because they are better.
- **So what:** don't report recent years as "better quality". Compare years at the **same loan age**, and keep watching the FY2023–24 loans as they get older.

### Interview questions to expect
- Why DIVIDE instead of the "/" sign?
- Why did your card show 0.01?
- How did you check the charge-off rate in SQL? Why 100.0 and NULLIF?
- Recent years have almost no charge-offs. Are those loans safer?
- What do you do if DAX doesn't match SQL?

**Interview line:** "Recent years looked low-risk, but I recognised that was loan seasoning. Newer loans simply hadn't had time to default, so I warned against reading the low rate as improved quality."

**Screenshots:** screenshots/10-data-model/ (to add: charge-off card, chart by fiscal year, SSMS check).

---

## Step 23: Average measures + year-over-year growth (7 Dec 2026)

**Manager questions:** "What does a typical loan look like?" and "Is our lending growing or shrinking each year?"

### 1. Three average measures (written from hints)
```DAX
Avg Loan Size     = AVERAGE('FactLoan'[GrossApproval])
Avg Interest Rate = AVERAGE('FactLoan'[InitialInterestRate])
Avg Term          = AVERAGE('FactLoan'[TermInMonths])
```
| Measure | Result | Note |
|---|---|---|
| Avg Loan Size | **≈ $528.24K** | Could also be `DIVIDE([Total Approved], [Loan Count])`: same answer, because every loan has an amount |
| Avg Interest Rate | **8.84** (= 8.84%) | Rates are stored as 7.5, not 0.075, so the measure is **not** formatted as Percentage (that would show 884%) |
| Avg Term | **138.17 months** (~11.5 years) | |

- **Why the cleaning matters here:** AVERAGE **skips blanks**. Because I set 0-month terms and sub-1% rates to NULL (Step 17), those fake values don't drag the averages down.
- **Reconciled in SQL:** `AVG()` on the same columns in `dw.FactLoan` gave the same numbers.

### 2. Prior year and YoY growth
```DAX
Total Approved PY = CALCULATE([Total Approved], SAMEPERIODLASTYEAR(DimDate[FullDate]))
YoY Growth %      = DIVIDE([Total Approved] - [Total Approved PY], [Total Approved PY])
```
- **CALCULATE** runs a measure with a changed filter. **SAMEPERIODLASTYEAR** shifts the dates back one year.
- It works because DimDate is **marked as a date table** (Step 21): time intelligence needs one gap-free calendar.
- **DIVIDE** again: FY2020 has no prior year, so YoY is blank, not an error.

### 3. The chart
- **Line and clustered column chart**, axis = DimDate[FiscalYear]. Bars = Total Approved and Total Approved PY. Line = YoY Growth % on its **own (secondary) axis**.
- **Why a second axis:** a % (like 0.62) next to billions is invisible on the same axis.
- **Visual filter "Total Approved is not blank":** DimDate runs to 2027, so FY2027 has no loans and showed **−100%**. Not a real drop, just an empty year, so it's filtered out.

| Fiscal year | Approved (approx.) | YoY |
|---|---|---|
| FY2020 | ~$22bn | (no prior year) |
| FY2021 | ~$36bn | **+62%** (COVID era) |
| FY2022 | ~$26bn | **−30%** |
| FY2023 | ~$27bn | small rise |
| FY2024 | ~$31bn | up |
| FY2025 | ~$37bn | **peak** |
| FY2026 | ~$32bn | **−13%** |

### Business answer (number / meaning / so what)
- **Number:** a typical loan is ~$528K at ~8.84% for ~11.5 years. Lending jumped 62% in FY2021, fell 30% in FY2022, grew to a FY2025 peak of ~$37bn, then fell 13% in FY2026.
- **Meaning:** a COVID-era spike, a fall back, steady growth, then the first drop in four years.
- **So what:** drill into the FY2026 drop by state, industry and bank to see where it came from.

### Interview questions to expect
- Why AVERAGE and not SUM for interest rate and term?
- Why isn't your average interest rate formatted as a percentage?
- How did cleaning 0 → NULL change your averages?
- How did you calculate year-over-year growth?
- Why did FY2027 show −100%, and how did you fix it?
- Why put YoY on a second axis?

**Interview line:** "I built a prior-year measure with CALCULATE and SAMEPERIODLASTYEAR on a marked date table, and YoY with DIVIDE. The chart showed a COVID-era jump, a FY2025 peak and a 13% drop in FY2026, which is the next thing I'd drill into by state, industry and bank."

**Screenshots:** screenshots/11-dax-yoy/01-yoy-combo-chart.png (finished version, Step 24).

---

## Step 24: Dashboard 1, part 1: Loan Portfolio Overview (7–8 Dec 2026)

**Manager questions:** "How much did we lend this year, and is it more or less than last year?", "Where does the money go?" and "Which states lose the most?"

**Click-by-click guide (every step, every formula, every mistake):** `docs/dashboard1-how-to.md`

**New habit (from today):** before every visual I do 3 steps:
1. **WHY:** what decision will the manager make with it?
2. **GUESS:** what do I expect to see?
3. **READ:** after building, say the number, the meaning, the so what.

*Why this habit:* I felt lost answering questions after building. If I know the question first, the chart is the answer, not a puzzle.

### 1. Finished the YoY combo chart
- YoY line formatted as **%** (it showed 0.62 before, now 62%).
- FY2027 removed with the visual filter **Total Approved is not blank** (D-036).
- Renamed the measure **YoY Growth % → Total Approved YoY %**, because now there are several YoY measures (D-041).

### 2. Charge-offs by the year they happened (USERELATIONSHIP)
```DAX
ChargeOff by ChargeOff Year =
CALCULATE([Total ChargeOff],
          USERELATIONSHIP(FactLoan[ChargeOffDateKey], DimDate[DateKey]))
```
- **What it does:** for this one measure, switch on the dotted ChargeOffDate link instead of the ApprovalDate link (role-playing date, Step 21).
- **What I saw:**
  - By **approval year** (Step 22): charge-offs **fall** over time.
  - By **charge-off year** (new): charge-offs **rise**, to about **$0.47bn in FY2026**.
- **Meaning:** loan seasoning (D-033). Loans don't go bad on day one; they go bad a few years later. So losses are *happening now* on older loans.
- **Real life:** if you lend money to a friend, they don't default on the day they borrow. It happens months or years later.
- **Screenshots:** screenshots/11-dax-yoy/01-yoy-combo-chart.png, 02-chargeoff-by-chargeoff-year.png

### 3. Top 10 states: approved vs charged off
| Rank | Total Approved | Total ChargeOff |
|---|---|---|
| 1 | California ~$29.5bn | **Texas ~$155M** |
| 2 | Texas ~$23bn | California ~$142M |
| 3 | Florida ~$17bn | Florida ~$127M |

- **Mistake I found myself:** I put **StateName** in the Top N "By value" box. Power BI ranked by the name, so I got the "top" alphabetical states (T, U, V, W). **Fix:** put the **measure** in By value.
- **Rule:** Top N "By value" = **the thing you rank by** (D-037).
- **Interesting:** California lends the most, but Texas loses the most.
- **Screenshot:** screenshots/11-dax-yoy/03-top10-states-approved-vs-chargeoff.png

### 4. Top 10 states by ChargeOff Rate %: the small-sample trap
| State | ChargeOff Rate % | Loans |
|---|---|---|
| Hawaii | 1.19% | ~1,000 |
| DC | 1.16% | 873 |
| Delaware | 0.75% | small |
| Florida | 0.74% | 30,211 |
| Texas | 0.67% | 30,967 |
| *Average (all)* | *0.52%* | *403,243* |

- **Trap:** Hawaii and DC look the riskiest, but they have very few loans. A few bad loans make the % jump.
- **Real life:** a player who scored 1 out of 1 shots has 100%. That doesn't make them better than a player who scored 700 out of 1,000.
- **Fix:** I put Loan Count next to the rate in a table, and added Loan Count to the **tooltip**.
- **Real risk = big AND above average** → **Florida and Texas** (D-038).
- **Screenshots:** screenshots/11-dax-yoy/04-top10-states-chargeoff-rate.png, 05-state-risk-table.png

### 5. Split the report into pages
- **Loan Portfolio Overview** (Dashboard 1) and **Credit Risk** (Dashboard 2). One page = one audience question. Risk charts (rate by state) move to Credit Risk (D-039).
- **Screenshot:** screenshots/12-dashboard1/01-first-layout.png

### 6. The map
- **Azure Map:** needs sign-in, not possible on the free licence.
- **Bubble Map:** worked once StateName was in **Location** (not Legend; Legend gives each state its own colour).
- **Final: Filled map** with **gradient fill** (fx → based on Total Approved, light = less, dark = more), **Auto zoom off**, zoomed to the US (D-040).
- **Tip:** set StateName **Data category = State or Province** so Power BI doesn't confuse a state with a city or country (e.g. "Georgia").
- **Screenshots:** screenshots/12-dashboard1/02-lending-map.png, 03-filled-map.png

### 7. Side panel
- Rectangle shape on the left, title **"SBA Loan Portfolio"**.
- **Page navigator** buttons: Portfolio Overview, Risk Analysis.
- 3 **dropdown slicers**: FiscalYear, Region (4 Census regions + Unknown), LoanStatusName.
- **Kept "Unknown" in Region:** those are real loans; hiding them makes totals not add up (same rule as D-019).
- **Screenshot:** screenshots/12-dashboard1/04-overview-with-panel.png

### 8. KPI cards with "vs Last Year"
Used **Card (new)** with a **reference label** under each number.

| Card | Helper measure (PY) | Comparison measure | Why % or difference? |
|---|---|---|---|
| Total Approved | Total Approved PY | Total Approved YoY % | Money: % change |
| Loan Count | Loan Count PY | Loan Count YoY % | Volume: % change |
| Avg Loan Size | Avg Loan Size PY | Avg Loan Size YoY % | Money: % change |
| Avg Interest Rate | Avg Interest Rate PY | Avg Interest Rate Change | Already a rate: difference (points) |
| Avg Term | Avg Term PY | Avg Term Change | Descriptive: difference (months) |

- **Pattern:** `PY = CALCULATE([measure], SAMEPERIODLASTYEAR(DimDate[FullDate]))`, `YoY % = DIVIDE([measure] − [PY], [PY])`, `Change = [measure] − [PY]`.
- **PY is a helper ingredient.** It's not shown on the card; it is used inside YoY % and Change.
- **Why % for money but difference for rate/term:** "9.48% is down 0.84 points" is clear. "Down 8.1%" of a rate confuses people (D-041).
- **Lesson:** a number alone says nothing. $32bn: good or bad? A card needs a **comparison** to show performance.
- **Screenshots:** screenshots/12-dashboard1/05-kpi-cards.png, 06-kpi-yoy-2026.png, 07-five-kpi-cards.png

### 9. The 0% trap and the year slicer
- **Trap:** with no year selected, every YoY showed **0%**. All years vs all years shifted back = the same total, so the change is 0.
- **Fix:** FiscalYear slicer = **Single select**, **2026 saved as default** (latest full fiscal year, ended Sep 2026) (D-042).
- Empty years 2027/2028 removed from the slicer with the visual filter **Total Approved is not blank**.
- **Screenshot:** screenshots/12-dashboard1/08-kpi-cards-2026.png

### 10. Edit interactions
- **Problem:** picking 2026 also cut the YoY trend chart down to one bar.
- **Fix:** Format → **Edit interactions** → on the year slicer, set the trend chart to **None (⊘)**. The chart always shows all years. Region, status and the map still filter it (D-043).
- **Real life:** a bank app. The boxes at the top show **this month**; the chart below shows **every month**.
- **Cross-filtering:** clicking a state on the map filters the whole page to that state.
- **Screenshot:** screenshots/12-dashboard1/09-edit-interactions-yoy-all-years.png

### Business answer: FY2026 (number / meaning / so what)
| KPI | FY2026 | vs FY2025 |
|---|---|---|
| Total Approved | **$32.41bn** | **−13.05%** |
| Loan Count | **56K** | **−28.10%** |
| Avg Loan Size | **$577.78K** | **+20.93%** |
| Avg Term | **136.92 months** | **+4.03 months** |
| Avg Interest Rate | **9.48** | **−0.84 points** |

- **Number:** $32.41bn approved, down 13%; loans down 28%; average loan up 21%.
- **Meaning:** **fewer but bigger loans.** The money fell less than the number of loans, so the SBA reached fewer small businesses.
- **So what:** check whether **small loans dropped the most** (by loan size band, industry, lender). If yes, the smallest businesses are losing access to credit.

### Interview questions to expect
- What is USERELATIONSHIP and when did you use it?
- Why do charge-offs fall by approval year but rise by charge-off year?
- Your Top 10 showed T, U, V, W states. What went wrong?
- Hawaii has the highest charge-off rate. Is Hawaii your biggest risk?
- Why does a KPI card need a comparison?
- Why YoY % for loan size but a difference for interest rate?
- Why did YoY show 0% with no year selected?
- How did you stop the year slicer from filtering the trend chart?
- Why keep "Unknown" in the Region slicer?

**Interview line:** "On the overview page every KPI shows this year against last year. FY2026 lending fell 13% but the number of loans fell 28%, so loans got bigger and fewer small businesses were reached. I also found that the riskiest-looking states, Hawaii and DC, are tiny samples; the real risk is Florida and Texas, which are big and above the 0.52% average."

**Still to do on Dashboard 1:** guarantee $ and %, industry, top lenders, jobs per $1M, franchise and new vs existing business, and chart titles in business wording. *(Done or dropped in Step 25.)*

---

## Step 25: Dashboard 1, part 2: finished (9–10 Dec 2026)

**Manager questions:** "Are the numbers easy to read?", "Which industries get the money?", "How much of it does the government back?" and "Does the page open on the newest year by itself?"

**Click-by-click guide (every step, every formula, every mistake):** `docs/dashboard1-how-to.md` Parts 12 to 19.

**Final page = 7 visuals:** 6 KPI cards (top row), YoY trend chart, Top 10 States bar, Top 10 Industries bar, filled map. Plus the side panel (title, page buttons, 3 slicers).

### 1. Cut the scope to 7 visuals (9 Dec)
- **Dropped from Dashboard 1:** top lenders (banks), jobs per $1M, new vs existing business, franchise.
- **Why:** one page = one question ("where does the money go and is it growing?"). More visuals = clutter; the manager stops reading (D-045).
- **Real life:** a car dashboard shows speed and fuel. It doesn't show tyre pressure for every tyre on the main screen.

### 2. Number formats: dynamic format strings (9 Dec)
| Measure | Format string | Shows as |
|---|---|---|
| Total Approved, Avg Loan Size, Total Approved PY | `"$#,0.00"` | $32.41bn, $577.78K (the card adds bn/K by itself) |
| Avg Interest Rate | `"0.00\%"` | 9.48% (the `\` shows a % sign **without** multiplying by 100) |
| Avg Term Change | `"+0.00"" mo"";-0.00"" mo"""` | +4.03 mo |
| Avg Interest Rate Change | `"+0.00"" pts"";-0.00"" pts"""` | −0.84 pts |
| Avg Loan Size YoY % | `"+0.00%;-0.00%"` | +20.93% |

- **Mistake:** my first try was `$#,0,,,"bn"`. The card also adds "bn", so it showed the unit twice. **Fix:** plain `$#,0.00`, let the card's display units do the rest.
- **Why "pts" and "mo", not %:** a % of a rate confuses ("rate down 8.1%"?). "Down 0.84 points" is how managers talk (D-044).
- Also: map made **half width**, **Auto zoom off**; slicer titles renamed to plain words.
- **Reminder:** "VS Last Year" only works with **one year** selected (Step 24, 0% trap).

### 3. Top 10 Industries by Loan Amount (10 Dec)
- Bar chart: **NaicsDescription** (DimIndustry) on the axis, **Total Approved** as value, visual filter **Top N = 10 by Total Approved**.
- **Mistake:** the bars were sorted **alphabetically by name**. **Fix:** "More options (…)" → **Sort axis → Total Approved**, **Sort descending**.
- **Changed to a horizontal bar:** industry names are long ("Hotels (Except Casino Hotels) And Motels"); a column chart cut them into 5 lines (D-046).
- **All years:** Hotels ~$15bn, Full-Service Restaurants ~$10bn. **2026:** Hotels $2.33bn, Full-Service Restaurants $1.75bn.
- **Meaning:** a lot of the money sits in **hospitality** (hotels, restaurants).
- **So what:** **concentration risk.** If tourism has a bad year (like COVID), many loans get into trouble at the same time.

### 4. Guarantee card (10 Dec)
```DAX
Total Guaranteed = SUM(FactLoan[SBAGuaranteedApproval])
Guarantee % = DIVIDE(SUM(FactLoan[SBAGuaranteedApproval]), [Total Approved])
```
- **All years:** Total Guaranteed **$160.32bn**, Guarantee % **75.26%**. **2026:** **$23.83bn**, **73.53%**.
- Card **"Total Approved Guaranteed"**: main value = Total Guaranteed, reference label = Guarantee % (D-047).
- **Mistake 1:** Guarantee % showed **0.75**. **Fix:** Measure tools → Format → Percentage.
- **Mistake 2:** I first put **Total Approved** as the card's main value, so **$213.01bn showed twice** on the page. **Fix:** main value = Total Guaranteed.
- **Meaning:** for every $1 the banks lend, the SBA promises to cover about 75 cents if the business can't pay.
- **Careful:** the guarantee is a **promise**, not money the SBA made or paid out.
- **Real life:** a parent co-signing a car loan. The parent pays nothing unless the child stops paying.

### 5. Business titles (10 Dec)
- **Approved Amount by Year vs Last Year**, **Top 10 States by Loan Amount**, **Top 10 Industries by Loan Amount**, **Loan Amount by State**.
- **Why:** the default title ("Total Approved, Total Approved PY and Total Approved YoY % by FiscalYear") is for me, not for the manager.
- **Mistake:** the map accidentally became a **bubble map** again. **Fix:** switched back to **Filled map**, Auto zoom off.

### 6. The page opens on the newest year by itself: "Year Label" (10 Dec)
**Problem:** the slicer was saved on 2026. Next year, when 2027 is complete, someone must remember to change it.

**Fix:** a **calculated column** in DimDate:
```DAX
Year Label =
VAR LatestYear = MAXX(FactLoan, RELATED(DimDate[FiscalYear]))
RETURN
    IF(DimDate[FiscalYear] = LatestYear,
       FORMAT(LatestYear, "0") & " (Latest)",
       FORMAT(DimDate[FiscalYear], "0"))
```
- **What it does:** finds the newest fiscal year that has loans, and gives it the label **"2026 (Latest)"**. Every other year keeps its plain number.
- Year slicer now uses **Year Label**, saved on **"2026 (Latest)"**. When the data refreshes and a new year arrives, the label moves to it, and the slicer follows (D-048).
- **Mistake:** I first made it a **measure**. Error: *"A single value for column FiscalYear cannot be determined."* A measure has no "current row"; a **column** is worked out row by row, so it knows which year it is on.
- **Fiscal year:** 1 Oct to 30 Sep. FY2027 only has a few weeks, so it stays filtered out.
- **Caveat:** the label moves as soon as the **first loan** of a new fiscal year arrives, even if that year has only a few days of data. Then the page would open on a tiny part-year. To fix later: pick the latest **complete** year.

### 7. Red and green on the cards (10 Dec)
```DAX
Approved YoY Color   = IF([Total Approved YoY %] < 0, "#D64550", "#2E9E5B")
Loan Count YoY Color = IF([Loan Count YoY %] < 0, "#D64550", "#2E9E5B")
Interest Rate Color  = IF([Avg Interest Rate Change] < 0, "#2E9E5B", "#D64550")
```
- **How:** card → Reference labels → **Value** → **Color** → **fx** → Format style **Field value** → pick the color measure. ("Rules" was greyed out, so I used Field value.)
- **Interest rate is swapped:** a **lower** rate is **good** for small businesses, so down = **green**.
- **Avg Term and Avg Loan Size stay grey:** longer or bigger is not clearly good or bad (D-049).
- **Mistake:** I first put the color on the **callout value**, so the big number turned red. **Fix:** color only the reference label (the "VS Last Year" number).
- Color measures moved into their own table **"Color Measures"**, so the main Measures table only has numbers.
- Bigger callout values; 2x2 chart grid with equal gaps (Format → **Align**, **Distribute**); slicers distributed evenly (D-050).

### 8. A pattern I can reuse: last year / last month
```DAX
Measure PY  = CALCULATE([Measure], SAMEPERIODLASTYEAR(DimDate[FullDate]))
Measure PM  = CALCULATE([Measure], DATEADD(DimDate[FullDate], -1, MONTH))
Measure YoY % = DIVIDE([Measure] - [Measure PY], [Measure PY])   -- money, counts
Measure Change = [Measure] - [Measure PY]                         -- rates, months
```

### 9. Manager walkthrough (10 Dec)
I explained the whole page to my "manager". Saved in `docs/interview-answers.md`.
- **My weak spot:** adding the **so what** at the end.
- **Corrections:** the page is about **loan money approved**, not revenue; **2026 was not the best year** (2025 was the peak, ~$37bn).

### Business answer: FY2026 (number / meaning / so what)
| KPI | FY2026 | vs FY2025 |
|---|---|---|
| Total Approved | **$32.41bn** | **−13.05%** (red) |
| Loan Count | **56K** | **−28.10%** (red) |
| Avg Term | **136.92 months** | **+4.03 mo** (grey) |
| Avg Interest Rate | **9.48%** | **−0.84 pts** (green) |
| Avg Loan Size | **$577.78K** | **+20.93%** (grey) |
| Total Guaranteed | **$23.83bn** | Guarantee % **73.53%** |

- **Number:** $32.41bn approved, down 13%. Loans down 28%; average loan up 21%. SBA backs 73.5%.
- **Meaning:** fewer but bigger loans. CA, TX and FL take about a third of the money; hotels and restaurants lead the industries.
- **So what:** the money is **concentrated** (a few states, one sector). A downturn in tourism or in one big state hits many loans at once. Check whether small businesses are being left out.

**Screenshots:** screenshots/12-dashboard1/10-all-years-six-cards.png, 11-full-page-2026-latest.png, 12-fx-field-value-dialog.png, 13-final-dashboard1-colors.png

### Interview questions to expect
- Why only 7 visuals? What did you leave out and why?
- Your card showed "bn" twice. Why?
- Why does interest rate change show "pts" and not %?
- Your industry bars were in A–Z order. What went wrong?
- What is the SBA guarantee? Is it money the SBA made?
- How does your dashboard open on the newest year without you changing it?
- Why a calculated column and not a measure for Year Label?
- Why is a falling interest rate green?
- Why are Avg Term and Avg Loan Size grey?

**Interview line:** "Dashboard 1 answers 'where does the money go and is it growing?' in 7 visuals. FY2026 lending fell 13% to $32.4bn, with 28% fewer but 21% bigger loans, and the SBA backs about 74% of it. The money is concentrated: California, Texas and Florida take about a third, and hotels and restaurants lead. The page opens on the newest year by itself, and red/green only appear where up or down is clearly good or bad."

---

## Step 26: Dashboard 2: Risk Analysis (Credit Risk) (10–11 Dec 2026)

**Built by me alone.** My "manager" gave me one business question at a time and reviewed my work. No code hints, except the Loan Size Band column.

**Click-by-click guide (every step, every formula, every mistake):** `docs/dashboard2-how-to.md`.

**Manager questions:** (1) How much did we lose to charge-offs, and what is the loss rate? (2) Are losses going up as loans get older? (3) Riskiest states? (4) Riskiest industries? (5) Do bigger loans go bad more? (6) Worst lenders? Extra: how many loans went bad?

**Page = 9 visuals:** 3 KPI cards, Losses by Year They Happened, Top 10 Riskiest States / Industries / Lenders, Loss Rate by Loan Size. Plus the same side panel as Dashboard 1.

### 1. What a charge-off is
- **Real life:** a friend borrows $100, pays back $40, then stops. The $60 you give up on is the **charge-off**.
- **Loss rate 0.52%** = 52 cents lost for every $100 lent.
- **Mistake (thinking):** I first called 0.52% "bad". It is **low**, so the portfolio is **healthy**.

### 2. Three KPI cards
```DAX
Total ChargeOff      = SUM('FactLoan'[GrossChargeOffAmount])          -- Step 22
ChargeOff Rate %     = DIVIDE([Total ChargeOff], [Total Approved])     -- Step 22
ChargeOff Loan Count = CALCULATE([Loan Count], FactLoan[GrossChargeOffAmount] > 0)   -- new
```
- Cards: **Total Losses (Charge-Offs) $1.10bn**, **Loss Rate 0.52%**, **Loans Charged Off 8K**.
- **Mistakes:** $1.0991616134bn (fix: Measure tools → Currency, 2 decimals); 8K showed as **$8.19K** (a count with a $ sign; fix: Whole number).

### 3. Losses by Year They Happened
- Column chart: DimDate[FiscalYear] + **ChargeOff by ChargeOff Year** (USERELATIONSHIP on the charge-off date, Step 24).
- Visual filter: untick **(Blank)**, 2027, 2028. The blank = the **11 charged-off loans with no date** (DQ-016), so this chart adds up to a bit **less than $1.10bn**. Expected.
- **Mistakes:** first used ChargeOff Rate % by approval year (falls, wrong question); a color measure slipped into the values.
- **Read:** rises every year to **~$0.47bn in FY2026** = **loan seasoning**. Expect more losses; budget for them.

### 4. Top 10 Riskiest States (Loss Rate)
- Bar chart, ChargeOff Rate %, Top N 10 **by the rate**.
- **Mistakes:** ranked by **dollars** first (Texas on top only because it lends most: a big shop loses more apples than a small shop); Top N By value had **StateName** (only T–W states); later it turned into a **waterfall** by accident (fix: clustered bar again).
- Declined a separate state table: it repeats the bar chart.
- **Read:** **Hawaii** and **DC ~1.2%**, more than double the average.

### 5. Top 10 Riskiest Industries and Lenders: the small-sample trap
- First try showed **100%** loss rates: groups with 1–2 loans (one shot, one goal = "100% shooter").
- **Loan Count > 100 visual filter left only 1 bar**, because **Top N picks its 10 first**, then the other filter removes the tiny ones.
- **Fix:** the rule goes **inside a measure**:
```DAX
Loss Rate (100+ Loans) = IF([Loan Count] > 100, [ChargeOff Rate %])
```
  Small groups return BLANK and can't win the Top N. Used on the axis **and** in Top N By value; Loan Count filter removed; format %.
- **Read:** **Real estate appraisers ~11%**, **passenger car rental ~6%**; worst lenders **~8%** (about **15x** the average).

### 6. Loss Rate by Loan Size
```DAX
Loan Size Band =            -- calculated column in FactLoan
SWITCH(
    TRUE(),
    FactLoan[GrossApproval] < 150000,  "Under $150K",
    FactLoan[GrossApproval] < 500000,  "$150K-$500K",
    FactLoan[GrossApproval] < 1000000, "$500K-$1M",
    "Over $1M"
)
```
- **SWITCH(TRUE())** checks the tests top to bottom and stops at the first true one (parcels sorted by weight).
- **Column, not measure,** because a chart axis needs a column (one value stored per loan).
- **Mistake:** first a **donut**. A donut is for parts of a whole; rates of 4 groups don't add up to 100%. Changed to a **column chart**.
- **Read:** **Under $150K 2.37%** vs **Over $1M 0.23%**: small loans about **10x** riskier. (I guessed the opposite.)

### 7. Titles, side panel, chart choice
- Titles: Total Losses (Charge-Offs), Loss Rate, Loans Charged Off, Top 10 Riskiest Industries / Lenders / States (Loss Rate), Loss Rate by Loan Size, Losses by Year They Happened.
- Side panel copied from Dashboard 1: SBA Loan Portfolio, buttons Portfolio Overview / Risk Analysis, slicers Fiscal Year, Region, Loan Status.
- **Chart rule:** pick by the question. Bars for long names, column/line for years, map for "where", donut only for parts of a whole.

### Business answer (all years: number / meaning / so what)
- **Number:** $1.10bn lost, **0.52%** of the money lent, ~8K loans.
- **Meaning:** overall risk is low, but losses are **rising** as loans age, and they sit in **small loans** (2.37%), a few **industries** (appraisers ~11%, car rental ~6%) and a few **lenders** (~8%).
- **So what:** focus checks on small loans and the risky industries, review the worst lenders, and budget for rising losses.

**Still to do on this page:** KPI cards with "vs Last Year" + color (losses **up = red**), synced year slicer; fix the states chart back to a bar for the final screenshot; my own walkthrough of the page. *(Cards, color and final screenshot done in Step 27; walkthrough still to do.)*

**Screenshots:** screenshots/13-dashboard2/01 to 06.

### Interview questions to expect
- What is a charge-off? Is 0.52% good or bad?
- Why rank states by rate and not by dollars?
- Your top industries showed 100%. What was wrong, and how did you fix it?
- Why didn't a Loan Count > 100 filter work with Top N?
- Why is Loan Size Band a calculated column and not a measure? How does SWITCH(TRUE()) work?
- Why not a donut chart for loss rate by loan size?
- Why does the losses-by-year chart add up to less than $1.10bn?

**Interview line:** "Dashboard 2 answers 'where are we losing money?'. We lost $1.10bn, only 0.52% of what we lent, but losses are rising as loans age, and small loans under $150K lose 2.37%, ten times more than loans over $1M. To stop tiny groups showing fake 100% loss rates, I built a measure that only shows a rate when a group has more than 100 loans, because Top N picks its winners before other visual filters run."

---

## Step 27: Dashboard 2 polish: loss cards by the year the loss happened (14 Dec 2026, ~1–4 am)

**Click-by-click guide:** `docs/dashboard2-how-to.md` Parts 9 to 13. Decisions: D-059 to D-062.

### 1. The problem my manager found (I didn't catch it)
- With the Fiscal Year slicer on **2026**, the cards said: **$80.06K lost, 3 loans charged off, Loss Rate 0.00%**. Looked amazing.
- But the chart **Losses by Year They Happened** on the same page said **~$0.47bn for 2026**.
- **Why:** the cards used the **active** relationship = **approval date**. So "2026" meant "loans **approved** in 2026 that went bad". Those loans are only months old. They haven't had time to go bad yet (**loan seasoning**, Step 22).
- The chart used **USERELATIONSHIP on the charge-off date** = "money we **lost** in 2026". That is the question the manager asks.
- **Real life:** you ask "how many cars crashed this year?" and someone counts only the cars **bought** this year. Of course the number is tiny.
- **Lesson:** when two visuals on one page disagree, one of them is asking the wrong question. A number that looks **too good** must be cross-checked.

### 2. The fix: cards count losses by charge-off year
```DAX
ChargeOff by ChargeOff Year =
CALCULATE([Total ChargeOff], USERELATIONSHIP(FactLoan[ChargeOffDateKey], DimDate[DateKey]))
-- already existed (Step 24); format "$#,0.00"

ChargeOff PY =
CALCULATE([ChargeOff by ChargeOff Year], SAMEPERIODLASTYEAR(DimDate[FullDate]))

ChargeOff YoY % =
DIVIDE([ChargeOff by ChargeOff Year] - [ChargeOff PY], [ChargeOff PY])

Loans Charged Off (by ChargeOff Year) =
CALCULATE([ChargeOff Loan Count], USERELATIONSHIP(FactLoan[ChargeOffDateKey], DimDate[DateKey]))

ChargeOff Loan Count PY =
CALCULATE([Loans Charged Off (by ChargeOff Year)], SAMEPERIODLASTYEAR(DimDate[FullDate]))

ChargeOff Loan Count YoY % =
DIVIDE([Loans Charged Off (by ChargeOff Year)] - [ChargeOff Loan Count PY], [ChargeOff Loan Count PY])
```
- Same PY / YoY pattern as Dashboard 1 (Step 24): **PY = CALCULATE + SAMEPERIODLASTYEAR**, **YoY = DIVIDE(now − PY, PY)**. Only the "now" measure changed.
- Also made `ChargeOff Rate PY` and `ChargeOff Rate Change` (approval-based). Not used on a card in the end (see 4).

### 3. Red and green: losses up = red
- New table **Color Measures** = `ROW("Temp", BLANK())` (a 1-row empty table, only to hold measures).
- 3 color measures (red `#D64550`, green `#2E9E5B`). **The opposite of Dashboard 1:** more lending = good (green), more **losses = bad (red)**.
```DAX
Loss Color              = IF([ChargeOff YoY %] > 0, "#D64550", "#2E9E5B")
Loss Rate Color         = IF([ChargeOff Rate Change] > 0, "#D64550", "#2E9E5B")
Loans Charged Off Color = IF([ChargeOff Loan Count YoY %] > 0, "#D64550", "#2E9E5B")
```
- Used on each card: Reference label → Value → Color → **fx** → Field value → the color measure.
- Dashboard 1 color measures still to move into this table.

### 4. Edit interactions: "this year" vs "all years"
- **Rule:** "How much did we lose **this year**?" follows the year slicer. "**Who** is risky?" uses **all years** (lifetime risk).
- Format → **Edit interactions** → click the **Fiscal Year** slicer → **None** on: Loss Rate card, Top 10 Riskiest Industries, Loss Rate by Loan Size, Top 10 Riskiest Lenders, Top 10 Riskiest States, Losses by Year They Happened.
- **Region** and **Loan Status** slicers still filter everything.
- **Why the rates use all years:** a loss rate for one year is mostly young loans, so it is almost 0 (loan seasoning again). Lifetime is the honest number.
- Loss Rate card: reference label **removed** (a "vs last year" makes no sense on a lifetime number). Title: **Overall Loss Rate**.

### Business answer: FY2026 (number / meaning / so what)
- **Number:** **$471.15M** lost in FY2026, **+34.87%** vs FY2025 (red). **3,889** loans charged off, **+63.40%** (red). Overall loss rate (all years) **0.52%**.
- **Meaning:** losses are growing fast. The big 2021–2022 loan years are now old enough to go bad.
- **So what:** budget for higher losses next year and watch the riskiest groups on this page.

**Screenshot:** screenshots/13-dashboard2/07-final-dashboard2.png (final page).

### Interview questions to expect
- Your 2026 cards showed only $80K lost but your chart showed $0.47bn. Why?
- Why do some visuals ignore the year slicer?
- Why is "losses up" red, when "lending up" is green?
- Why a separate Color Measures table?

**Interview line:** "My cards first counted losses by approval year, so 2026 showed only $80K, while my chart showed $0.47bn. New loans haven't had time to go bad. I switched the cards to the charge-off date with USERELATIONSHIP, so they answer 'how much did we lose this year': $471M, up 35%. When two visuals disagree, one is asking the wrong question."

---

## Step 28: Row-level security, static version (14 Dec 2026, ~4–5 am)

**Click-by-click guide:** `docs/rls-how-to.md`. Plan: `docs/rls-plan.md`. Decisions: D-063 to D-064.

### 1. What RLS is
- **One report, but each person only sees the rows they are allowed to see.**
- **Real life:** one school building, but each teacher's key only opens their own classroom.
- Without RLS you would need 5 copies of the report (one per region + leadership).

### 2. Where the rule goes: DimState[Region]
- **DimState** is the only table with **Region** (built in Step 19, D-021).
- Filter **DimState** → the relationship (1 to many) passes the filter to **FactLoan** → **both dashboards** show only that region's loans.
- **Rule:** put the RLS rule on the **dimension**, not the fact. A small table, and the filter flows down by itself.

### 3. The roles (Modeling → Manage roles)
| Role | Rule (DAX on DimState) | Sees |
|---|---|---|
| West Manager | `[Region] == "West"` | West only |
| Midwest | `[Region] == "Midwest"` | Midwest only |
| Northeast | `[Region] == "Northeast"` | Northeast only |
| South | `[Region] == "South"` | South only (incl. DC, PR, VI) |
| Leadership | *(no rule)* | Everything, incl. Unknown region |

### 4. Mistakes (and fixes)
- Typed all 3 rules into **one** role. Fix: one role per region.
- Typed the **role name** as the value (`South Manager`). No row has Region = "South Manager", so **blank page**. The value must be the **data** value: `South`.
- The GUI rule still showed blank. Fix: **Switch to DAX editor** and type `[Region] == "South"`.
- While testing, a **Loan Status** slicer left on **Exempt** also blanked the page. Not an RLS problem: always clear slicers before testing.
- A Region **slicer** set to West is **not** security: the user can just pick another region. RLS removes the other rows completely.

### 5. Testing (View as)
- Modeling → **View as** → tick **West Manager** → OK. A yellow banner shows **"Now viewing as: West Manager"**.
- Result: Dashboard 1 shows **West only: $9.05bn approved**. Leadership shows everything ($213.01bn).
- Free licence: I can't share the report or add people to roles in the Service, so **View as** in Desktop is how I prove it works.

**Screenshot:** screenshots/14-rls/01-view-as-west-manager-d1.png

### 6. Static vs dynamic (what's next)
- **Static (done):** one role per region. 10 managers in one region = fine, but a new region = a new role and a republish.
- **Dynamic (done, Step 29):** a security table in SQL (`sec.UserRegionAccess`: email + region) and **one** role with `USERPRINCIPALNAME()` (the logged-in person's email). A new manager = one new row in the table, no report change.
- In the Service (with Pro): publish → dataset → **Security** → add each email to its role.

### Interview questions to expect
- What is RLS? Static vs dynamic?
- Why put the rule on DimState and not FactLoan?
- Your role returned a blank page. Why, and how did you fix it?
- How did you test RLS on a free licence?
- Why isn't a Region slicer enough?

**Interview line:** "I built static RLS with one role per Census region and a Leadership role with no rule. I put the rule on DimState, so the filter flows through the relationship to every loan on both dashboards. When a rule returned a blank page I opened the DAX editor and saw I'd typed the role name as the value; it has to match the data exactly. I tested each role with View as: West shows $9.05bn."

---

## Step 29: Row-level security, dynamic version + synced year slicer (15 Dec 2026)

**Click-by-click guide:** `docs/rls-how-to.md` Parts 5–9. SQL: `sql/12_security_table.sql`. Decisions: D-065 to D-068.

**Where we are:** data ✅ > clean ✅ > star schema ✅ > model/DAX ✅ > Dashboard 1 ✅ > Dashboard 2 ✅ > **RLS: static ✅, dynamic ✅** > publish

### 1. First: year slicer synced across both pages
- **Manager question:** "If I pick a year on one page, does the other page show the same year?"
- **How:** on Dashboard 1, select the Fiscal Year slicer → **Ctrl+C** → go to Dashboard 2 → **Ctrl+V**. Power BI asks whether to **sync** the slicer with the copy → click **Sync**. Then delete Dashboard 2's old year slicer.
- **Check:** pick 2025 on Dashboard 1 → Dashboard 2 also shows 2025. (Settings live in **View → Sync slicers**.)
- **Why:** the manager moves between pages; two different years on two pages would give two different stories (D-065).

### 2. Why dynamic RLS (the problem with static)
- **Static (Step 28):** one role per region, the region typed into the rule. A new region = a new role + republish. Each person must be added to the right role by hand.
- **Dynamic:** **one** role for every manager. A **security table** (email → region) says who sees what. A new manager = **one new row** in SQL. No report change.
- **Real life:** a **hotel key card**. Every guest gets the same kind of card, but the front desk's list decides which room it opens. The list is the security table; the card is your login email.

### 3. The security table in SQL (UrbanNestDW)
```sql
-- A separate schema (folder) just for security tables
CREATE SCHEMA sec;
GO

CREATE TABLE sec.UserRegionAccess (
    UserEmail NVARCHAR(100) NOT NULL PRIMARY KEY,  -- one row per person
    Region    NVARCHAR(50)  NOT NULL               -- must match DimState[Region] exactly
);
GO

INSERT INTO sec.UserRegionAccess (UserEmail, Region) VALUES
('midwest.manager@sbaloans.com',   'Midwest'),
('northeast.manager@sbaloans.com', 'Northeast'),
('south.manager@sbaloans.com',     'South'),
('west.manager@sbaloans.com',      'West'),
('<my own work account>',          'South');   -- so I can test it on myself in the Service
```
- **Why a `sec` schema:** `stg` = raw/staging, `dw` = star schema, `sec` = security. A separate "folder" means only admins get rights to edit who sees what (D-066).
- **Why UserEmail is the PRIMARY KEY:** one email = one row = no duplicates, so a person can't accidentally get two regions.
- The 4 manager emails are **fake test emails**; the 5th row is my own Microsoft work account (not written here).

### 4. Load it into Power BI
- **Home → Get data → SQL Server** → `localhost\SQLEXPRESS`, UrbanNestDW → Navigator → tick `sec.UserRegionAccess` → Load.
- It arrives named **'sec UserRegionAccess'** (not renamed).
- **No relationship** to any table (the DAX rule does the lookup, D-067).
- **Hidden** from report view (right-click → Hide in report view): managers should never see the email list.

### 5. The role (Modeling → Manage roles)
- New role **Regional Manager** → table **DimState** → **Switch to DAX editor**:
```DAX
[Region] IN
    CALCULATETABLE(
        VALUES('sec UserRegionAccess'[Region]),
        'sec UserRegionAccess'[UserEmail] = USERPRINCIPALNAME()
    )
```
- **Read it in plain words:**
  1. `USERPRINCIPALNAME()` = the **email of the person who opened the report**.
  2. `CALCULATETABLE(... [UserEmail] = that email)` = find that person's row(s) in the security table.
  3. `VALUES(... [Region])` = take their region(s), e.g. `{"West"}`.
  4. `[Region] IN {...}` = keep only DimState rows whose Region is in that list.
  5. DimState filters FactLoan through the 1-to-many relationship → **both dashboards** show only that region.
- **Why `IN` and not `==`:** `VALUES` returns a list (a table). `IN` works even if one person later gets 2 regions (2 rows).
- **Not in the table at all?** The list is empty → no state matches → **blank report**. Safe default: no row = no data.
- **Roles now:** Regional Manager (dynamic) + Leadership (no rule = sees everything) + the 4 static roles from Step 28 (kept for comparison).

### 6. Testing (View as)
1. Clear all slicers.
2. **Modeling → View as** → tick **Other user** → type `west.manager@sbaloans.com` → **also tick Regional Manager** → OK.
3. Banner: "Now viewing as: west.manager@sbaloans.com".
- **Dashboard 2 for West:** Total Losses **$281.16M** (all regions: $1.10bn), Overall Loss Rate **0.46%** (all: 0.52%), Loans Charged Off **1,916**. Top 10 Riskiest States = **only West states** (Hawaii, Nevada, Wyoming, Arizona …).
- **Screenshot:** screenshots/14-rls/02-dynamic-rls-west-manager-d2.png

### 7. Mistakes (and fixes)
| # | Mistake | What I saw | Fix |
|---|---|---|---|
| 1 | Typed **"Regional Manager"** in the GUI **Value** box (the role name as the value, same mistake as Step 28) | Wrong/blank result | Value must be data; for dynamic RLS use the **DAX editor** and the full rule |
| 2 | Rule **not saved** | All data still showed; **no filter icon** next to any table in Manage roles | Re-type the rule, Save, check the **filter icon** appears next to **DimState** |
| 3 | View as → **Other user** typed, but the **role not ticked** | All data ($1.10bn) | Tick **both** Other user **and** Regional Manager. "Other user" only sets the email; the role applies the rule |

### 8. Concepts learned
- **USERPRINCIPALNAME():** returns the logged-in person's email (UPN). In Desktop it shows my own login; with View as → Other user it pretends to be that email.
- **3 ways to build dynamic RLS:**
  1. **No relationship + `IN` lookup** (my choice): security table stays separate; simple, no relationship side effects.
  2. **Relationship + bi-directional "Apply security filter in both directions":** security table → DimState relationship; works but bi-directional filters can slow the model and cause confusing paths.
  3. **Enter data table** in Power BI instead of SQL: quick for a demo, but the list isn't managed in the database and needs a republish to change.
- **Static vs dynamic:** static = region typed in the rule, a role per region; dynamic = one role + a table.
- **Service:** after publishing, people are added to roles under semantic model → **Security**. Needs a **Pro** (or PPU/Fabric) licence to share.
- **Why Leadership is a role with no rule, not a row with Region = "All":** no state has Region "All", so `[Region] IN {"All"}` matches nothing → **blank page**. "See everything" = **no filter**, which is a role with no rule (D-068).

### 9. Licence status
- The Pro trial **expired**. My onmicrosoft work account still signs in to the Service on the **free** licence.
- Still to try: **Publish to My workspace**. **Publish to web** is not allowed with RLS (and makes data public).

### 10. Still to test
- `south.manager@…` and my own account (both South); an email **not** in the table (expect blank); Leadership = $213.01bn; 4 regions add up to the total (minus Unknown).

### Interview questions to expect
- Static vs dynamic RLS: why switch?
- Walk me through your dynamic RLS rule.
- Why no relationship to the security table?
- What happens to someone who isn't in the table?
- Why not give leadership a row with Region = "All"?
- How did you test it?

**Interview line:** "I made RLS dynamic. A SQL security table, sec.UserRegionAccess, maps each manager's email to a region. One role, Regional Manager, filters DimState to the regions found for USERPRINCIPALNAME(), the logged-in email, and that flows to every loan. Testing as the West manager, losses dropped from $1.10bn to $281M, 0.46%, and only West states appeared. A new manager is now one new row in SQL, not a new role."

---

## Step 30: Publishing: internal report with RLS + public copy on the web (15 Dec 2026)

**Live dashboard:** [SBA Loan Portfolio - Public](https://app.powerbi.com/view?r=eyJrIjoiYTc4YjRjYjYtNGFhYy00MWY2LWJmNTYtNmY1MTcyZjBjNTA4IiwidCI6ImQzMGYxYmFjLWE1MmQtNGQxMy1hYWIyLThmZjEyNjAzYWEzOCJ9) (link + iframe: `docs/live-links.md`). Decisions: D-069 to D-072.

**Where we are:** data ✅ > clean ✅ > star schema ✅ > model/DAX ✅ > Dashboard 1 ✅ > Dashboard 2 ✅ > RLS ✅ > **publish ✅** > GitHub / LinkedIn

### 1. Sign in to Power BI Desktop
- Signed in to Desktop with my **onmicrosoft work account** (Pro trial expired; free licence). I am the **tenant admin** of this trial tenant, so I can change tenant settings.

### 2. Maps: "not enabled for your organization"
- After signing in, the maps showed **"Map and filled map visuals aren't enabled for your organization"**.
- **Fix (2 places):**
  1. **Service → Settings (gear) → Admin portal → Tenant settings → "Map and filled map visuals" → Enabled → Apply.**
  2. **Desktop → File → Options and settings → Options → Security → tick "Use Map and Filled Map visuals"** → OK.
- **Why:** these maps send location data to Bing (outside Power BI), so an admin must allow it.

### 3. Bing map retirement → upgraded to Azure Maps
- A banner said the Bing map / filled map visuals are being **retired** and offered **Upgrade map**.
- **First:** File → **Save as** a **backup .pbix** (in case the upgrade broke something).
- Clicked **Upgrade map** → the old map was **replaced** by an **Azure Maps** visual (the old one deleted).
- **Formatting the new map:**
  - Map style **Night**.
  - **Bubbles** (Markers / bubble layer) sized by Total Approved; made the bubbles **smaller** so states don't overlap.
  - **Location labels** on.
  - **Auto zoom Off**, then zoomed to the **mainland US**.
  - Moved the map to **full width at the bottom** of Dashboard 1.
- **Kept the Top 10 States bar too:** the **bar ranks**, the **map shows where**. Different questions (D-069).
- Note: on 8 Dec the Azure Map asked for a sign-in on the free licence (Dashboard 1 how-to, mistake 5). Signed in with the work account, it now works.

### 4. Publish the main report (with RLS) → My workspace
- **Home → Publish → My workspace**.
- This is the **internal** report: all 6 roles (4 static region roles, Regional Manager, Leadership) and the security table stay in it.
- **Service RLS test not possible:** in the Service the semantic model opens in **Viewing mode**; **Security / Test as role** is greyed out on the free licence. So RLS stays proven in **Desktop with View as** (Steps 28–29) (D-072).

### 5. Make the public copy
- **Why two reports:** **Publish to web cannot apply RLS.** A public link shows every row to everyone. So the public version must have **no security inside it**, and the internal version keeps RLS (D-070).
- **File → Save as → "SBA Loan Portfolio - Public"**.
- In the public copy:
  - **Modeling → Manage roles → delete all 6 roles.**
  - **Delete the 'sec UserRegionAccess' table** (it holds emails, including my real one; never publish it).
- **Publish → My workspace**.
- **Mistake:** extra copies of the report appeared in the workspace (published under slightly different names). Cleaned them up (deleted the extras).
- **Tip:** to update a report, keep the **same file name** and Publish again → Power BI asks to **Replace** → click Replace. A new name = a new copy.

### 6. Publish to web
- Opened the public report in the Service → **File → Embed report → Publish to web (public)**.
- **First:** "Contact your admin to enable embed code creation".
- **Fix (Admin portal → Tenant settings):**
  1. **Publish to web** → Enabled → **Allow existing and new codes**.
  2. **Block Public Internet Access** → **Disabled** (if it is on, nothing can be public).
- Tried again → **Create embed code** → got the **link** and the **iframe**.
- **Who sees it:** **anyone with the link**, read-only, no sign-in. The data is public SBA FOIA data, and the copy has no emails or security table, so this is safe.
- **Manage or delete:** Admin portal → **Embed codes**.

### 7. Mistakes (and fixes)
| # | Mistake / problem | Fix |
|---|---|---|
| 1 | Maps "not enabled for your organization" | Tenant setting "Map and filled map visuals" + Desktop Options → Security → Use Map and Filled Map visuals |
| 2 | Bing map retirement banner | Backup .pbix, then Upgrade map → Azure Maps, re-formatted |
| 3 | Extra copies of the report in the workspace | Deleted extras; update with same name + Publish → Replace |
| 4 | Publish to web: "contact admin" | Enable Publish to web + disable Block Public Internet Access (tenant settings) |
| 5 | Wanted to test RLS in the Service | Free licence: Viewing mode, Manage roles greyed; tested in Desktop instead |

### 8. Interview questions to expect
- How did you publish it? Who can see it?
- Why two reports?
- What did you remove from the public copy, and why?
- How did you test RLS in the Service?
- Why both a map and a Top 10 States bar?

**Interview line:** "I kept RLS in the internal report in my workspace and published a separate public copy, because Publish to web can't apply security. In the public copy I deleted the roles and the security table, since it holds emails. As tenant admin I had to turn on the map visuals and Publish to web in the admin portal. Anyone with the link can view it read-only."

---

## Concept: the 4 column types

Every column is one of four types. Each type answers a different question, has different problems, and ends up in a different place in the star schema.

**Simple test:**
- Can I **add it up**? → Number
- Do I **filter or group by it**? → Category
- Is it a **when**? → Date
- Is it a **name or ID**? → Text / ID

| Type | Question it answers | How I check it | Where it goes in the star schema | Examples in this project |
|---|---|---|---|---|
| **Categories** | "Which group?" (by status, by state, by type) | `GROUP BY` + `COUNT(*)`: every value with its count. Are values valid? Written two ways? Missing? | **Dimension** columns (slicers, chart axes, RLS) | LoanStatus, BusinessType, BorrState, ProcessingMethod |
| **Numbers** | "How much? How many?" | `MIN`, `MAX`, `AVG`: negatives, zeros, outliers | **Fact** table columns, used in DAX measures (SUM, AVG) | GrossApproval, SBAGuaranteedApproval, TermInMonths, JobsSupported |
| **Dates** | "When?" | Earliest and latest date, dates in the future, dates in the wrong order | Date keys in the **fact**, linked to **DimDate** | ApprovalDate, FirstDisbursementDate, PaidInFullDate, ChargeOffDate |
| **Text / IDs** | "Who exactly? Which one?" | Format and length (`LEN`), blanks, the same name spelled differently | **Detail** columns in a dimension (names, addresses) or **keys** (IDs) | BorrName, BankName, BorrZip, NaicsCode, BankFDICNumber |

**Interview version:** "I sort columns into categories, numbers, dates and text, because each type has different problems and ends up in a different place in the star schema."

---

## My profiling method (used throughout)
1. Counts and duplicates
2. NULLs
3. Categories
4. Numbers (min, max, negatives, zeros, outliers)
5. Dates (earliest, latest, future dates, wrong order)
6. Cross-column checks (columns that must agree)

---

## Coming next (this journal will be updated as each step is done)

- **Still open:** SoldSecMrktInd NULL meaning
- **Step 20: done (Power BI load + Power Query cleanup)**
- **Later: SSIS load to dims and facts** (logging, incremental load)
- **Step 21: done (Power BI model, date table, first DAX measures, reconciled to SQL)**
- **Step 22: done (Total ChargeOff, ChargeOff Rate %, chart by fiscal year, loan seasoning insight)**
- **Step 23: done (Avg Loan Size, Avg Interest Rate, Avg Term, Total Approved PY, YoY Growth %, combo chart by fiscal year)**
- **Step 24: done (Dashboard 1 part 1: USERELATIONSHIP charge-offs, top 10 states, map, side panel, 5 KPI cards vs last year, Edit interactions)**
- **Step 25: done (Dashboard 1 part 2: format strings, Top 10 Industries, guarantee card, business titles, Year Label default year, red/green cards. Dashboard 1 finished, 7 visuals)**
- **Step 26: done (Dashboard 2: Risk Analysis, built alone: 3 loss cards, losses by charge-off year, riskiest states/industries/lenders by rate, Loss Rate (100+ Loans), Loan Size Band. Still to add: vs-last-year cards + color, page walkthrough)**
- **Step 27: done (Dashboard 2 polish: loss cards by charge-off year, vs last year + red/green, Color Measures table, Edit interactions for lifetime risk)**
- **Step 28: done (Static RLS: 4 region roles + Leadership on DimState[Region], tested with View as)**
- **Step 29: done (Dynamic RLS: sec.UserRegionAccess + Regional Manager role with USERPRINCIPALNAME(), tested as West = $281.16M losses; year slicer synced across both pages)**
- **Step 30: done (Published: internal report with RLS in My workspace; public copy without RLS on Publish to web; maps upgraded to Azure Maps)**
- **Step 31: GitHub repo + LinkedIn post, RLS test log (other users), D2 walkthrough**
- **Step 32: Final mock interview**
- **Study guide:** `docs/study-guide.md` (whole project for revision)

---

## End-of-project mock interview
- Why did you build this dashboard?
- What business problem did it solve?
- What were the benefits?
- How do you deal with a slow query?
- Walk me through your project from start to finish.
