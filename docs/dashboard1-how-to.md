# How I built Dashboard 1 (Loan Portfolio Overview): step by step

Every click, every formula, every mistake, in the order I did it (7–10 Dec 2026).
If the .pbix were lost, I could rebuild the page from this file.
Short version of the same work: `docs/project-journal.md` Steps 24 and 25. Decisions: D-036 to D-050.

**Before every visual I do 3 steps:**
1. **WHY:** what decision will the manager make with it?
2. **GUESS:** what do I expect to see?
3. **READ:** after building, say the number, the meaning, the so what.

**Where things are in Power BI Desktop (words used below)**
- **Data pane** (right): my tables and measures.
- **Visualizations pane** (right): the visual icons, the field wells (X-axis, Y-axis, Location, Tooltips…) and the **Format visual** brush.
- **Filters pane** (right): "Filters on this visual", "on this page", "on all pages".
- **Ribbon** (top): Home, Insert, Modeling, View, Format tabs.
- **Measure tools** tab: appears on the ribbon when I click a measure. Has Name, Format, decimals.
- **Column tools** tab: appears when I click a column. Has Data category, Sort by column.

**How I make any new measure**
1. Data pane → right-click the **Measures** table → **New measure**.
2. Type the formula in the formula bar → press **Enter**.
3. With the measure still selected → **Measure tools** → set **Format** (Currency, Percentage, Decimal) and decimals.

---

## Part 1: Finish the YoY combo chart

**WHY:** "Is lending growing or shrinking each year?"

**Measures it uses (from Step 23)**
```DAX
Total Approved    = SUM('FactLoan'[GrossApproval])
Total Approved PY = CALCULATE([Total Approved], SAMEPERIODLASTYEAR(DimDate[FullDate]))
Total Approved YoY % = DIVIDE([Total Approved] - [Total Approved PY], [Total Approved PY])
```

**Steps**
1. Visualizations pane → **Line and clustered column chart**.
2. **X-axis:** DimDate[FiscalYear].
3. **Column y-axis:** Total Approved, Total Approved PY.
4. **Line y-axis:** Total Approved YoY %. (A combo chart puts the line on its own, secondary axis.)
5. **Format the line as %:** Data pane → click **Total Approved YoY %** → Measure tools → Format **Percentage**, 2 decimals.
6. **Remove FY2027:** Filters pane → **Filters on this visual** → drag **Total Approved** in → "Show items when the value" **is not blank** → **Apply filter**.
7. **Rename the measure:** Data pane → double-click **YoY Growth %** → type **Total Approved YoY %** → Enter. Visuals update by themselves.

**Mistakes and fixes**
| What I saw | Why | Fix |
|---|---|---|
| Line showed 0.62 instead of 62% | Measure had no format | Measure tools → Percentage |
| FY2027 showed −100% | DimDate runs to 2027; no loans that year | Visual filter Total Approved is not blank |
| % line was flat (when on same axis) | 0.6 next to billions is invisible | Line on the secondary axis (combo chart does this) |

**Screenshot:** screenshots/11-dax-yoy/01-yoy-combo-chart.png

---

## Part 2: Charge-offs by the year they happened (USERELATIONSHIP)

**WHY:** "How much money did we lose *this year*?" (not "which year's loans went bad")
**GUESS:** rising, because older loans are now old enough to go bad.

**Measure**
```DAX
ChargeOff by ChargeOff Year =
CALCULATE(
    [Total ChargeOff],
    USERELATIONSHIP(FactLoan[ChargeOffDateKey], DimDate[DateKey])
)
```
- `[Total ChargeOff]` = `SUM('FactLoan'[GrossChargeOffAmount])` (Step 22).
- **USERELATIONSHIP** switches on the dotted ChargeOffDateKey → DateKey link **only inside this measure**. The relationship must already exist in Model view (it does, as inactive, Step 21).
- Format: Currency.

**Steps**
1. New measure (above), Format Currency.
2. **Clustered column chart** → X-axis **DimDate[FiscalYear]** → Y-axis **ChargeOff by ChargeOff Year**.
3. Compare with the Step 22 chart (Total ChargeOff by approval year).

