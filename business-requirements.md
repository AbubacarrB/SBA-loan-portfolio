# Project Charter & Requirements: SBA 7(a) Loan Portfolio Analytics

| | |
|---|---|
| **Sponsor / stakeholder** | Head of Lending Analytics (your manager) |
| **BI Developer / Analyst** | Abubacarr |
| **Source system** | SBA 7(a) FOIA loan extract, FY2020 to present (data.sba.gov), refreshed quarterly |
| **Stack** | SQL Server, SSIS, Power BI Desktop + Service, Git/GitHub |
| **Version** | v2.0, 25 Nov 2026 (v1 covered build only; v2 covers the full delivery lifecycle) |

This project runs the way a real BI team delivers work: requirements → design → build → test → deploy → UAT → go-live → support. **Nothing moves to the next phase without my sign-off.** Each phase ends with a review where I ask questions, push back, and approve it or send it back.

---

## 1. Business context

We manage a national portfolio of SBA-guaranteed small business loans. Today leadership answers portfolio questions from a raw extract that nobody trusts, and every analyst gets different numbers. The goals are:

1. A **single governed source of truth** (the data warehouse).
2. **Two certified Power BI reports**, distributed through an App.
3. **Regional managers see only their region; leadership sees everything.**
4. **Automated quarterly refresh** with no manual steps.

## 2. Business questions

**Dashboard 1: Loan Portfolio Overview**
1. Loans approved (count and $) by fiscal year, quarter and month, with YoY growth
2. SBA guaranteed $ and average guarantee %
3. Lending by industry and by state, with a map
4. Top lenders by volume and by $
5. Average loan size, term and interest rate, fixed vs variable
6. Jobs supported per $1M lent
7. Franchise vs non-franchise, and new vs existing business

**Dashboard 2: Credit Risk & Lender Performance**
1. Charge-off rate (count and $) and its trend
2. Highest-risk industries, states and lenders, using a minimum-volume threshold you propose and justify
3. Time from approval to charge-off
4. Portfolio mix: paid in full / active / charged off / other
5. Risk by business age, loan size band and term

---

## 3. Delivery phases and deliverables

### Phase 0: Requirements & planning
| # | Deliverable | What "done" looks like |
|---|---|---|
| 0.1 | **Requirements gathering** | You interview me: send me your questions and I answer as the stakeholder. Capture the answers. |
| 0.2 | **KPI definition sheet** | Every KPI has a name, business definition, formula, filters, owner and an example value. I sign it off. Arguments over "what counts as a charge-off" get settled here, not in UAT. |
| 0.3 | **Wireframes / mockups** | A low-fidelity sketch of both dashboards (PowerPoint, Figma or paper photos). I approve the layout before you build. |
| 0.4 | **Backlog** | User stories on a board (GitHub Projects or Azure DevOps), e.g. *"As a regional manager I want to see charge-off rate for my region so that…"*, each with acceptance criteria. Work runs in short sprints. |

### Phase 1: Source analysis
| # | Deliverable | Done when |
|---|---|---|
| 1.1 | **Staging load** (raw file → `stg`) | Row count in SQL = file rows. The package re-runs cleanly. |
| 1.2 | **Data profiling report** | For every column: data type, % null/blank, distinct count, min/max, top values, and anything odd. SQL scripts saved in the repo. |
| 1.3 | **Source data dictionary** | Every source column described in business language. |
| 1.4 | **Data Quality Log** | Each issue you find: description, rows affected, business impact, decision, who approved it. **I won't tell you what's wrong with the data.** Bring me what you find and recommend how to handle it. Some decisions need my approval. |

### Phase 2: Design
| # | Deliverable | Done when |
|---|---|---|
| 2.1 | **Dimensional model design** | ERD diagram, grain statement for each fact, SCD type for each dimension with the reason, surrogate keys, Unknown members. Reviewed in a design review with me. |
| 2.2 | **Source-to-target mapping (STTM)** | For every target column: source column(s), transformation rule, data type, default for bad or missing values, and DQ Log reference. This is the document a new developer would use to rebuild your ETL. |
| 2.3 | **Naming & coding standards** | Table, column, package and measure naming conventions written down and followed. |

