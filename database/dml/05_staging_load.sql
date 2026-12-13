/*
============================================================
Name        : SAYINZOGA Reine Esther KEZA
Student ID  : 20251SEN227
Group       : B
Project     : License Guard
Course      : INSY 8311 - Database Development with PL/SQL
Instructor  : Eric Maniraguha
Phase       : IV - Tables, Data Loading and Validation
File        : 05_staging_load.sql
Description : Creates the staging table (all text) and checks the raw load of netflix_titles.csv
Run as      : REINE_ADMIN connected to service b_20251sen227_reine_lguard_db
============================================================
*/

-- Task 7. Every staging column is text (VARCHAR2) so that NO row is rejected.
-- Staging keeps the raw file exactly as it came: spaces, bad dates, lists, everything.
-- The 14 empty trailing columns of the CSV are NOT loaded (they hold nothing).

CREATE TABLE stg_netflix (
    show_id       VARCHAR2(50),
    show_type     VARCHAR2(50),     -- CSV column "type"
    title         VARCHAR2(500),
    director      VARCHAR2(1000),
    cast_list     VARCHAR2(4000),   -- CSV column "cast"
    country       VARCHAR2(500),
    date_added    VARCHAR2(100),
    release_year  VARCHAR2(20),
    rating        VARCHAR2(50),
    duration      VARCHAR2(50),
    listed_in     VARCHAR2(500),
    description   VARCHAR2(4000)
) TABLESPACE lguard_data;

/* ---------------------------------------------------------------
   NOW LOAD THE FILE (choose ONE way)

   WAY A - SQL Developer Import Data wizard (easiest)
     1. Connections panel > your connection (REINE_ADMIN / LGUARD PDB)
        > Tables > right-click STG_NETFLIX > Import Data.
     2. Pick netflix_titles.csv.  Format: csv.  Encoding: UTF-8.
        Tick "Header".  Line terminator: leave on "Windows".
     3. Next until "Column Definition". Match the columns by position:
        show_id>SHOW_ID, type>SHOW_TYPE, title>TITLE, director>DIRECTOR,
        cast>CAST_LIST, country>COUNTRY, date_added>DATE_ADDED,
        release_year>RELEASE_YEAR, rating>RATING, duration>DURATION,
        listed_in>LISTED_IN, description>DESCRIPTION.
        The 14 empty columns (no name) must be set to "Do not import".
     4. Finish. Wait for "Import complete".

   WAY B - SQL*Loader (command line, in the folder that holds the CSV):
        sqlldr userid=reine_admin/<enter-your-pwd>@//localhost:1521/b_20251sen227_reine_lguard_db
               control=05_staging_load.ctl log=stg_load.log skip=1
               (enter the password interactively - never store it in the repository)
   --------------------------------------------------------------- */

-- ======== CHECKS after the load (screenshot these) ========
-- Expect 8809 rows (if you get 8808, see note below)
SELECT COUNT(*) AS staging_rows FROM stg_netflix;
-- Expect 8809 different show_id values
SELECT COUNT(DISTINCT show_id) AS distinct_show_ids FROM stg_netflix;
-- First look at the raw, dirty data
SELECT show_id, show_type, title, country, date_added, rating, duration, listed_in
FROM   stg_netflix
WHERE  show_id IN ('s1','s2','s13','s95','s5542','s8809');

-- Raw problems still present (we only LOOK now, we fix them in 06_clean.sql)
SELECT COUNT(*) AS date_with_spaces FROM stg_netflix WHERE date_added <> TRIM(date_added);     -- expect 88
SELECT COUNT(*) AS rating_is_duration FROM stg_netflix WHERE REGEXP_LIKE(rating, '^[0-9]+ min$'); -- expect 3
SELECT COUNT(*) AS country_missing FROM stg_netflix WHERE country IS NULL;                      -- expect 831

/* NOTE: if you get 8808 rows, the row s8809 was refused because of one invalid byte in its
   "cast" column (cast is dropped later, so nothing important is lost). Add that row by hand
   (same values as the CSV, without the cast and director):

   INSERT INTO stg_netflix (show_id, show_type, title, country, date_added, release_year, rating, duration, listed_in, description)
   VALUES ('s8809', 'Movie', 'Serena', 'United States', 'April 5, 2024', '2014', 'A', '110 min',
           'Drama, Romance, Thriller',
           'In the 1920s, a newly married couple attempt to build a lumber empire in Depression-era North Carolina, facing personal and financial struggles.');
   COMMIT;
*/
