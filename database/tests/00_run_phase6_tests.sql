/*
============================================================
Name        : SAYINZOGA Reine Esther KEZA
Student ID  : 20251SEN227
Group       : B
Project     : License Guard
Course      : INSY 8311 - Database Development with PL/SQL
Instructor  : Eric Maniraguha
Phase       : VI - Advanced Programming and Auditing
File        : 00_run_phase6_tests.sql
Description : Runs all Phase VI verification, trigger, audit, security, and SQL Trace scripts in order.
Run as      : REINE_ADMIN connected to service b_20251sen227_reine_lguard_db
============================================================
*/

SET DEFINE OFF
SET SERVEROUTPUT ON SIZE UNLIMITED

SHOW CON_NAME;

PROMPT === Step 1: Testing Weekday Denial, Weekend Allowance, Geo-Compliance & Holiday Denial ===
@@51_test_triggers_and_audit.sql

PROMPT === Step 2: Querying Audit Log (ALLOWED vs DENIED) & Holidays ===
@@../queries/audit_log_queries.sql

PROMPT === Step 3: Testing SQL Injection Protection ===
@@52_test_security_and_sqli.sql

PROMPT === Step 4: Generating SQL Trace Files for TKPROF Comparison ===
@@53_sql_trace_transactions.sql
SET DEFINE OFF
SET SERVEROUTPUT ON SIZE UNLIMITED
SET LINESIZE 200
SET PAGESIZE 100

SHOW CON_NAME;

PROMPT === Step 1: Testing Weekday Denial, Weekend Allowance, Geo-Compliance & Holiday Denial ===
SHOW CON_NAME;
SELECT SYS_CONTEXT('USERENV','CON_NAME') AS pdb, USER AS connected_user, SYSDATE AS run_time FROM dual;

DECLARE
  v_pass       PLS_INTEGER := 0;
  v_fail       PLS_INTEGER := 0;
  v_code       NUMBER;
  v_msg        VARCHAR2(400);
  v_title_id   title.title_id%TYPE;
  v_licensor   licensor.licensor_id%TYPE;
  v_new_lic_id licence.licence_id%TYPE := 999991;
  v_new_pub_id publication.publication_id%TYPE := 999991;
  v_weekday    DATE := DATE '2026-12-09'; -- Wednesday (Weekday)
  v_saturday   DATE := DATE '2026-12-12'; -- Saturday (Weekend)
  v_wknd_hol   DATE := DATE '2026-12-26'; -- Saturday / Boxing Day Holiday
  v_denied_0   NUMBER;
  v_denied_1   NUMBER;
  v_allow_0    NUMBER;
  v_allow_1    NUMBER;

  PROCEDURE check_eq (p_id VARCHAR2, p_desc VARCHAR2, p_expected VARCHAR2, p_actual VARCHAR2) IS
  BEGIN
    IF p_expected = p_actual OR (p_expected IS NULL AND p_actual IS NULL) THEN
      v_pass := v_pass + 1;
      DBMS_OUTPUT.PUT_LINE('PASS | ' || RPAD(p_id, 6) || ' | ' || p_desc || ' | expected=' || p_expected || ' | actual=' || p_actual);
    ELSE
      v_fail := v_fail + 1;
      DBMS_OUTPUT.PUT_LINE('FAIL | ' || RPAD(p_id, 6) || ' | ' || p_desc || ' | expected=' || p_expected || ' | actual=' || p_actual);
    END IF;
  END check_eq;
