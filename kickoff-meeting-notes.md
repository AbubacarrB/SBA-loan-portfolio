# Kickoff Meeting Notes (Phase 0.1), 25 Nov 2026
Stakeholder: Head of Lending Analytics. Analyst: Abubacarr.

**Q1. Which numbers don't match?**
Total loans approved and total $ approved (analysts filter different date fields), and default/charge-off rate (some divide by all loans, some by $, some include cancelled loans). We need one agreed definition of each.

**Q2. Regions: who sees what?**
Four regions, US Census style: Northeast, Midwest, South, West. Territories (PR, GU, VI etc.) go to the region you propose, with a reason.
- Regional managers: both dashboards, filtered to their region's states only.
- Leadership (CEO, CRO): both dashboards, all regions.
- Portfolio dashboard is for leadership and regional managers; Risk dashboard is mainly for the Chief Risk Officer and regional managers.

**Q3. Deadline?**
6 weeks for v1.0, with weekly check-ins. Milestones:
- Week 1: KPI sheet + wireframes signed off, data profiling done
- Week 2: model design + STTM signed off
- Week 3: SSIS ETL to dim/fact tables with logging
- Week 4: Power BI model, DAX, RLS
- Week 5: dashboards built, UAT
- Week 6: go-live, docs, GitHub

## Follow-up questions (25 Nov 2026)

**Q4. What does "how much we're lending" mean?**
Primary: total gross approved amount ($). Also show loan count and SBA-guaranteed $. We don't use disbursed amount for v1. Growth = by approval date, on the SBA fiscal year (Oct 1 to Sep 30): YoY and same period prior year.

**Q5. What is a loan "going bad"?**
Our agreed rule: a loan is bad when it is charged off. Charge-off rate (count) = charged-off loans / loans that reached a final outcome or are active (exclude cancelled loans). Charge-off rate ($) = gross charge-off $ / gross approved $ of the same loans. No delinquency data is available to us. Analyst to confirm the rule against the data and flag anything that doesn't fit.

**Q6. Locations, industries, banks: official categories?**
- Location: borrower state, rolled up into the 4 regions.
- Industry: NAICS. Report at the 2-digit sector level, drill to full code.
- Banks: lender name as SBA reports it. One bank must show as one bank.
- Include every loan in the file unless you bring me a reason to exclude it.

**Q7. Regional managers and company-wide access**
- Northeast: northeast.manager@contoso.com
- Midwest: midwest.manager@contoso.com
- South: south.manager@contoso.com
- West: west.manager@contoso.com
- Company-wide: ceo@contoso.com, cro@contoso.com
(Test accounts for RLS only.)

**Q8. Data source, owner, refresh**
Source: SBA 7(a) FOIA public extract (data.sba.gov), maintained by the SBA Office of Capital Access. SBA republishes it quarterly, and each new file includes new loans plus status changes on existing loans. Dashboards refresh quarterly after the new file is loaded; data must be ready within 5 business days of the SBA release.
