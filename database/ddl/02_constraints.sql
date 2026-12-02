/*
============================================================
Name        : SAYINZOGA Reine Esther KEZA
Student ID  : 20251SEN227
Group       : B
Project     : License Guard
Course      : INSY 8311 - Database Development with PL/SQL
Instructor  : Eric Maniraguha
Phase       : IV - Tables, Data Loading and Validation
File        : 02_constraints.sql
Description : Adds UNIQUE, CHECK and FOREIGN KEY constraints (named, ENABLED and VALIDATED) with a delete rule for every FK
Run as      : REINE_ADMIN connected to service b_20251sen227_reine_lguard_db
============================================================
*/

-- Naming: uq_<table>_<column>   ck_<table>_<column>   fk_<child>_<parent>
-- Every constraint ends with ENABLE VALIDATE so Oracle checks old and new rows.

-- ================= UNIQUE =================
ALTER TABLE country  ADD CONSTRAINT uq_country_country_name   UNIQUE (country_name)   USING INDEX TABLESPACE lguard_idx ENABLE VALIDATE;
ALTER TABLE genre    ADD CONSTRAINT uq_genre_genre_name       UNIQUE (genre_name)     USING INDEX TABLESPACE lguard_idx ENABLE VALIDATE;
ALTER TABLE licensor ADD CONSTRAINT uq_licensor_licensor_name UNIQUE (licensor_name)  USING INDEX TABLESPACE lguard_idx ENABLE VALIDATE;
ALTER TABLE title    ADD CONSTRAINT uq_title_source_show_id   UNIQUE (source_show_id) USING INDEX TABLESPACE lguard_idx ENABLE VALIDATE;
-- Project rule: the same licensor cannot give two licences for the same title starting on the same day
ALTER TABLE licence  ADD CONSTRAINT uq_licence_title_licensor_start
    UNIQUE (title_id, licensor_id, start_date) USING INDEX TABLESPACE lguard_idx ENABLE VALIDATE;

-- ================= CHECK =================
ALTER TABLE country ADD CONSTRAINT ck_country_country_code
    CHECK (REGEXP_LIKE(country_code, '^[A-Z]{2}$')) ENABLE VALIDATE;
ALTER TABLE title ADD CONSTRAINT ck_title_content_type
    CHECK (content_type IN ('Movie', 'TV Show')) ENABLE VALIDATE;
ALTER TABLE title ADD CONSTRAINT ck_title_release_year
    CHECK (release_year BETWEEN 1888 AND 2100) ENABLE VALIDATE;
ALTER TABLE title ADD CONSTRAINT ck_title_duration_value
    CHECK (duration_value > 0) ENABLE VALIDATE;
ALTER TABLE licence ADD CONSTRAINT ck_licence_end_date
    CHECK (end_date > start_date) ENABLE VALIDATE;
ALTER TABLE licence ADD CONSTRAINT ck_licence_fee
    CHECK (fee >= 0) ENABLE VALIDATE;
ALTER TABLE licence ADD CONSTRAINT ck_licence_status
    CHECK (status IN ('ACTIVE', 'EXPIRED', 'CANCELLED')) ENABLE VALIDATE;
ALTER TABLE publication ADD CONSTRAINT ck_publication_status
    CHECK (status IN ('LIVE', 'UNPUBLISHED')) ENABLE VALIDATE;
ALTER TABLE renewal ADD CONSTRAINT ck_renewal_new_end_date
    CHECK (new_end_date > old_end_date) ENABLE VALIDATE;
ALTER TABLE alert ADD CONSTRAINT ck_alert_status
    CHECK (status IN ('OPEN', 'CLOSED')) ENABLE VALIDATE;
ALTER TABLE alert ADD CONSTRAINT ck_alert_days_left
    CHECK (days_left >= 0) ENABLE VALIDATE;
ALTER TABLE audit_log ADD CONSTRAINT ck_audit_log_action
    CHECK (action IN ('INSERT', 'UPDATE', 'DELETE', 'BLOCKED')) ENABLE VALIDATE;

-- ================= FOREIGN KEYS (with delete rule) =================
-- No clause written = NO ACTION (Oracle default: the delete is refused).
ALTER TABLE title ADD CONSTRAINT fk_title_rating
    FOREIGN KEY (rating_code) REFERENCES rating(rating_code) ON DELETE SET NULL ENABLE VALIDATE;
ALTER TABLE title_genre ADD CONSTRAINT fk_title_genre_title
    FOREIGN KEY (title_id) REFERENCES title(title_id) ON DELETE CASCADE ENABLE VALIDATE;
