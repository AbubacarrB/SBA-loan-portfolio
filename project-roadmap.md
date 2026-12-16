# SBA Loan Portfolio: Project Roadmap

**The project in one line:** I turned 400K messy government loan records into dashboards that show where the money goes and where it's being lost.

## Where am I?

1. ✅ **Get the data:** SBA loans, loaded with SSIS
2. ✅ **Clean it:** SQL (duplicates, NULLs, bad values)
3. ✅ **Organise it:** star schema (FactLoan plus 6 Dims)
4. ✅ **Connect Power BI:** model, relationships, DAX measures
5. ✅ **Build Dashboard 1 (Overview):** finished 10 Dec (7 visuals)
6. ✅ **Dashboard 2 (Risk Analysis):** built by me alone, 11 Dec (9 visuals); polished 14 Dec (cards by charge-off year, red/green). Walkthrough left
7. 🟡 **RLS:** static roles done 14 Dec; dynamic RLS done 15 Dec (security table + USERPRINCIPALNAME, West manager tested). 👉 Test the other users + test log
8. ✅ **Publish:** 15 Dec, internal report (RLS) + public copy on the web (`docs/live-links.md`)
9. ⬜ **GitHub and LinkedIn** 👉

_Last updated: 15 Dec 2026. What's left: `docs/next-session-checklist.md`_

## Dashboard 1: done
- 6 KPI cards (vs last year, red/green), YoY trend, Top 10 States, Top 10 Industries, filled map
- Opens on the newest year by itself (Year Label)
- Left out on purpose: top banks, jobs per $1M, franchise, new vs existing

## Before every visual: 3 steps
1. **WHY:** what will the manager do with it?
2. **GUESS:** what do I expect to see?
3. **READ:** number, meaning, so what. Then I explain it in my own words.
