/*
============================================================
Name        : SAYINZOGA Reine Esther KEZA
Student ID  : 20251SEN227
Group       : B
Project     : License Guard
Course      : INSY 8311 - Database Development with PL/SQL
Instructor  : Eric Maniraguha
Phase       : IV - Tables, Data Loading and Validation
File        : 08_constraint_tests.sql
Description : Proves every constraint type works: one bad insert/update per type, rejected with the Oracle error
Run as      : REINE_ADMIN connected to service b_20251sen227_reine_lguard_db
============================================================
*/

-- Task 3. Each test is EXPECTED TO FAIL. Run the script with F5 (Run Script) in SQL Developer.
-- The red Oracle error text under each statement IS the proof. Screenshot every block.
-- Show the PDB name on the screenshot:  SHOW CON_NAME;

SET DEFINE OFF
SHOW CON_NAME;
SELECT SYS_CONTEXT('USERENV','CON_NAME') AS pdb, USER AS connected_user, SYSDATE AS run_time FROM dual;

-- ==================== 1. PRIMARY KEY ====================
-- RW already exists, so a second RW breaks pk_country.
-- Expected: ORA-00001: unique constraint (...PK_COUNTRY) violated
INSERT INTO country (country_code, country_name, region) VALUES ('RW', 'Rwanda Copy', 'East Africa');

-- ==================== 2. FOREIGN KEY ====================
-- Title 999999 does not exist.
-- Expected: ORA-02291: integrity constraint (...FK_TITLE_GENRE_TITLE) violated - parent key not found
INSERT INTO title_genre (title_id, genre_id) VALUES (999999, 1);

-- ==================== 3. NOT NULL ====================
-- A genre must have a name.
-- Expected: ORA-01400: cannot insert NULL into ("REINE_ADMIN"."GENRE"."GENRE_NAME")
INSERT INTO genre (genre_name) VALUES (NULL);

-- ==================== 4. UNIQUE ====================
-- 'Dramas' already exists.
-- Expected: ORA-00001: unique constraint (...UQ_GENRE_GENRE_NAME) violated
INSERT INTO genre (genre_name) VALUES ('Dramas');

-- ==================== 5. CHECK ====================
-- (a) content_type must be Movie or TV Show.
-- Expected: ORA-02290: check constraint (...CK_TITLE_CONTENT_TYPE) violated
INSERT INTO title (source_show_id, title_name, content_type) VALUES ('s99999', 'Test Podcast', 'Podcast');

-- (b) a licence cannot end before it starts.
-- Expected: ORA-02290: check constraint (...CK_LICENCE_END_DATE) violated
INSERT INTO licence (title_id, licensor_id, start_date, end_date, fee, status)
VALUES ((SELECT MIN(title_id) FROM title), (SELECT MIN(licensor_id) FROM licensor),
        DATE '2026-06-01', DATE '2026-01-01', 1000, 'ACTIVE');

-- (c) status must be ACTIVE, EXPIRED or CANCELLED.
-- Expected: ORA-02290: check constraint (...CK_LICENCE_STATUS) violated
UPDATE licence SET status = 'PAUSED' WHERE licence_id = (SELECT MIN(licence_id) FROM licence);

-- (d) a renewal must move the end date forward.
-- Expected: ORA-02290: check constraint (...CK_RENEWAL_NEW_END_DATE) violated
INSERT INTO renewal (licence_id, old_end_date, new_end_date, approved_by)
VALUES ((SELECT MIN(licence_id) FROM licence), DATE '2027-01-01', DATE '2026-01-01', 'REINE_ADMIN');

ROLLBACK;

-- ==================== 6. DEFAULT (this one SUCCEEDS) ====================
-- We give no publish_date and no status: Oracle fills SYSDATE and 'LIVE'.
INSERT INTO publication (title_id, country_code)
VALUES ((SELECT MIN(title_id) FROM title), 'RW');

SELECT publication_id, title_id, country_code, publish_date, status
FROM   publication
WHERE  publication_id = (SELECT MAX(publication_id) FROM publication);

-- DEFAULT also fills the user and the time in audit_log
INSERT INTO audit_log (action, table_name, record_id) VALUES ('BLOCKED', 'TITLE', 'default test');
SELECT log_id, db_user, action, logged_at FROM audit_log WHERE record_id = 'default test';

ROLLBACK;   -- remove the two test rows

-- ==================== 7. VIEW PROTECTION ====================
-- (a) WITH READ ONLY view: no change allowed.
-- Expected: ORA-42399: cannot perform a DML operation on a read-only view
DELETE FROM vw_expiring_licence;

-- (b) WITH CHECK OPTION view: a row may not leave the view.
-- Expected: ORA-01402: view WITH CHECK OPTION where-clause violation
UPDATE vw_active_licence SET status = 'EXPIRED'
WHERE  licence_id = (SELECT MIN(licence_id) FROM vw_active_licence);

ROLLBACK;

-- ==================== PROOF: all constraints enabled and validated ====================
SELECT constraint_name, table_name, status, validated
FROM   user_constraints
WHERE  status <> 'ENABLED' OR validated <> 'VALIDATED';   -- expect: no rows
