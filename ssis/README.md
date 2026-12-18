# SSIS package

**[SBA Loan Portfolio.dtsx](SBA%20Loan%20Portfolio.dtsx)** is the real SSIS package that loads the SBA 7(a) CSV into SQL Server.

## What it does

Two data flows, run in order:

| # | Data flow | From | To | Rows |
|---|-----------|------|----|------|
| 1 | Data Flow Task (raw load) | CSV file (Flat File Source, text qualifier `"`) | `stg.Loan7a` (all text, untouched copy) | 403,644 |
| 2 | stg Loan7a_Clean (clean load) | `stg.Loan7a` (right-sized source query) | `stg.Loan7a_Clean` | 403,644 good + 0 errors |

Data flow 2 steps:

1. **OLE DB Source**: SQL command that right-sizes each column ([03-source-query-right-sized.sql](03-source-query-right-sized.sql)).
2. **Derived Column**: `TRIM` every column and turn blank text into `NULL` ([02-trim-blank-to-null-expressions.md](02-trim-blank-to-null-expressions.md), [02b-right-sized-expressions.md](02b-right-sized-expressions.md)).
3. **Data Conversion**: 12 columns to real types (5 dates, 3 money as DECIMAL, rate, 3 whole numbers).
4. **Error output**: bad rows are redirected to `stg.Loan7a_ConversionErrors`, good rows go to `stg.Loan7a_Clean`.

Proof: source 403,644 = clean 403,644 + errors 0 (see [screenshots/04-clean-load](../screenshots/04-clean-load/)).

## How to open it

1. In Visual Studio with the SSIS extension, open or create an Integration Services project.
2. Right-click **SSIS Packages** > **Add Existing Package** > File System, and pick this `.dtsx`.
3. Change the two connections to match your machine:
   - **Flat File Connection Manager**: path to the SBA CSV (set here to `C:\Data\FOIA_7a_FY2020_Present_asof_260930.csv`).
   - **localhost\SQLEXPRESS.UrbanNestDW**: your SQL Server and database. It uses Windows authentication, so no password is stored.
4. Create `stg.Loan7a` first with [sql/01_create_database_and_staging.sql](../sql/01_create_database_and_staging.sql). `stg.Loan7a_Clean` and `stg.Loan7a_ConversionErrors` can be created from each OLE DB Destination's **New...** button.

**Note:** data flow 1 appends rows. Empty `stg.Loan7a` before you run the package again, or the raw rows will load twice.
