# Data Dictionary: SBA 7(a) Loan Portfolio

Every table, column and DAX measure in the project, in plain words.

- **Database:** `UrbanNestDW` on `localhost\SQLEXPRESS`
- **Schema:** `dw` (star schema, built by `sql/11b_star_schema_create_and_load_only.sql`)
- **Model:** 1 fact table (FactLoan) + 6 dimensions. All relationships are one-to-many, single direction, from the dimension to FactLoan.
- **Unknown rows:** every dimension except DimDate has a row with key **-1** called "Unknown". A loan with a missing value points there, so no loan drops out of the totals.

_Last updated: 12 Dec 2026_

---

## 1. Tables at a glance

| Table | Type | One row per | Rows | Joins to FactLoan on |
|---|---|---|---|---|
| FactLoan | Fact | approved loan | 403,243 | (the centre) |
| DimDate | Dimension | calendar day, 1 Jan 2019 to 31 Dec 2027 | 3,287 | DateKey (4 times, see below) |
| DimLoanStatus | Dimension | loan status | 5 + Unknown | LoanStatusKey |
| DimState | Dimension | borrower state or territory | states + DC + territories + Unknown | StateKey |
| DimIndustry | Dimension | NAICS industry code | one per code + Unknown | IndustryKey |
| DimBank | Dimension | lender branch (LocationID) | one per branch + Unknown | BankKey |
| DimBusiness | Dimension | business type + business age pair | one per pair + Unknown | BusinessKey |
| Measures | Power BI only | (holds DAX measures, no data) | - | - |
| Color Measures | Power BI only | (holds color measures, no data) | - | - |

**DimDate is used 4 times (role-playing dimension):**

| FactLoan column | Relationship in Power BI |
|---|---|
| ApprovalDateKey | **Active** (solid line). All normal measures use this one. |
| ChargeOffDateKey | Inactive (dotted). Switched on with USERELATIONSHIP. |
| FirstDisbursementDateKey | Inactive (dotted). |
| PaidInFullDateKey | Inactive (dotted). |

---

## 2. FactLoan (one row per loan)

| Column | Type | What it means |
|---|---|---|
| LoanKey | INT, primary key | A number that identifies each loan row (surrogate key). |
| ApprovalDateKey | INT, not null | The day the loan was approved, as YYYYMMDD. Links to DimDate. |
| FirstDisbursementDateKey | INT, null | The day the money was first paid out. NULL = not paid out yet or unknown. |
| PaidInFullDateKey | INT, null | The day the loan was fully paid back. NULL = not paid back yet. |
| ChargeOffDateKey | INT, null | The day the loan was written off as a loss. NULL = never written off. |
| LoanStatusKey | INT | Links to DimLoanStatus. |
| StateKey | INT | Borrower's state. Links to DimState. |
| IndustryKey | INT | Borrower's industry. Links to DimIndustry. |
| BankKey | INT | The lender branch. Links to DimBank. |
| BusinessKey | INT | Business type and age. Links to DimBusiness. |
| ApprovalFY | INT | SBA fiscal year of approval (from the source file). |
| ProcessingMethod | NVARCHAR(50) | The SBA program or process used to approve the loan. |
| FixedorVariableInterestInd | NCHAR(1) | F = fixed rate, V = variable rate. |
| RevolverStatus | NCHAR(1) | Whether the loan is a revolving line of credit. |
| CollateralInd | NCHAR(1) | Whether the loan has collateral (Y/N). |
| SoldSecMrktInd | NCHAR(1) | Whether the loan was sold on the secondary market. |
| GrossApproval | DECIMAL(18,2) | **Total loan amount approved, in $.** Main money column. |
| SBAGuaranteedApproval | DECIMAL(18,2) | The part of the loan the SBA promises to repay if the borrower fails, in $. |
| GrossChargeOffAmount | DECIMAL(18,2) | Money lost (written off) on the loan, in $. 0 = no loss. |
| InitialInterestRate | DECIMAL(9,4) | Interest rate at approval, stored as a number like 9.48 (means 9.48%). |
| TermInMonths | INT | How long the borrower has to repay, in months. |
| JobsSupported | INT | Jobs the business says the loan supports. NULL = not reported. |
| IsChargeOffAboveLoan | BIT (0/1) | Flag: 1 = loss is bigger than the loan (430 loans). Kept, not deleted. |
| IsChargeOffNoDate | BIT (0/1) | Flag: 1 = status is Charged Off but there is no charge-off date (11 loans). |
| IsChargeOffDateNoAmount | BIT (0/1) | Flag: 1 = charge-off date and amount disagree (1 loan). |
| **Loan Size Band** | Calculated column (DAX) | Puts each loan in a size group: Under $150K, $150K-$500K, $500K-$1M, Over $1M. Used on the Dashboard 2 axis. |

