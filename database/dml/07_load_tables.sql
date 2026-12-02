/*
============================================================
Name        : SAYINZOGA Reine Esther KEZA
Student ID  : 20251SEN227
Group       : B
Project     : License Guard
Course      : INSY 8311 - Database Development with PL/SQL
Instructor  : Eric Maniraguha
Phase       : IV - Tables, Data Loading and Validation
File        : 07_load_tables.sql
Description : Loads the 13 tables from the cleaned staging data (parents first). Simulated licence tables are generated.
Run as      : REINE_ADMIN connected to service b_20251sen227_reine_lguard_db
============================================================
*/

SET DEFINE OFF   -- the text contains the & sign; do not treat it as a variable

-- Task 9. ORDER: parents first, then children, so every foreign key finds its parent.
--   1 rating  2 country  3 genre  4 licensor  5 title
--   6 title_genre  7 title_country  8 licence  9 licence_territory
--  10 publication  11 renewal  12 alert  13 audit_log
-- Run 06_clean.sql first. Constraints stay ENABLED the whole time.

SET SERVEROUTPUT ON

-- ============ 1. RATING (15 labels used in the file) ============
INSERT ALL
  INTO rating (rating_code, audience_group) VALUES ('A', 'Adults (label unclear in source)')
  INTO rating (rating_code, audience_group) VALUES ('G', 'General audience')
  INTO rating (rating_code, audience_group) VALUES ('NC-17', 'Adults only (18+)')
  INTO rating (rating_code, audience_group) VALUES ('NR', 'Not rated')
  INTO rating (rating_code, audience_group) VALUES ('PG', 'Parental guidance')
  INTO rating (rating_code, audience_group) VALUES ('PG-13', 'Teens 13+')
  INTO rating (rating_code, audience_group) VALUES ('R', 'Adults (under 17 with an adult)')
  INTO rating (rating_code, audience_group) VALUES ('TV-14', 'Teens 14+')
  INTO rating (rating_code, audience_group) VALUES ('TV-G', 'General audience')
  INTO rating (rating_code, audience_group) VALUES ('TV-MA', 'Adults')
  INTO rating (rating_code, audience_group) VALUES ('TV-PG', 'Parental guidance')
  INTO rating (rating_code, audience_group) VALUES ('TV-Y', 'All children')
  INTO rating (rating_code, audience_group) VALUES ('TV-Y7', 'Children 7+')
  INTO rating (rating_code, audience_group) VALUES ('TV-Y7-FV', 'Children 7+ (fantasy violence)')
  INTO rating (rating_code, audience_group) VALUES ('UR', 'Unrated')
SELECT 1 FROM dual;