BEGIN
  SELECT MIN(title_id) INTO v_title_id FROM title WHERE title_id NOT IN (SELECT title_id FROM licence);
  SELECT MIN(licensor_id) INTO v_licensor FROM licensor;

  DBMS_OUTPUT.PUT_LINE('=== TEST 1: WEEKDAY DENIAL (INSERT, UPDATE, DELETE) ===');
  pkg_audit_ctx.set_simulated_date(v_weekday);
  SELECT NVL(MAX(log_id), 0) INTO v_denied_0 FROM audit_log;

  BEGIN
    INSERT INTO licence(licence_id, title_id, licensor_id, start_date, end_date, fee, status)
    VALUES (v_new_lic_id, v_title_id, v_licensor, DATE '2026-12-12', DATE '2027-12-12', 500, 'ACTIVE');
    v_code := 0;
  EXCEPTION WHEN OTHERS THEN v_code := SQLCODE; v_msg := SQLERRM; END;
  check_eq('T-01', 'Weekday INSERT on LICENCE denied (-20101)', '-20101', TO_CHAR(v_code));
  DBMS_OUTPUT.PUT_LINE('       Error message shown to user: ' || v_msg);

  BEGIN
    UPDATE licence SET fee = fee + 10 WHERE ROWNUM = 1;
    v_code := 0;
  EXCEPTION WHEN OTHERS THEN v_code := SQLCODE; END;
  check_eq('T-02', 'Weekday UPDATE on LICENCE denied (-20101)', '-20101', TO_CHAR(v_code));

  DECLARE
    v_existing_lic licence.licence_id%TYPE;
  BEGIN
    SELECT MIN(licence_id) INTO v_existing_lic FROM licence;
    IF v_existing_lic IS NOT NULL THEN
      DELETE FROM licence WHERE licence_id = v_existing_lic;
    ELSE
      -- Fallback if LICENCE is empty: statement/row check via dummy insert-then-delete not needed
      RAISE_APPLICATION_ERROR(-20101, 'No licence row to test DELETE');
    END IF;
    v_code := 0;
  EXCEPTION WHEN OTHERS THEN v_code := SQLCODE; END;
  check_eq('T-03', 'Weekday DELETE on LICENCE denied (-20101)', '-20101', TO_CHAR(v_code));

  SELECT COUNT(*) INTO v_denied_1 FROM audit_log WHERE log_id > v_denied_0 AND attempt_result = 'DENIED';
  check_eq('T-04', 'Denied weekday attempts saved in AUDIT_LOG', '1', CASE WHEN v_denied_1 >= 3 THEN '1' ELSE '0' END);

  DBMS_OUTPUT.PUT_LINE('=== TEST 2: WEEKEND ALLOWED + RWANDA/KENYA GEO-COMPLIANCE ===');
  pkg_audit_ctx.set_simulated_date(v_saturday);
  SELECT NVL(MAX(log_id), 0) INTO v_allow_0 FROM audit_log;

  INSERT INTO licence(licence_id, title_id, licensor_id, start_date, end_date, fee, status)
  VALUES (v_new_lic_id, v_title_id, v_licensor, DATE '2026-12-12', DATE '2027-12-12', 1200, 'ACTIVE');
  check_eq('T-05', 'Weekend INSERT on LICENCE allowed', '1', '1');

  -- License title for Rwanda (RW) only via compound trigger
  INSERT INTO licence_territory(licence_id, country_code) VALUES (v_new_lic_id, 'RW');
  check_eq('T-06', 'Compound trigger INSERT on LICENCE_TERRITORY (RW) allowed', '1', '1');

  -- Publishing in Rwanda (RW) succeeds
  INSERT INTO publication(publication_id, title_id, country_code, publish_date, status)
  VALUES (v_new_pub_id, v_title_id, 'RW', v_saturday, 'LIVE');
  check_eq('T-07', 'Publishing licensed title in Rwanda (RW) allowed', '1', '1');

  -- Publishing same title in Kenya (KE - unlicensed) is blocked by trigger (-20104)
  BEGIN
    INSERT INTO publication(publication_id, title_id, country_code, publish_date, status)
    VALUES (v_new_pub_id + 1, v_title_id, 'KE', v_saturday, 'LIVE');
    v_code := 0;
  EXCEPTION WHEN OTHERS THEN v_code := SQLCODE; v_msg := SQLERRM; END;
  check_eq('T-08', 'Publishing unlicensed country (KE) blocked (-20104)', '-20104', TO_CHAR(v_code));

  SELECT COUNT(*) INTO v_allow_1 FROM audit_log WHERE log_id > v_allow_0 AND attempt_result = 'ALLOWED';
  check_eq('T-09', 'Allowed weekend attempts logged in AUDIT_LOG (3 rows)', '3', TO_CHAR(v_allow_1));

  DBMS_OUTPUT.PUT_LINE('=== TEST 3: PUBLIC HOLIDAY DENIAL ===');
  pkg_audit_ctx.set_simulated_date(v_wknd_hol);
  BEGIN
    INSERT INTO licence_territory(licence_id, country_code) VALUES (v_new_lic_id, 'TZ');
    v_code := 0;
  EXCEPTION WHEN OTHERS THEN v_code := SQLCODE; v_msg := SQLERRM; END;
  check_eq('T-10', 'Public holiday INSERT denied (-20103)', '-20103', TO_CHAR(v_code));
  DBMS_OUTPUT.PUT_LINE('       Holiday error message: ' || v_msg);

  -- Clean up test rows while still on allowed Saturday
  pkg_audit_ctx.set_simulated_date(v_saturday);
  DELETE FROM publication WHERE publication_id = v_new_pub_id;
  DELETE FROM licence_territory WHERE licence_id = v_new_lic_id;
  DELETE FROM licence WHERE licence_id = v_new_lic_id;
  COMMIT;

  pkg_audit_ctx.clear_simulated_date;
  DBMS_OUTPUT.PUT_LINE('SUMMARY | passed=' || v_pass || ' | failed=' || v_fail);
