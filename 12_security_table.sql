/* =============================================================
   12_security_table.sql  (15 Dec 2026, journal Step 29)
   Dynamic RLS: security table that maps each user's email to a region.
   Database: UrbanNestDW
   Schema sec = security tables only (stg = staging, dw = star schema),
   so only admins get rights to change who sees what.
   Region values must match dw.DimState.Region exactly.
   ============================================================= */
USE UrbanNestDW;
GO

CREATE SCHEMA sec;
GO

CREATE TABLE sec.UserRegionAccess (
    UserEmail NVARCHAR(100) NOT NULL PRIMARY KEY,  -- one row per person
    Region    NVARCHAR(50)  NOT NULL               -- Midwest / Northeast / South / West
);
GO

INSERT INTO sec.UserRegionAccess (UserEmail, Region) VALUES
('midwest.manager@sbaloans.com',   'Midwest'),   -- fake test users
('northeast.manager@sbaloans.com', 'Northeast'),
('south.manager@sbaloans.com',     'South'),
('west.manager@sbaloans.com',      'West'),
('<my own work account>',          'South');     -- my real Microsoft work account (not shown here)
GO

-- Check: 5 rows, every Region exists in DimState
SELECT u.UserEmail, u.Region,
       CASE WHEN EXISTS (SELECT 1 FROM dw.DimState d WHERE d.Region = u.Region)
            THEN 'OK' ELSE 'NO MATCH' END AS RegionCheck
FROM sec.UserRegionAccess u;

/* Power BI role "Regional Manager", table DimState, DAX editor:
[Region] IN
    CALCULATETABLE(
        VALUES('sec UserRegionAccess'[Region]),
        'sec UserRegionAccess'[UserEmail] = USERPRINCIPALNAME()
    )
*/