-- ============ 2. COUNTRY (ISO 3166-1 codes + UN sub-region) ============
-- 121 names from the file (West Germany merged into Germany) + 3 extra markets for licensing: Rwanda, Tanzania, Burundi.
INSERT ALL
  INTO country (country_code, country_name, region) VALUES ('AF', 'Afghanistan', 'Southern Asia')
  INTO country (country_code, country_name, region) VALUES ('AL', 'Albania', 'Southern Europe')
  INTO country (country_code, country_name, region) VALUES ('DZ', 'Algeria', 'Northern Africa')
  INTO country (country_code, country_name, region) VALUES ('AO', 'Angola', 'Middle Africa')
  INTO country (country_code, country_name, region) VALUES ('AR', 'Argentina', 'South America')
  INTO country (country_code, country_name, region) VALUES ('AM', 'Armenia', 'Western Asia')
  INTO country (country_code, country_name, region) VALUES ('AU', 'Australia', 'Australia and New Zealand')
  INTO country (country_code, country_name, region) VALUES ('AT', 'Austria', 'Western Europe')
  INTO country (country_code, country_name, region) VALUES ('AZ', 'Azerbaijan', 'Western Asia')
  INTO country (country_code, country_name, region) VALUES ('BS', 'Bahamas', 'Caribbean')
  INTO country (country_code, country_name, region) VALUES ('BD', 'Bangladesh', 'Southern Asia')
  INTO country (country_code, country_name, region) VALUES ('BY', 'Belarus', 'Eastern Europe')
  INTO country (country_code, country_name, region) VALUES ('BE', 'Belgium', 'Western Europe')
  INTO country (country_code, country_name, region) VALUES ('BM', 'Bermuda', 'Northern America')
  INTO country (country_code, country_name, region) VALUES ('BW', 'Botswana', 'Southern Africa')
  INTO country (country_code, country_name, region) VALUES ('BR', 'Brazil', 'South America')
  INTO country (country_code, country_name, region) VALUES ('BG', 'Bulgaria', 'Eastern Europe')
  INTO country (country_code, country_name, region) VALUES ('BF', 'Burkina Faso', 'Western Africa')
  INTO country (country_code, country_name, region) VALUES ('BI', 'Burundi', 'Eastern Africa')
  INTO country (country_code, country_name, region) VALUES ('KH', 'Cambodia', 'South-eastern Asia')
  INTO country (country_code, country_name, region) VALUES ('CM', 'Cameroon', 'Middle Africa')
  INTO country (country_code, country_name, region) VALUES ('CA', 'Canada', 'Northern America')
  INTO country (country_code, country_name, region) VALUES ('KY', 'Cayman Islands', 'Caribbean')
  INTO country (country_code, country_name, region) VALUES ('CL', 'Chile', 'South America')
  INTO country (country_code, country_name, region) VALUES ('CN', 'China', 'Eastern Asia')
  INTO country (country_code, country_name, region) VALUES ('CO', 'Colombia', 'South America')
  INTO country (country_code, country_name, region) VALUES ('HR', 'Croatia', 'Southern Europe')
  INTO country (country_code, country_name, region) VALUES ('CU', 'Cuba', 'Caribbean')
  INTO country (country_code, country_name, region) VALUES ('CY', 'Cyprus', 'Western Asia')
  INTO country (country_code, country_name, region) VALUES ('CZ', 'Czech Republic', 'Eastern Europe')
  INTO country (country_code, country_name, region) VALUES ('DK', 'Denmark', 'Northern Europe')
  INTO country (country_code, country_name, region) VALUES ('DO', 'Dominican Republic', 'Caribbean')
  INTO country (country_code, country_name, region) VALUES ('DD', 'East Germany', 'Western Europe')
  INTO country (country_code, country_name, region) VALUES ('EC', 'Ecuador', 'South America')
  INTO country (country_code, country_name, region) VALUES ('EG', 'Egypt', 'Northern Africa')
  INTO country (country_code, country_name, region) VALUES ('ET', 'Ethiopia', 'Eastern Africa')
  INTO country (country_code, country_name, region) VALUES ('FI', 'Finland', 'Northern Europe')
  INTO country (country_code, country_name, region) VALUES ('FR', 'France', 'Western Europe')
  INTO country (country_code, country_name, region) VALUES ('GE', 'Georgia', 'Western Asia')
  INTO country (country_code, country_name, region) VALUES ('DE', 'Germany', 'Western Europe')
  INTO country (country_code, country_name, region) VALUES ('GH', 'Ghana', 'Western Africa')
  INTO country (country_code, country_name, region) VALUES ('GR', 'Greece', 'Southern Europe')
  INTO country (country_code, country_name, region) VALUES ('GT', 'Guatemala', 'Central America')
  INTO country (country_code, country_name, region) VALUES ('HK', 'Hong Kong', 'Eastern Asia')
  INTO country (country_code, country_name, region) VALUES ('HU', 'Hungary', 'Eastern Europe')
  INTO country (country_code, country_name, region) VALUES ('IS', 'Iceland', 'Northern Europe')
  INTO country (country_code, country_name, region) VALUES ('IN', 'India', 'Southern Asia')
  INTO country (country_code, country_name, region) VALUES ('ID', 'Indonesia', 'South-eastern Asia')
  INTO country (country_code, country_name, region) VALUES ('IR', 'Iran', 'Southern Asia')
  INTO country (country_code, country_name, region) VALUES ('IQ', 'Iraq', 'Western Asia')
  INTO country (country_code, country_name, region) VALUES ('IE', 'Ireland', 'Northern Europe')
  INTO country (country_code, country_name, region) VALUES ('IL', 'Israel', 'Western Asia')
  INTO country (country_code, country_name, region) VALUES ('IT', 'Italy', 'Southern Europe')
  INTO country (country_code, country_name, region) VALUES ('JM', 'Jamaica', 'Caribbean')
  INTO country (country_code, country_name, region) VALUES ('JP', 'Japan', 'Eastern Asia')
  INTO country (country_code, country_name, region) VALUES ('JO', 'Jordan', 'Western Asia')
  INTO country (country_code, country_name, region) VALUES ('KZ', 'Kazakhstan', 'Central Asia')
  INTO country (country_code, country_name, region) VALUES ('KE', 'Kenya', 'Eastern Africa')
  INTO country (country_code, country_name, region) VALUES ('KW', 'Kuwait', 'Western Asia')
  INTO country (country_code, country_name, region) VALUES ('LV', 'Latvia', 'Northern Europe')
  INTO country (country_code, country_name, region) VALUES ('LB', 'Lebanon', 'Western Asia')
  INTO country (country_code, country_name, region) VALUES ('LI', 'Liechtenstein', 'Western Europe')
  INTO country (country_code, country_name, region) VALUES ('LT', 'Lithuania', 'Northern Europe')
  INTO country (country_code, country_name, region) VALUES ('LU', 'Luxembourg', 'Western Europe')
  INTO country (country_code, country_name, region) VALUES ('MW', 'Malawi', 'Eastern Africa')
  INTO country (country_code, country_name, region) VALUES ('MY', 'Malaysia', 'South-eastern Asia')
  INTO country (country_code, country_name, region) VALUES ('MT', 'Malta', 'Southern Europe')
  INTO country (country_code, country_name, region) VALUES ('MU', 'Mauritius', 'Eastern Africa')
  INTO country (country_code, country_name, region) VALUES ('MX', 'Mexico', 'Central America')
  INTO country (country_code, country_name, region) VALUES ('MN', 'Mongolia', 'Eastern Asia')
  INTO country (country_code, country_name, region) VALUES ('ME', 'Montenegro', 'Southern Europe')
  INTO country (country_code, country_name, region) VALUES ('MA', 'Morocco', 'Northern Africa')
  INTO country (country_code, country_name, region) VALUES ('MZ', 'Mozambique', 'Eastern Africa')
  INTO country (country_code, country_name, region) VALUES ('NA', 'Namibia', 'Southern Africa')
  INTO country (country_code, country_name, region) VALUES ('NP', 'Nepal', 'Southern Asia')
  INTO country (country_code, country_name, region) VALUES ('NL', 'Netherlands', 'Western Europe')
  INTO country (country_code, country_name, region) VALUES ('NZ', 'New Zealand', 'Australia and New Zealand')
  INTO country (country_code, country_name, region) VALUES ('NI', 'Nicaragua', 'Central America')
  INTO country (country_code, country_name, region) VALUES ('NG', 'Nigeria', 'Western Africa')
  INTO country (country_code, country_name, region) VALUES ('NO', 'Norway', 'Northern Europe')
  INTO country (country_code, country_name, region) VALUES ('PK', 'Pakistan', 'Southern Asia')
  INTO country (country_code, country_name, region) VALUES ('PS', 'Palestine', 'Western Asia')
  INTO country (country_code, country_name, region) VALUES ('PA', 'Panama', 'Central America')
  INTO country (country_code, country_name, region) VALUES ('PY', 'Paraguay', 'South America')
  INTO country (country_code, country_name, region) VALUES ('PE', 'Peru', 'South America')
  INTO country (country_code, country_name, region) VALUES ('PH', 'Philippines', 'South-eastern Asia')
  INTO country (country_code, country_name, region) VALUES ('PL', 'Poland', 'Eastern Europe')
  INTO country (country_code, country_name, region) VALUES ('PT', 'Portugal', 'Southern Europe')
  INTO country (country_code, country_name, region) VALUES ('PR', 'Puerto Rico', 'Caribbean')
  INTO country (country_code, country_name, region) VALUES ('QA', 'Qatar', 'Western Asia')
  INTO country (country_code, country_name, region) VALUES ('RO', 'Romania', 'Eastern Europe')
  INTO country (country_code, country_name, region) VALUES ('RU', 'Russia', 'Eastern Europe')
  INTO country (country_code, country_name, region) VALUES ('RW', 'Rwanda', 'Eastern Africa')
  INTO country (country_code, country_name, region) VALUES ('WS', 'Samoa', 'Polynesia')
  INTO country (country_code, country_name, region) VALUES ('SA', 'Saudi Arabia', 'Western Asia')
  INTO country (country_code, country_name, region) VALUES ('SN', 'Senegal', 'Western Africa')
  INTO country (country_code, country_name, region) VALUES ('RS', 'Serbia', 'Southern Europe')
  INTO country (country_code, country_name, region) VALUES ('SG', 'Singapore', 'South-eastern Asia')
  INTO country (country_code, country_name, region) VALUES ('SK', 'Slovakia', 'Eastern Europe')
  INTO country (country_code, country_name, region) VALUES ('SI', 'Slovenia', 'Southern Europe')
  INTO country (country_code, country_name, region) VALUES ('SO', 'Somalia', 'Eastern Africa')
  INTO country (country_code, country_name, region) VALUES ('ZA', 'South Africa', 'Southern Africa')
  INTO country (country_code, country_name, region) VALUES ('KR', 'South Korea', 'Eastern Asia')
  INTO country (country_code, country_name, region) VALUES ('SU', 'Soviet Union', 'Eastern Europe')
  INTO country (country_code, country_name, region) VALUES ('ES', 'Spain', 'Southern Europe')
  INTO country (country_code, country_name, region) VALUES ('LK', 'Sri Lanka', 'Southern Asia')
  INTO country (country_code, country_name, region) VALUES ('SD', 'Sudan', 'Northern Africa')
  INTO country (country_code, country_name, region) VALUES ('SE', 'Sweden', 'Northern Europe')
  INTO country (country_code, country_name, region) VALUES ('CH', 'Switzerland', 'Western Europe')
  INTO country (country_code, country_name, region) VALUES ('SY', 'Syria', 'Western Asia')
  INTO country (country_code, country_name, region) VALUES ('TW', 'Taiwan', 'Eastern Asia')
  INTO country (country_code, country_name, region) VALUES ('TZ', 'Tanzania', 'Eastern Africa')
  INTO country (country_code, country_name, region) VALUES ('TH', 'Thailand', 'South-eastern Asia')
  INTO country (country_code, country_name, region) VALUES ('TR', 'Turkey', 'Western Asia')
  INTO country (country_code, country_name, region) VALUES ('UG', 'Uganda', 'Eastern Africa')
  INTO country (country_code, country_name, region) VALUES ('UA', 'Ukraine', 'Eastern Europe')
  INTO country (country_code, country_name, region) VALUES ('AE', 'United Arab Emirates', 'Western Asia')
  INTO country (country_code, country_name, region) VALUES ('GB', 'United Kingdom', 'Northern Europe')
  INTO country (country_code, country_name, region) VALUES ('US', 'United States', 'Northern America')
  INTO country (country_code, country_name, region) VALUES ('UY', 'Uruguay', 'South America')
  INTO country (country_code, country_name, region) VALUES ('VA', 'Vatican City', 'Southern Europe')
  INTO country (country_code, country_name, region) VALUES ('VE', 'Venezuela', 'South America')
  INTO country (country_code, country_name, region) VALUES ('VN', 'Vietnam', 'South-eastern Asia')
  INTO country (country_code, country_name, region) VALUES ('ZW', 'Zimbabwe', 'Eastern Africa')