**READ**
- Number: by charge-off year, losses **rise** to ~**$0.47bn in FY2026**. By approval year they **fall**.
- Meaning: loan seasoning. A friend doesn't default on the day they borrow.
- So what: losses are happening now on older loans; don't call new years "safe".

**Screenshot:** screenshots/11-dax-yoy/02-chargeoff-by-chargeoff-year.png

---

## Part 3: Top 10 states, approved vs charged off

**WHY:** "Where does our money go, and where do we lose it?"
**GUESS:** the biggest states (California, Texas, Florida) on both lists.

**Steps**
1. **Clustered bar chart** → Y-axis **DimState[StateName]** → X-axis **Total Approved**.
2. Filters pane → Filters on this visual → **StateName** → **Filter type: Top N**.
3. **Show items: Top 10**.
4. **By value:** drag **Total Approved** (the measure!) into the box → **Apply filter**.
5. Sort: visual's **… (More options)** → **Sort axis** → Total Approved, **Sort descending**.
6. Copy the visual (Ctrl+C, Ctrl+V) → swap X-axis to **Total ChargeOff** → change By value to **Total ChargeOff** → Apply filter.

**Mistake and fix**
| What I saw | Why | Fix |
|---|---|---|
| "Top 10" showed T, U, V, W states (Texas, Utah, Vermont, Washington…) | I put **StateName** in By value, so it ranked by the name A–Z | Put the **measure** in By value |

**Rule:** Top N "By value" = the thing you rank by.

**READ**
| Rank | Total Approved | Total ChargeOff |
|---|---|---|
| 1 | California ~$29.5bn | **Texas ~$155M** |
| 2 | Texas ~$23bn | California ~$142M |
| 3 | Florida ~$17bn | Florida ~$127M |
- So what: California lends most, but Texas loses most.

**Screenshot:** screenshots/11-dax-yoy/03-top10-states-approved-vs-chargeoff.png

---

## Part 4: Top 10 states by ChargeOff Rate %, and the small-sample trap

**WHY:** "Which states are riskiest?"
**GUESS:** the big states again.

**Measure (Step 22)**
```DAX
ChargeOff Rate % = DIVIDE([Total ChargeOff], [Total Approved])   -- Format: Percentage
```

**Steps**
1. **Clustered bar chart** → Y-axis StateName → X-axis **ChargeOff Rate %**.
2. Filters pane → StateName → **Top N**, Top 10, By value **ChargeOff Rate %** → Apply.
3. Saw Hawaii and DC on top. Suspicious, so I checked the sample size:
4. **Table** visual → StateName, **ChargeOff Rate %**, **Loan Count**, Total Approved. Sort by ChargeOff Rate % descending.
5. Back on the bar chart → drag **Loan Count** into the **Tooltips** well. Now hovering a bar shows how many loans are behind the %.

**READ**
| State | Rate | Loans |
|---|---|---|
| Hawaii | 1.19% | ~1,000 |
| DC | 1.16% | 873 |
| Delaware | 0.75% | small |
| Florida | 0.74% | 30,211 |
| Texas | 0.67% | 30,967 |
| **Average** | **0.52%** | 403,243 |
- Meaning: small states swing by chance (1 out of 1 shots = 100%).
- So what: the real risk is **big AND above average** = **Florida and Texas**.

**Screenshots:** screenshots/11-dax-yoy/04-top10-states-chargeoff-rate.png, 05-state-risk-table.png

---

## Part 5: Split the report into 2 pages

**WHY:** one page = one audience question.

**Steps**
1. Bottom of the screen → **+** → new page.
2. Double-click the page tabs → rename to **Loan Portfolio Overview** and **Credit Risk**.
3. Cut (Ctrl+X) the risk visuals (rate by state, risk table) from the overview → paste (Ctrl+V) on Credit Risk.

**Screenshot:** screenshots/12-dashboard1/01-first-layout.png

---

## Part 6: The map

**WHY:** "Where does the money go, at a glance?"
**GUESS:** darkest in California, Texas, Florida.

**Step 0: tell Power BI StateName is a state**
- Data pane → click **DimState[StateName]** → **Column tools** → **Data category** → **State or Province**.
- Why: so "Georgia" is the US state, not the country.

**Attempt 1: Azure Map** → asked me to sign in. Not possible on the free licence. Deleted it.

