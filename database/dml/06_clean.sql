/*
============================================================
Name        : SAYINZOGA Reine Esther KEZA
Student ID  : 20251SEN227
Group       : B
Project     : License Guard
Course      : INSY 8311 - Database Development with PL/SQL
Instructor  : Eric Maniraguha
Phase       : IV - Tables, Data Loading and Validation
File        : 06_clean.sql
Description : Cleans the staged data step by step and records how many rows each step changed in CLEAN_LOG
Run as      : REINE_ADMIN connected to service b_20251sen227_reine_lguard_db
============================================================
*/

SET DEFINE OFF   -- the text contains the & sign; do not treat it as a variable

-- Task 8. The raw table STG_NETFLIX is never changed.
-- We copy what we need into STG_CLEAN and clean the copy.
-- director and cast are NOT copied (names of people, not needed: Phase II decision).
-- Re-runnable: it drops its own helper tables first.

SET SERVEROUTPUT ON

BEGIN
  FOR t IN (SELECT column_value AS n FROM TABLE(sys.odcivarchar2list(
            'CLEAN_LOG','STG_GENRE_LINK','STG_COUNTRY_LINK','STG_CLEAN'))) LOOP
    BEGIN EXECUTE IMMEDIATE 'DROP TABLE ' || t.n || ' PURGE'; EXCEPTION WHEN OTHERS THEN NULL; END;
  END LOOP;
END;
/

CREATE TABLE clean_log (
    step_no       NUMBER(3)     CONSTRAINT nn_clean_log_step_no NOT NULL,
    step_name     VARCHAR2(200) CONSTRAINT nn_clean_log_step_name NOT NULL,
    rows_changed  NUMBER(10),
    CONSTRAINT pk_clean_log PRIMARY KEY (step_no)
) TABLESPACE lguard_data;

-- Step 0: copy the columns we keep
CREATE TABLE stg_clean TABLESPACE lguard_data AS
SELECT show_id, show_type, title, country, date_added, release_year, rating, duration, listed_in, description
FROM   stg_netflix;

INSERT INTO clean_log SELECT 0, 'Rows copied from staging (director and cast left out)', COUNT(*) FROM stg_clean;

DECLARE
  v_nbsp CONSTANT VARCHAR2(10) := UNISTR('\00A0');   -- invisible "non-breaking space"
  v_n    NUMBER;
  PROCEDURE log_step(p_no NUMBER, p_name VARCHAR2, p_n NUMBER) IS
  BEGIN
    INSERT INTO clean_log VALUES (p_no, p_name, p_n);
    DBMS_OUTPUT.PUT_LINE('Step ' || p_no || ': ' || p_name || ' -> ' || p_n || ' rows');
  END;
