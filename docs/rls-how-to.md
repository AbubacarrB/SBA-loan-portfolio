# How I built row-level security (RLS): step by step

Every click, every rule, every mistake (night of 14 Dec 2026, ~4–5 am).
Short version: `docs/project-journal.md` Step 28. Decisions: D-063, D-064. Plan for the dynamic version: `docs/rls-plan.md`.

**Where we are:** data ✅ > clean ✅ > star schema ✅ > model/DAX ✅ > Dashboard 1 ✅ > Dashboard 2 ✅ > **RLS: static ✅, dynamic ✅ (15 Dec)** > publish

Parts 0–4 = static (14 Dec). Parts 5–9 = dynamic (15 Dec, journal Step 29, D-065 to D-068).

---

## Part 0: What RLS is (before building)

- **One report, but each person only sees the rows they are allowed to see.**
- **Real life:** one school building, but each teacher's key only opens their own classroom.
- **Why the manager cares:** the West manager should only see West loans; leadership needs everything. Without RLS: 5 copies of the report.
- **Static RLS:** one role per region; the region is typed into the rule.
- **Dynamic RLS:** one role for all managers; a security table (email + region) and `USERPRINCIPALNAME()` decide the region. (Next step.)

---

## Part 1: Which table gets the rule?

- **DimState** is the only table with **Region** (Census region: Northeast, Midwest, South, West, + Unknown; DC, PR, VI → South, Guam → West, D-021).
- DimState → FactLoan is **1 to many, single direction**. Filter DimState and the filter flows down to every loan → **both dashboards** follow.
- **Rule:** put the RLS rule on the **dimension**, not the fact. Small table, and the filter flows by itself.

---

## Part 2: Make the roles

1. **Modeling** tab → **Manage roles**.
2. **+ New** → name the role (e.g. **West Manager**).
3. Select table **DimState**.
4. Click **Switch to DAX editor** and type:
```DAX
[Region] == "West"
```
5. Repeat for each region:

| Role | Rule on DimState |
|---|---|
| West Manager | `[Region] == "West"` |
| Midwest | `[Region] == "Midwest"` |
| Northeast | `[Region] == "Northeast"` |
| South | `[Region] == "South"` |
| Leadership | *(no rule at all = sees everything)* |

6. **Save**.

- The text in quotes must match the **data** exactly (check with `SELECT DISTINCT Region FROM dw.DimState`).
- The **Unknown** region (key -1): no regional role sees it; only Leadership does.

---

## Part 3: Test with View as

1. Clear every slicer first (Loan Status, Region, Fiscal Year).
2. **Modeling** → **View as** → tick **West Manager** → **OK**.
3. A yellow banner shows **"Now viewing as: West Manager"**.
4. Check: Dashboard 1 shows **only West** loans: Total Approved **$9.05bn**. The map shows only West states. The Region slicer only offers West.
5. Check Dashboard 2 too (same filter flows there).
6. **Stop viewing** to go back.
7. View as **Leadership** → everything ($213.01bn).

**Screenshot:** screenshots/14-rls/01-view-as-west-manager-d1.png

**Still to test (Step 29/30):** each region, and the 4 regions added together = $213.01bn and 403,243 loans (minus any Unknown region loans). Write a test log: Test ID, role, expected, actual, pass/fail.

---

## Part 4: Free licence: what this means

- I can build roles and test them with **View as** in Desktop.
- I **can't** share the report or add people to roles in the Service (needs Pro / PPU / Fabric).
- In the Service it would be: publish → semantic model → **Security** → add each person's email to their role.
- **Publish to web** doesn't work with RLS (and makes data public). Never use it here.

---

## Part 5: Dynamic RLS: why (15 Dec)

- **Static problem:** a new region = a new role + republish; every person added to the right role by hand.
- **Dynamic:** **one** role for all managers + a **security table** (email → region). New manager = one new row in SQL.
- **Real life: hotel key card.** Everyone gets the same kind of card; the front desk's list decides which room it opens. List = security table, card = your login email.

---

## Part 6: The security table in SQL

Full script: `sql/12_security_table.sql`. In SSMS, database **UrbanNestDW**:

```sql
CREATE SCHEMA sec;
GO
CREATE TABLE sec.UserRegionAccess (
    UserEmail NVARCHAR(100) NOT NULL PRIMARY KEY,
    Region    NVARCHAR(50)  NOT NULL
);
GO
INSERT INTO sec.UserRegionAccess (UserEmail, Region) VALUES
('midwest.manager@sbaloans.com',   'Midwest'),
('northeast.manager@sbaloans.com', 'Northeast'),
('south.manager@sbaloans.com',     'South'),
('west.manager@sbaloans.com',      'West'),
('<my own work account>',          'South');
```

- **sec schema** = a folder only for security (stg = staging, dw = star schema). Only admins get rights on it.
- **PRIMARY KEY on UserEmail** = one row per person, no duplicates.
- **Region** text must match `DimState[Region]` exactly.

---

## Part 7: Load it + make the role