ALTER TABLE title_genre ADD CONSTRAINT fk_title_genre_genre
    FOREIGN KEY (genre_id) REFERENCES genre(genre_id) ENABLE VALIDATE;
ALTER TABLE title_country ADD CONSTRAINT fk_title_country_title
    FOREIGN KEY (title_id) REFERENCES title(title_id) ON DELETE CASCADE ENABLE VALIDATE;
ALTER TABLE title_country ADD CONSTRAINT fk_title_country_country
    FOREIGN KEY (country_code) REFERENCES country(country_code) ENABLE VALIDATE;
ALTER TABLE licensor ADD CONSTRAINT fk_licensor_country
    FOREIGN KEY (country_code) REFERENCES country(country_code) ON DELETE SET NULL ENABLE VALIDATE;
ALTER TABLE licence ADD CONSTRAINT fk_licence_title
    FOREIGN KEY (title_id) REFERENCES title(title_id) ENABLE VALIDATE;
ALTER TABLE licence ADD CONSTRAINT fk_licence_licensor
    FOREIGN KEY (licensor_id) REFERENCES licensor(licensor_id) ENABLE VALIDATE;
ALTER TABLE licence_territory ADD CONSTRAINT fk_licence_territory_licence
    FOREIGN KEY (licence_id) REFERENCES licence(licence_id) ON DELETE CASCADE ENABLE VALIDATE;
ALTER TABLE licence_territory ADD CONSTRAINT fk_licence_territory_country
    FOREIGN KEY (country_code) REFERENCES country(country_code) ENABLE VALIDATE;
ALTER TABLE publication ADD CONSTRAINT fk_publication_title
    FOREIGN KEY (title_id) REFERENCES title(title_id) ENABLE VALIDATE;
ALTER TABLE publication ADD CONSTRAINT fk_publication_country
    FOREIGN KEY (country_code) REFERENCES country(country_code) ENABLE VALIDATE;
ALTER TABLE renewal ADD CONSTRAINT fk_renewal_licence
    FOREIGN KEY (licence_id) REFERENCES licence(licence_id) ON DELETE CASCADE ENABLE VALIDATE;
ALTER TABLE alert ADD CONSTRAINT fk_alert_licence
    FOREIGN KEY (licence_id) REFERENCES licence(licence_id) ON DELETE CASCADE ENABLE VALIDATE;
ALTER TABLE alert ADD CONSTRAINT fk_alert_country
    FOREIGN KEY (country_code) REFERENCES country(country_code) ENABLE VALIDATE;

-- ================= SAFETY NET: rename any system-made names =================
-- Oracle can create a SYS_C... name for the NOT NULL that comes with an identity
-- column. This block renames such constraints to nn_<table>_<column>.
BEGIN
  FOR r IN (SELECT c.constraint_name, c.table_name, cc.column_name
              FROM user_constraints c
              JOIN user_cons_columns cc
                ON cc.constraint_name = c.constraint_name AND cc.table_name = c.table_name
             WHERE c.constraint_type = 'C' AND c.constraint_name LIKE 'SYS\_C%' ESCAPE '\')
  LOOP
    EXECUTE IMMEDIATE 'ALTER TABLE ' || r.table_name || ' RENAME CONSTRAINT '
                      || r.constraint_name || ' TO nn_' || LOWER(r.table_name) || '_' || LOWER(r.column_name);
    DBMS_OUTPUT.PUT_LINE('Renamed ' || r.constraint_name);
  END LOOP;
END;
/

-- ================= PROOF: status of every constraint =================
SET LINESIZE 200
COLUMN constraint_name FORMAT A34
COLUMN table_name FORMAT A18
SELECT constraint_name,
       DECODE(constraint_type,'P','PRIMARY KEY','R','FOREIGN KEY','U','UNIQUE','C','CHECK/NOT NULL') AS type,
       table_name, delete_rule, status, validated
FROM   user_constraints
WHERE  table_name IN ('COUNTRY','RATING','GENRE','TITLE','TITLE_GENRE','TITLE_COUNTRY','LICENSOR','LICENCE',
                      'LICENCE_TERRITORY','PUBLICATION','RENEWAL','ALERT','AUDIT_LOG')
ORDER  BY table_name, constraint_type, constraint_name;

-- Must return 0 rows (nothing disabled, nothing unvalidated, no SYS_C names):
SELECT constraint_name, table_name, status, validated
FROM   user_constraints
WHERE  status <> 'ENABLED' OR validated <> 'VALIDATED' OR constraint_name LIKE 'SYS\_C%' ESCAPE '\';