**Attempt 2: bubble Map**
1. Visualizations → **Map**.
2. **Location:** StateName. **Bubble size:** Total Approved.
- Mistake: I first put StateName in **Legend** → every state got its own colour, a mess. Fix: StateName goes in **Location**.

**Final: Filled map**
1. Visualizations → **Filled map** → **Location:** StateName → **Tooltips:** Total Approved, Loan Count.
2. Format visual → **Visual** → **Fill colors** → click **fx**.
3. **Format style: Gradient** → **What field should we base this on?** Total Approved → **Lowest value** light colour, **Highest value** dark colour → **OK**.
4. Format visual → **Map settings** (controls) → **Auto zoom: Off**.
5. Zoom/drag the map so the whole US fills the visual.

**Mistakes and fixes**
| What I saw | Fix |
|---|---|
| Azure Map wants sign-in | Use Map / Filled map |
| Rainbow of colours | StateName in Location, not Legend |
| Map jumps/zooms when filtering | Auto zoom Off |

**Screenshots:** screenshots/12-dashboard1/02-lending-map.png, 03-filled-map.png

---

## Part 7: Side panel (title, page buttons, slicers)

**WHY:** filters in one place, on the left, where people start reading.

**Background and title**
1. **Insert** → **Shapes** → **Rectangle** → drag it down the left side.
2. Format → set fill colour; then **Format** tab → **Arrange** → **Send to back**, so visuals sit on top of it.
3. **Insert** → **Text box** → type **SBA Loan Portfolio** → make it bold and larger.

**Page navigator**
1. **Insert** → **Buttons** → **Navigator** → **Page navigator**. It makes one button per page.
2. Rename the page tabs so the buttons read **Portfolio Overview** and **Risk Analysis**.
3. Turn it vertical: Format → **Grid layout** / Orientation → **Vertical**.
4. In Desktop: **Ctrl + click** a button to test it.

**3 dropdown slicers**
1. Visualizations → **Slicer** → Field: **DimDate[FiscalYear]**.
2. Format visual → **Visual** → **Slicer settings** → **Options** → **Style: Dropdown**.
3. Repeat for **DimState[Region]** and **DimLoanStatus[LoanStatusName]**.
4. Region keeps **Unknown**: real loans; without them regions don't add up to the total.

**Screenshot:** screenshots/12-dashboard1/04-overview-with-panel.png

---

## Part 8: 5 KPI cards with "vs Last Year"

**WHY:** "How did this year go compared with last year?"
**GUESS:** lending down from the FY2025 peak.

**All the measures (PY = helper, never shown on its own)**
```DAX
-- Total Approved
Total Approved PY    = CALCULATE([Total Approved], SAMEPERIODLASTYEAR(DimDate[FullDate]))
Total Approved YoY % = DIVIDE([Total Approved] - [Total Approved PY], [Total Approved PY])   -- Percentage

-- Loan Count
Loan Count       = COUNTROWS('FactLoan')
Loan Count PY    = CALCULATE([Loan Count], SAMEPERIODLASTYEAR(DimDate[FullDate]))
Loan Count YoY % = DIVIDE([Loan Count] - [Loan Count PY], [Loan Count PY])                  -- Percentage

-- Avg Loan Size
Avg Loan Size       = AVERAGE('FactLoan'[GrossApproval])
Avg Loan Size PY    = CALCULATE([Avg Loan Size], SAMEPERIODLASTYEAR(DimDate[FullDate]))
Avg Loan Size YoY % = DIVIDE([Avg Loan Size] - [Avg Loan Size PY], [Avg Loan Size PY])     -- Percentage

-- Avg Interest Rate (difference, not %)
Avg Interest Rate        = AVERAGE('FactLoan'[InitialInterestRate])
Avg Interest Rate PY     = CALCULATE([Avg Interest Rate], SAMEPERIODLASTYEAR(DimDate[FullDate]))
Avg Interest Rate Change = [Avg Interest Rate] - [Avg Interest Rate PY]                     -- Decimal, 2 dp

-- Avg Term (difference, not %)
Avg Term        = AVERAGE('FactLoan'[TermInMonths])
Avg Term PY     = CALCULATE([Avg Term], SAMEPERIODLASTYEAR(DimDate[FullDate]))
Avg Term Change = [Avg Term] - [Avg Term PY]                                                -- Decimal, 2 dp
```
- **The recipe:** PY = same measure, dates shifted back a year. YoY % = (now − PY) ÷ PY. Change = now − PY.
- **% for money and counts. Difference for rate and term** ("down 0.84 points" is clear; "down 8%" of a rate confuses).

