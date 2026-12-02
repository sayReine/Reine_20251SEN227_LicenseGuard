/*
============================================================
Name        : SAYINZOGA Reine Esther KEZA
Student ID  : 20251SEN227
Group       : B
Project     : License Guard
Course      : INSY 8311 - Database Development with PL/SQL
Instructor  : Eric Maniraguha
Phase       : IV - Tables, Data Loading and Validation
File        : 04_views.sql
Description : Creates 5 views: reporting (join), two summaries (GROUP BY), one WITH READ ONLY, one WITH CHECK OPTION
Run as      : REINE_ADMIN connected to service b_20251sen227_reine_lguard_db
============================================================
*/

-- Naming: vw_<purpose>
-- Run this after the data is loaded (07_load_tables.sql) so the views show results.

-- 1) REPORTING VIEW: joins 4 tables into one readable licence report.
CREATE OR REPLACE VIEW vw_licence_report AS
SELECT l.licence_id,
       t.title_name,
       t.content_type,
       r.rating_code,
       lr.licensor_name,
       l.start_date,
       l.end_date,
       TRUNC(l.end_date) - TRUNC(SYSDATE) AS days_remaining,
       l.fee,
       l.status,
       (SELECT COUNT(*) FROM licence_territory lt WHERE lt.licence_id = l.licence_id) AS countries_covered
FROM   licence  l
JOIN   title    t  ON t.title_id    = l.title_id
JOIN   licensor lr ON lr.licensor_id = l.licensor_id
LEFT JOIN rating r ON r.rating_code = t.rating_code;

-- 2) SUMMARY VIEW (GROUP BY): totals per licence status.
CREATE OR REPLACE VIEW vw_licence_status_summary AS
SELECT status,
       COUNT(*)            AS licence_count,
       SUM(fee)            AS total_fee,
       ROUND(AVG(fee), 2)  AS average_fee,
       MIN(start_date)     AS earliest_start,
       MAX(end_date)       AS latest_end
FROM   licence
GROUP  BY status;

-- 3) SUMMARY VIEW (GROUP BY): number of titles per genre.
CREATE OR REPLACE VIEW vw_genre_title_count AS
SELECT g.genre_name,
       COUNT(tg.title_id) AS title_count
FROM   genre g
LEFT JOIN title_genre tg ON tg.genre_id = g.genre_id
GROUP  BY g.genre_name;

-- 4) PROTECTED VIEW - WITH READ ONLY:
--    Licences that end in the next 90 days. It is for monitoring only.
--    READ ONLY is used because nobody should change contract data through a report.
CREATE OR REPLACE VIEW vw_expiring_licence AS
SELECT l.licence_id, t.title_name, lr.licensor_name, l.end_date,
       TRUNC(l.end_date) - TRUNC(SYSDATE) AS days_remaining
FROM   licence l
JOIN   title t     ON t.title_id     = l.title_id
JOIN   licensor lr ON lr.licensor_id = l.licensor_id
WHERE  l.status = 'ACTIVE'
AND    l.end_date BETWEEN TRUNC(SYSDATE) AND TRUNC(SYSDATE) + 90
WITH READ ONLY;

-- 5) PROTECTED VIEW - WITH CHECK OPTION:
--    A simple view of ACTIVE licences that may be edited, but an edit that
--    would make a row leave the view (for example status = 'EXPIRED') is refused.
CREATE OR REPLACE VIEW vw_active_licence AS
SELECT licence_id, title_id, licensor_id, start_date, end_date, fee, status
FROM   licence
WHERE  status = 'ACTIVE'
WITH CHECK OPTION CONSTRAINT ck_vw_active_licence_status;

-- ---------- Query each view (screenshot these) ----------
SELECT * FROM vw_licence_report ORDER BY end_date FETCH FIRST 10 ROWS ONLY;
SELECT * FROM vw_licence_status_summary ORDER BY licence_count DESC;
SELECT * FROM vw_genre_title_count ORDER BY title_count DESC FETCH FIRST 10 ROWS ONLY;
SELECT * FROM vw_expiring_licence ORDER BY end_date;
SELECT COUNT(*) AS active_licences FROM vw_active_licence;
