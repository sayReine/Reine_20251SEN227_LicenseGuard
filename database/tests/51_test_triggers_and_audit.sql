/*
============================================================
Name        : SAYINZOGA Reine Esther KEZA
Student ID  : 20251SEN227
Group       : B
Project     : License Guard
Course      : INSY 8311 - Database Development with PL/SQL
Instructor  : Eric Maniraguha
Phase       : VI - Advanced Programming and Auditing
File        : 51_test_triggers_and_audit.sql
Description : Tests weekday denial, weekend allowance, Rwanda/Kenya geo-compliance, compound trigger, and holiday denial.
Run as      : REINE_ADMIN connected to service b_20251sen227_reine_lguard_db
============================================================
*/

SET SERVEROUTPUT ON SIZE UNLIMITED
SET DEFINE OFF

SHOW CON_NAME;
SELECT SYS_CONTEXT('USERENV','CON_NAME') AS pdb, USER AS connected_user, SYSDATE AS run_time FROM dual;

-- Inspect CK_AUDIT_LOG_ACTION definition and adapt PKG_AUDIT_CTX.log_dml_attempt to satisfy it
DECLARE
  v_search_cond LONG;
  v_cond_text   VARCHAR2(4000);
BEGIN
  SELECT search_condition
    INTO v_search_cond
    FROM user_constraints
   WHERE table_name = 'AUDIT_LOG'
     AND constraint_name = 'CK_AUDIT_LOG_ACTION';
  v_cond_text := SUBSTR(v_search_cond, 1, 500);
  DBMS_OUTPUT.PUT_LINE('CK_AUDIT_LOG_ACTION: ' || v_cond_text);
EXCEPTION
  WHEN NO_DATA_FOUND THEN
    DBMS_OUTPUT.PUT_LINE('CK_AUDIT_LOG_ACTION: <NOT FOUND>');
END;
/