BEGIN
  -- Step 1: trim spaces (normal spaces and invisible non-breaking spaces)
  UPDATE stg_clean SET
      show_id      = TRIM(REPLACE(show_id,      v_nbsp, ' ')),
      show_type    = TRIM(REPLACE(show_type,    v_nbsp, ' ')),
      title        = TRIM(REPLACE(title,        v_nbsp, ' ')),
      country      = TRIM(REPLACE(country,      v_nbsp, ' ')),
      date_added   = TRIM(REPLACE(date_added,   v_nbsp, ' ')),
      release_year = TRIM(REPLACE(release_year, v_nbsp, ' ')),
      rating       = TRIM(REPLACE(rating,       v_nbsp, ' ')),
      duration     = TRIM(REPLACE(duration,     v_nbsp, ' ')),
      listed_in    = TRIM(REPLACE(listed_in,    v_nbsp, ' ')),
      description  = TRIM(REPLACE(description,  v_nbsp, ' '))
  WHERE  show_id      <> TRIM(REPLACE(show_id,      v_nbsp, ' '))
      OR show_type    <> TRIM(REPLACE(show_type,    v_nbsp, ' '))
      OR title        <> TRIM(REPLACE(title,        v_nbsp, ' '))
      OR country      <> TRIM(REPLACE(country,      v_nbsp, ' '))
      OR date_added   <> TRIM(REPLACE(date_added,   v_nbsp, ' '))
      OR release_year <> TRIM(REPLACE(release_year, v_nbsp, ' '))
      OR rating       <> TRIM(REPLACE(rating,       v_nbsp, ' '))
      OR duration     <> TRIM(REPLACE(duration,     v_nbsp, ' '))
      OR listed_in    <> TRIM(REPLACE(listed_in,    v_nbsp, ' '))
      OR description  <> TRIM(REPLACE(description,  v_nbsp, ' '));
  log_step(1, 'Trim spaces (expected 89: 88 dates + 1 title with a hidden space)', SQL%ROWCOUNT);

  -- Step 2: replace line breaks inside text by one space
  UPDATE stg_clean
  SET    title = REGEXP_REPLACE(title, '[[:space:]]*[' || CHR(10) || CHR(13) || ']+[[:space:]]*', ' ')
  WHERE  INSTR(title, CHR(10)) > 0 OR INSTR(title, CHR(13)) > 0;
  v_n := SQL%ROWCOUNT;
  UPDATE stg_clean
  SET    description = REGEXP_REPLACE(description, '[[:space:]]*[' || CHR(10) || CHR(13) || ']+[[:space:]]*', ' ')
  WHERE  INSTR(description, CHR(10)) > 0 OR INSTR(description, CHR(13)) > 0;
  log_step(2, 'Remove line breaks inside title and description', v_n + SQL%ROWCOUNT);

  -- Step 3: move the 3 durations that were typed in the rating column
  UPDATE stg_clean SET duration = rating, rating = NULL
  WHERE  REGEXP_LIKE(rating, '^[0-9]+ min$') AND duration IS NULL;
  log_step(3, 'Move misplaced durations out of rating (s5542, s5795, s5814)', SQL%ROWCOUNT);

  -- Step 4: remove stray commas at the start or end of country
  UPDATE stg_clean
  SET    country = REGEXP_REPLACE(REGEXP_REPLACE(country, '^[ ,]+', ''), '[ ,]+$', '')
  WHERE  REGEXP_LIKE(country, '^[ ,]|[ ,]$');
  log_step(4, 'Remove stray commas in country', SQL%ROWCOUNT);

  -- Step 5: remove duplicate titles (same title, type, year, date, duration and description).
  -- We keep the row with the smallest show_id number.
  DELETE FROM stg_clean
  WHERE  show_id IN (
           SELECT show_id FROM (
             SELECT show_id,
                    ROW_NUMBER() OVER (
                      PARTITION BY title, show_type, release_year, date_added, duration, description
                      ORDER BY TO_NUMBER(SUBSTR(show_id, 2))) AS rn
             FROM   stg_clean)
           WHERE rn > 1);
  log_step(5, 'Delete duplicate titles (expected 4: s5965, s5966, s5967, s6530)', SQL%ROWCOUNT);

  COMMIT;
END;
/

-- Step 6: convert text to real types (DATE and NUMBER)
ALTER TABLE stg_clean ADD (date_added_dt DATE, release_year_num NUMBER(4), duration_num NUMBER(4));

DECLARE
  PROCEDURE log_step(p_no NUMBER, p_name VARCHAR2, p_n NUMBER) IS
  BEGIN
    INSERT INTO clean_log VALUES (p_no, p_name, p_n);
    DBMS_OUTPUT.PUT_LINE('Step ' || p_no || ': ' || p_name || ' -> ' || p_n || ' rows');
  END;
BEGIN
  UPDATE stg_clean
  SET    date_added_dt = TO_DATE(date_added, 'Month DD, YYYY', 'NLS_DATE_LANGUAGE=ENGLISH')
  WHERE  date_added IS NOT NULL;
  log_step(6, 'Convert date_added text to DATE', SQL%ROWCOUNT);

  UPDATE stg_clean SET release_year_num = TO_NUMBER(release_year) WHERE release_year IS NOT NULL;
  log_step(7, 'Convert release_year text to NUMBER', SQL%ROWCOUNT);

  UPDATE stg_clean SET duration_num = TO_NUMBER(REGEXP_SUBSTR(duration, '^[0-9]+')) WHERE duration IS NOT NULL;
  log_step(8, 'Convert duration ("90 min", "2 Seasons") to a NUMBER', SQL%ROWCOUNT);
  COMMIT;
END;
/

-- Step 9: split the lists into one row per value (this resolves the many-to-many links)
CREATE TABLE stg_genre_link TABLESPACE lguard_data AS
SELECT DISTINCT c.show_id, TRIM(REGEXP_SUBSTR(c.listed_in, '[^,]+', 1, l.n)) AS genre_name
FROM   stg_clean c
JOIN   (SELECT LEVEL AS n FROM dual CONNECT BY LEVEL <= 20) l
       ON l.n <= REGEXP_COUNT(c.listed_in, ',') + 1
