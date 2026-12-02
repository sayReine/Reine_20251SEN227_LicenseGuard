/*
============================================================
Name        : SAYINZOGA Reine Esther KEZA
Student ID  : 20251SEN227
Group       : B
Project     : License Guard
Course      : INSY 8311 - Database Development with PL/SQL
Instructor  : Eric Maniraguha
Phase       : IV - Tables, Data Loading and Validation
File        : 10_validation.sql
Description : Validates the load: row counts, orphan checks, constraint status, and join / GROUP BY / subquery tests
Run as      : REINE_ADMIN connected to service b_20251sen227_reine_lguard_db
============================================================
*/

-- Task 10. Screenshot every result. Show the PDB name on the first one.
SET LINESIZE 200
SET DEFINE OFF
SHOW CON_NAME;

-- ===== A. Row counts: staging versus tables, with the reason for each difference =====
COLUMN note FORMAT A70
SELECT 'Titles'        AS item, (SELECT COUNT(*) FROM stg_netflix) AS staging_raw,
       (SELECT COUNT(*) FROM stg_clean) AS staging_clean,
       (SELECT COUNT(*) FROM title)     AS in_table,
       'Raw 8809 - 4 duplicates removed = 8805' AS note FROM dual
UNION ALL
SELECT 'Title-genre links', NULL, (SELECT COUNT(*) FROM stg_genre_link), (SELECT COUNT(*) FROM title_genre),
       'Same number: every link found its title and genre' FROM dual
UNION ALL
SELECT 'Title-country links', NULL, (SELECT COUNT(*) FROM stg_country_link), (SELECT COUNT(*) FROM title_country),
       'Same number: every link found its title and country' FROM dual
UNION ALL
SELECT 'Distinct genres', NULL, (SELECT COUNT(DISTINCT genre_name) FROM stg_genre_link), (SELECT COUNT(*) FROM genre),
       '48 raw spellings - 6 merged = 42' FROM dual
UNION ALL
SELECT 'Distinct countries', NULL, (SELECT COUNT(DISTINCT country_name) FROM stg_country_link), (SELECT COUNT(*) FROM country),
       '121 in the file + 3 extra markets (RW, TZ, BI) = 124' FROM dual;

-- Titles in staging that did NOT reach the TITLE table (must be 0):
SELECT COUNT(*) AS titles_not_loaded
FROM   stg_clean s WHERE NOT EXISTS (SELECT 1 FROM title t WHERE t.source_show_id = s.show_id);

-- ===== B. Row count of all 13 tables (main tables should hold 100-500+ rows) =====
SELECT 'RATING' AS table_name, COUNT(*) AS row_count FROM rating UNION ALL
SELECT 'COUNTRY', COUNT(*) FROM country UNION ALL
SELECT 'GENRE', COUNT(*) FROM genre UNION ALL
SELECT 'TITLE', COUNT(*) FROM title UNION ALL
SELECT 'TITLE_GENRE', COUNT(*) FROM title_genre UNION ALL
SELECT 'TITLE_COUNTRY', COUNT(*) FROM title_country UNION ALL
SELECT 'LICENSOR', COUNT(*) FROM licensor UNION ALL
SELECT 'LICENCE', COUNT(*) FROM licence UNION ALL
SELECT 'LICENCE_TERRITORY', COUNT(*) FROM licence_territory UNION ALL
SELECT 'PUBLICATION', COUNT(*) FROM publication UNION ALL
SELECT 'RENEWAL', COUNT(*) FROM renewal UNION ALL
SELECT 'ALERT', COUNT(*) FROM alert UNION ALL
SELECT 'AUDIT_LOG', COUNT(*) FROM audit_log;

