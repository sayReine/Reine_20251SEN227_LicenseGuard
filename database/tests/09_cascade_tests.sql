/*
============================================================
Name        : SAYINZOGA Reine Esther KEZA
Student ID  : 20251SEN227
Group       : B
Project     : License Guard
Course      : INSY 8311 - Database Development with PL/SQL
Instructor  : Eric Maniraguha
Phase       : IV - Tables, Data Loading and Validation
File        : 09_cascade_tests.sql
Description : Demonstrates ON DELETE CASCADE, ON DELETE SET NULL and NO ACTION by deleting parent rows
Run as      : REINE_ADMIN connected to service b_20251sen227_reine_lguard_db
============================================================
*/

-- Task 4. Every demo ends with ROLLBACK, so your data is not lost.
-- Run with F5. Make sure DBMS Output is open (View > DBMS Output) and SET SERVEROUTPUT ON.

SET SERVEROUTPUT ON
SET DEFINE OFF
SHOW CON_NAME;

-- ===========================================================
-- DEMO 1 - ON DELETE CASCADE (title -> title_genre, title_country)
-- Delete one title that has no licence. Its genre and country links disappear too.
-- ===========================================================
DECLARE
  v_title NUMBER;
  v_g_before NUMBER; v_c_before NUMBER; v_g_after NUMBER; v_c_after NUMBER;
BEGIN
  SELECT MIN(t.title_id) INTO v_title FROM title t
  WHERE  t.title_id NOT IN (SELECT title_id FROM licence)
  AND    t.title_id NOT IN (SELECT title_id FROM publication)
  AND    EXISTS (SELECT 1 FROM title_country tc WHERE tc.title_id = t.title_id);

  SELECT COUNT(*) INTO v_g_before FROM title_genre   WHERE title_id = v_title;
  SELECT COUNT(*) INTO v_c_before FROM title_country WHERE title_id = v_title;
  DBMS_OUTPUT.PUT_LINE('DEMO 1: deleting title_id ' || v_title);
  DBMS_OUTPUT.PUT_LINE('  BEFORE: title_genre rows = ' || v_g_before || ', title_country rows = ' || v_c_before);

  DELETE FROM title WHERE title_id = v_title;

  SELECT COUNT(*) INTO v_g_after FROM title_genre   WHERE title_id = v_title;
  SELECT COUNT(*) INTO v_c_after FROM title_country WHERE title_id = v_title;
  DBMS_OUTPUT.PUT_LINE('  AFTER : title_genre rows = ' || v_g_after || ', title_country rows = ' || v_c_after || '  (children deleted by CASCADE)');
  ROLLBACK;
END;
/

-- ===========================================================
-- DEMO 2 - ON DELETE CASCADE (licence -> licence_territory, renewal, alert)
-- ===========================================================
DECLARE
  v_lic NUMBER;
  v_t1 NUMBER; v_r1 NUMBER; v_t2 NUMBER; v_r2 NUMBER;
BEGIN
  SELECT MIN(licence_id) INTO v_lic FROM renewal;
  SELECT COUNT(*) INTO v_t1 FROM licence_territory WHERE licence_id = v_lic;
  SELECT COUNT(*) INTO v_r1 FROM renewal           WHERE licence_id = v_lic;
  DBMS_OUTPUT.PUT_LINE('DEMO 2: deleting licence_id ' || v_lic);
  DBMS_OUTPUT.PUT_LINE('  BEFORE: territory rows = ' || v_t1 || ', renewal rows = ' || v_r1);
  DELETE FROM licence WHERE licence_id = v_lic;
  SELECT COUNT(*) INTO v_t2 FROM licence_territory WHERE licence_id = v_lic;
  SELECT COUNT(*) INTO v_r2 FROM renewal           WHERE licence_id = v_lic;
  DBMS_OUTPUT.PUT_LINE('  AFTER : territory rows = ' || v_t2 || ', renewal rows = ' || v_r2 || '  (children deleted by CASCADE)');
  ROLLBACK;
END;
/

-- ===========================================================
-- DEMO 3 - ON DELETE SET NULL (rating -> title)
-- We create a test rating, give it to one title, then delete the rating.
-- ===========================================================
DECLARE
  v_before VARCHAR2(20); v_after VARCHAR2(20);
BEGIN
  INSERT INTO rating (rating_code, audience_group) VALUES ('ZZ-TEST', 'Test group');
  UPDATE title SET rating_code = 'ZZ-TEST' WHERE source_show_id = 's1';
  SELECT NVL(rating_code, 'NULL') INTO v_before FROM title WHERE source_show_id = 's1';
  DBMS_OUTPUT.PUT_LINE('DEMO 3: title s1 rating BEFORE delete = ' || v_before);
  DELETE FROM rating WHERE rating_code = 'ZZ-TEST';
  SELECT NVL(rating_code, 'NULL') INTO v_after FROM title WHERE source_show_id = 's1';
  DBMS_OUTPUT.PUT_LINE('  AFTER deleting the rating, title s1 rating = ' || v_after || '  (set to NULL, title kept)');
  ROLLBACK;
END;
/

-- ===========================================================
-- DEMO 4 - ON DELETE SET NULL (country -> licensor)
-- ===========================================================
DECLARE
  v_before VARCHAR2(20); v_after VARCHAR2(20);
BEGIN
  INSERT INTO country (country_code, country_name, region) VALUES ('ZZ', 'Test Land', 'Test');
  INSERT INTO licensor (licensor_name, country_code) VALUES ('Test Licensor Ltd', 'ZZ');
  SELECT NVL(country_code, 'NULL') INTO v_before FROM licensor WHERE licensor_name = 'Test Licensor Ltd';
  DBMS_OUTPUT.PUT_LINE('DEMO 4: licensor country BEFORE = ' || v_before);
  DELETE FROM country WHERE country_code = 'ZZ';
  SELECT NVL(country_code, 'NULL') INTO v_after FROM licensor WHERE licensor_name = 'Test Licensor Ltd';
  DBMS_OUTPUT.PUT_LINE('  AFTER deleting the country, licensor country = ' || v_after || '  (set to NULL, licensor kept)');
  ROLLBACK;
END;
/

-- ===========================================================
-- DEMO 5 - NO ACTION (delete is refused)
-- ===========================================================
-- (a) A licensor that has licences cannot be deleted.
-- Expected: ORA-02292: integrity constraint (...FK_LICENCE_LICENSOR) violated - child record found
DELETE FROM licensor WHERE licensor_id = (SELECT MIN(licensor_id) FROM licence);

-- (b) A title that has licences cannot be deleted (licence history must be kept).
-- Expected: ORA-02292: integrity constraint (...FK_LICENCE_TITLE) violated - child record found
DELETE FROM title WHERE title_id = (SELECT MIN(title_id) FROM licence);

-- (c) A country used by titles cannot be deleted.
-- Expected: ORA-02292: integrity constraint (...FK_TITLE_COUNTRY_COUNTRY) violated - child record found
DELETE FROM country WHERE country_code = 'US';

-- (d) A genre that is in use cannot be deleted.
-- Expected: ORA-02292: integrity constraint (...FK_TITLE_GENRE_GENRE) violated - child record found
DELETE FROM genre WHERE genre_name = 'Dramas';

ROLLBACK;

-- Proof that the delete rules are stored in the data dictionary
SELECT constraint_name, table_name, delete_rule
FROM   user_constraints
WHERE  constraint_type = 'R'
ORDER  BY delete_rule, constraint_name;