**Steps for each card**
1. Visualizations → **Card (new)** → **Data:** e.g. Total Approved.
2. Format visual → **Visual** → **Reference labels** → **On** → **+ Add** (or Data field) → pick **Total Approved YoY %**.
3. Reference label **Title** → custom text **vs Last Year**.
4. Repeat for Loan Count (Loan Count YoY %), Avg Loan Size (Avg Loan Size YoY %), Avg Interest Rate (Avg Interest Rate Change), Avg Term (Avg Term Change).
5. Line the 5 cards up across the top (Format tab → **Align** → Align top, **Distribute horizontally**).

**Lesson:** a number alone can't show good or bad. A card needs a comparison.

**Screenshots:** screenshots/12-dashboard1/05-kpi-cards.png, 06-kpi-yoy-2026.png, 07-five-kpi-cards.png

---

## Part 9: The 0% trap and the year slicer

**What I saw:** with no year selected, every YoY said **0%**.
**Why:** "all years" vs "all years shifted back one year" = the same total, so the change is 0.

**Steps**
1. Click the FiscalYear slicer → Format visual → **Slicer settings** → **Selection** → **Single select: On**.
2. Pick **2026** in the slicer.
3. **Save** the file (Ctrl+S). The saved selection is the default users see.
4. Hide empty years: Filters pane → **Filters on this visual** (the slicer) → drag **Total Approved** → **is not blank** → Apply filter. 2027 and 2028 disappear.

**Why 2026:** the latest **full** fiscal year (1 Oct 2025 to 30 Sep 2026).

**Screenshot:** screenshots/12-dashboard1/08-kpi-cards-2026.png

---

## Part 10: Edit interactions (trend chart ignores the year)

**What I saw:** picking 2026 cut the YoY trend chart down to one bar.
**Want:** cards = this year; trend chart = every year (like a bank app: this month on top, every month in the chart below).

**Steps**
1. Click the **FiscalYear slicer**.
2. Ribbon → **Format** tab → **Edit interactions**. Small icons appear on every other visual.
3. On the **YoY trend chart** click **None (⊘)**.
4. Leave the cards and map on **Filter** (funnel icon).
5. Click **Edit interactions** again to turn it off.
6. Region and LoanStatus slicers stay on Filter for the chart, so the chart still answers "every year, for this region".

**Cross-filtering:** clicking a state on the map filters the whole page to that state. Click it again to clear.

**Screenshot:** screenshots/12-dashboard1/09-edit-interactions-yoy-all-years.png

---

## Part 11: READ the page for FY2026

| KPI | FY2026 | vs FY2025 |
|---|---|---|
| Total Approved | **$32.41bn** | **−13.05%** |
| Loan Count | **56K** | **−28.10%** |
| Avg Loan Size | **$577.78K** | **+20.93%** |
| Avg Term | **136.92 months** | **+4.03 months** |
| Avg Interest Rate | **9.48** | **−0.84 points** |

- **Number:** $32.41bn, down 13%; loans down 28%; average loan up 21%.
- **Meaning:** fewer but bigger loans. Fewer small businesses got a loan.
- **So what:** check whether small loans dropped the most (by size, industry, lender).

---

## Part 12: Cut the page to 7 visuals (9 Dec)

**WHY:** a manager reads a page in about 10 seconds. Too many visuals = nobody reads any of them.

**Decision:** Dashboard 1 = 6 KPI cards + trend chart + Top 10 States + Top 10 Industries + map. Dropped: top banks, jobs per $1M, new vs existing, franchise (D-045).

---

## Part 13: Number formats with dynamic format strings (9 Dec)

**WHY:** "32409293318" means nothing. "$32.41bn" is read in one second.

**Steps (same for each measure)**
1. Data pane → click the measure (e.g. **Total Approved**).
2. Ribbon → **Measure tools** → **Format** → choose **Dynamic**.
3. A small box appears left of the formula bar showing **Format**. Type the format string in the formula bar (with the quotes) → **Enter**.

