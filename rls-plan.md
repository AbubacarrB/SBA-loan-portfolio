# RLS Plan: each regional manager sees only their region

**Where we are:** data ✅ > clean ✅ > star schema ✅ > model/DAX ✅ > Dashboard 1 ✅ > Dashboard 2 ✅ > **RLS: static ✅ (14 Dec), dynamic ✅ (15 Dec)** > publish

**Done 14 Dec:** static RLS (West Manager, Midwest, Northeast, South roles with `[Region] == "..."` on DimState + Leadership with no rule), tested with View as (West = $9.05bn). Click by click: `docs/rls-how-to.md`. Steps below are for the **dynamic** version.

**Done 15 Dec:** dynamic RLS built (sec.UserRegionAccess, Regional Manager role, Leadership role), tested as the West manager ($281.16M losses). What was actually built: `docs/rls-how-to.md` Parts 5–9, journal Step 29.

**What RLS is, in one line:** one report, but each manager only sees the rows for their own region.

**Why the manager cares:** the West manager should not see (or be judged on) South loans, and leadership needs everything. Without RLS you would need 4 separate reports.

Requirements this covers: business-requirements.md 6.1 to 6.5.

---

## The business questions to answer first

1. Who are the users? (4 regional managers + leadership.)
2. Which column decides what a manager sees? *(Hint: you already built it in Step 19.)*
3. What should a person who is NOT in the security table see: nothing, or everything? Pick one and write down why.
4. Who owns the loans in DC, Puerto Rico, Virgin Islands and Guam? *(Hint: D-021.)*
5. Who sees the "Unknown" region (key -1), if it has any loans?

Write your answers in the decision log (next D- number) before you build.

---

## Steps

### Step 1: Make the security table in SQL
- Table name from the brief: `sec.UserRegionAccess` (new schema `sec`).
- Two columns: the user's **email** and the **Region** they may see.
- Add test users with made-up emails, e.g. one per region + one leadership user. At least 3 users for testing (brief 6.3).
- Hint: the Region text must match DimState[Region] **exactly** (same spelling). Check with `SELECT DISTINCT Region FROM dw.DimState`.
- Save it as the next script in `sql/` (e.g. `12_create_security_table.sql`).

### Step 2: Load it into Power BI
- Get Data > SQL Server > the new table.
- Business question: should it connect to DimState? Think about it: one region has many states, and one region can have many users. *(Hint: many common designs leave it **unconnected** and let the role's DAX do the work. That's the simplest.)*
- Hide the table from report view (managers shouldn't see the email list).

### Step 3: Make the roles (Modeling > Manage roles)
- **Regional Manager role:** a DAX filter on **DimState**. Plain words: "keep the rows where Region is a region that the logged-in person's email is allowed to see."
  - Function that gives the logged-in person's email: `USERPRINCIPALNAME()`.
  - Functions that help: `LOOKUPVALUE` (one region per person) or `CALCULATETABLE` + `IN` (if a person can have more than one region).
- **Leadership role:** sees everything. Plain words: a role with no filter at all.
- The filter flows from DimState to FactLoan through the relationship (single direction, one to many), so all visuals follow.

### Step 4: Test in Desktop with "View as"
- Modeling > View as > tick **Other user** and type a test email + tick the role.
- For each test user write down: Total Approved, Loan Count, and which regions show in the Region slicer.
- Check: the 4 regions added together = $213.01bn and 403,243 loans. (If not, some loans are in no region.)
- Test the "not in the table" user too. Does it match your answer to question 3?
- Save results in a test log (brief 4.2): Test ID, user, expected, actual, pass/fail.
- Screenshot each test into `screenshots/14-rls/`.

### Step 5: Free licence: what works and what doesn't
| Works on Free | Needs Pro / PPU / Fabric |
|---|---|
| Building roles, DAX filter, View as in Desktop | Sharing the report with other people |
| Publishing to My workspace (only with a work or school account) | Adding people to RLS roles in the Service |
| | Workspaces, Apps, deployment pipelines |

- **Publish to web does NOT work with RLS** (and it would make the data public anyway). Don't use it for this report.
- So for brief 6.4 and 6.5, write a short **access plan** instead: who gets which workspace role, why regional managers are App viewers and not workspace Members (Members skip RLS), and how a new manager gets access (request > approval > row added to the security table > added to the role/App).
- Optional at the very end: 60-day Fabric trial with a work/school account to test it in the Service.

### Step 6: Document it
- Journal step, decision log, progress log, how-to guide, screenshots, interview answers.
- Interview line to practise: *"I built dynamic RLS with a security table of emails and regions. One role uses USERPRINCIPALNAME() to filter DimState, so the filter flows to every loan. I tested each user with View as and checked the regions add up to the full total."*

---

## Interview questions to expect
- Static vs dynamic RLS: what's the difference, and why dynamic?
- What does USERPRINCIPALNAME() return in Desktop vs in the Service?
- Why put the filter on the dimension and not on the fact?
- How do you add a new manager without changing the report?
- Why does a workspace Member or Admin see all the data?

---

<details>
<summary><b>If stuck: full DAX (open only after you've tried)</b></summary>

Security table (SQL):
```sql
CREATE SCHEMA sec;
GO
CREATE TABLE sec.UserRegionAccess (
    UserEmail NVARCHAR(256) NOT NULL,
    Region    NVARCHAR(20)  NOT NULL
);
INSERT INTO sec.UserRegionAccess (UserEmail, Region) VALUES
('west.manager@test.com',      'West'),
('south.manager@test.com',     'South'),
('midwest.manager@test.com',   'Midwest'),
('northeast.manager@test.com', 'Northeast');
```

Regional Manager role, filter on table DimState (one region per user):
```dax
[Region] =
LOOKUPVALUE (
    UserRegionAccess[Region],
    UserRegionAccess[UserEmail], USERPRINCIPALNAME ()
)
```

Same role, if one user can have more than one region:
```dax
[Region]
    IN CALCULATETABLE (
        VALUES ( UserRegionAccess[Region] ),
        UserRegionAccess[UserEmail] = USERPRINCIPALNAME ()
    )
```

Leadership role: create the role and leave the filter empty.

A user not in the table: LOOKUPVALUE returns blank, so no region matches and they see **nothing** (the safe default).

</details>
