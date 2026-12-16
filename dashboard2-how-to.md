# How I built Dashboard 2 (Risk Analysis / Credit Risk): step by step

Every click, every formula, every mistake, in the order I did it (night of 10–11 Dec 2026).
I built this page **alone**. My "manager" (Claude) only gave me the business questions, one at a time, and reviewed my work.
If the .pbix were lost, I could rebuild the page from this file.
Short version of the same work: `docs/project-journal.md` Steps 26–27. Decisions: D-051 to D-062. Polish (14 Dec): Parts 9–13.

**Before every visual I do 3 steps:**
1. **WHY:** what decision will the manager make with it?
2. **GUESS:** what do I expect to see?
3. **READ:** after building, say the number, the meaning, the so what.

**Words used below** (same as Dashboard 1): Data pane, Visualizations pane, Filters pane ("Filters on this visual"), Measure tools tab, Format visual brush. See `docs/dashboard1-how-to.md` top.

**How I make any new measure:** Data pane → right-click **Measures** → **New measure** → type formula → **Enter** → **Measure tools** → set Format and decimals.

**How I make a calculated column:** Data pane → right-click the **table** (e.g. FactLoan) → **New column** → type formula → **Enter**.

---

## Part 0: What a charge-off is (before building anything)

**Real life:** a friend borrows **$100**. They pay back **$40** and then stop. You give up on the other **$60**. That $60 is a **charge-off**: money the lender writes off as lost.

- **Total ChargeOff** = all the money written off. **ChargeOff Rate %** = lost money ÷ approved money.
- **0.52%** means: for every **$100** lent, about **52 cents** was lost.
- **Mistake (my thinking):** I first said 0.52% is "bad". **Correction:** it is **low**, so it's **healthy**. Lower loss rate = better.

**The manager's questions (given one at a time):**
1. How much have we lost to charge-offs, and what is the loss rate?
2. Are losses going up as the loans get older?
3. Which states are the riskiest?
4. Which industries are the riskiest?
5. Do bigger loans go bad more often than small ones?
6. Which lenders have the worst loss rate?
7. Extra: how many loans went bad?

---

## Part 1: New page

1. Bottom of the screen → **+** → new page → double-click the tab → rename **Risk Analysis**.
2. Same background as Dashboard 1 (purple gradient), so both pages look like one report.

---

## Part 2: The 3 KPI cards (Question 1 and 7)

**WHY:** "How much did we lose, and is that a lot?" The manager wants the headline in 3 seconds.

**Measures** (Total ChargeOff and ChargeOff Rate % already existed from Step 22):
```DAX
Total ChargeOff  = SUM('FactLoan'[GrossChargeOffAmount])
ChargeOff Rate % = DIVIDE([Total ChargeOff], [Total Approved])

ChargeOff Loan Count =
CALCULATE(
    [Loan Count],
    FactLoan[GrossChargeOffAmount] > 0
)
```
- **What ChargeOff Loan Count does:** counts only the loans where some money was written off. CALCULATE = "do [Loan Count], but only for these rows".

**Steps**
1. Visualizations → **Card** → drag **Total ChargeOff** in. Repeat for **ChargeOff Rate %** and **ChargeOff Loan Count**.
2. Format visual → **Title** on → rename:
   - **Total Losses (Charge-Offs)**
   - **Loss Rate**
   - **Loans Charged Off**
3. Title background teal, same as Dashboard 1.

**Mistakes**
- Card showed **$1.0991616134bn**. **Fix:** click the measure → **Measure tools** → Format **Currency**, decimals **2** → **$1.10bn**.
- Loans Charged Off showed **$8.19K** (a dollar sign on a count of loans!). **Fix:** Measure tools → Format **Whole number** → **8K**.

**READ**
- **Number:** $1.10bn lost, loss rate 0.52%, about 8K loans charged off (out of 403K).
- **Meaning:** about 2 in every 100 loans went bad, and only 52 cents per $100 lent was lost.
- **So what:** overall the portfolio is healthy. The next visuals show **where** the losses are hiding.

**Screenshot:** screenshots/13-dashboard2/03-titles-and-format-mistakes.png (shows both format mistakes)

---

## Part 3: Losses by Year They Happened (Question 2)