| Measure | Format string | Result |
|---|---|---|
| Total Approved, Avg Loan Size, Total Approved PY | `"$#,0.00"` | $32.41bn / $577.78K |
| Avg Interest Rate | `"0.00\%"` | 9.48% |
| Avg Term Change | `"+0.00"" mo"";-0.00"" mo"""` | +4.03 mo |
| Avg Interest Rate Change | `"+0.00"" pts"";-0.00"" pts"""` | -0.84 pts |
| Avg Loan Size YoY % | `"+0.00%;-0.00%"` | +20.93% |

**How to read a format string**
- `$` = dollar sign. `#,0` = thousands separator. `.00` = 2 decimals.
- `\%` = show a % sign but **don't multiply by 100** (rates are stored as 9.48, not 0.0948).
- `;` splits it: **first part = positive numbers, second part = negative numbers**.
- `"" mo""` = double quotes inside the string = show the text " mo".

**Mistake:** first try `$#,0,,,"bn"` → the card showed **bn twice**. Each `,` at the end divides by 1,000, and the card's **Display units = Auto** also adds bn. **Fix:** `$#,0.00` and let the card add bn/K.

**Also on 9 Dec**
4. Map: drag the corner to **half width**; Format visual → Map settings → **Auto zoom Off**.
5. Slicers: Format visual → **Slicer header** → Title text → plain words (Fiscal Year, Region, Loan Status).

**Remember:** "VS Last Year" needs **one year** selected; with "All" it shows 0%.

---

## Part 14: Top 10 Industries by Loan Amount (10 Dec)

**WHY:** "Which kinds of businesses get our money? Are we too dependent on one sector?"
**GUESS:** restaurants first.

**Steps**
1. Click empty canvas (bottom-left) → Visualizations → **Clustered bar chart** (horizontal).
2. **Y-axis:** DimIndustry[NaicsDescription]. **X-axis:** Total Approved.
3. Filters pane → **NaicsDescription** → Filter type **Top N** → Show items **Top 10** → **By value:** drag **Total Approved** → **Apply filter**.
4. **More options (…)** on the visual → **Sort axis** → **Total Approved** → **Sort descending**.
5. Format visual → General → **Title** → "Top 10 Industries by Loan Amount".

**Mistake 1:** the bars came out **A–Z by name**. **Fix:** step 4 (sort by the measure, not the name).
**Mistake 2:** with a **column** chart the long names wrapped into 5 lines and got cut ("Full-Se… Restaur…"). **Fix:** switched to a **horizontal bar**, labels fit on one line (D-046).

**READ**
| | All years | FY2026 |
|---|---|---|
| Hotels (Except Casino Hotels) And Motels | ~$15bn | $2.33bn |
| Full-Service Restaurants | ~$10bn | $1.75bn (−11.93%) |

- **Meaning:** hospitality (hotels and restaurants) gets the most money.
- **So what:** **concentration risk**. One bad tourism year hits many loans together.

---

## Part 15: Guarantee card (10 Dec)

**WHY:** "Of the money banks lent, how much does the government promise to cover?"
**GUESS:** about 75% (SBA 7(a) guarantees are usually 50–85%).

**Measures** (Measures table → New measure)
```DAX
Total Guaranteed = SUM(FactLoan[SBAGuaranteedApproval])        -- format "$#,0.00"
Guarantee % = DIVIDE(SUM(FactLoan[SBAGuaranteedApproval]), [Total Approved])   -- Percentage, 2 dp
```

**Steps**
1. **Card (new)** → **Data:** Total Guaranteed.
2. Format visual → Reference labels → **+ Add** → Guarantee % → Title text **Guarantee %**.
3. Card title: **Total Approved Guaranteed**. Put it as the **6th card** on the top row.
4. Select all 6 cards → Format → **Align top** → **Distribute horizontally**.

**Mistake 1:** Guarantee % showed **0.75**. **Fix:** Measure tools → Format → **Percentage**.
**Mistake 2:** I put **Total Approved** as the main value → **$213.01bn twice** on the page. **Fix:** main value = **Total Guaranteed** (D-047).