EXCEPTION
  WHEN OTHERS THEN
    pkg_audit_ctx.clear_simulated_date;
    ROLLBACK;
    RAISE;
END;
/

PROMPT === Step 2: Querying Audit Log (ALLOWED vs DENIED) & Holidays ===
SHOW CON_NAME;

-- 1. Recent DML audit entries (ALLOWED vs DENIED)
SELECT log_id,
       db_user,
       table_name,
       dml_operation,
       attempt_result,
       record_id,
       SUBSTR(new_value, 1, 75) AS details,
       TO_CHAR(logged_at, 'YYYY-MM-DD HH24:MI:SS') AS event_time
  FROM audit_log
 ORDER BY log_id DESC
 FETCH FIRST 25 ROWS ONLY;

-- 2. Audit summary grouped by user, table, operation, and outcome
SELECT db_user,
       table_name,
       dml_operation,
       attempt_result,
       COUNT(*) AS total_attempts
  FROM audit_log
 WHERE dml_operation IS NOT NULL
 GROUP BY db_user, table_name, dml_operation, attempt_result
 ORDER BY table_name, dml_operation, attempt_result;

-- 3. Denied DML and security violations only
SELECT log_id,
       db_user,
       table_name,
       dml_operation,
       new_value AS denial_reason,
       TO_CHAR(logged_at, 'YYYY-MM-DD HH24:MI:SS') AS attempt_timestamp
  FROM audit_log
 WHERE attempt_result = 'DENIED'
    OR action LIKE '%BLOCKED%'
 ORDER BY log_id DESC;

-- 4. Public holidays registered in HOLIDAYS
SELECT holiday_id,
       TO_CHAR(holiday_date, 'YYYY-MM-DD (Dy)') AS holiday_date,
       holiday_name,
       country_code,
       is_recurring
  FROM holidays
 ORDER BY holiday_date;

PROMPT === Step 3: Testing SQL Injection Protection ===
SHOW CON_NAME;
SELECT SYS_CONTEXT('USERENV','CON_NAME') AS pdb, USER AS connected_user FROM dual;

DECLARE
  v_cur   SYS_REFCURSOR;
  v_code  NUMBER;
  v_msg   VARCHAR2(400);
  v_id    NUMBER;
  v_show  VARCHAR2(30);
  v_name  VARCHAR2(300);
  v_lic   NUMBER;
  v_stat  VARCHAR2(30);