---

## 3. DimDate (one row per day)

| Column | Type | What it means |
|---|---|---|
| DateKey | INT, primary key | The date as YYYYMMDD (e.g. 20260930). Stays a whole number (never change its type). |
| FullDate | DATE | The real date. Used by time-intelligence DAX (SAMEPERIODLASTYEAR). Table is **marked as date table** on this column. |
| CalendarYear | INT | Normal year (Jan-Dec). |
| CalendarQuarter | TINYINT | Normal quarter 1-4. |
| MonthNumber | TINYINT | 1-12. |
| MonthName | NVARCHAR(10) | January... Sorted by MonthNumber. |
| MonthShort | NCHAR(3) | Jan... Sorted by MonthNumber. |
| YearMonth | INT | YYYYMM, e.g. 202609. |
| DayOfMonth | TINYINT | 1-31. |
| DayName | NVARCHAR(10) | Monday... Sorted by DayOfWeekNumber. |
| DayOfWeekNumber | TINYINT | Day number in the week. |
| IsWeekend | BIT | 1 = Saturday or Sunday. |
| FiscalYear | INT | **SBA fiscal year (Oct-Sep).** FY2026 = 1 Oct 2025 to 30 Sep 2026. Used on every year slicer and chart. |
| FiscalQuarter | TINYINT | Fiscal quarter 1-4 (Q1 = Oct-Dec). |
| FiscalMonthNumber | TINYINT | Fiscal month 1-12 (1 = October). |
| **Year Label** | Calculated column (DAX) | Shows the newest fiscal year with loans as "2026 (Latest)", other years as "2025" etc. Used in the year slicer so the report opens on the newest year by itself. Sorted by FiscalYear. |

---

## 4. DimLoanStatus

| Column | Type | What it means |
|---|---|---|
| LoanStatusKey | INT, primary key | -1 = Unknown. |
| LoanStatusCode | NVARCHAR(20) | Status code from the SBA file. |
| **LoanStatusName** | Power Query column | Readable name: Paid in Full, Charged Off, Committed, Cancelled, Exempt, Unknown. Used in slicers. |

---

## 5. DimState

| Column | Type | What it means |
|---|---|---|
| StateKey | INT, primary key | -1 = Unknown. |
| StateCode | NCHAR(2) | Two-letter code (CA, TX...). |
| StateName | NVARCHAR(50) | Full name. Data category = State or Province (so the map reads it right). |
| Region | NVARCHAR(20) | **Census region:** Northeast, Midwest, South, West (+ Unknown). DC and territories are mapped to a region too. **Used for RLS.** |
| Division | NVARCHAR(30) | Census division (e.g. New England). |
| IsTerritory | BIT | 1 = Puerto Rico, Virgin Islands, Guam etc. |

---

## 6. DimIndustry

| Column | Type | What it means |
|---|---|---|
| IndustryKey | INT, primary key | -1 = Unknown. |
| NaicsCode | NVARCHAR(6) | 6-digit industry code (NAICS). |
| NaicsDescription | NVARCHAR(150) | Industry name (e.g. Hotels (except Casino Hotels) and Motels). Capitalized in Power Query. |
| SectorCode | NVARCHAR(5) | First 2 digits of NAICS = sector. |
| SectorName | NVARCHAR(100) | Sector name (e.g. Accommodation and Food Services). |

---

## 7. DimBank

| Column | Type | What it means |
|---|---|---|
| BankKey | INT, primary key | -1 = Unknown. |
| LocationID | NVARCHAR(10) | SBA's ID for the lender branch (business key). |
| BankName | NVARCHAR(100) | Lender name. Capitalized in Power Query. |
| BankFDICNumber | NVARCHAR(10) | FDIC number (banks). |
| BankNCUANumber | NVARCHAR(10) | NCUA number (credit unions). Mostly empty. |
| BankStreet, BankCity, BankState, BankZip | text | Lender branch address. ZIP is text so leading zeros stay. |

---

## 8. DimBusiness

| Column | Type | What it means |
|---|---|---|
| BusinessKey | INT, primary key | -1 = Unknown. |
| BusinessType | NVARCHAR(20) | Legal type of the business (e.g. corporation, individual). NULL shown as Unknown. |
| BusinessAge | NVARCHAR(50) | How old the business is (startup, existing 2+ years...). "Unanswered" shown as Unknown. |