**READ:** all years **$160.32bn, 75.26%**; FY2026 **$23.83bn, 73.53%**.
- **Meaning:** for every $1 lent, the SBA promises about 74 cents if the business fails.
- **Careful:** it's a **promise** (like a co-signer), not money the SBA earned or paid.

---

## Part 16: Business titles and the map again (10 Dec)

1. Click each visual → Format visual → **General** → **Title** → **Text**:
   - Approved Amount by Year vs Last Year
   - Top 10 States by Loan Amount
   - Top 10 Industries by Loan Amount
   - Loan Amount by State
2. **Mistake:** the map turned into a **bubble map** (I clicked the wrong icon). **Fix:** select it → Visualizations → **Filled map** icon → Map settings → **Auto zoom Off** again.

---

## Part 17: Open on the newest year automatically (Year Label) (10 Dec)

**WHY:** the slicer was saved on 2026. Next year somebody must remember to change it. A manager opening the report should always land on the newest year.

**Steps**
1. Data pane → click the **DimDate** table → ribbon **Table tools** → **New column** (NOT New measure).
2. Type:
```DAX
Year Label =
VAR LatestYear = MAXX(FactLoan, RELATED(DimDate[FiscalYear]))
RETURN
    IF(DimDate[FiscalYear] = LatestYear,
       FORMAT(LatestYear, "0") & " (Latest)",
       FORMAT(DimDate[FiscalYear], "0"))
```
3. Column tools → **Sort by column** → FiscalYear (so labels stay in year order).
4. Year slicer: remove FiscalYear → drag **Year Label** in. Keep **Single select** and the visual filter "Total Approved is not blank".
5. Select **2026 (Latest)** → **Save** the report.

**Line by line**
- `MAXX(FactLoan, RELATED(DimDate[FiscalYear]))`: go through every loan, look up its fiscal year, keep the biggest = the newest year that has loans.
- `VAR … RETURN`: store that answer once, use it below.
- `IF(… = LatestYear, … & " (Latest)", …)`: if this row's year is the newest, write "2026 (Latest)", else just "2024".
- `FORMAT(…, "0")`: turn the number into text without a comma ("2026", not "2,026").

**Mistake:** I first made it a **measure** → error *"A single value for column 'FiscalYear' in table 'DimDate' cannot be determined."* A measure has **no current row**, so it doesn't know which year "DimDate[FiscalYear]" means. A **calculated column** runs row by row, so it does (D-048).

**Fiscal year:** 1 Oct to 30 Sep. FY2027 is only a few weeks old, so it's hidden.
**Caveat:** the label jumps to a new year as soon as its **first loan** arrives, even if it's only days of data.

---

## Part 18: Red/green on the cards, and tidy layout (10 Dec)

**WHY:** the manager should see "good or bad" without reading the number.

**Measures** (I put them in their own table **Color Measures**: Home → **Enter data** → name it → move measures with Measure tools → **Home table**)
```DAX
Approved YoY Color   = IF([Total Approved YoY %] < 0, "#D64550", "#2E9E5B")   -- red if down
Loan Count YoY Color = IF([Loan Count YoY %] < 0, "#D64550", "#2E9E5B")
Interest Rate Color  = IF([Avg Interest Rate Change] < 0, "#2E9E5B", "#D64550") -- swapped: down = good
```

