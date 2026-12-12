/*
============================================================
Name        : SAYINZOGA Reine Esther KEZA
Student ID  : 20251SEN227
Group       : B
Project     : License Guard
Course      : INSY 8311 - Database Development with PL/SQL
Instructor  : Eric Maniraguha
Phase       : V - PL/SQL Development
File        : 32_test_procedures.sql
Description : Tests the 5 procedures: normal, edge-case and invalid inputs, with expected and actual results
Run as      : REINE_ADMIN connected to service b_20251sen227_reine_lguard_db
============================================================
*/

SET SERVEROUTPUT ON SIZE UNLIMITED
SET DEFINE OFF
SHOW CON_NAME;
SELECT SYS_CONTEXT('USERENV','CON_NAME') AS pdb, USER AS connected_user, SYSDATE AS run_time FROM dual;

-- To record the result: SPOOL tests/results/32_procedures.txt ... SPOOL OFF
-- All test data is removed by the ROLLBACK at the end.
-- NOTE: refused actions write a BLOCKED line to AUDIT_LOG on purpose (autonomous transaction);
--       those audit lines stay. That is the expected behaviour (check P-/B- tests below).

DECLARE
  v_pass PLS_INTEGER := 0;
  v_fail PLS_INTEGER := 0;
  v_code NUMBER;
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

  v_t     DBMS_SQL.NUMBER_TABLE;
  v_lr    licensor.licensor_id%TYPE;
  v_lic1  licence.licence_id%TYPE;
  v_lic2  licence.licence_id%TYPE;
  v_lic3  licence.licence_id%TYPE;
  v_pub   publication.publication_id%TYPE;
  v_n     NUMBER;
  v_cnt   NUMBER;
  v_end   DATE;
  v_new   DATE;
  v_blk0  NUMBER;
  v_blk1  NUMBER;
  v_unpub PLS_INTEGER;
  v_made  PLS_INTEGER;
  v_status licence.status%TYPE;
  PROCEDURE expect_err (p_id VARCHAR2, p_desc VARCHAR2, p_expected NUMBER, p_actual NUMBER) IS
  BEGIN
    check_eq(p_id, p_desc, TO_CHAR(p_expected), TO_CHAR(p_actual));
  END expect_err;
