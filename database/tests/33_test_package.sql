/*
============================================================
Name        : SAYINZOGA Reine Esther KEZA
Student ID  : 20251SEN227
Group       : B
Project     : License Guard
Course      : INSY 8311 - Database Development with PL/SQL
Instructor  : Eric Maniraguha
Phase       : V - PL/SQL Development
File        : 33_test_package.sql
Description : Tests pkg_licence_guard: expiry job, describe_licence, report cursor, hidden private subprogram, nightly job
Run as      : REINE_ADMIN connected to service b_20251sen227_reine_lguard_db
============================================================
*/

SET SERVEROUTPUT ON SIZE UNLIMITED
SET DEFINE OFF
SHOW CON_NAME;
SELECT SYS_CONTEXT('USERENV','CON_NAME') AS pdb, USER AS connected_user, SYSDATE AS run_time FROM dual;

-- PART 1 rolls back its test data. PART 2 (nightly job) COMMITS by design, so run it last.
-- To record: SPOOL tests/results/33_package.txt ... SPOOL OFF

-- ===================== PART 1 =====================
DECLARE
  v_pass PLS_INTEGER := 0;
  v_fail PLS_INTEGER := 0;
  v_code NUMBER;

  v_t      title.title_id%TYPE;
  v_lr     licensor.licensor_id%TYPE;
  v_lic    licence.licence_id%TYPE;
  v_exp    PLS_INTEGER;
  v_status licence.status%TYPE;
  v_text   VARCHAR2(500);
  cur_r    SYS_REFCURSOR;
  v_id     licence.licence_id%TYPE;
  v_tn     title.title_name%TYPE;
  v_ln     licensor.licensor_name%TYPE;
  v_ed     DATE;
  v_dl     NUMBER;
  v_rows   PLS_INTEGER := 0;
  v_expect PLS_INTEGER;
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
  DBMS_OUTPUT.PUT_LINE('--- expire_licences ---');
  SELECT MIN(t.title_id) INTO v_t FROM title t
  WHERE  NOT EXISTS (SELECT 1 FROM licence l WHERE l.title_id = t.title_id);   -- a title with no licence
  IF v_t IS NULL THEN SELECT MIN(title_id) INTO v_t FROM title; END IF;      -- fallback: any title
  SELECT MIN(licensor_id) INTO v_lr FROM licensor;
  IF v_t IS NULL OR v_lr IS NULL THEN
    RAISE_APPLICATION_ERROR(-20999, 'Test setup failed: TITLE or LICENSOR has no rows. Load the Phase IV data first.');
  END IF;
  sp_add_licence(v_t, v_lr, TRUNC(SYSDATE) - 30, TRUNC(SYSDATE) - 1, 1000, 'RW', v_lic);
  UPDATE licence SET status = 'ACTIVE' WHERE licence_id = v_lic;       -- simulate a licence nobody expired yet
  pkg_licence_guard.expire_licences(v_exp);
  SELECT status INTO v_status FROM licence WHERE licence_id = v_lic;
  check_eq('N-01', 'NORMAL: stale ACTIVE licence becomes EXPIRED', 'EXPIRED', v_status);
  check_eq('N-02', 'NORMAL: at least 1 licence expired', '1', CASE WHEN v_exp >= 1 THEN '1' ELSE '0' END);
  pkg_licence_guard.expire_licences(v_exp);
  check_eq('N-03', 'EDGE: second run finds nothing to expire', '0', TO_CHAR(v_exp));

  DBMS_OUTPUT.PUT_LINE('--- describe_licence (uses the private fetch_licence) ---');
  v_text := pkg_licence_guard.describe_licence(v_lic);
  check_eq('N-04', 'NORMAL: text starts with "Licence <id>: EXPIRED"', '1', CASE WHEN v_text LIKE 'Licence ' || v_lic || ': EXPIRED%' THEN '1' ELSE '0' END);
  BEGIN v_text := pkg_licence_guard.describe_licence(0); v_code := 0; EXCEPTION WHEN OTHERS THEN v_code := SQLCODE; END;
  check_eq('N-05', 'INVALID: unknown licence', '-20003', TO_CHAR(v_code));
  BEGIN v_text := pkg_licence_guard.describe_licence(NULL); v_code := 0; EXCEPTION WHEN OTHERS THEN v_code := SQLCODE; END;
  check_eq('N-06', 'INVALID: NULL licence', '-20001', TO_CHAR(v_code));

  DBMS_OUTPUT.PUT_LINE('--- get_expiring_licences (REF CURSOR) ---');
  SELECT COUNT(*) INTO v_expect FROM licence
  WHERE  status = 'ACTIVE' AND TRUNC(end_date) BETWEEN TRUNC(SYSDATE) AND TRUNC(SYSDATE) + 90;
  cur_r := pkg_licence_guard.get_expiring_licences(90);
  LOOP
    FETCH cur_r INTO v_id, v_tn, v_ln, v_ed, v_dl;
    EXIT WHEN cur_r%NOTFOUND;
    v_rows := v_rows + 1;
  END LOOP;
  CLOSE cur_r;
  check_eq('N-07', 'NORMAL: cursor returns the same rows as the query', TO_CHAR(v_expect), TO_CHAR(v_rows));
  cur_r := pkg_licence_guard.get_expiring_licences(0);
  CLOSE cur_r;
  check_eq('N-08', 'EDGE: 0 days window opens without error', '1', '1');
  BEGIN cur_r := pkg_licence_guard.get_expiring_licences(-5); v_code := 0; EXCEPTION WHEN OTHERS THEN v_code := SQLCODE; END;
  check_eq('N-09', 'INVALID: negative window', '-20001', TO_CHAR(v_code));

  DBMS_OUTPUT.PUT_LINE('--- private subprogram is hidden ---');
  BEGIN
    EXECUTE IMMEDIATE 'DECLARE r licence%ROWTYPE; BEGIN r := pkg_licence_guard.fetch_licence(1); END;';
    v_code := 0;
  EXCEPTION WHEN OTHERS THEN v_code := SQLCODE; END;
  check_eq('N-10', 'fetch_licence cannot be called from outside (PLS-00302 inside ORA-06550)', '-6550', TO_CHAR(v_code));

  DBMS_OUTPUT.PUT_LINE('SUMMARY | passed=' || v_pass || ' | failed=' || v_fail);
  ROLLBACK;
END;
/

-- ===================== PART 2: nightly job (COMMITS) =====================
-- Run this only after all other tests. It changes real data the same way the nightly job will.
DECLARE
  v_alerts  PLS_INTEGER;
  v_expired PLS_INTEGER;
BEGIN
  pkg_licence_guard.run_nightly_job(v_alerts, v_expired);
  DBMS_OUTPUT.PUT_LINE('N-11 | nightly job finished | alerts created=' || v_alerts || ' | licences expired=' || v_expired || ' | committed');
  pkg_licence_guard.run_nightly_job(v_alerts, v_expired);
  DBMS_OUTPUT.PUT_LINE('N-12 | second run (must create 0 alerts) | alerts created=' || v_alerts || ' | licences expired=' || v_expired);
END;
/