WHERE  TRIM(REGEXP_SUBSTR(c.listed_in, '[^,]+', 1, l.n)) IS NOT NULL;

CREATE TABLE stg_country_link TABLESPACE lguard_data AS
SELECT DISTINCT c.show_id, TRIM(REGEXP_SUBSTR(c.country, '[^,]+', 1, l.n)) AS country_name
FROM   stg_clean c
JOIN   (SELECT LEVEL AS n FROM dual CONNECT BY LEVEL <= 20) l
       ON l.n <= REGEXP_COUNT(c.country, ',') + 1
WHERE  c.country IS NOT NULL
AND    TRIM(REGEXP_SUBSTR(c.country, '[^,]+', 1, l.n)) IS NOT NULL;

DECLARE
  v_n NUMBER;
  PROCEDURE log_step(p_no NUMBER, p_name VARCHAR2, p_n NUMBER) IS
  BEGIN
    INSERT INTO clean_log VALUES (p_no, p_name, p_n);
    DBMS_OUTPUT.PUT_LINE('Step ' || p_no || ': ' || p_name || ' -> ' || p_n || ' rows');
  END;
BEGIN
  SELECT COUNT(*) INTO v_n FROM stg_genre_link;
  log_step(9, 'Genre links created (one row per title and genre)', v_n);
  SELECT COUNT(*) INTO v_n FROM stg_country_link;
  log_step(10, 'Country links created (one row per title and country)', v_n);

  -- Step 11: merge spelling variants of genres into the standard name
  UPDATE stg_genre_link SET genre_name = CASE genre_name
           WHEN 'Drama'    THEN 'Dramas'
           WHEN 'Romance'  THEN 'Romantic Movies'
           WHEN 'Thriller' THEN 'Thrillers'
           WHEN 'Horror'   THEN 'Horror Movies'
           WHEN 'Action'   THEN 'Action & Adventure'
           WHEN 'Sci-fi'   THEN 'Sci-Fi & Fantasy' END
  WHERE  genre_name IN ('Drama','Romance','Thriller','Horror','Action','Sci-fi');
  log_step(11, 'Merge genre spelling variants (Drama>Dramas, Sci-fi>Sci-Fi & Fantasy ...)', SQL%ROWCOUNT);

  -- Step 12: merge West Germany into Germany (same ISO code DE)
  UPDATE stg_country_link SET country_name = 'Germany' WHERE country_name = 'West Germany';
  log_step(12, 'Merge West Germany into Germany', SQL%ROWCOUNT);

  -- Step 13: remove link rows that became duplicates after the merges
  DELETE FROM stg_genre_link WHERE ROWID IN (
     SELECT rid FROM (SELECT ROWID AS rid, ROW_NUMBER() OVER (PARTITION BY show_id, genre_name ORDER BY ROWID) rn
                      FROM stg_genre_link) WHERE rn > 1);
  v_n := SQL%ROWCOUNT;
  DELETE FROM stg_country_link WHERE ROWID IN (
     SELECT rid FROM (SELECT ROWID AS rid, ROW_NUMBER() OVER (PARTITION BY show_id, country_name ORDER BY ROWID) rn
                      FROM stg_country_link) WHERE rn > 1);
  log_step(13, 'Delete link rows that became duplicates after merging', v_n + SQL%ROWCOUNT);
  COMMIT;
END;
/

-- ======== RESULT: how many rows each step changed (screenshot this) ========
SET LINESIZE 200
COLUMN step_name FORMAT A80
SELECT step_no, step_name, rows_changed FROM clean_log ORDER BY step_no;

-- Quick checks on the cleaned copy
SELECT COUNT(*) AS clean_titles FROM stg_clean;                            -- expect 8805
SELECT COUNT(*) AS rating_null FROM stg_clean WHERE rating IS NULL;       -- expect 7
SELECT COUNT(*) AS duration_null FROM stg_clean WHERE duration IS NULL;   -- expect 0
SELECT COUNT(DISTINCT genre_name) AS genres FROM stg_genre_link;           -- expect 42
SELECT COUNT(DISTINCT country_name) AS countries FROM stg_country_link;    -- expect 121