BEGIN
  -- four titles that have no licence yet, and one licensor
  SELECT title_id BULK COLLECT INTO v_t FROM title
  WHERE  title_id NOT IN (SELECT title_id FROM licence) ORDER BY title_id FETCH FIRST 5 ROWS ONLY;
  SELECT MIN(licensor_id) INTO v_lr FROM licensor;

  DBMS_OUTPUT.PUT_LINE('--- sp_add_licence ---');
  sp_add_licence(v_t(1), v_lr, TRUNC(SYSDATE), TRUNC(SYSDATE) + 365, 1000, 'RW, tz', v_lic1);
  check_eq('P-01', 'NORMAL: licence created (id returned)', '1', CASE WHEN v_lic1 IS NOT NULL THEN '1' ELSE '0' END);
  SELECT COUNT(*) INTO v_cnt FROM licence_territory WHERE licence_id = v_lic1;
  check_eq('P-02', 'NORMAL: 2 countries stored (RW, TZ)', '2', TO_CHAR(v_cnt));
  sp_add_licence(v_t(2), v_lr, TRUNC(SYSDATE), TRUNC(SYSDATE) + 1, 0, 'RW, rw, RW', v_lic2);
  check_eq('P-03', 'EDGE: 1-day licence, fee 0 accepted', '1', CASE WHEN v_lic2 IS NOT NULL THEN '1' ELSE '0' END);
  SELECT COUNT(*) INTO v_cnt FROM licence_territory WHERE licence_id = v_lic2;
  check_eq('P-04', 'EDGE: same country 3 times = 1 row', '1', TO_CHAR(v_cnt));

  BEGIN sp_add_licence(v_t(3), v_lr, TRUNC(SYSDATE), TRUNC(SYSDATE), 100, 'RW', v_lic3); v_code := 0; EXCEPTION WHEN OTHERS THEN v_code := SQLCODE; END;
  expect_err('P-05', 'INVALID: end date = start date', -20002, v_code);
  BEGIN sp_add_licence(v_t(3), v_lr, TRUNC(SYSDATE), TRUNC(SYSDATE) + 5, -1, 'RW', v_lic3); v_code := 0; EXCEPTION WHEN OTHERS THEN v_code := SQLCODE; END;
  expect_err('P-06', 'INVALID: negative fee', -20001, v_code);
  BEGIN sp_add_licence(v_t(3), v_lr, TRUNC(SYSDATE), TRUNC(SYSDATE) + 5, NULL, 'RW', v_lic3); v_code := 0; EXCEPTION WHEN OTHERS THEN v_code := SQLCODE; END;
  expect_err('P-07', 'INVALID: NULL fee', -20001, v_code);
  BEGIN sp_add_licence(v_t(3), v_lr, TRUNC(SYSDATE), TRUNC(SYSDATE) + 5, 100, '  ', v_lic3); v_code := 0; EXCEPTION WHEN OTHERS THEN v_code := SQLCODE; END;
  expect_err('P-08', 'INVALID: no country (rule BR3)', -20008, v_code);
  BEGIN sp_add_licence(v_t(3), v_lr, TRUNC(SYSDATE), TRUNC(SYSDATE) + 5, 100, 'RW, XX', v_lic3); v_code := 0; EXCEPTION WHEN OTHERS THEN v_code := SQLCODE; END;
  expect_err('P-09', 'INVALID: unknown country XX', -20006, v_code);
  check_eq('P-10', 'INVALID case leaves OUT parameter NULL', '1', CASE WHEN v_lic3 IS NULL THEN '1' ELSE '0' END);
  BEGIN sp_add_licence(999999999, v_lr, TRUNC(SYSDATE), TRUNC(SYSDATE) + 5, 100, 'RW', v_lic3); v_code := 0; EXCEPTION WHEN OTHERS THEN v_code := SQLCODE; END;
  expect_err('P-11', 'INVALID: unknown title', -20005, v_code);
  BEGIN sp_add_licence(v_t(3), 999999999, TRUNC(SYSDATE), TRUNC(SYSDATE) + 5, 100, 'RW', v_lic3); v_code := 0; EXCEPTION WHEN OTHERS THEN v_code := SQLCODE; END;
  expect_err('P-12', 'INVALID: unknown licensor', -20007, v_code);
  BEGIN sp_add_licence(v_t(1), v_lr, TRUNC(SYSDATE), TRUNC(SYSDATE) + 400, 100, 'RW', v_lic3); v_code := 0; EXCEPTION WHEN OTHERS THEN v_code := SQLCODE; END;
  expect_err('P-13', 'INVALID: same title + licensor + start day', -20011, v_code);

  DBMS_OUTPUT.PUT_LINE('--- sp_renew_licence ---');
  SELECT end_date INTO v_end FROM licence WHERE licence_id = v_lic1;
  v_new := v_end + 30;
  sp_renew_licence(v_lic1, v_new, 'REINE_ADMIN', v_n);
  check_eq('R-01', 'NORMAL: +30 days, days_added OUT', '30', TO_CHAR(v_n));
  SELECT COUNT(*) INTO v_cnt FROM renewal WHERE licence_id = v_lic1;
  check_eq('R-02', 'NORMAL: renewal history row written', '1', TO_CHAR(v_cnt));
  SELECT end_date INTO v_end FROM licence WHERE licence_id = v_lic1;
  v_new := NULL;                                             -- IN OUT: NULL = use the default length
  sp_renew_licence(v_lic1, v_new, 'REINE_ADMIN', v_n);
  check_eq('R-03', 'NORMAL: NULL -> default 365 days returned in IN OUT', TO_CHAR(v_end + 365, 'YYYY-MM-DD'), TO_CHAR(v_new, 'YYYY-MM-DD'));
  SELECT end_date INTO v_end FROM licence WHERE licence_id = v_lic1;
  v_new := v_end + 1;
  sp_renew_licence(v_lic1, v_new, 'REINE_ADMIN', v_n);
  check_eq('R-04', 'EDGE: renew by exactly 1 day', '1', TO_CHAR(v_n));
  SELECT end_date INTO v_end FROM licence WHERE licence_id = v_lic1;
  v_new := v_end;
  BEGIN sp_renew_licence(v_lic1, v_new, 'REINE_ADMIN', v_n); v_code := 0; EXCEPTION WHEN OTHERS THEN v_code := SQLCODE; END;
  expect_err('R-05', 'INVALID: new end = current end', -20002, v_code);
  v_new := v_end - 5;
  BEGIN sp_renew_licence(v_lic1, v_new, 'REINE_ADMIN', v_n); v_code := 0; EXCEPTION WHEN OTHERS THEN v_code := SQLCODE; END;
  expect_err('R-06', 'INVALID: new end before current end', -20002, v_code);
  v_new := v_end + 10;
  BEGIN sp_renew_licence(0, v_new, 'REINE_ADMIN', v_n); v_code := 0; EXCEPTION WHEN OTHERS THEN v_code := SQLCODE; END;
  expect_err('R-07', 'INVALID: unknown licence', -20003, v_code);
  BEGIN sp_renew_licence(v_lic1, v_new, NULL, v_n); v_code := 0; EXCEPTION WHEN OTHERS THEN v_code := SQLCODE; END;
  expect_err('R-08', 'INVALID: approver missing', -20001, v_code);

  DBMS_OUTPUT.PUT_LINE('--- sp_publish_title ---');
  sp_publish_title(v_t(1), 'rw', v_pub);
  check_eq('B-01', 'NORMAL/EDGE: licence starts today, publish today', '1', CASE WHEN v_pub IS NOT NULL THEN '1' ELSE '0' END);
  BEGIN sp_publish_title(v_t(1), 'RW', v_pub); v_code := 0; EXCEPTION WHEN OTHERS THEN v_code := SQLCODE; END;
  expect_err('B-02', 'INVALID: already LIVE there', -20010, v_code);
  SELECT COUNT(*) INTO v_blk0 FROM audit_log WHERE action = 'BLOCKED';
  BEGIN sp_publish_title(v_t(1), 'FR', v_pub); v_code := 0; EXCEPTION WHEN OTHERS THEN v_code := SQLCODE; END;
  expect_err('B-03', 'INVALID: country not licensed (the main rule)', -20009, v_code);
  SELECT COUNT(*) INTO v_blk1 FROM audit_log WHERE action = 'BLOCKED';
  check_eq('B-04', 'The refusal is recorded as BLOCKED in AUDIT_LOG', '1', TO_CHAR(v_blk1 - v_blk0));
  BEGIN sp_publish_title(999999999, 'RW', v_pub); v_code := 0; EXCEPTION WHEN OTHERS THEN v_code := SQLCODE; END;
  expect_err('B-05', 'INVALID: unknown title', -20005, v_code);
  BEGIN sp_publish_title(v_t(1), 'XX', v_pub); v_code := 0; EXCEPTION WHEN OTHERS THEN v_code := SQLCODE; END;
  expect_err('B-06', 'INVALID: unknown country', -20006, v_code);
  BEGIN sp_publish_title(NULL, 'RW', v_pub); v_code := 0; EXCEPTION WHEN OTHERS THEN v_code := SQLCODE; END;
  expect_err('B-07', 'INVALID: NULL title', -20001, v_code);

  DBMS_OUTPUT.PUT_LINE('--- sp_cancel_licence ---');
  sp_cancel_licence(v_lic1, 'test', v_unpub);
  check_eq('C-01', 'NORMAL: cancelled, 1 LIVE publication removed', '1', TO_CHAR(v_unpub));
  SELECT status INTO v_status FROM licence WHERE licence_id = v_lic1;
  check_eq('C-05', 'NORMAL: licence status is now CANCELLED', 'CANCELLED', v_status);
  BEGIN sp_cancel_licence(v_lic1, 'again', v_unpub); v_code := 0; EXCEPTION WHEN OTHERS THEN v_code := SQLCODE; END;
  expect_err('C-02', 'INVALID: already cancelled', -20004, v_code);
  v_new := TRUNC(SYSDATE) + 500;
  BEGIN sp_renew_licence(v_lic1, v_new, 'REINE_ADMIN', v_n); v_code := 0; EXCEPTION WHEN OTHERS THEN v_code := SQLCODE; END;
  expect_err('R-09', 'INVALID: renewing a cancelled licence', -20004, v_code);
  BEGIN sp_cancel_licence(0, NULL, v_unpub); v_code := 0; EXCEPTION WHEN OTHERS THEN v_code := SQLCODE; END;
  expect_err('C-03', 'INVALID: unknown licence', -20003, v_code);
  BEGIN sp_cancel_licence(NULL, NULL, v_unpub); v_code := 0; EXCEPTION WHEN OTHERS THEN v_code := SQLCODE; END;
  expect_err('C-04', 'INVALID: NULL licence', -20001, v_code);
  BEGIN sp_publish_title(v_t(1), 'RW', v_pub); v_code := 0; EXCEPTION WHEN OTHERS THEN v_code := SQLCODE; END;
  expect_err('B-08', 'After cancelling, publishing is refused', -20009, v_code);

  DBMS_OUTPUT.PUT_LINE('--- sp_generate_alerts (explicit cursor + BULK COLLECT + FORALL) ---');
  sp_add_licence(v_t(4), v_lr, TRUNC(SYSDATE) - 100, TRUNC(SYSDATE) + 10, 5000, 'RW, TZ, BI', v_lic3);
  sp_generate_alerts(90, v_made);
  check_eq('G-01', 'NORMAL: at least our 3 new alerts created', '1', CASE WHEN v_made >= 3 THEN '1' ELSE '0' END);
  SELECT COUNT(*) INTO v_cnt FROM alert WHERE licence_id = v_lic3 AND status = 'OPEN';
  check_eq('G-02', 'NORMAL: 3 OPEN alerts for the test licence', '3', TO_CHAR(v_cnt));
  sp_generate_alerts(90, v_made);
  check_eq('G-03', 'EDGE: run again = 0 new alerts (no duplicates)', '0', TO_CHAR(v_made));
  sp_generate_alerts(0, v_made);
  check_eq('G-04', 'EDGE: window of 0 days is accepted (no error)', '1', CASE WHEN v_made >= 0 THEN '1' ELSE '0' END);
  BEGIN sp_generate_alerts(-1, v_made); v_code := 0; EXCEPTION WHEN OTHERS THEN v_code := SQLCODE; END;
  expect_err('G-05', 'INVALID: negative window', -20001, v_code);
  BEGIN sp_generate_alerts(NULL, v_made); v_code := 0; EXCEPTION WHEN OTHERS THEN v_code := SQLCODE; END;
  expect_err('G-06', 'INVALID: NULL window', -20001, v_code);
  v_new := TRUNC(SYSDATE) + 20;
  sp_renew_licence(v_lic3, v_new, 'REINE_ADMIN', v_n);
  SELECT COUNT(*) INTO v_cnt FROM alert WHERE licence_id = v_lic3 AND status = 'OPEN';
  check_eq('G-07', 'Renewing closes the licence''s OPEN alerts', '0', TO_CHAR(v_cnt));

  DBMS_OUTPUT.PUT_LINE('SUMMARY | passed=' || v_pass || ' | failed=' || v_fail);
  ROLLBACK;    -- removes every test licence, renewal, publication and alert
END;
/
