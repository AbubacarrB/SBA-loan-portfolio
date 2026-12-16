/* =====================================================================
   10_drop_old_tables.sql
   Project : SBA 7(a) Loan Portfolio
   Database: UrbanNestDW
   Date    : 3 Dec 2026
   Purpose : Remove old, empty dim/fact tables from an earlier retail
             practice project (dbo schema), before building the SBA
             star schema. Not related to SBA and had no data.
   ===================================================================== */

USE UrbanNestDW;
GO

/* First attempt: dropped the dims first -> ERROR
     Msg 3726, Level 16, State 1
     Could not drop object 'dbo.DimDate' because it is referenced by
     a FOREIGN KEY constraint.
   A fact table still pointed to DimDate. */

-- Which tables point to DimDate?      RESULT: FactPayment, FactReturns
SELECT OBJECT_NAME(parent_object_id) AS TableThatPointsToIt
FROM sys.foreign_keys
WHERE referenced_object_id = OBJECT_ID('dbo.DimDate');
GO

/* FIX: drop FACTS first (they hold the foreign keys), THEN dims.
   Rule: drop facts first, create dims first. */
DROP TABLE IF EXISTS dbo.FactInventory;
DROP TABLE IF EXISTS dbo.FactPayment;
DROP TABLE IF EXISTS dbo.FactReturns;
DROP TABLE IF EXISTS dbo.FactSales;
GO
DROP TABLE IF EXISTS dbo.DimDate;
DROP TABLE IF EXISTS dbo.DimProduct;
DROP TABLE IF EXISTS dbo.DimStore;
DROP TABLE IF EXISTS dbo.DimSupplier;
GO
