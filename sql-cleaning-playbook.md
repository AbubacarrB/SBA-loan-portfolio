# SQL Cleaning and Investigating Playbook

**Use this on any new SQL project, so you never get stuck on "where do I start?"**
Every step says: **what to do**, **why**, **what I did in the SBA project**, and **the file to look at**.

**Memory line:**
**Load → Copy → Count → Nulls → Categories → Numbers → Dates → Cross-check → Decide → Build → Validate**

---

## Before you start: 3 questions
1. **What business questions must the data answer?** (e.g. "How much did we lend, by region, by year?")
2. **What is one row?** (one loan, one order, one payment...)
3. **Which columns matter for those questions?**

> SBA: one row = one loan. Questions: lending $, charge-off rate, by region, industry, bank, year.
> File: `docs/business-requirements.md`, `docs/kickoff-meeting-notes.md`

---

## Step 1. LOAD: raw data into a staging table
- **Do:** load the file **as it is** into a staging table (`stg.`), every column as text.
- **Why:** text never fails to load. You fix things later, and you always keep the original.
- **Check:** row count in SQL = row count in the file.

> SBA: SSIS loaded the CSV into `stg.Loan7a`: **403,644 rows, 42 columns**.
> Problem I hit: commas inside names split columns. Fix: set the **text qualifier** to `"`.
> File: `sql/01_create_database_and_staging.sql`, screenshots `01-staging-load/`

---

## Step 2. COPY: make a clean copy
- **Do:** copy raw into a clean table (`stg.X_Clean`) and on the way:
  - **TRIM** spaces at the start and end
  - turn **blank text into NULL** (blank and NULL must mean the same thing)
  - give **real types**: dates → DATE, money → DECIMAL(18,2), counts → INT
  - **keep codes as text** (ZIP, NAICS, IDs): you never add them up, and numbers drop leading zeros (02134 → 2134)
  - send rows that fail conversion to an **error table** (Redirect row), so no row disappears
- **Why:** raw stays untouched; you work on the copy.
- **Check:** clean rows + error rows = raw rows.

> SBA: SSIS Derived Column (TRIM + blank→NULL) and Data Conversion for 12 columns. **403,644 clean + 0 errors**.
> Money is DECIMAL, not FLOAT (FLOAT is approximate, totals drift).
> File: `ssis/02b-right-sized-expressions.md`, `ssis/03-source-query-right-sized.sql`, screenshots `02-trim-clean/`, `03-data-conversion/`, `04-clean-load/`

---

## Step 3. COUNT: rows and duplicates
- **Do:** `COUNT(*)`. Then look for exact duplicates: `GROUP BY` all columns `HAVING COUNT(*) > 1`.
- **Fix duplicates:** CTE + `ROW_NUMBER() OVER (PARTITION BY all columns ORDER BY ...)`, then `DELETE WHERE rn > 1`. **Run it as a SELECT first.**
- **Why:** duplicates double the money.
- **Rule:** remove duplicates **before** dropping any columns (rows can look the same on fewer columns).

> SBA: **309 groups, 401 extra rows** → 403,644 became **403,243**.
> File: `sql/02_remove_duplicates.sql`, screenshot `05-profiling/01-exact-duplicates-309-groups.png`

---

## Step 4. NULLS: count the empties in every column
- **Do:** one query, `SUM(CASE WHEN col IS NULL THEN 1 ELSE 0 END)` for each column.
- **Then ask for each column:** is NULL **expected** (it means something) or a **problem**?
- **Remember:** use `IS NULL`, never `= NULL` (that is never true).
- **Rule:** never delete a row just because it has a NULL.

> SBA: PaidInFullDate NULL 328,685 = expected (loan not paid off yet). ChargeOffDate NULL 395,052 = expected (most loans are not charged off).
> File: `sql/03_null_profiling.sql`, screenshot `05-profiling/02-null-counts-after-dedupe.png`

---

## Step 5. CATEGORIES: every value with its count
- **Do:** `SELECT col, COUNT(*) FROM t GROUP BY col ORDER BY 2 DESC` for each column you filter or group by.
- **Look for:** blanks, the same thing written two ways, odd spellings, values you don't recognise.

