/*
============================================================
Name        : SAYINZOGA Reine Esther KEZA
Student ID  : 20251SEN227
Group       : B
Project     : License Guard
Course      : INSY 8311 - Database Development with PL/SQL
Instructor  : Eric Maniraguha
Phase       : V - PL/SQL Development
File        : 08_sp_renew_licence.sql
Description : Renews a licence, records renewal history and closes obsolete alerts.
Run as      : REINE_ADMIN connected to service b_20251sen227_reine_lguard_db
============================================================
*/

CREATE OR REPLACE PROCEDURE sp_renew_licence(
  p_licence_id IN licence.licence_id%TYPE,
  p_new_end_date IN OUT DATE,
  p_approved_by IN renewal.approved_by%TYPE,
  p_days_added OUT PLS_INTEGER
)
IS
  v_old_end licence.end_date%TYPE;
  v_status  licence.status%TYPE;
  v_new_end DATE;
  v_days    PLS_INTEGER;
  v_renewal_id renewal.renewal_id%TYPE;
BEGIN
  p_days_added := NULL;
  IF p_licence_id IS NULL OR p_approved_by IS NULL OR TRIM(p_approved_by) IS NULL THEN
    RAISE_APPLICATION_ERROR(-20001, 'Licence ID and approver are required.');
  END IF;

  SELECT end_date, status INTO v_old_end, v_status
    FROM licence WHERE licence_id = p_licence_id
    FOR UPDATE;

  IF v_status = 'CANCELLED' THEN
    RAISE_APPLICATION_ERROR(-20004, 'A cancelled licence cannot be renewed.');
  END IF;

  v_new_end := NVL(p_new_end_date, v_old_end + pkg_licence_guard.c_default_renewal_days);
  IF TRUNC(v_new_end) <= TRUNC(v_old_end) THEN
    RAISE_APPLICATION_ERROR(-20002, 'New end date must be later than the current end date.');
  END IF;

  v_days := TRUNC(v_new_end) - TRUNC(v_old_end);
  SELECT NVL(MAX(renewal_id), 0) + 1 INTO v_renewal_id FROM renewal;

  UPDATE licence SET end_date = TRUNC(v_new_end), status = 'ACTIVE'
   WHERE licence_id = p_licence_id;

  INSERT INTO renewal(renewal_id, licence_id, old_end_date, new_end_date, renewal_date, approved_by)
  VALUES (v_renewal_id, p_licence_id, v_old_end, TRUNC(v_new_end), SYSDATE, p_approved_by);

  UPDATE alert SET status = 'CLOSED'
   WHERE licence_id = p_licence_id AND status = 'OPEN';

  p_new_end_date := TRUNC(v_new_end);
  p_days_added := v_days;
EXCEPTION
  WHEN NO_DATA_FOUND THEN
    RAISE_APPLICATION_ERROR(-20003, 'Licence was not found.');
  WHEN OTHERS THEN
    IF SQLCODE BETWEEN -20999 AND -20000 THEN RAISE; END IF;
    RAISE_APPLICATION_ERROR(-20095, 'Licence renewal failed: ' || SQLERRM);
END;
/