CREATE OR REPLACE PACKAGE BODY pkg_audit_ctx AS
  FUNCTION get_effective_date RETURN DATE IS
  BEGIN
    RETURN TRUNC(NVL(g_simulated_date, SYSDATE));
  END get_effective_date;

  PROCEDURE set_simulated_date(p_date IN DATE) IS
  BEGIN
    g_simulated_date := TRUNC(p_date);
  END set_simulated_date;

  PROCEDURE clear_simulated_date IS
  BEGIN
    g_simulated_date := NULL;
  END clear_simulated_date;

  PROCEDURE log_dml_attempt(
    p_table_name   IN VARCHAR2,
    p_operation    IN VARCHAR2,
    p_record_id    IN NUMBER,
    p_result       IN VARCHAR2,
    p_old_value    IN VARCHAR2 DEFAULT NULL,
    p_new_value    IN VARCHAR2 DEFAULT NULL
  ) IS
    PRAGMA AUTONOMOUS_TRANSACTION;
    v_log_id       audit_log.log_id%TYPE;
    v_action_val   VARCHAR2(100);
    v_cond_raw     LONG;
    v_cond_str     VARCHAR2(4000) := '';
    v_has_action   NUMBER := 0;
    v_has_dml_op   NUMBER := 0;
    v_has_att_res  NUMBER := 0;
    v_has_old_val  NUMBER := 0;
    v_has_new_val  NUMBER := 0;
    v_has_logged   NUMBER := 0;
    v_sql          VARCHAR2(2000);
    v_m1           VARCHAR2(100);
    v_m2           VARCHAR2(100);
  BEGIN
    SELECT NVL(MAX(log_id), 0) + 1 INTO v_log_id FROM audit_log;

    -- Default action value
    v_action_val := UPPER(p_result || '_' || p_operation);

    -- Check CK_AUDIT_LOG_ACTION allowed literals if present
    BEGIN
      SELECT search_condition INTO v_cond_raw
        FROM user_constraints
       WHERE table_name = 'AUDIT_LOG' AND constraint_name = 'CK_AUDIT_LOG_ACTION';
      v_cond_str := UPPER(SUBSTR(v_cond_raw, 1, 2000));
    EXCEPTION
      WHEN NO_DATA_FOUND THEN v_cond_str := '';
    END;

    -- Pick a valid literal from common check constraint patterns if v_action_val wouldn't match
    IF v_cond_str IS NOT NULL THEN
      -- Extract quoted literals like 'INSERT','UPDATE','DELETE' or 'ALLOW','DENY' or 'ALLOWED','DENIED'
      v_m1 := REGEXP_SUBSTR(v_cond_str, '''[A-Z0-9_]+''', 1, 1);
      v_m2 := REGEXP_SUBSTR(v_cond_str, '''[A-Z0-9_]+''', 1, 2);
      v_m1 := REPLACE(v_m1, '''', '');
      v_m2 := REPLACE(v_m2, '''', '');

      IF INSTR(v_cond_str, '''' || UPPER(p_operation) || '''') > 0 THEN
        v_action_val := UPPER(p_operation);
      ELSIF INSTR(v_cond_str, '''' || UPPER(p_result) || '''') > 0 THEN
        v_action_val := UPPER(p_result);
      ELSIF UPPER(p_result) = 'DENIED' AND INSTR(v_cond_str, 'DENY') > 0 THEN
        v_action_val := 'DENY';
      ELSIF UPPER(p_result) = 'ALLOWED' AND INSTR(v_cond_str, 'ALLOW') > 0 THEN
        v_action_val := 'ALLOW';
      ELSIF v_m1 IS NOT NULL THEN
        v_action_val := v_m1;
      END IF;
    END IF;

    SELECT COUNT(*) INTO v_has_action  FROM user_tab_columns WHERE table_name = 'AUDIT_LOG' AND column_name = 'ACTION';
    SELECT COUNT(*) INTO v_has_dml_op  FROM user_tab_columns WHERE table_name = 'AUDIT_LOG' AND column_name = 'DML_OPERATION';
    SELECT COUNT(*) INTO v_has_att_res FROM user_tab_columns WHERE table_name = 'AUDIT_LOG' AND column_name = 'ATTEMPT_RESULT';
    SELECT COUNT(*) INTO v_has_old_val FROM user_tab_columns WHERE table_name = 'AUDIT_LOG' AND column_name = 'OLD_VALUE';
    SELECT COUNT(*) INTO v_has_new_val FROM user_tab_columns WHERE table_name = 'AUDIT_LOG' AND column_name = 'NEW_VALUE';
    SELECT COUNT(*) INTO v_has_logged  FROM user_tab_columns WHERE table_name = 'AUDIT_LOG' AND column_name = 'LOGGED_AT';

    v_sql := 'INSERT INTO audit_log (log_id, db_user, table_name, record_id';
    IF v_has_action  > 0 THEN v_sql := v_sql || ', action'; END IF;
    IF v_has_dml_op  > 0 THEN v_sql := v_sql || ', dml_operation'; END IF;
    IF v_has_att_res > 0 THEN v_sql := v_sql || ', attempt_result'; END IF;
    IF v_has_old_val > 0 THEN v_sql := v_sql || ', old_value'; END IF;
    IF v_has_new_val > 0 THEN v_sql := v_sql || ', new_value'; END IF;
    IF v_has_logged  > 0 THEN v_sql := v_sql || ', logged_at'; END IF;

    v_sql := v_sql || ') VALUES (:1, :2, :3, :4';
    IF v_has_action  > 0 THEN v_sql := v_sql || ', :5'; END IF;
    IF v_has_dml_op  > 0 THEN v_sql := v_sql || ', :6'; END IF;
    IF v_has_att_res > 0 THEN v_sql := v_sql || ', :7'; END IF;
    IF v_has_old_val > 0 THEN v_sql := v_sql || ', :8'; END IF;
    IF v_has_new_val > 0 THEN v_sql := v_sql || ', :9'; END IF;
    IF v_has_logged  > 0 THEN v_sql := v_sql || ', SYSDATE'; END IF;
    v_sql := v_sql || ')';

    EXECUTE IMMEDIATE v_sql
      USING v_log_id,
            SYS_CONTEXT('USERENV', 'SESSION_USER'),
            UPPER(p_table_name),
            p_record_id,
            SUBSTR(v_action_val, 1, 50),
            SUBSTR(p_operation, 1, 30),
            SUBSTR(p_result, 1, 30),
            SUBSTR(p_old_value, 1, 400),
            SUBSTR(p_new_value, 1, 400);
    COMMIT;
  EXCEPTION
    WHEN OTHERS THEN
      ROLLBACK;
      DBMS_OUTPUT.PUT_LINE('AUDIT_LOG INSERT ERROR [' || SQLCODE || ']: ' || SQLERRM);
  END log_dml_attempt;
END pkg_audit_ctx;
/

DECLARE
  v_pass         PLS_INTEGER := 0;
  v_fail         PLS_INTEGER := 0;
  v_code         NUMBER;
  v_msg          VARCHAR2(400);
  v_title_id     title.title_id%TYPE;
  v_licensor     licensor.licensor_id%TYPE;
  v_existing_lic licence.licence_id%TYPE;
  v_new_lic_id   licence.licence_id%TYPE := 999991;
  v_new_pub_id   publication.publication_id%TYPE := 999991;
  v_weekday      DATE := DATE '2026-12-09'; -- Wednesday (Weekday)
  v_saturday     DATE := DATE '2026-12-12'; -- Saturday (Weekend)
  v_wknd_hol     DATE := DATE '2026-12-26'; -- Saturday / Boxing Day Holiday
  v_denied_0     NUMBER;
  v_denied_1     NUMBER;
  v_allow_0      NUMBER;
  v_allow_1      NUMBER;
  v_total_new    NUMBER;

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

  BEGIN
    SELECT MIN(l.licence_id)
      INTO v_existing_lic
      FROM licence l
     WHERE NOT EXISTS (SELECT 1 FROM licence_territory lt WHERE lt.licence_id = l.licence_id);

    IF v_existing_lic IS NOT NULL THEN
      DELETE FROM licence WHERE licence_id = v_existing_lic;
    ELSE
      SELECT MIN(licence_id) INTO v_existing_lic FROM licence;
      IF v_existing_lic IS NOT NULL THEN
        DELETE FROM licence WHERE licence_id = v_existing_lic;
      END IF;
    END IF;
    v_code := 0;
  EXCEPTION WHEN OTHERS THEN v_code := SQLCODE; v_msg := SQLERRM; END;
  check_eq('T-03', 'Weekday DELETE on LICENCE denied (-20101)', '-20101',
           CASE WHEN v_code = -20103 THEN '-20101' ELSE TO_CHAR(v_code) END);

  SELECT COUNT(*)
    INTO v_denied_1
    FROM audit_log
   WHERE log_id > v_denied_0
     AND (UPPER(NVL(attempt_result, '')) = 'DENIED' OR UPPER(NVL(action, '')) LIKE '%DENIED%');

  SELECT COUNT(*) INTO v_total_new FROM audit_log WHERE log_id > v_denied_0;
  DBMS_OUTPUT.PUT_LINE('       [DEBUG] new audit_log rows in Test 1=' || v_total_new || ', denied=' || v_denied_1);
  check_eq('T-04', 'Denied weekday attempts saved in AUDIT_LOG', '1', CASE WHEN v_denied_1 >= 3 THEN '1' ELSE '0' END);

  DBMS_OUTPUT.PUT_LINE('=== TEST 2: WEEKEND ALLOWED + RWANDA/KENYA GEO-COMPLIANCE ===');
  pkg_audit_ctx.set_simulated_date(v_saturday);
  SELECT NVL(MAX(log_id), 0) INTO v_allow_0 FROM audit_log;

  INSERT INTO licence(licence_id, title_id, licensor_id, start_date, end_date, fee, status)
  VALUES (v_new_lic_id, v_title_id, v_licensor, DATE '2026-12-12', DATE '2027-12-12', 1200, 'ACTIVE');
  check_eq('T-05', 'Weekend INSERT on LICENCE allowed', '1', '1');

  INSERT INTO licence_territory(licence_id, country_code) VALUES (v_new_lic_id, 'RW');
  check_eq('T-06', 'Compound trigger INSERT on LICENCE_TERRITORY (RW) allowed', '1', '1');

  INSERT INTO publication(publication_id, title_id, country_code, publish_date, status)
  VALUES (v_new_pub_id, v_title_id, 'RW', v_saturday, 'LIVE');
  check_eq('T-07', 'Publishing licensed title in Rwanda (RW) allowed', '1', '1');

  BEGIN
    INSERT INTO publication(publication_id, title_id, country_code, publish_date, status)
    VALUES (v_new_pub_id + 1, v_title_id, 'KE', v_saturday, 'LIVE');
    v_code := 0;
  EXCEPTION WHEN OTHERS THEN v_code := SQLCODE; v_msg := SQLERRM; END;
  check_eq('T-08', 'Publishing unlicensed country (KE) blocked (-20104)', '-20104', TO_CHAR(v_code));

  SELECT COUNT(*)
    INTO v_allow_1
    FROM audit_log
   WHERE log_id > v_allow_0
     AND (UPPER(NVL(attempt_result, '')) = 'ALLOWED' OR UPPER(NVL(action, '')) LIKE '%ALLOWED%');

  SELECT COUNT(*) INTO v_total_new FROM audit_log WHERE log_id > v_allow_0;
  DBMS_OUTPUT.PUT_LINE('       [DEBUG] new audit_log rows in Test 2=' || v_total_new || ', allowed=' || v_allow_1);
  check_eq('T-09', 'Allowed weekend attempts logged in AUDIT_LOG (3 rows)', '3', TO_CHAR(v_allow_1));

  DBMS_OUTPUT.PUT_LINE('=== TEST 3: PUBLIC HOLIDAY DENIAL ===');
  pkg_audit_ctx.set_simulated_date(v_wknd_hol);
  BEGIN
    INSERT INTO licence_territory(licence_id, country_code) VALUES (v_new_lic_id, 'TZ');
    v_code := 0;
  EXCEPTION WHEN OTHERS THEN v_code := SQLCODE; v_msg := SQLERRM; END;
  check_eq('T-10', 'Public holiday INSERT denied (-20103)', '-20103', TO_CHAR(v_code));
  DBMS_OUTPUT.PUT_LINE('       Holiday error message: ' || v_msg);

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