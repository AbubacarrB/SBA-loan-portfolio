# SBA Loan Portfolio: End-to-End BI Project

<!-- Before pushing: move this file to the repo root (bi-portfolio/README.md). The links assume it sits there. -->

**In one line:** I turned 400K messy government loan records into a star schema and Power BI dashboards that show where the loan money goes and where it is being lost.

**🔗 Live dashboard:** [SBA Loan Portfolio (public, Power BI)](https://app.powerbi.com/view?r=eyJrIjoiYTc4YjRjYjYtNGFhYy00MWY2LWJmNTYtNmY1MTcyZjBjNTA4IiwidCI6ImQzMGYxYmFjLWE1MmQtNGQxMy1hYWIyLThmZjEyNjAzYWEzOCJ9): both dashboards, read-only, no sign-in. (The public copy has no RLS; the internal version with RLS is in my workspace.)

**Tools:** SQL Server Express · SSIS (Visual Studio) · T-SQL · Power BI Desktop · DAX · Power Query · Git

## Project status

| Part | Status |
|---|---|
| SSIS staging + clean load | ✅ Done |
| SQL cleaning + data-quality checks | ✅ Done (17 issues logged) |
| Star schema (FactLoan + 6 dimensions) | ✅ Done, validated |
| Power BI model + DAX measures | ✅ Done, reconciled to SQL |
| Dashboard 1: Loan Portfolio Overview | ✅ Done |
| Dashboard 2: Risk Analysis | ✅ Done |
| Row-level security (RLS) | ✅ Static roles + ✅ dynamic RLS (security table + USERPRINCIPALNAME) built and tested |
| Publish | ✅ Internal report (RLS) in My workspace + public copy on Publish to web |

---

## 1. The business problem

The SBA (Small Business Administration) guarantees loans that banks make to small businesses. A lending manager needs to know:

1. How much are we lending, and is it going up or down?
2. Where does the money go (which states, which industries)?
3. How much of it does the SBA guarantee (our risk)?
4. Where are loans going bad (charge-offs)?
5. Can each regional manager see only their own region? *(RLS: done)*

## 2. The dataset

- **Source:** SBA 7(a) FOIA loan data, FY2020 to present ([data.sba.gov](https://data.sba.gov/dataset/7-a-504-foia)). Public, real-world data.
- **Size:** one CSV, 42 columns, **403,644 rows** loaded, **403,243 loans** after removing duplicates.
- **Grain:** one row per approved loan.

## 3. Architecture

```
SBA CSV
  -> SSIS: staging load (stg.Loan7a, all text)
  -> SSIS: trim, blank -> NULL, data types, error rows redirected (stg.Loan7a_Clean)
  -> SQL: remove duplicates, profiling, fixes (sql/02 - sql/09)
  -> SQL: star schema in schema dw (sql/11, sql/11b)
  -> Power BI: model, Power Query labels, DAX measures, dashboards
```

**SSIS package:** [ssis/SBA Loan Portfolio.dtsx](ssis/SBA%20Loan%20Portfolio.dtsx) (how it works and how to open it: [ssis/README.md](ssis/README.md)).

**Star schema (schema `dw`):**

| Table | One row per | Used for |
|---|---|---|
| **FactLoan** | loan (403,243) | amounts, guarantee, charge-off, rate, term, 3 data-quality flags |
| DimDate | day (2019-2027) | calendar + SBA fiscal year (Oct-Sep); used 4 times (approval, payout, paid in full, charge-off) |
| DimLoanStatus | status | Paid in Full, Charged Off, etc. |
| DimState | borrower state | state name, **Census Region** (for RLS) |
| DimIndustry | NAICS code | industry and sector |
| DimBank | lender branch | bank name and address |
| DimBusiness | business type + age | corporation, sole proprietor, startup, etc. |

Every dimension (except dates) has an **Unknown row (key -1)**, so no loan is ever lost from the totals.

**Power BI model view:** FactLoan in the middle with 6 dimensions (one-to-many, single direction). DimDate has 1 active relationship (approval date) and 3 inactive ones (first disbursement, paid in full, charge-off) used with `USERELATIONSHIP`. The `sec UserRegionAccess` table has no relationship on purpose: dynamic RLS reads it with `USERPRINCIPALNAME()`.

![Power BI model view](screenshots/10-data-model/01-model-view.png)

Every column and measure is explained in [`docs/data-dictionary.md`](docs/data-dictionary.md).

## 4. Data quality highlights

I profiled every column in a fixed order: counts and duplicates, NULLs, categories, number ranges, dates, cross-column checks, text formats. 17 issues are logged in [`docs/data-quality-log.md`](docs/data-quality-log.md). A few examples:

- **401 exact duplicate rows** removed (ROW_NUMBER in a CTE).
- **47,288 loans with 0 jobs** set to NULL ("not reported", not zero).
- **146 interest rates under 1%** and **18 loans with a 0-month term** set to NULL, so averages stay honest.
- **Impossible dates** (paid out or paid off before approval, a payout date in 2027) set to NULL.
- **430 loans with a charge-off bigger than the loan:** kept and **flagged**, not deleted, because I could not prove they were wrong.
- **DC, Puerto Rico, Virgin Islands, Guam (4,424 loans)** mapped to a region, so no loan falls out of the regional security.

Every number was **reconciled between SQL and Power BI** (e.g. 403,243 loans and $213,009,293,318 in both).

## 5. Key DAX

| Measure | Idea |
|---|---|
| Total Approved, Loan Count | `SUM`, `COUNTROWS` |
| ChargeOff Rate % | `DIVIDE(charge-off $, approved $)` = **0.52%** overall |
| Total Approved PY, YoY % | `CALCULATE` + `SAMEPERIODLASTYEAR`, then `DIVIDE` |
| ChargeOff by ChargeOff Year | `USERELATIONSHIP` on an inactive date relationship (role-playing date) |
| Guarantee % | guaranteed $ / approved $ |
| Year Label (column) | newest year shows "2026 (Latest)", so the report opens on the latest year by itself |
| Color measures | red/green on KPI cards (for interest rate, down = green) |
| Loss Rate (100+ Loans) | `IF([Loan Count] > 100, [ChargeOff Rate %])`: no fake 100% rates from tiny groups |
| Loan Size Band (column) | `SWITCH(TRUE(), …)` puts each loan in a size band |
| ChargeOff Loan Count | `CALCULATE([Loan Count], GrossChargeOffAmount > 0)` |

Dynamic format strings keep the numbers readable ($ amounts, %, "+0.00 mo", "+0.00 pts").

## 6. Dashboard 1: Loan Portfolio Overview (done)

6 KPI cards with "vs last year", a year-over-year trend, Top 10 States, Top 10 Industries and an Azure bubble map of loan amount by state. Slicers: fiscal year, region, loan status.

![Dashboard 1](screenshots/12-dashboard1/14-final-dashboard1-azure-map.png)

**What it tells a manager (FY2026):**

- **$32.41bn approved, down 13%** from FY2025 (~$37bn, the peak year).
- **Loan count down 28%** but **average loan up 21% (~$578K)**: **fewer but bigger loans**, so fewer small businesses were reached.
- The SBA guarantees about **74%** of the money ($23.83bn).
- The money is concentrated in **California, Texas and Florida**, and in **hotels and restaurants** (hotels ~$15bn across all years). That is a concentration risk.
- Charge-offs by charge-off year are **rising** (~$0.47bn in FY2026) while they look low by approval year: loans need time to go bad ("loan seasoning").

## 7. Dashboard 2: Risk Analysis (done)

3 KPI cards (losses, loss rate, loans charged off), losses by the year they happened, Top 10 riskiest states, industries and lenders by loss rate, and loss rate by loan size. Same side panel and slicers as Dashboard 1.

**What it tells a manager (all years):**

- **$1.10bn lost** on about **8K loans**: a **0.52% loss rate** (52 cents per $100 lent), which is low.
- Losses by the year they happened **rise every year, to ~$0.47bn in FY2026** (loan seasoning).
- **Small loans are ~10x riskier:** under $150K lose **2.37%**, over $1M only **0.23%**.
- Riskiest industries: **real estate appraisers (~11%)**, **passenger car rental (~6%)**. Worst lenders lose **~8%**, about 15x the average. Hawaii and DC have the highest state rates (~1.2%).
- To stop tiny groups showing fake 100% rates, a measure only shows a rate for groups with **more than 100 loans** (Top N ranks before other visual filters run).

- **FY2026 (losses by the year they happened):** **$471.15M lost, +34.87%** vs FY2025, and **3,889 loans charged off, +63.40%** (shown in red: losses up = bad). The cards first counted losses by approval year and showed only $80K; switching to the charge-off date (USERELATIONSHIP) fixed it.
- The year slicer filters only the "this year" cards; the risk charts use all years (lifetime risk), set with Edit interactions.

![Dashboard 2](screenshots/13-dashboard2/07-final-dashboard2.png)

## 7b. Row-level security

One report; each regional manager sees only their Census region, leadership sees everything. Rules sit on `DimState[Region]` (e.g. `[Region] == "West"`) and flow to every loan through the relationship. Tested with **View as** in Desktop: the West manager sees **$9.05bn** approved.

**Dynamic RLS:** a SQL security table `sec.UserRegionAccess` maps each user's email to a region ([`sql/12_security_table.sql`](sql/12_security_table.sql)). One role, **Regional Manager**, filters DimState to the region of the logged-in user:

```DAX
[Region] IN CALCULATETABLE(VALUES('sec UserRegionAccess'[Region]), 'sec UserRegionAccess'[UserEmail] = USERPRINCIPALNAME())
```

Viewing as the West manager, the Risk page shows **$281.16M** losses (vs $1.10bn), a **0.46%** loss rate and only West states. A new manager is one new row in SQL, not a new role. Leadership has a role with no rule. How-to: [`docs/rls-how-to.md`](docs/rls-how-to.md).

![RLS View as West](screenshots/14-rls/01-view-as-west-manager-d1.png)

![Dynamic RLS West manager](screenshots/14-rls/02-dynamic-rls-west-manager-d2.png)

## 8. What's next

- 🚧 **RLS test log:** every role and an unknown user tested, regions add up to the total.

## 7c. Publishing

- **Internal report** (with RLS) published to **My workspace**.
- **Public copy** ([live link](https://app.powerbi.com/view?r=eyJrIjoiYTc4YjRjYjYtNGFhYy00MWY2LWJmNTYtNmY1MTcyZjBjNTA4IiwidCI6ImQzMGYxYmFjLWE1MmQtNGQxMy1hYWIyLThmZjEyNjAzYWEzOCJ9)): Publish to web can't apply RLS, so the public copy has the roles and the security table (emails) removed. Anyone with the link can view it read-only.
- Map upgraded from the retiring Bing map to **Azure Maps**.
- Free licence: roles can't be tested or assigned in the Service, so RLS is proven in Desktop with View as.

## 9. Folder structure

```
bi-portfolio/
  sql/          01-11  database, staging, duplicates, profiling, fixes, star schema
  ssis/         SSIS package (.dtsx), expressions and source query
  docs/         requirements, data dictionary, data-quality log, decision log,
                progress log, project journal, dashboard how-to guides, RLS plan
  screenshots/  proof of each step (staging load -> dashboard)
```

## 10. Screenshots

| Step | Screenshot |
|---|---|
| SSIS staging load, 403,644 rows | [screenshots/01-staging-load/04-ssis-dataflow-403644-rows.png](screenshots/01-staging-load/04-ssis-dataflow-403644-rows.png) |
| SSIS trim + blank to NULL | [screenshots/02-trim-clean/](screenshots/02-trim-clean/) |
| Data conversion + error output | [screenshots/03-data-conversion/02-error-output-redirect-row.png](screenshots/03-data-conversion/02-error-output-redirect-row.png) |
| Duplicates found | [screenshots/05-profiling/01-exact-duplicates-309-groups.png](screenshots/05-profiling/01-exact-duplicates-309-groups.png) |
| Charge-off bigger than loan (430) | [screenshots/07-cross-column/01-chargeoff-bigger-than-loan-430.png](screenshots/07-cross-column/01-chargeoff-bigger-than-loan-430.png) |
| FactLoan validation | [screenshots/09-star-schema/01-factloan-validation.png](screenshots/09-star-schema/01-factloan-validation.png) |
| Power BI model view | [screenshots/10-data-model/01-model-view.png](screenshots/10-data-model/01-model-view.png) |
| YoY combo chart | [screenshots/11-dax-yoy/01-yoy-combo-chart.png](screenshots/11-dax-yoy/01-yoy-combo-chart.png) |
| Charge-offs by charge-off year | [screenshots/11-dax-yoy/02-chargeoff-by-chargeoff-year.png](screenshots/11-dax-yoy/02-chargeoff-by-chargeoff-year.png) |
| Dashboard 1, final (Azure map) | [screenshots/12-dashboard1/14-final-dashboard1-azure-map.png](screenshots/12-dashboard1/14-final-dashboard1-azure-map.png) |
| Dashboard 2, first draft | [screenshots/13-dashboard2/01-first-draft.png](screenshots/13-dashboard2/01-first-draft.png) |
| Dashboard 2, Loss Rate (100+ Loans) fix | [screenshots/13-dashboard2/05-loss-rate-100plus-column-chart.png](screenshots/13-dashboard2/05-loss-rate-100plus-column-chart.png) |
| Dashboard 2, final | [screenshots/13-dashboard2/07-final-dashboard2.png](screenshots/13-dashboard2/07-final-dashboard2.png) |
| RLS: View as West Manager | [screenshots/14-rls/01-view-as-west-manager-d1.png](screenshots/14-rls/01-view-as-west-manager-d1.png) |
| Dynamic RLS: West manager, Risk page | [screenshots/14-rls/02-dynamic-rls-west-manager-d2.png](screenshots/14-rls/02-dynamic-rls-west-manager-d2.png) |

## 11. Read more

- [`docs/project-journal.md`](docs/project-journal.md): the whole project, step by step
- [`docs/decision-log.md`](docs/decision-log.md): every decision and why
- [`docs/business-requirements.md`](docs/business-requirements.md): the brief
- [`docs/data-dictionary.md`](docs/data-dictionary.md): every table, column and measure
- [`docs/data-quality-log.md`](docs/data-quality-log.md): every data problem found and what I did
- [`docs/dashboard1-how-to.md`](docs/dashboard1-how-to.md), [`docs/dashboard2-how-to.md`](docs/dashboard2-how-to.md): how each dashboard was built
- [`docs/rls-plan.md`](docs/rls-plan.md): the security plan
- [`docs/rls-how-to.md`](docs/rls-how-to.md): how RLS was built and tested