-- ===== C. Orphan checks: every query below must return 0 =====
SELECT 'title -> rating'               AS check_name, COUNT(*) AS orphans FROM title t WHERE t.rating_code IS NOT NULL AND NOT EXISTS (SELECT 1 FROM rating r WHERE r.rating_code = t.rating_code)
UNION ALL SELECT 'title_genre -> title',        COUNT(*) FROM title_genre x WHERE NOT EXISTS (SELECT 1 FROM title t WHERE t.title_id = x.title_id)
UNION ALL SELECT 'title_genre -> genre',        COUNT(*) FROM title_genre x WHERE NOT EXISTS (SELECT 1 FROM genre g WHERE g.genre_id = x.genre_id)
UNION ALL SELECT 'title_country -> title',      COUNT(*) FROM title_country x WHERE NOT EXISTS (SELECT 1 FROM title t WHERE t.title_id = x.title_id)
UNION ALL SELECT 'title_country -> country',    COUNT(*) FROM title_country x WHERE NOT EXISTS (SELECT 1 FROM country c WHERE c.country_code = x.country_code)
UNION ALL SELECT 'licensor -> country',         COUNT(*) FROM licensor x WHERE x.country_code IS NOT NULL AND NOT EXISTS (SELECT 1 FROM country c WHERE c.country_code = x.country_code)
UNION ALL SELECT 'licence -> title',            COUNT(*) FROM licence x WHERE NOT EXISTS (SELECT 1 FROM title t WHERE t.title_id = x.title_id)
UNION ALL SELECT 'licence -> licensor',         COUNT(*) FROM licence x WHERE NOT EXISTS (SELECT 1 FROM licensor l WHERE l.licensor_id = x.licensor_id)
UNION ALL SELECT 'licence_territory -> licence',COUNT(*) FROM licence_territory x WHERE NOT EXISTS (SELECT 1 FROM licence l WHERE l.licence_id = x.licence_id)
UNION ALL SELECT 'licence_territory -> country',COUNT(*) FROM licence_territory x WHERE NOT EXISTS (SELECT 1 FROM country c WHERE c.country_code = x.country_code)
UNION ALL SELECT 'publication -> title',        COUNT(*) FROM publication x WHERE NOT EXISTS (SELECT 1 FROM title t WHERE t.title_id = x.title_id)
UNION ALL SELECT 'publication -> country',      COUNT(*) FROM publication x WHERE NOT EXISTS (SELECT 1 FROM country c WHERE c.country_code = x.country_code)
UNION ALL SELECT 'renewal -> licence',          COUNT(*) FROM renewal x WHERE NOT EXISTS (SELECT 1 FROM licence l WHERE l.licence_id = x.licence_id)
UNION ALL SELECT 'alert -> licence',            COUNT(*) FROM alert x WHERE NOT EXISTS (SELECT 1 FROM licence l WHERE l.licence_id = x.licence_id)
UNION ALL SELECT 'alert -> country',            COUNT(*) FROM alert x WHERE NOT EXISTS (SELECT 1 FROM country c WHERE c.country_code = x.country_code);

-- ===== D. Business-rule checks (must return 0) =====
-- BR3: every licence covers at least one country
SELECT COUNT(*) AS licences_without_territory
FROM   licence l WHERE NOT EXISTS (SELECT 1 FROM licence_territory lt WHERE lt.licence_id = l.licence_id);
-- Every LIVE publication is covered by an ACTIVE licence of that title in that country, today
SELECT COUNT(*) AS live_but_not_licensed
FROM   publication p
WHERE  p.status = 'LIVE'
AND    NOT EXISTS (SELECT 1 FROM licence l JOIN licence_territory lt ON lt.licence_id = l.licence_id
                   WHERE l.title_id = p.title_id AND lt.country_code = p.country_code
                   AND   l.status = 'ACTIVE' AND TRUNC(SYSDATE) BETWEEN l.start_date AND l.end_date);

-- ===== E. All constraints still ENABLED and VALIDATED =====
SELECT status, validated, COUNT(*) AS how_many
FROM   user_constraints
WHERE  table_name IN ('COUNTRY','RATING','GENRE','TITLE','TITLE_GENRE','TITLE_COUNTRY','LICENSOR','LICENCE',
                      'LICENCE_TERRITORY','PUBLICATION','RENEWAL','ALERT','AUDIT_LOG')
GROUP  BY status, validated;            -- expect only: ENABLED / VALIDATED

-- ===== F. Quick join, GROUP BY and subquery tests (more in queries/11_test_queries.sql) =====
SELECT t.title_name, g.genre_name
FROM   title t JOIN title_genre tg ON tg.title_id = t.title_id JOIN genre g ON g.genre_id = tg.genre_id
WHERE  t.source_show_id = 's13';                                    -- Je Suis Karl: 2 genres

SELECT c.country_name, COUNT(*) AS titles
FROM   title_country tc JOIN country c ON c.country_code = tc.country_code
GROUP  BY c.country_name ORDER BY titles DESC FETCH FIRST 5 ROWS ONLY;   -- United States first

SELECT title_name FROM title
WHERE  title_id IN (SELECT title_id FROM licence WHERE status = 'ACTIVE') FETCH FIRST 5 ROWS ONLY;