> SBA: LoanStatus had **"P I F"** with spaces inside (TRIM can't fix that). BusinessType 45 NULL. States: 54 values, incl. DC, PR, VI, GU (**4,424 loans** that need a region for security).
> File: `sql/04_category_profiling.sql`

---

## Step 6. NUMBERS: MIN, MAX, zeros, negatives
- **Do:** one SELECT with `MIN` and `MAX` of every number column. If an edge looks wrong, **count** it: `WHERE col = 0`, `WHERE col < 1`.
- **Ask:** can this number really be 0? Negative? This big?
- **Mistake I made:** GROUP BY on the same column gave every row. No GROUP BY for one answer.

> SBA: interest rate under 1% = **146**; term 0 months = **18**; jobs 0 = **47,288**; SBA guarantee $0 = **1**.
> File: `sql/05_number_range_profiling.sql`, screenshot `05-profiling/03-interest-rate-zero-87-rows.png`

---

## Step 7. DATES: earliest, latest, future
- **Do:** `MIN` and `MAX` of each date. Count dates **in the future** and dates **too old**.
- **Ask:** does the range match what the data should cover?

> SBA: ApprovalDate 2019-10-01 to 2026-09-30 = exactly FY2020-FY2026, clean. 1 payout date in the future (2027-04-05). 8 payouts before 2019.
> File: `sql/06_date_range_profiling.sql`, screenshot `06-date-profiling/`

---

## Step 8. CROSS-CHECK: columns that must agree
- **Do:** test rules between columns:
  - a part can't be bigger than the whole (guarantee > loan?)
  - things happen in order (paid off before approved? paid out before approved?)
  - status and date agree (status "charged off" but no charge-off date?)
- **Remember:** `OR` = either is true; `AND` = both must be true.

> SBA: paid off before approval **2**; payout before approval **44**; charge-off bigger than loan **430**; CHGOFF with no date **11**; 1 loan with a charge-off date but $0 amount.
> File: `sql/07_cross_column_checks.sql`, screenshot `07-cross-column/`

**Last check: formats.** Lengths of codes: `WHERE LEN(zip) <> 5`.
> SBA: BorrZip and BankZip all 5 characters. File: `sql/08_text_id_format_checks.sql`

---

## Step 9. DECIDE: one fix per finding, written down
For every finding, pick **one** of these and write **why** in a log:

| Option | When | SBA example |
|---|---|---|
| **Delete** | only true junk, like exact duplicates | 401 duplicate rows |
| **Set to NULL** | the value is impossible, but the row (the loan, its $) is real | jobs 0 → NULL (47,288); rate under 1% → NULL (146); bad dates → NULL |
| **Keep + flag** | looks odd but **you can't prove it's wrong** | charge-off > loan (430) → flag `IsChargeOffAboveLoan` |
| **Fix the label later** | a simple text fix | "P I F" → "Paid in Full" in Power Query |

**Safe UPDATE routine (always):**
1. `SELECT COUNT(*)` with the same WHERE → write the number down
2. `UPDATE ... WHERE ...` (**never without WHERE**)
3. "(N rows affected)" must equal step 1
4. run the check again → should be 0

**Cleaning split:** heavy work (dedupe, many rows) in **SQL**; simple label fixes in **Power Query**.

> File: `sql/09_apply_fixes.sql`, `docs/data-quality-log.md` (DQ-001 to DQ-017), `docs/decision-log.md`

---

## Step 10. BUILD: the star schema
- **Decide the grain first** (one row = one what?).
- **Order:** **drop** the fact first, then the dims. **Create** the dims first, then the fact. (The fact points to the dims with foreign keys.)
- **Each dim:**
  - surrogate key `INT IDENTITY(1,1)`
  - a **-1 "Unknown"** row (`SET IDENTITY_INSERT ON` → insert -1 → `OFF`)
  - one row per key: use `DISTINCT` or `GROUP BY` + `MAX`, so the fact can't double up
- **Fact:** load with **LEFT JOIN** to each dim and `ISNULL(key, -1)`. An INNER JOIN would silently drop loans.
- **Date dim:** build every day with a recursive CTE; DateKey = YYYYMMDD number.
- **Flags:** `CASE WHEN ... THEN 1 ELSE 0 END`.

> SBA: 6 dims (Date, LoanStatus, State + Region, Industry, Bank, Business) + FactLoan.
> If you hit "referenced by a FOREIGN KEY constraint", you dropped a dim before its fact.
> File: `sql/10_drop_old_tables.sql`, `sql/11_create_star_schema.sql`, `sql/11b_star_schema_create_and_load_only.sql`

---

## Step 11. VALIDATE: prove nothing was lost
- fact rows = clean source rows
- `SUM` of money in fact = `SUM` in source
- no NULL keys
- count of -1 (Unknown) per dim: does it make sense?
- flags = the numbers you found when profiling
- after loading into Power BI: row count still the same

> SBA: FactLoan **403,243** = source; flags **430 / 11 / 1**; still 403,243 after Close & Apply in Power BI.
> Screenshot: `09-star-schema/01-factloan-validation.png`

---

## Habits that saved me
- **Count first, change second.**
- **Write every finding, decision and number down as you go** (DQ log, decision log, journal).
- **Screenshot each finished step.**
- **Business question for every check:** number → what it means → so what.
- **If you can't prove a value is wrong, keep it and flag it.**

---

**Load → Copy → Count → Nulls → Categories → Numbers → Dates → Cross-check → Decide → Build → Validate**

---

## Key words

**NULL**
- A missing value. It means "we don't know".
- It is **not 0** and **not a space**.
- Find it with `IS NULL` (never `= NULL`).
- Example: JobsSupported = 0 really meant "not reported", so I changed it to NULL (47,288 loans). Now averages skip it instead of being pulled down.

**Unmatched record**
- A row that has **no partner** in the other table when you join.
- **INNER JOIN drops it** (the loan disappears from totals). **LEFT JOIN keeps it**, and then `ISNULL(key, -1)` sends it to the **-1 Unknown** row.
- How to find them:
  ```sql
  SELECT a.Code, COUNT(*) AS Rows
  FROM BigTable AS a
  LEFT JOIN LookupTable AS b ON b.Code = a.Code
  WHERE b.Code IS NULL          -- no partner found
  GROUP BY a.Code;              -- which codes are missing, and how many rows
  ```
- SBA example: checking BorrState against DimState found 0 unmatched states.

**Category column**
- A column that **puts rows into groups**. You filter or group by it. You **never add it up**.
- Test: can you say "how many loans in each ___?" If yes, it's a category.
- Examples: LoanStatus, BorrState, BusinessType.
- Check it with `SELECT col, COUNT(*) ... GROUP BY col`. Look for odd spellings, or two values that mean the same thing ("P I F", or "Unanswered" vs "Unknown").
- A number like the loan amount is a **measure**, not a category. You add measures up.
- Real life: in a shop, **Fruit / Drinks / Bread** are categories, and the **price** is the measure.