**Steps**
1. Click the **Total Approved** card → Format visual → **Reference labels** → **Value** → **Color** → **fx**.
2. **Format style: Field value** (Rules was greyed out) → **What field:** Approved YoY Color → OK.
3. Same for Loan Count (Loan Count YoY Color) and Avg Interest Rate (Interest Rate Color).
4. Avg Term, Avg Loan Size, Guarantee: leave **grey** (bigger/longer isn't clearly good or bad) (D-049).
5. **Callout value** → font size bigger, so the main number stands out.
6. Layout: 2x2 grid of charts, equal gaps → select visuals → Format → **Align** + **Distribute**. Slicers → **Distribute vertically** (D-050).

**Mistake:** I first set the color on the **Callout value**, so the **big number turned red**. **Fix:** color only the **reference label value**.

**Screenshot:** screenshots/12-dashboard1/12-fx-field-value-dialog.png

---

## Part 19: READ the finished page (FY2026)

| Card | FY2026 | VS Last Year | Color |
|---|---|---|---|
| Total Approved | $32.41bn | −13.05% | red |
| Loan Count | 56K | −28.10% | red |
| Avg Term (months) | 136.92 | +4.03 mo | grey |
| Avg Interest Rate % | 9.48% | −0.84 pts | green |
| Avg Loan Size | $577.78K | +20.93% | grey |
| Total Approved Guaranteed | $23.83bn | Guarantee % 73.53% | grey |

- **Number:** $32.41bn approved, down 13%; 28% fewer loans; average loan up 21%.
- **Meaning:** fewer, bigger loans. CA/TX/FL about a third of the money; hotels and restaurants lead.
- **So what:** money is concentrated in a few states and one sector; a tourism downturn would hit many loans at once.

**Screenshots:** screenshots/12-dashboard1/10-all-years-six-cards.png (no year picked: YoY 0%), 11-full-page-2026-latest.png, 13-final-dashboard1-colors.png

---

## Part 20: Map upgraded to Azure Maps (15 Dec)

**Why:** after signing in with the work account, the maps said "not enabled for your organization", then a banner said the Bing map visuals are being **retired**.

1. **Turn maps on (as tenant admin):** Service → gear → **Admin portal → Tenant settings → "Map and filled map visuals" → Enabled**. Desktop → **File → Options and settings → Options → Security → "Use Map and Filled Map visuals"** ✔.
2. **Backup first:** File → Save as a backup .pbix.
3. Click **Upgrade map** on the banner → the old map is replaced by an **Azure Maps** visual.
4. Format visual:
   - **Style:** Night.
   - **Bubble layer** on (sized by Total Approved); make bubbles **smaller**.
   - **Location labels** on.
   - **Auto zoom Off**; zoom/drag so the **mainland US** fills it.
5. Move the map **full width at the bottom** of the page.
6. **Keep the Top 10 States bar:** the bar **ranks** states, the map shows **where** (D-069).

---

## All mistakes in one place
| # | Mistake | Why it happened | Fix |
|---|---|---|---|
| 1 | YoY showed 0.62 | No format on measure | Measure tools → Percentage |
| 2 | FY2027 −100% | Empty future year in DimDate | Visual filter: Total Approved is not blank |
| 3 | Top 10 = T, U, V, W states | StateName in By value | Measure in By value |
| 4 | Hawaii/DC look riskiest | Small samples | Read rate with Loan Count (table + tooltip) |
| 5 | Azure Map needs sign-in | Free licence | Map / Filled map |
| 6 | Rainbow bubble map | StateName in Legend | StateName in Location |
| 7 | YoY 0% everywhere | No year selected | Single-select year, 2026 saved |
| 8 | 2027/2028 in slicer | Empty years | Visual filter on slicer: Total Approved is not blank |
| 9 | Trend chart shrank to 1 bar | Year slicer filtered it | Edit interactions → None |
| 10 | Card showed "bn" twice | `,,,"bn"` in format + card display units | Plain `"$#,0.00"` |
| 11 | Industry bars A–Z | Sorted by name | Sort axis → Total Approved, descending |
| 12 | Industry names cut off | Column chart, long labels | Horizontal bar chart |
| 13 | Guarantee % = 0.75 | No format | Percentage |
| 14 | $213.01bn twice | Total Approved as guarantee card value | Main value = Total Guaranteed |
| 15 | Map became bubble map | Wrong icon clicked | Filled map, Auto zoom off |
| 16 | "Single value cannot be determined" | Year Label made as a measure | New column in DimDate |
| 17 | Big number turned red | Color on callout value | Color on reference label value only |
| 18 | Maps "not enabled for your organization" | Tenant setting off after signing in with the work account | Admin portal → Map and filled map visuals on + Desktop Options → Security |
| 19 | Bing map retirement banner | Old map visual is being retired | Backup .pbix → Upgrade map → Azure Maps |

## Dashboard 1: finished (10 Dec)
- 7 visuals: 6 KPI cards, YoY trend, Top 10 States, Top 10 Industries, filled map. Side panel with 3 slicers. (15 Dec: filled map replaced by an Azure Maps bubble map, full width at the bottom.)
- Moved out of scope: top banks, jobs per $1M, franchise, new vs existing (D-045).
- Next: Dashboard 2 (Credit Risk), which I build alone.