---

## 9. DAX measures (Measures table)

All measures follow the **active** approval-date relationship unless they say otherwise.

### Lending (Dashboard 1)

| Measure | Formula | What it answers | All years |
|---|---|---|---|
| Total Approved | `SUM(FactLoan[GrossApproval])` | How much money did we approve? | $213.01bn |
| Loan Count | `COUNTROWS(FactLoan)` | How many loans? | 403,243 |
| Avg Loan Size | `AVERAGE(FactLoan[GrossApproval])` | How big is a typical loan? | ~$528.24K |
| Avg Interest Rate | `AVERAGE(FactLoan[InitialInterestRate])` | What rate do borrowers pay? Format `0.00\%`. | 8.84% |
| Avg Term | `AVERAGE(FactLoan[TermInMonths])` | How long do they have to repay? | 138.17 months |
| Total Guaranteed | `SUM(FactLoan[SBAGuaranteedApproval])` | How much does the SBA promise to cover? | $160.32bn |
| Guarantee % | `DIVIDE(SUM(FactLoan[SBAGuaranteedApproval]), [Total Approved])` | What share of the money does the SBA back? | 75.26% |

### Last year comparisons (Dashboard 1 KPI cards)

| Measure | Formula | What it answers |
|---|---|---|
| Total Approved PY | `CALCULATE([Total Approved], SAMEPERIODLASTYEAR(DimDate[FullDate]))` | Same number, one year earlier. |
| Total Approved YoY % | `DIVIDE([Total Approved] - [Total Approved PY], [Total Approved PY])` | Did lending grow or shrink? (FY2026: -13.05%) |
| Loan Count PY | `CALCULATE([Loan Count], SAMEPERIODLASTYEAR(DimDate[FullDate]))` | Loans last year. |
| Loan Count YoY % | `DIVIDE([Loan Count] - [Loan Count PY], [Loan Count PY])` | FY2026: -28.10% |
| Avg Loan Size PY | `CALCULATE([Avg Loan Size], SAMEPERIODLASTYEAR(DimDate[FullDate]))` | Avg loan last year. |
| Avg Loan Size YoY % | `DIVIDE([Avg Loan Size] - [Avg Loan Size PY], [Avg Loan Size PY])` | FY2026: +20.93% |
| Avg Interest Rate PY | `CALCULATE([Avg Interest Rate], SAMEPERIODLASTYEAR(DimDate[FullDate]))` | Rate last year. |
| Avg Interest Rate Change | `[Avg Interest Rate] - [Avg Interest Rate PY]` | Change in points (format `+0.00" pts"`). |
| Avg Term PY | `CALCULATE([Avg Term], SAMEPERIODLASTYEAR(DimDate[FullDate]))` | Term last year. |
| Avg Term Change | `[Avg Term] - [Avg Term PY]` | Change in months (format `+0.00" mo"`). |

### Risk (Dashboard 2)

| Measure | Formula | What it answers | All years |
|---|---|---|---|
| Total ChargeOff | `SUM(FactLoan[GrossChargeOffAmount])` | How much money did we lose? | $1.10bn |
| ChargeOff Rate % | `DIVIDE([Total ChargeOff], [Total Approved])` | Losses per $ lent (low = good). | 0.52% |
| ChargeOff Loan Count | `CALCULATE([Loan Count], FactLoan[GrossChargeOffAmount] > 0)` | How many loans went bad? | ~8K |
| ChargeOff by ChargeOff Year | `CALCULATE([Total ChargeOff], USERELATIONSHIP(FactLoan[ChargeOffDateKey], DimDate[DateKey]))` | Losses in the year they **happened** (not the approval year). | FY2026 ~$0.47bn |
| Loss Rate (100+ Loans) | `IF([Loan Count] > 100, [ChargeOff Rate %])` | Loss rate only for groups big enough to trust (no fake 100% from 1-2 loans). | - |

### Loss cards by charge-off year (Dashboard 2 cards, 14 Dec)

These use the **charge-off date** (USERELATIONSHIP), so a year means "money lost in that year". FY2026 values shown.