SELECT 1 FROM dual;

-- ============ 3. GENRE (from the cleaned genre links) ============
INSERT INTO genre (genre_name)
SELECT DISTINCT genre_name FROM stg_genre_link ORDER BY genre_name;

-- ============ 4. LICENSOR (simulated: invented companies, no real studios) ============
INSERT ALL
  INTO licensor (licensor_name, country_code) VALUES ('Aurora Pictures Ltd', 'GB')
  INTO licensor (licensor_name, country_code) VALUES ('Blue Savanna Films', 'ZA')
  INTO licensor (licensor_name, country_code) VALUES ('Cedar Peak Studios', 'CA')
  INTO licensor (licensor_name, country_code) VALUES ('Delta Wave Media', 'NG')
  INTO licensor (licensor_name, country_code) VALUES ('Everlight Entertainment', 'US')
  INTO licensor (licensor_name, country_code) VALUES ('Fjord Story House', 'NO')
  INTO licensor (licensor_name, country_code) VALUES ('Golden Lotus Productions', 'CN')
  INTO licensor (licensor_name, country_code) VALUES ('Horizon Reel Co', 'AU')
  INTO licensor (licensor_name, country_code) VALUES ('Ibis Screen Partners', 'FR')
  INTO licensor (licensor_name, country_code) VALUES ('Jacaranda Pictures', 'KE')
  INTO licensor (licensor_name, country_code) VALUES ('Kigali Lakes Media', 'RW')
  INTO licensor (licensor_name, country_code) VALUES ('Lumen Distribution', 'DE')
  INTO licensor (licensor_name, country_code) VALUES ('Monsoon Frames', 'IN')
  INTO licensor (licensor_name, country_code) VALUES ('Nova Cinema Group', 'US')
  INTO licensor (licensor_name, country_code) VALUES ('Oasis Broadcast Rights', 'AE')
  INTO licensor (licensor_name, country_code) VALUES ('Pampas Content', 'AR')
  INTO licensor (licensor_name, country_code) VALUES ('Quartz Films', 'JP')
  INTO licensor (licensor_name, country_code) VALUES ('Rio Verde Studios', 'BR')
  INTO licensor (licensor_name, country_code) VALUES ('Sahara Sky Media', 'EG')
  INTO licensor (licensor_name, country_code) VALUES ('Tundra Television', 'SE')
  INTO licensor (licensor_name, country_code) VALUES ('Umoja Content Hub', 'TZ')
  INTO licensor (licensor_name, country_code) VALUES ('Vega Rights Agency', 'ES')
  INTO licensor (licensor_name, country_code) VALUES ('Willow Glen Pictures', 'IE')
  INTO licensor (licensor_name, country_code) VALUES ('Zenith Media Rights', 'KR')