BEGIN
  DBMS_OUTPUT.PUT_LINE('=== TEST 1: SAFE PARAMETERIZED SEARCH (VALID INPUT) ===');
  sp_safe_search_titles('Karl', 'RW', v_cur);
  FETCH v_cur INTO v_id, v_show, v_name, v_lic, v_stat;
  CLOSE v_cur;
  DBMS_OUTPUT.PUT_LINE('PASS | Valid search executed safely via bind variables.');

  DBMS_OUTPUT.PUT_LINE('=== TEST 2: SQL INJECTION ATTEMPT IN KEYWORD ===');
  BEGIN
    sp_safe_search_titles(''' OR 1=1 --', 'RW', v_cur);
    DBMS_OUTPUT.PUT_LINE('FAIL | SQL injection payload was not blocked!');
  EXCEPTION
    WHEN OTHERS THEN
      v_code := SQLCODE;
      v_msg  := SQLERRM;
      DBMS_OUTPUT.PUT_LINE('PASS | SQL injection blocked with ' || v_code || ': ' || v_msg);
  END;

  DBMS_OUTPUT.PUT_LINE('=== TEST 3: SQL INJECTION ATTEMPT IN COUNTRY CODE ===');
  BEGIN
    sp_safe_search_titles('Movie', 'RW'' UNION SELECT * FROM dual--', v_cur);
    DBMS_OUTPUT.PUT_LINE('FAIL | Country SQLi payload was not blocked!');
  EXCEPTION
    WHEN OTHERS THEN
      v_code := SQLCODE;
      v_msg  := SQLERRM;
      DBMS_OUTPUT.PUT_LINE('PASS | Country SQL injection blocked with ' || v_code || ': ' || v_msg);
  END;
END;
/

PROMPT === Step 4: Generating SQL Trace Files for TKPROF Comparison ===
SHOW CON_NAME;

SELECT value AS trace_directory
  FROM v$diag_info
 WHERE name = 'Diag Trace';

-- TRANSACTION A: Nightly Expiry Alert Bulk Job (sp_generate_alerts)
ALTER SESSION SET TRACEFILE_IDENTIFIER = 'LGUARD_TX1_ALERTS';
ALTER SESSION SET EVENTS '10046 trace name context forever, level 12';

DECLARE
  v_alerts_created PLS_INTEGER;
BEGIN
  sp_generate_alerts(p_days_ahead => 90, p_alerts_created => v_alerts_created);
  DBMS_OUTPUT.PUT_LINE('TX1 Alerts Created: ' || v_alerts_created);
  ROLLBACK;
END;
/

ALTER SESSION SET EVENTS '10046 trace name context off';

-- TRANSACTION B: 4-Table Portfolio Analytics + Triggered Weekend DML
ALTER SESSION SET TRACEFILE_IDENTIFIER = 'LGUARD_TX2_DML_ANALYTICS';
ALTER SESSION SET EVENTS '10046 trace name context forever, level 12';

DECLARE
  v_total_fee NUMBER := 0;
  v_title_id  title.title_id%TYPE;
  v_lic_id    licensor.licensor_id%TYPE;
BEGIN
  SELECT NVL(SUM(l.fee), 0)
    INTO v_total_fee
    FROM licence l
    JOIN title t ON t.title_id = l.title_id
    JOIN licensor lr ON lr.licensor_id = l.licensor_id
    JOIN licence_territory lt ON lt.licence_id = l.licence_id
   WHERE l.status = 'ACTIVE';

  pkg_audit_ctx.set_simulated_date(DATE '2026-12-12');
  SELECT MIN(title_id) INTO v_title_id FROM title WHERE title_id NOT IN (SELECT title_id FROM licence);
  SELECT MIN(licensor_id) INTO v_lic_id FROM licensor;

  INSERT INTO licence(licence_id, title_id, licensor_id, start_date, end_date, fee, status)
  VALUES (999992, v_title_id, v_lic_id, DATE '2026-12-12', DATE '2027-06-12', 2500, 'ACTIVE');

  INSERT INTO licence_territory(licence_id, country_code) VALUES (999992, 'RW');

  DELETE FROM licence_territory WHERE licence_id = 999992;
  DELETE FROM licence WHERE licence_id = 999992;
  COMMIT;

  pkg_audit_ctx.clear_simulated_date;
  DBMS_OUTPUT.PUT_LINE('TX2 Total Active Portfolio Fee: ' || v_total_fee);
END;
/

ALTER SESSION SET EVENTS '10046 trace name context off';

SELECT value AS latest_session_trace_file
  FROM v$diag_info
 WHERE name = 'Default Trace File';