| Measure | Formula | What it answers | FY2026 |
|---|---|---|---|
| ChargeOff PY | `CALCULATE([ChargeOff by ChargeOff Year], SAMEPERIODLASTYEAR(DimDate[FullDate]))` | Losses last year. | - |
| ChargeOff YoY % | `DIVIDE([ChargeOff by ChargeOff Year] - [ChargeOff PY], [ChargeOff PY])` | Are losses growing? | +34.87% (on $471.15M) |
| Loans Charged Off (by ChargeOff Year) | `CALCULATE([ChargeOff Loan Count], USERELATIONSHIP(FactLoan[ChargeOffDateKey], DimDate[DateKey]))` | How many loans went bad this year? | 3,889 |
| ChargeOff Loan Count PY | `CALCULATE([Loans Charged Off (by ChargeOff Year)], SAMEPERIODLASTYEAR(DimDate[FullDate]))` | Loans charged off last year. | - |
| ChargeOff Loan Count YoY % | `DIVIDE([Loans Charged Off (by ChargeOff Year)] - [ChargeOff Loan Count PY], [ChargeOff Loan Count PY])` | Is the count growing? | +63.40% |
| ChargeOff Rate PY | `CALCULATE([ChargeOff Rate %], SAMEPERIODLASTYEAR(DimDate[FullDate]))` | Loss rate last year (approval date). Not on a card. | - |
| ChargeOff Rate Change | `([ChargeOff Rate %] - [ChargeOff Rate PY]) * 100` | Change in points. Not on a card (D-062). | - |

**Note:** in the .pbix the measures table is named **DAX Measures (1)**.

## 10. Color Measures table

Used with fx > Field value on card reference labels. Red `#D64550`, green `#2E9E5B`.

| Measure | Rule |
|---|---|
| Approved YoY Color | Red if Total Approved YoY % < 0, else green. |
| Loan Count YoY Color | Red if Loan Count YoY % < 0, else green. |
| Interest Rate Color | Swapped: green if Avg Interest Rate Change < 0 (cheaper for borrowers), else red. |
| Loss Color | Losses: red if ChargeOff YoY % > 0, else green (up = bad). |
| Loss Rate Color | Red if ChargeOff Rate Change > 0, else green. (Card label later removed.) |
| Loans Charged Off Color | Red if ChargeOff Loan Count YoY % > 0, else green. |

The table itself: `Color Measures = ROW("Temp", BLANK())` (1 row, 1 hidden column; only holds measures). The 3 loss colors live here; the Dashboard 1 colors are to be moved here.

## 10b. Security roles (RLS, static, 14 Dec)

All rules are on **DimState**; the filter flows to FactLoan through the relationship.

| Role | DAX rule | Sees |
|---|---|---|
| West Manager | `[Region] == "West"` | West states |
| Midwest | `[Region] == "Midwest"` | Midwest states |
| Northeast | `[Region] == "Northeast"` | Northeast states |
| South | `[Region] == "South"` | South states + DC, PR, VI |
| Leadership | none | Everything (incl. Unknown region) |

## 10c. Security table + dynamic role (15 Dec)

**SQL table `sec.UserRegionAccess`** (UrbanNestDW, `sql/12_security_table.sql`). In Power BI: **'sec UserRegionAccess'**, hidden, no relationship.

| Column | Type | Meaning |
|---|---|---|
| UserEmail | NVARCHAR(100), PRIMARY KEY | Login email of the user (one row per person) |
| Region | NVARCHAR(50) | Region they may see; must match DimState[Region] |

Rows: midwest / northeast / south / west.manager@sbaloans.com (test users) → their region; my own work account → South.

| Role | DAX rule (on DimState) | Sees |
|---|---|---|
| Regional Manager | `[Region] IN CALCULATETABLE(VALUES('sec UserRegionAccess'[Region]), 'sec UserRegionAccess'[UserEmail] = USERPRINCIPALNAME())` | Region(s) of the logged-in email; not in table = nothing |
| Leadership | none | Everything |

The static roles in 10b are kept.

## 11. Number formats

| Kind | Format string | Example |
|---|---|---|
| Money | `$#,0.00` (card adds bn/K) | $213.01bn |
| Interest rate | `0.00\%` (shows % without x100) | 8.84% |
| Percent measures | Percentage, 2 decimals | 0.52% |
| Changes | `+0.00" pts"`, `+0.00" mo"` | +1.50 mo (made-up example) |
| Counts | Whole number | 8K |

## 12. Related docs

- How each measure was built, click by click: `docs/dashboard1-how-to.md`, `docs/dashboard2-how-to.md`
- Why each choice was made: `docs/decision-log.md`
- Data problems found and fixed: `docs/data-quality-log.md`
- Star schema SQL: `sql/11b_star_schema_create_and_load_only.sql`