SELECT 1 FROM dual;

-- ============ 5. TITLE ============
INSERT INTO title (source_show_id, title_name, content_type, release_year, date_added, duration_value, description, rating_code)
SELECT show_id, title, show_type, release_year_num, date_added_dt, duration_num, description, rating
FROM   stg_clean
ORDER  BY TO_NUMBER(SUBSTR(show_id, 2));

-- ============ 6. TITLE_GENRE ============
INSERT INTO title_genre (title_id, genre_id)
SELECT t.title_id, g.genre_id
FROM   stg_genre_link l
JOIN   title t ON t.source_show_id = l.show_id
JOIN   genre g ON g.genre_name     = l.genre_name;

-- ============ 7. TITLE_COUNTRY ============
INSERT INTO title_country (title_id, country_code)
SELECT t.title_id, c.country_code
FROM   stg_country_link l
JOIN   title   t ON t.source_show_id = l.show_id
JOIN   country c ON c.country_name   = l.country_name;

COMMIT;

-- ======================================================================
-- SIMULATED DATA (the file has no licence information). Real titles, invented contracts.
-- The seed makes the random numbers repeatable.
-- ======================================================================
EXEC DBMS_RANDOM.SEED(227);

BEGIN EXECUTE IMMEDIATE 'DROP TABLE sim_seed PURGE'; EXCEPTION WHEN OTHERS THEN NULL; END;
/