**WHY:** "Are losses going up as loans get older?" If yes, the manager sets aside more money for future losses.

**GUESS:** rising, because I already saw "loan seasoning" in Step 24.

**Measure** (made in Step 24):
```DAX
ChargeOff by ChargeOff Year =
CALCULATE(
    [Total ChargeOff],
    USERELATIONSHIP(FactLoan[ChargeOffDateKey], DimDate[DateKey])
)
```
- USERELATIONSHIP switches on the dotted (inactive) link from the **charge-off date** to DimDate, just for this measure. So each loss lands in the year it **happened**, not the year the loan was approved.

**Steps**
1. Visualizations → **Clustered column chart**.
2. **X-axis:** DimDate[FiscalYear]. **Y-axis:** ChargeOff by ChargeOff Year.
3. Filters on this visual → **FiscalYear** → Basic filtering → **Select all**, then untick **(Blank)**, **2027**, **2028**.
4. Title: **Losses by Year They Happened**.

**Mistakes**
- I first used **ChargeOff Rate %** (by approval year). That line **falls**, because new loans haven't had time to go bad. Wrong question. **Fix:** use ChargeOff by ChargeOff Year.
- A **color measure** (from Dashboard 1's Color Measures table) slipped into the chart's values. **Fix:** remove it from the Y-axis well.

**Why the (Blank) bar:** the **11 loans** with status Charged Off but **no charge-off date** (DQ-016, flagged in FactLoan). With no date they have no year. Removing (Blank) means **the chart adds up to a little less than $1.10bn**. That is expected, not a bug.

**READ**
- **Number:** losses grow every year, to about **$0.47bn in FY2026**.
- **Meaning:** loans go bad a few years after they are made (**loan seasoning**). The FY2020–2023 loans are now old enough to fail.
- **So what:** expect losses to keep rising for a while. Budget for it; don't be fooled by young loans looking "safe".

---

## Part 4: Top 10 Riskiest States (Question 3)

**WHY:** "Which states should we watch more closely?"

**Steps**
1. Visualizations → **Clustered bar chart** (horizontal).
2. **Y-axis:** DimState[StateName]. **X-axis:** **ChargeOff Rate %**.
3. Filters on this visual → **StateName** → Filter type **Top N** → Show items **Top 10** → **By value:** drag **ChargeOff Rate %** → **Apply filter**.
4. More options (…) → **Sort axis → ChargeOff Rate %**, **Sort descending**.
5. Title: **Top 10 Riskiest States (Loss Rate)**.

**Mistakes**
- **Dollar measure first** (Total ChargeOff). Texas came out on top, but only because Texas **lends the most**. **Story:** a big shop loses more apples than a small shop, but that doesn't mean it's worse at keeping apples. **Fix:** rank by the **rate**, not the dollars.
- **Top N ranked by StateName** (I dropped the name into By value): only T–W states showed (Texas, Utah, Vermont…), the "last 10 alphabetically". Same mistake as Dashboard 1. **Fix:** put the **measure** in By value.
- Later, while tidying, the chart **accidentally turned into a waterfall** chart: bars stacked up like a staircase to a "Total" of "8%". Adding rates up means nothing. **Fix:** select the visual → click the **Clustered bar chart** icon again.
- I thought about adding a **state table** too. **Declined:** it would show the same thing as this bar chart (D-051).

**READ**
- **Number:** **Hawaii** and **DC** about **1.2%**, more than double the 0.52% average. Then Delaware, Florida, New York.
- **Meaning:** these states lose more per $100 lent.
- **So what:** check them more closely, **but** look at how many loans they have first. Small states can look extreme by chance.

**Screenshot:** screenshots/13-dashboard2/06-side-panel-states-waterfall-mistake.png (the waterfall mistake)

---

## Part 5: Top 10 Riskiest Industries and Lenders (Questions 4 and 6), and the small-sample trap

**WHY:** "Which industries and which lenders should we be careful with?"

**First try:** same steps as the states chart, with DimIndustry[NaicsDescription] and DimBank[BankName], Top 10 by ChargeOff Rate %.

**Mistake 1: 100% loss rates.** Top industries and lenders showed **100%**. They had **1 or 2 loans**, and that one loan went bad.
- **Story:** a basketball player takes **1 shot** and scores. "100% shooter!" Not really. You need **many** shots before the % means anything.

**Mistake 2: Loan Count > 100 visual filter left 1 bar.**
- I added Filters on this visual → **Loan Count** → **is greater than 100** → Apply.
- Only **1 industry** was left (Offices of Real Estate Appraisers).
- **Why:** **Top N picks its 10 first**, from ALL industries (mostly tiny ones with 100%), and **then** the Loan Count filter removes the tiny ones. Only 1 of the 10 survived.
- **Screenshot:** screenshots/13-dashboard2/04-loan-count-filter-one-bar.png

**Fix: put the rule inside a measure**
```DAX
Loss Rate (100+ Loans) =
IF(
    [Loan Count] > 100,
    [ChargeOff Rate %]
)
```
- **What it does:** if the group has more than 100 loans, show its loss rate; if not, return **BLANK**. Blank groups can't win the Top N.
- Measure tools → Format **Percentage**.
- On both charts: put **Loss Rate (100+ Loans)** on the X-axis **and** in Top N **By value**. **Remove** the Loan Count visual filter.
- Sort axis → Loss Rate (100+ Loans), descending.
- Titles: **Top 10 Riskiest Industries (Loss Rate)**, **Top 10 Riskiest Lenders (Loss Rate)**.

**READ (industries)**
- **Number:** **Offices of Real Estate Appraisers ~11%**, **Passenger Car Rental ~6%**, then welding equipment manufacturing, investigation services, electronic shopping and clothing stores (~4–5%).
- **Meaning:** these industries lose **10 to 20 times** more per $100 than the 0.52% average.
- **So what:** tighter checks, higher pricing or smaller loans for these industries. Car rental and clothing stores were hit hard when people stopped travelling and shopping.

**READ (lenders)**
- **Number:** the worst lenders are around **8%** (about **15x** the average). Top of the list: CDC Small Business Finance, Peoplefund, Main Street Launch.
- **Meaning:** some lenders' loans go bad far more often.
- **So what:** the SBA could review these lenders: how they check borrowers before lending.

**Why states didn't need the 100+ rule:** every state has thousands of loans, so its rate is already trustworthy.

---

## Part 6: Loss Rate by Loan Size (Question 5)

**WHY:** "Do bigger loans go bad more often?" It decides whether to be stricter on small or big loans.

**GUESS:** I guessed bigger loans are riskier. (Wrong, see READ.)

**Problem:** the axis needs **groups** (bands), and FactLoan only has the exact amount. A chart axis needs a **column**, not a measure.

**Calculated column** (Data pane → right-click **FactLoan** → **New column**):
```DAX
Loan Size Band =
SWITCH(
    TRUE(),
    FactLoan[GrossApproval] < 150000,  "Under $150K",
    FactLoan[GrossApproval] < 500000,  "$150K-$500K",
    FactLoan[GrossApproval] < 1000000, "$500K-$1M",
    "Over $1M"
)
```
- **How SWITCH(TRUE()) works:** it checks each test **top to bottom** and stops at the **first** one that is true. So a $300K loan fails "< 150K", passes "< 500K" → "$150K-$500K". The last line is the "everything else".
- **Story:** a post office sorting parcels by weight: under 1 kg here, 1–5 kg there, everything heavier in the last box.
- **Why a column, not a measure:** it is worked out **once per loan** and stored, so it can go on an axis or in a slicer. A measure has no "current row".

**Steps**
1. Visualizations → **Clustered column chart**.
2. **X-axis:** FactLoan[Loan Size Band]. **Y-axis:** ChargeOff Rate %.
3. Bands sorted from smallest to biggest (Under $150K first).
4. Title: **Loss Rate by Loan Size**.

**Mistake:** I first built it as a **donut** chart. A donut shows **parts of a whole** (slices add up to 100%). Loss **rates** of 4 groups don't add up to anything. **Fix:** column chart, so the 4 rates are easy to compare.

**READ**
- **Number:** **Under $150K 2.37%**, $150K–$500K 1.20%, $500K–$1M 0.44%, **Over $1M 0.23%**.
- **Meaning:** small loans go bad about **10 times** more often than loans over $1M. My guess was wrong.
- **So what:** losses are concentrated in **small loans** (often newer, smaller businesses with less cushion). Watch small loans more closely, but don't stop lending to small businesses: that is the SBA's job.

**Screenshot:** screenshots/13-dashboard2/05-loss-rate-100plus-column-chart.png

---

## Part 7: Business titles and the side panel

**Titles (default → business wording)**
| Default title | My title |
|---|---|
| Total ChargeOff | Total Losses (Charge-Offs) |
| ChargeOff Rate % | Loss Rate |
| ChargeOff Loan Count | Loans Charged Off |
| ChargeOff Rate % by NaicsDescription | Top 10 Riskiest Industries (Loss Rate) |
| ChargeOff Rate % by Loan Size Band | Loss Rate by Loan Size |
| ChargeOff by ChargeOff Year by FiscalYear | Losses by Year They Happened |
| ChargeOff Rate % by BankName | Top 10 Riskiest Lenders (Loss Rate) |
| ChargeOff Rate % and Loan Count by StateName | Top 10 Riskiest States (Loss Rate) |

**Side panel (copied from Dashboard 1):** title box **SBA Loan Portfolio**, page buttons **Portfolio Overview** and **Risk Analysis**, slicers **Fiscal Year**, **Region**, **Loan Status**.
- How: on Dashboard 1, select the panel items → **Ctrl+C** → go to Risk Analysis → **Ctrl+V**. Power BI asks whether to **sync** the slicers: syncing means picking a year on one page picks it on the other too.

**Chart choice rule I learned**
- Pick the chart by the **question**, not by what looks nice.
- **Bar** (horizontal) for ranking things with long names (industries, lenders, states).
- **Column or line** for change over time (years).
- **Column** to compare a few groups (loan size bands).
- **Map** only when the question is "where?" on a map.
- **Donut** only for parts of a whole that add up to 100%.

---

## Part 8: READ the whole page (all years)

| Visual | Number | Meaning | So what |
|---|---|---|---|
| Total Losses | $1.10bn | Money written off | Headline loss |
| Loss Rate | 0.52% | 52 cents lost per $100 | Healthy overall |
| Loans Charged Off | ~8K | ~2% of 403K loans | Most loans are fine |
| Losses by Year | rising to ~$0.47bn FY2026 | Loan seasoning | Expect more losses; budget for it |
| Riskiest States | Hawaii, DC ~1.2% | Over 2x average | Watch, check loan counts |
| Riskiest Industries | Appraisers ~11%, car rental ~6% | 10–20x average | Tighter checks for these |
| Loss Rate by Size | Under $150K 2.37% vs Over $1M 0.23% | Small loans ~10x riskier | Focus risk checks on small loans |
| Riskiest Lenders | ~8% | ~15x average | Review these lenders |

**One-line story for the manager:** "We lost $1.10bn, only 0.52% of what we lent, so overall risk is low. But losses are rising as loans age, and they are concentrated in small loans, a few industries like real estate appraisers and car rental, and a handful of lenders that lose about 15 times the average."

---

## Part 9: The problem with the cards (14 Dec, ~1 am)

**My manager's question:** "Your 2026 card says we only lost $80K. Your chart says $0.47bn. Which one do I tell my boss?"

**What I saw with Fiscal Year = 2026:**
| Visual | 2026 |
|---|---|
| Total Losses card | **$80.06K** |
| Loans Charged Off card | **3** |
| Loss Rate card | **0.00%** |
| Losses by Year They Happened chart | **~$0.47bn** |

**Why they disagree**
- Cards use the **active** relationship = **ApprovalDateKey**. So "2026" = loans **approved** in 2026 that went bad. They are only months old: not enough time to go bad (**loan seasoning**).
- The chart uses **ChargeOff by ChargeOff Year** = USERELATIONSHIP on **ChargeOffDateKey**. So "2026" = money **lost** in 2026.
- The manager's question is "how much did we lose **this year**?" → the **chart** is right, the cards ask the wrong question.

**Lesson:** two visuals disagree → one asks the wrong question. A number that looks **too good** → cross-check it before showing anyone.

---

## Part 10: Loss cards by charge-off year, with "vs Last Year"

**Do it ONE measure at a time.** (I got lost when I tried many at once.)

**Steps for each measure:** Data pane → right-click the measures table (**DAX Measures (1)**) → **New measure** → paste → **Enter** → Measure tools → format.
**To change an existing measure:** click it in the Data pane → edit in the formula bar → **Enter**. (Do NOT click New measure.)

**1. Losses (card value)**: already existed from Step 24.
```DAX
ChargeOff by ChargeOff Year =
CALCULATE(
    [Total ChargeOff],
    USERELATIONSHIP(FactLoan[ChargeOffDateKey], DimDate[DateKey])
)
```
Format: dynamic format string `"$#,0.00"` (in the dynamic format box the string **needs quotes**).

**2. Losses last year and YoY** (edited, now built on measure 1):
```DAX
ChargeOff PY =
CALCULATE([ChargeOff by ChargeOff Year], SAMEPERIODLASTYEAR(DimDate[FullDate]))

ChargeOff YoY % =
DIVIDE([ChargeOff by ChargeOff Year] - [ChargeOff PY], [ChargeOff PY])
```
Format YoY %: Percentage, 2 decimals.

**3. Loans charged off by charge-off year** (new):
```DAX
Loans Charged Off (by ChargeOff Year) =
CALCULATE(
    [ChargeOff Loan Count],
    USERELATIONSHIP(FactLoan[ChargeOffDateKey], DimDate[DateKey])
)

ChargeOff Loan Count PY =
CALCULATE([Loans Charged Off (by ChargeOff Year)], SAMEPERIODLASTYEAR(DimDate[FullDate]))

ChargeOff Loan Count YoY % =
DIVIDE([Loans Charged Off (by ChargeOff Year)] - [ChargeOff Loan Count PY], [ChargeOff Loan Count PY])
```
Format: count = Whole number; YoY % = Percentage, 2 decimals.

**4. Loss rate last year** (made, but not used on a card in the end, see Part 12):
```DAX
ChargeOff Rate PY     = CALCULATE([ChargeOff Rate %], SAMEPERIODLASTYEAR(DimDate[FullDate]))
ChargeOff Rate Change = ([ChargeOff Rate %] - [ChargeOff Rate PY]) * 100
```

**Put them on the cards**
1. Total Losses card → Data field: swap Total ChargeOff for **ChargeOff by ChargeOff Year**.
2. Format visual → **Reference labels** → Add → Value = **ChargeOff YoY %**, Title "vs Last Year".
3. Loans Charged Off card → Data field: **Loans Charged Off (by ChargeOff Year)** → Reference label Value = **ChargeOff Loan Count YoY %**.

**READ (FY2026)**
- **Number:** $471.15M lost, **+34.87%**; 3,889 loans charged off, **+63.40%**.
- **Meaning:** losses are rising fast as the big loan years get older.
- **So what:** budget for more losses; watch the risky groups below.

---

## Part 11: Red and green (losses up = red)

**1. A table just for color measures**
- Modeling → **New table** → type:
```DAX
Color Measures = ROW("Temp", BLANK())
```
- It is a 1-row empty table. It only holds measures, so they don't mix with business measures.
- Hide the **Temp** column.

**2. Color measures** (right-click **Color Measures** → New measure):
```DAX
Loss Color              = IF([ChargeOff YoY %] > 0, "#D64550", "#2E9E5B")
Loss Rate Color         = IF([ChargeOff Rate Change] > 0, "#D64550", "#2E9E5B")
Loans Charged Off Color = IF([ChargeOff Loan Count YoY %] > 0, "#D64550", "#2E9E5B")
```
- **Opposite of Dashboard 1:** losses **up = red** (bad), **down = green**.

**3. Use them on the card**
- Card → Format visual → **Reference labels** → **Value** → Color → **fx** → Format style **Field value** → field = **Loss Color** → OK.
- Same for Loans Charged Off with **Loans Charged Off Color**.

---

## Part 12: Edit interactions: "this year" vs "all years"

**Rule:** "How much did we lose **this year**?" follows the year slicer. "**Who** is risky?" uses **all years** (lifetime risk).

**Why:** a loss rate for one year is mostly young loans, so it looks almost 0%. Lifetime is the honest number.

**Steps**
1. Click the **Fiscal Year** slicer.
2. Format tab → **Edit interactions**.
3. On each of these visuals click the **None** icon (circle with a line):
   - Loss Rate card (renamed **Overall Loss Rate**)
   - Top 10 Riskiest Industries
   - Loss Rate by Loan Size
   - Top 10 Riskiest Lenders
   - Top 10 Riskiest States
   - Losses by Year They Happened (it shows every year anyway)
4. Leave **Filter** on Total Losses and Loans Charged Off cards.
5. Format → Edit interactions again to switch it off.
- **Region** and **Loan Status** slicers: left alone, they still filter everything.
- Loss Rate card: **reference label removed** (lifetime number; "vs last year" has no meaning).

**Check:** move the year slicer: only the 2 money/count cards change.

---

## Part 13: Final page

- Titles renamed by me: **Overall Loss Rate**, **YOY** (on the reference labels).
- Screenshot: **screenshots/13-dashboard2/07-final-dashboard2.png**.
- Still to do: my own walkthrough of the whole page (number, meaning, so what).

---

## All mistakes in one place
| # | Mistake | Why it happened | Fix |
|---|---|---|---|
| 1 | Said 0.52% is "bad" | Didn't think "per $100" | 52 cents per $100 = low = healthy |
| 2 | Card $1.0991616134bn | No format on the measure | Measure tools → Currency, 2 decimals |
| 3 | Loans Charged Off $8.19K | Count formatted as money | Measure tools → Whole number |
| 4 | Loss line fell over the years | Used approval year (rate by FiscalYear) | ChargeOff by ChargeOff Year (USERELATIONSHIP) |
| 5 | Color measure in the chart | Dragged the wrong field | Removed from Y-axis |
| 6 | (Blank), 2027, 2028 bars | 11 charge-offs with no date; empty future years | Visual filter: untick them |
| 7 | Texas "riskiest" | Ranked by dollars, not rate | Rank by ChargeOff Rate % |
| 8 | Only T–W states | StateName in Top N By value | Measure in By value |
| 9 | 100% industries/lenders | 1–2 loans per group | Loss Rate (100+ Loans) measure |
| 10 | Loan Count > 100 filter left 1 bar | Top N picks its 10 before other visual filters | Rule inside the measure; filter removed |
| 11 | Donut for loss rates | Rates aren't parts of a whole | Column chart |
| 12 | States became a waterfall | Wrong icon clicked | Clustered bar chart again |
| 13 | Cards: 2026 lost only $80K, 3 loans, 0.00% | Cards used the approval date (active link); young loans haven't gone bad | Cards use ChargeOff by ChargeOff Year / Loans Charged Off (by ChargeOff Year) |
| 14 | "Name already used" error | Clicked **New measure** to change a measure that already existed | Click the measure in the Data pane and edit it in the formula bar |
| 15 | ChargeOff by ChargeOff Year disappeared | Pasted a new formula over it; Power BI renamed it and updated every reference | Recreated it, then rebuilt the next measure |
| 16 | Card showed 3.889K | Count measure on a card (auto units) | Whole number format / display units None |
| 17 | YoY showed 0.63 | No % format | Measure tools → Percentage, 2 decimals → 63.40% |
| 18 | YoY 0.00% | Year slicer on All: no single "last year" | Pick one year (2026) |
| 19 | "Failed to resolve name" making an empty table | Typed a table name as a formula | `ROW("Temp", BLANK())` or Home → Enter data |
| 20 | Lost track of many measures | Built too many at once | One measure at a time, test, then the next |

**Screenshots (13-dashboard2):** 01-first-draft, 02-all-visuals-default-titles, 03-titles-and-format-mistakes, 04-loan-count-filter-one-bar, 05-loss-rate-100plus-column-chart, 06-side-panel-states-waterfall-mistake, 07-final-dashboard2.

## Dashboard 2: status (14 Dec)
- **Built (11 Dec):** 9 visuals (3 cards, 6 charts) + side panel.
- **Polished (14 Dec):** loss cards by charge-off year with "vs Last Year" + red/green, Color Measures table, Edit interactions for lifetime risk, final screenshot (Parts 9–13).
- **Still to do:** walk the manager through the whole page in my own words.
- **Next:** dynamic RLS (Step 29, `docs/rls-how-to.md` + `docs/rls-plan.md`), testing and publishing (Step 30), final mock interview.