### Phase 3: ETL build (SSIS)
| # | Requirement |
|---|---|
| 3.1 | **Project deployment model** with project parameters (server, database, file path). No hard-coded paths. |
| 3.2 | **Package structure**: master package → staging → dimensions → facts, run in order. |
| 3.3 | **Logging**: every run writes to `etl.LoadBatch` (start, end, status, rows read/inserted/updated/rejected). |
| 3.4 | **Error handling**: bad rows are redirected to `etl.RejectedRow` with a reason. OnError event handlers mark the batch as Failed. One bad row must never fail the whole load. |
| 3.5 | **Incremental load**: SBA republishes the file every quarter with new loans and **status changes on existing loans**. The second load must insert new loans, update changed ones and create no duplicates. You'll need to work out how to identify a loan. |
| 3.6 | **Re-runnable / restartable**: running the same file twice gives the same result. |
| 3.7 | **Deployment**: deploy to the **SSIS Catalog (SSISDB)** with a Dev and a Prod environment, and schedule it with a **SQL Server Agent job**. |

### Phase 4: Data validation & testing
| # | Deliverable | Done when |
|---|---|---|
| 4.1 | **Reconciliation checks** | Source rows = staging rows = fact rows + rejected rows. Total gross approval matches the source file. Saved as a SQL script that runs after every load. |
| 4.2 | **Test case log** | Test ID, what's tested, expected result, actual result, pass/fail. It covers ETL, measures and RLS. |
| 4.3 | **Report-to-SQL tie-out** | Five headline numbers on the dashboard match independent SQL queries. |

### Phase 5: Semantic model (Power BI)
| # | Requirement |
|---|---|
| 5.1 | Star schema in the model: single-direction relationships, no bi-directional relationships without a written reason. |
| 5.2 | A proper **date table**, marked as a date table, with fiscal year (SBA fiscal year starts 1 October). Role-playing dates handled deliberately. |
| 5.3 | **All numbers come from explicit DAX measures**, with no implicit sums. Measures go in display folders, each with a description. Technical keys are hidden. |
| 5.4 | **DAX documentation**: each measure's purpose, formula and an example. Time intelligence covers YTD, prior year and YoY %. |
| 5.5 | **Performance**: check slow visuals with Performance Analyzer and fix anything over 2 seconds. Keep the model lean by removing unused columns. |
| 5.6 | Save as a **Power BI Project (.pbip)** so the model and report are in Git as text files. |

### Phase 6: Security
| # | Requirement |
|---|---|
| 6.1 | **Dynamic RLS**: `sec.UserRegionAccess` table in SQL (user email → region), loaded into the model, with a role filter using `USERPRINCIPALNAME()`. |
| 6.2 | Roles: **Regional Manager** (their region only), **Leadership** (all), and a decision on what happens to a user who isn't in the security table (should they see nothing or everything? Recommend one). |
| 6.3 | **Testing**: "View as" in Desktop with at least three test users, plus a test in the Service. Results go in the test log. |
| 6.4 | **Access design**: who gets which workspace role (Admin / Member / Contributor / Viewer), who gets App access, and how RLS role membership is assigned. Also: why should a regional manager *not* be a workspace Member? |
| 6.5 | **Access request process**: how a new manager gets access (request, approval, security table row, App audience). |

### Phase 7: Report build
| # | Requirement |
|---|---|
| 7.1 | Follows the approved wireframes. One theme (JSON) and consistent formatting. |
| 7.2 | Drill-through from summary to loan detail, tooltips, and bookmarks where useful. |
| 7.3 | Every page answers questions from section 2. Label which page answers which question. |
| 7.4 | Accessibility: readable colours, alt text, sensible tab order. |
| 7.5 | Mobile layout for Dashboard 1. |

