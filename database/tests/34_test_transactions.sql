/*
============================================================
Name        : SAYINZOGA Reine Esther KEZA
Student ID  : 20251SEN227
Group       : B
Project     : License Guard
Course      : INSY 8311 - Database Development with PL/SQL
Instructor  : Eric Maniraguha
Phase       : V - PL/SQL Development
File        : 34_test_transactions.sql
Description : Proves transactions: a failure part-way leaves the data unchanged; caller ROLLBACK, SAVEPOINT and COMMIT
Run as      : REINE_ADMIN connected to service b_20251sen227_reine_lguard_db
============================================================
*/

SET SERVEROUTPUT ON SIZE UNLIMITED
SET DEFINE OFF
SHOW CON_NAME;
SELECT SYS_CONTEXT('USERENV','CON_NAME') AS pdb, USER AS connected_user, SYSDATE AS run_time FROM dual;

-- Question: how can you prove that a transaction which fails part-way leaves the data unchanged?
-- Answer: count the rows BEFORE, make it fail in the MIDDLE, count AFTER. The counts must be equal.
-- To record: SPOOL tests/results/34_transactions.txt ... SPOOL OFF

DECLARE
  v_pass PLS_INTEGER := 0;
  v_fail PLS_INTEGER := 0;
  v_code NUMBER;

  v_t        title.title_id%TYPE;
  v_lr       licensor.licensor_id%TYPE;
  v_lic      licence.licence_id%TYPE;
  v_pub      publication.publication_id%TYPE;
  v_unpub    PLS_INTEGER;
  v_l0 NUMBER; v_t0 NUMBER; v_a0 NUMBER; v_r0 NUMBER;
  v_l1 NUMBER; v_t1 NUMBER; v_a1 NUMBER; v_r1 NUMBER;
  v_live0 NUMBER; v_live1 NUMBER;
  v_st    licence.status%TYPE;
  v_st2   licence.status%TYPE;
  v_end   DATE;
  v_new   DATE;
  v_days  NUMBER;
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
  SELECT MIN(t.title_id) INTO v_t FROM title t
  WHERE  NOT EXISTS (SELECT 1 FROM licence l WHERE l.title_id = t.title_id);   -- a title with no licence
  IF v_t IS NULL THEN SELECT MIN(title_id) INTO v_t FROM title; END IF;      -- fallback: any title
  SELECT MIN(licensor_id) INTO v_lr FROM licensor;
  IF v_t IS NULL OR v_lr IS NULL THEN
    RAISE_APPLICATION_ERROR(-20999, 'Test setup failed: TITLE or LICENSOR has no rows. Load the Phase IV data first.');
  END IF;

  ----------------------------------------------------------------------
  DBMS_OUTPUT.PUT_LINE('--- X-01: failure part-way inside ONE procedure (SAVEPOINT) ---');
  SELECT COUNT(*) INTO v_l0 FROM licence;
  SELECT COUNT(*) INTO v_t0 FROM licence_territory;
  -- RW is inserted first; the unknown country XX fails second. The licence row and the RW
  -- row were already written when the error happens. They must be gone afterwards.
  BEGIN
    sp_add_licence(v_t, v_lr, TRUNC(SYSDATE), TRUNC(SYSDATE) + 100, 500, 'RW, XX', v_lic);
    v_code := 0;
  EXCEPTION WHEN OTHERS THEN v_code := SQLCODE; END;
  SELECT COUNT(*) INTO v_l1 FROM licence;
  SELECT COUNT(*) INTO v_t1 FROM licence_territory;
  check_eq('X-01a', 'The call failed (unknown country)',        '-20006', TO_CHAR(v_code));
  check_eq('X-01b', 'LICENCE rows unchanged',                   TO_CHAR(v_l0), TO_CHAR(v_l1));
  check_eq('X-01c', 'LICENCE_TERRITORY rows unchanged',         TO_CHAR(v_t0), TO_CHAR(v_t1));

  ----------------------------------------------------------------------
  DBMS_OUTPUT.PUT_LINE('--- X-02: three changes of sp_cancel_licence, then the CALLER rolls back ---');
  SELECT l.licence_id INTO v_lic
  FROM   licence l JOIN publication p ON p.title_id = l.title_id AND p.status = 'LIVE'
  JOIN   licence_territory lt ON lt.licence_id = l.licence_id AND lt.country_code = p.country_code
  WHERE  l.status = 'ACTIVE'
  FETCH FIRST 1 ROW ONLY;
  SELECT status INTO v_st FROM licence WHERE licence_id = v_lic;
  SELECT COUNT(*) INTO v_live0 FROM publication WHERE status = 'LIVE';
  SELECT COUNT(*) INTO v_a0 FROM alert WHERE status = 'OPEN';
  sp_cancel_licence(v_lic, 'transaction test', v_unpub);
  SELECT COUNT(*) INTO v_live1 FROM publication WHERE status = 'LIVE';
  SELECT status INTO v_st2 FROM licence WHERE licence_id = v_lic;
  check_eq('X-02a', 'Inside the transaction: licence is CANCELLED', 'CANCELLED', v_st2);
  check_eq('X-02b', 'Inside the transaction: LIVE count dropped by the OUT value', TO_CHAR(v_live0 - v_unpub), TO_CHAR(v_live1));
  ROLLBACK;                                                   -- the caller changes its mind
  SELECT COUNT(*) INTO v_live1 FROM publication WHERE status = 'LIVE';
  SELECT COUNT(*) INTO v_a1 FROM alert WHERE status = 'OPEN';
  SELECT status INTO v_st2 FROM licence WHERE licence_id = v_lic;
  check_eq('X-02c', 'After ROLLBACK: licence status restored',  v_st, v_st2);
  check_eq('X-02d', 'After ROLLBACK: LIVE publications restored', TO_CHAR(v_live0), TO_CHAR(v_live1));
  check_eq('X-02e', 'After ROLLBACK: OPEN alerts restored',     TO_CHAR(v_a0), TO_CHAR(v_a1));

  ----------------------------------------------------------------------
  DBMS_OUTPUT.PUT_LINE('--- X-03: caller SAVEPOINT: keep step 1, undo step 2 ---');
  SELECT COUNT(*) INTO v_l0 FROM licence;
  sp_add_licence(v_t, v_lr, TRUNC(SYSDATE), TRUNC(SYSDATE) + 30, 100, 'RW', v_lic);   -- step 1
  SAVEPOINT sv_after_step1;
  SELECT end_date INTO v_end FROM licence WHERE licence_id = v_lic;
  v_new := v_end + 60;
  sp_renew_licence(v_lic, v_new, 'REINE_ADMIN', v_days);                              -- step 2
  SELECT COUNT(*) INTO v_r0 FROM renewal WHERE licence_id = v_lic;
  check_eq('X-03a', 'Step 2 done: 1 renewal row exists', '1', TO_CHAR(v_r0));
  ROLLBACK TO SAVEPOINT sv_after_step1;                                               -- undo step 2 only
  SELECT COUNT(*) INTO v_r1 FROM renewal WHERE licence_id = v_lic;
  SELECT COUNT(*) INTO v_l1 FROM licence;
  check_eq('X-03b', 'After ROLLBACK TO SAVEPOINT: renewal gone', '0', TO_CHAR(v_r1));
  check_eq('X-03c', 'After ROLLBACK TO SAVEPOINT: step 1 kept', TO_CHAR(v_l0 + 1), TO_CHAR(v_l1));
  ROLLBACK;                                                                           -- undo step 1 too
  SELECT COUNT(*) INTO v_l1 FROM licence;
  check_eq('X-03d', 'After full ROLLBACK: back to the start', TO_CHAR(v_l0), TO_CHAR(v_l1));

  ----------------------------------------------------------------------
  DBMS_OUTPUT.PUT_LINE('--- X-04: COMMIT makes the change permanent (rollback cannot undo it) ---');
  sp_add_licence(v_t, v_lr, TRUNC(SYSDATE), TRUNC(SYSDATE) + 30, 100, 'RW', v_lic);
  COMMIT;
  ROLLBACK;                                                   -- nothing left to undo
  SELECT COUNT(*) INTO v_l1 FROM licence WHERE licence_id = v_lic;
  check_eq('X-04a', 'Licence is still there after COMMIT then ROLLBACK', '1', TO_CHAR(v_l1));
  -- clean up the one row we committed on purpose
  DELETE FROM licence_territory WHERE licence_id = v_lic;
  DELETE FROM licence WHERE licence_id = v_lic;
  COMMIT;

  DBMS_OUTPUT.PUT_LINE('SUMMARY | passed=' || v_pass || ' | failed=' || v_fail);
END;
/