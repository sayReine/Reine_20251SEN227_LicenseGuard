/*
============================================================
Name        : SAYINZOGA Reine Esther KEZA
Student ID  : 20251SEN227
Group       : B
Project     : License Guard
Course      : INSY 8311 - Database Development with PL/SQL
Instructor  : Eric Maniraguha
Phase       : IV - Tables, Data Loading and Validation
File        : 03_indexes.sql
Description : Creates indexes: every FK column, search columns, one composite and one function-based index (all in LGUARD_IDX)
Run as      : REINE_ADMIN connected to service b_20251sen227_reine_lguard_db
============================================================
*/

-- Naming: idx_<table>_<column>
-- Primary-key and UNIQUE constraints already have their own index, so they are not repeated here.
-- A foreign key needs its own index. Without it, Oracle scans (and locks) the whole child table
-- when a parent row is deleted, and joins are slower.

-- FK to RATING: speeds joins and the SET NULL delete rule
CREATE INDEX idx_title_rating_code ON title(rating_code) TABLESPACE lguard_idx;

-- FK to GENRE (the primary key only starts with title_id)
CREATE INDEX idx_title_genre_genre_id ON title_genre(genre_id) TABLESPACE lguard_idx;

-- FK to COUNTRY (the primary key only starts with title_id)
CREATE INDEX idx_title_country_country_code ON title_country(country_code) TABLESPACE lguard_idx;

-- FK to COUNTRY: speeds joins and the SET NULL delete rule
CREATE INDEX idx_licensor_country_code ON licensor(country_code) TABLESPACE lguard_idx;

-- FK to TITLE: finding all licences of a title
CREATE INDEX idx_licence_title_id ON licence(title_id) TABLESPACE lguard_idx;

-- FK to LICENSOR: finding all licences of a licensor
CREATE INDEX idx_licence_licensor_id ON licence(licensor_id) TABLESPACE lguard_idx;

-- FK to COUNTRY: which licences cover a country (the key question of the project)
CREATE INDEX idx_licence_territory_country_code ON licence_territory(country_code) TABLESPACE lguard_idx;

-- FK to COUNTRY: publications per country
CREATE INDEX idx_publication_country_code ON publication(country_code) TABLESPACE lguard_idx;

-- FK to LICENCE: renewal history of a licence and fast CASCADE delete
CREATE INDEX idx_renewal_licence_id ON renewal(licence_id) TABLESPACE lguard_idx;

-- FK to LICENCE: alerts of a licence and fast CASCADE delete
CREATE INDEX idx_alert_licence_id ON alert(licence_id) TABLESPACE lguard_idx;

-- FK to COUNTRY: alerts per country
CREATE INDEX idx_alert_country_code ON alert(country_code) TABLESPACE lguard_idx;

-- COMPOSITE (2 columns). Its first column title_id also serves the FK fk_publication_title.
-- Used by the rule "is this title published in this country?"
CREATE INDEX idx_publication_title_country ON publication(title_id, country_code) TABLESPACE lguard_idx;

-- COMPOSITE. The nightly expiry job filters on status and sorts by end_date.
CREATE INDEX idx_licence_status_end_date ON licence(status, end_date) TABLESPACE lguard_idx;

-- FUNCTION-BASED. Lets people search a title name without caring about capital letters.
CREATE INDEX idx_title_name_upper ON title(UPPER(title_name)) TABLESPACE lguard_idx;

-- Check: all indexes are in LGUARD_IDX
SELECT index_name, table_name, uniqueness, tablespace_name
FROM   user_indexes
ORDER  BY table_name, index_name;

SELECT index_name, column_position, column_name
FROM   user_ind_columns
WHERE  index_name LIKE 'IDX\_%' ESCAPE '\'
ORDER  BY index_name, column_position;