-- Random numbers are stored once here, so each licence uses ONE consistent set of values.
CREATE TABLE sim_seed TABLESPACE lguard_data AS
SELECT title_id,
       ROW_NUMBER() OVER (ORDER BY title_id)               AS seq,
       TRUNC(DBMS_RANDOM.VALUE(1, 25))                     AS licensor_no,   -- 1..24
       TRUNC(DBMS_RANDOM.VALUE(30, 2000))                  AS days_ago,      -- start 30..2000 days ago
       TRUNC(DBMS_RANDOM.VALUE(365, 1460))                 AS length_days,   -- 1 to 4 years
       ROUND(DBMS_RANDOM.VALUE(5000, 250000), 2)           AS fee,
       DBMS_RANDOM.VALUE                                   AS pick
FROM  (SELECT title_id FROM title ORDER BY DBMS_RANDOM.VALUE FETCH FIRST 600 ROWS ONLY);

-- ============ 8. LICENCE (600 licences, one per chosen title) ============
INSERT INTO licence (title_id, licensor_id, start_date, end_date, fee, status)
SELECT s.title_id,
       lr.licensor_id,
       TRUNC(SYSDATE) - s.days_ago,
       TRUNC(SYSDATE) - s.days_ago + s.length_days,
       s.fee,
       CASE WHEN s.pick < 0.05                                              THEN 'CANCELLED'
            WHEN TRUNC(SYSDATE) - s.days_ago + s.length_days < TRUNC(SYSDATE) THEN 'EXPIRED'
            ELSE 'ACTIVE' END
FROM   sim_seed s
JOIN   (SELECT licensor_id, ROW_NUMBER() OVER (ORDER BY licensor_id) AS rn FROM licensor) lr
       ON lr.rn = s.licensor_no
ORDER  BY s.seq;