### Phase 8: Deployment & operations
| # | Requirement |
|---|---|
| 8.1 | **Workspaces**: separate **Dev** and **Prod** workspaces (add Test if your licence allows deployment pipelines). |
| 8.2 | **Promotion**: a documented way to move Dev → Prod, using deployment pipelines or parameterised publishing. Prod points at the Prod database. |
| 8.3 | **On-premises data gateway** installed and configured so the Service can reach your SQL Server. |
| 8.4 | **Scheduled refresh** after the SSIS job finishes, with refresh failure notifications switched on. |
| 8.5 | **Endorsement**: the Prod semantic model is marked Promoted or Certified, with a description. |
| 8.6 | **Runbook**: what to do when the SSIS job fails, a refresh fails, or numbers look wrong. |

> **Licensing decision (25 Nov 2026): Power BI Free.** Phases 6, 8 and 10 are adjusted as follows:
> - **Build and test everything in Power BI Desktop.** Dynamic RLS and "View as" testing work fully in Desktop on a free licence, so 6.1–6.3 are unchanged.
> - **Power BI Service** needs a work or school email. Personal addresses such as Gmail or Outlook can't sign in. If you have one, publish to **My workspace**, set up the gateway and scheduled refresh there (8.3–8.4), and take screenshots as evidence.
> - **Workspaces, Apps, sharing, deployment pipelines, endorsement and RLS role assignment in the Service** need Pro, PPU or Fabric capacity. For 6.4–6.5, 8.1–8.2, 8.5 and 10.1, deliver a **written deployment & access plan** instead: Dev/Test/Prod workspaces, who gets which role, how the App audiences are set up, and the promotion steps. In an interview, saying "here's how I'd deploy it and why" counts as long as the design is right.
> - **Optional:** if you get a work or school account, start the **60-day Fabric free trial** at the very end of the project and demo the real workspaces, App and RLS in the Service. Don't start it early or it'll expire before you need it.

### Phase 9: UAT
| # | Deliverable | Done when |
|---|---|---|
| 9.1 | **UAT plan & test script** | Scenarios for me to run, e.g. "log in as the South manager, check you only see South states". |
| 9.2 | **Feedback log** | I'll give you feedback and change requests during UAT. Each item is logged as bug or enhancement, then fixed, deferred or rejected, with a reason. |
| 9.3 | **UAT sign-off** | A written approval from me. |

### Phase 10: Go-live & handover
| # | Deliverable |
|---|---|
| 10.1 | **Publish the App** with audiences (Leadership, Regional Managers). |
| 10.2 | **User guide** (1–2 pages): what each page answers and how to use the filters. |
| 10.3 | **Release notes** for v1.0. |
| 10.4 | **Handover document**: architecture, schedules, owners, known limitations. |

### Phase 11: Source control & portfolio
| # | Requirement |
|---|---|
| 11.1 | GitHub repo: `/sql`, `/ssis`, `/powerbi` (.pbip), `/docs`, `/tests`. |
| 11.2 | Work on branches and merge via pull requests with a description, like on a team. |
| 11.3 | **README**: business problem, architecture diagram, model diagram, screenshots, key DAX, DQ findings, how to run it, and what you'd do next. |
| 11.4 | No secrets in the repo: no passwords or real emails, and connection strings come from parameters. |

---

## 4. Ways of working

- **Status update** to me at the end of each working session: done, next, blockers. Three lines.
- **Ask before assuming.** Anything that changes a number leadership sees needs my decision, and it goes in the DQ Log.
- **Ask me how to use a tool any time.** That's not cheating; in a real job you'd ask a senior colleague.

## 5. Current assignment

**Phase 0.1 and 1.1:**
1. Send me your **requirements-gathering questions**: what you'd ask a real stakeholder in a kickoff meeting.
2. Finish the **staging load** and send me the SQL row count next to the file's row count.