1. **Home → Get data → SQL Server** → `localhost\SQLEXPRESS`, UrbanNestDW → tick `sec.UserRegionAccess` → **Load**. It arrives as **'sec UserRegionAccess'**.
2. **Model view:** do **not** draw a relationship.
3. Right-click the table → **Hide in report view** (managers must not see the email list).
4. **Modeling → Manage roles → + New** → name **Regional Manager** → table **DimState** → **Switch to DAX editor**:
```DAX
[Region] IN
    CALCULATETABLE(
        VALUES('sec UserRegionAccess'[Region]),
        'sec UserRegionAccess'[UserEmail] = USERPRINCIPALNAME()
    )
```
5. **Save**. Check the **filter icon** now shows next to **DimState**. No icon = rule not saved.
6. **Leadership** role: no rule at all (sees everything). The 4 static roles stay.

**The rule in plain words:** who opened the report? (`USERPRINCIPALNAME()`) → find their row(s) in the security table → take their region(s) → keep only DimState rows in that list → FactLoan follows through the relationship.

- **`IN`, not `==`:** VALUES returns a list; IN still works if someone gets 2 regions.
- **Email not in the table:** empty list → no state matches → **blank report** (safe default).

---

## Part 8: Test with View as (Other user)

1. Clear all slicers.
2. **Modeling → View as** → tick **Other user** → type `west.manager@sbaloans.com` → **also tick Regional Manager** → **OK**.
3. Banner: "Now viewing as: west.manager@sbaloans.com".
4. **Dashboard 2 result (West):**

| | All data | West manager |
|---|---|---|
| Total Losses | $1.10bn | **$281.16M** |
| Overall Loss Rate | 0.52% | **0.46%** |
| Loans Charged Off | ~8K | **1,916** |
| Top 10 Riskiest States | all regions | **West only** (Hawaii, Nevada, Wyoming, Arizona …) |

**Screenshot:** screenshots/14-rls/02-dynamic-rls-west-manager-d2.png

**Still to test:** south.manager + my own account (South), an email **not** in the table (expect blank), Leadership ($213.01bn), 4 regions add up to the total. Write a test log (Test ID, user, role, expected, actual, pass/fail).

---

## Part 9: Concepts

- **USERPRINCIPALNAME():** the email (UPN) of whoever opened the report. In Desktop = my login; with View as → Other user = that email.
- **3 designs for dynamic RLS:**
  1. **No relationship + IN lookup** ✅ my choice: simple, no relationship side effects.
  2. **Relationship sec → DimState + "Apply security filter in both directions":** works, but bi-directional filters can slow the model and confuse filter paths.
  3. **Enter data table** in Power BI: quick demo, but the list isn't in the database and needs a republish to change.
- **Service:** semantic model → **Security** → add people (or groups) to **Regional Manager** and **Leadership**. Sharing needs **Pro**.
- **Why Leadership isn't a row with Region = "All":** no state has Region "All" → the rule matches nothing → **blank page**. "See everything" = no filter = a role with no rule.
- **Licence now:** Pro trial expired; the work account signs in on free. Next: try Publish to My workspace. Never Publish to web with RLS.

---

## Part 10: RLS and publishing (15 Dec)

- **Internal report** (all 6 roles + security table) → **Publish → My workspace**.
- **Service test:** the semantic model opens in **Viewing mode**; **Security / Test as role** is greyed out on the free licence. RLS stays proven in Desktop with View as.
- **Public copy** for Publish to web: File → Save as "SBA Loan Portfolio - Public" → Manage roles → **delete all 6 roles** → **delete 'sec UserRegionAccess'** (emails) → Publish.
- **Why:** Publish to web can't apply RLS; everyone with the link sees every row. Never publish the security table.
- Full steps: journal Step 30. Link: `docs/live-links.md`.

---

## All mistakes in one place

| # | Mistake | Why it happened | Fix |
|---|---|---|---|
| 1 | All 3 rules in one role | Thought one role holds every region | One role per region |
| 2 | Blank page for South | Typed the **role name** as the value (`South Manager`); no row has that Region | Value = the data value: `South` |
| 3 | Still blank with the GUI rule | GUI value was still wrong | **Switch to DAX editor**, type `[Region] == "South"` |
| 4 | Blank page while testing | Loan Status slicer left on **Exempt** | Clear slicers before testing |
| 5 | Thought a Region slicer = security | A slicer only filters the view; the user can pick another region | RLS removes the other rows completely |
| 6 | (Dynamic) typed **"Regional Manager"** in the GUI Value box | Role name as value again | Use the DAX editor with the full lookup rule |
| 7 | (Dynamic) saw all data | Rule not saved: **no filter icon** next to any table | Re-type, Save, check the filter icon on **DimState** |
| 8 | (Dynamic) View as → Other user, still all data ($1.10bn) | Typed the email but **didn't tick the role** | Tick **Other user AND Regional Manager**: the email only says who; the role applies the rule |
| 9 | (Publish) Wanted to test roles in the Service | Free licence: Viewing mode, Manage roles greyed | Test in Desktop with View as; keep RLS only in the internal report |

---

## Interview version

"I built static RLS with one role per Census region and a Leadership role with no rule. The rule sits on DimState[Region], so it flows through the one-to-many relationship to every loan on both dashboards. When a role showed a blank page, I opened the DAX editor and saw I'd typed the role name instead of the region value; the value must match the data exactly. I tested with View as: West shows $9.05bn. Then I made it dynamic: a SQL security table maps each email to a region, and one role, Regional Manager, filters DimState to the region of USERPRINCIPALNAME(). As the West manager, losses dropped from $1.10bn to $281M and only West states showed. A new manager is now a new row, not a new role."