-- ============ 9. LICENCE_TERRITORY (1 to 4 countries per licence: rule BR3) ============
INSERT INTO licence_territory (licence_id, country_code)
SELECT licence_id, country_code
FROM  (SELECT l.licence_id, c.country_code,
              ROW_NUMBER() OVER (PARTITION BY l.licence_id ORDER BY DBMS_RANDOM.VALUE) AS rn
       FROM   licence l CROSS JOIN country c)
WHERE  rn <= 1 + MOD(licence_id, 4);

-- ============ 10. PUBLICATION ============
-- LIVE only when the licence is ACTIVE, so every LIVE row is really licensed.
INSERT INTO publication (title_id, country_code, publish_date, status)
SELECT l.title_id,
       lt.country_code,
       l.start_date + MOD(ORA_HASH(lt.licence_id || lt.country_code),
                          GREATEST(1, LEAST(l.end_date, TRUNC(SYSDATE)) - l.start_date)),
       CASE WHEN l.status = 'ACTIVE' AND MOD(ORA_HASH(lt.country_code || lt.licence_id), 5) < 4
            THEN 'LIVE' ELSE 'UNPUBLISHED' END
FROM   licence l
JOIN   licence_territory lt ON lt.licence_id = l.licence_id
WHERE  l.status IN ('ACTIVE', 'EXPIRED');

-- ============ 11. RENEWAL (about 1 licence in 7 was renewed) ============
INSERT INTO renewal (licence_id, old_end_date, new_end_date, renewal_date, approved_by)
SELECT licence_id,
       end_date - 120,
       end_date,
       LEAST(end_date - 150, TRUNC(SYSDATE)),
       CASE MOD(licence_id, 3) WHEN 0 THEN 'LG_MANAGER1' WHEN 1 THEN 'LG_MANAGER2' ELSE 'REINE_ADMIN' END
FROM   licence
WHERE  MOD(licence_id, 7) = 0 AND status <> 'CANCELLED';

-- ============ 12. ALERT ============
-- OPEN alerts: ACTIVE licences ending in the next 120 days
INSERT INTO alert (licence_id, country_code, alert_date, days_left, status)
SELECT l.licence_id, lt.country_code, TRUNC(SYSDATE), TRUNC(l.end_date) - TRUNC(SYSDATE), 'OPEN'
FROM   licence l JOIN licence_territory lt ON lt.licence_id = l.licence_id
WHERE  l.status = 'ACTIVE' AND l.end_date BETWEEN TRUNC(SYSDATE) AND TRUNC(SYSDATE) + 120;

-- CLOSED alerts: licences that ended in the last 120 days (warning sent 30 days before the end)
INSERT INTO alert (licence_id, country_code, alert_date, days_left, status)
SELECT l.licence_id, lt.country_code, l.end_date - 30, 30, 'CLOSED'
FROM   licence l JOIN licence_territory lt ON lt.licence_id = l.licence_id
WHERE  l.status = 'EXPIRED' AND l.end_date BETWEEN TRUNC(SYSDATE) - 120 AND TRUNC(SYSDATE) - 1;

-- ============ 13. AUDIT_LOG (one line per load step) ============
INSERT INTO audit_log (action, table_name, record_id, new_value)
SELECT 'INSERT', UPPER(t), 'bulk load', 'rows loaded: ' || n FROM (
  SELECT 'rating' t, COUNT(*) n FROM rating UNION ALL SELECT 'country', COUNT(*) FROM country
  UNION ALL SELECT 'genre', COUNT(*) FROM genre UNION ALL SELECT 'licensor', COUNT(*) FROM licensor
  UNION ALL SELECT 'title', COUNT(*) FROM title UNION ALL SELECT 'title_genre', COUNT(*) FROM title_genre
  UNION ALL SELECT 'title_country', COUNT(*) FROM title_country UNION ALL SELECT 'licence', COUNT(*) FROM licence
  UNION ALL SELECT 'licence_territory', COUNT(*) FROM licence_territory UNION ALL SELECT 'publication', COUNT(*) FROM publication
  UNION ALL SELECT 'renewal', COUNT(*) FROM renewal UNION ALL SELECT 'alert', COUNT(*) FROM alert);

COMMIT;

-- The seed table is no longer needed
DROP TABLE sim_seed PURGE;

-- Refresh optimizer statistics (helps the execution-plan comparison later)
BEGIN DBMS_STATS.GATHER_SCHEMA_STATS(USER); END;
/

-- ============ Quick result (screenshot this) ============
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
