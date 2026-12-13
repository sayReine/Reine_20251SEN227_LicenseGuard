/*
============================================================
Name        : SAYINZOGA Reine Esther KEZA
Student ID  : 20251SEN227
Group       : B
Project     : License Guard
Course      : INSY 8311 - Database Development with PL/SQL
Instructor  : Eric Maniraguha
Phase       : VI - Advanced Programming and Auditing
File        : 04_trg_licence_simple.sql
Description : Simple row-level triggers on LICENCE and PUBLICATION enforcing weekday/holiday rules, geo-licensing rules, and audit logging.
Run as      : REINE_ADMIN connected to service b_20251sen227_reine_lguard_db
============================================================
*/

-- Simple Trigger 1: Guards LICENCE contracts (INSERT, UPDATE, DELETE)
CREATE OR REPLACE TRIGGER trg_licence_dml_guard
BEFORE INSERT OR UPDATE OR DELETE ON licence
FOR EACH ROW
DECLARE
  v_op         VARCHAR2(10);
  v_rec_id     NUMBER;
  v_reason     VARCHAR2(400);
  v_blocked    NUMBER;
  v_old_val    VARCHAR2(400);
  v_new_val    VARCHAR2(400);
BEGIN
  IF INSERTING THEN
    v_op      := 'INSERT';
    v_rec_id  := :NEW.licence_id;
    v_new_val := 'title_id=' || :NEW.title_id || ', licensor_id=' || :NEW.licensor_id ||
                 ', period=' || TO_CHAR(:NEW.start_date, 'YYYY-MM-DD') || '..' || TO_CHAR(:NEW.end_date, 'YYYY-MM-DD');
  ELSIF UPDATING THEN
    v_op      := 'UPDATE';
    v_rec_id  := :NEW.licence_id;
    v_old_val := 'status=' || :OLD.status || ', end_date=' || TO_CHAR(:OLD.end_date, 'YYYY-MM-DD');
    v_new_val := 'status=' || :NEW.status || ', end_date=' || TO_CHAR(:NEW.end_date, 'YYYY-MM-DD');
  ELSE
    v_op      := 'DELETE';
    v_rec_id  := :OLD.licence_id;
    v_old_val := 'title_id=' || :OLD.title_id || ', status=' || :OLD.status;
  END IF;

  v_blocked := fn_is_restricted_day(NULL, v_reason);

  IF v_blocked = 1 THEN
    pkg_audit_ctx.log_dml_attempt('LICENCE', v_op, v_rec_id, 'DENIED', v_old_val, v_reason);
    RAISE_APPLICATION_ERROR(-20101, 'ACCESS DENIED on LICENCE (' || v_op || '): ' || v_reason);
  ELSE
    pkg_audit_ctx.log_dml_attempt('LICENCE', v_op, v_rec_id, 'ALLOWED', v_old_val, NVL(v_new_val, v_reason));
  END IF;
END;
/

-- Simple Trigger 2: Guards PUBLICATION (enforces weekday/holiday rule AND country/expiry rule for LIVE titles)
CREATE OR REPLACE TRIGGER trg_publication_dml_guard
BEFORE INSERT OR UPDATE OR DELETE ON publication
FOR EACH ROW
DECLARE
  v_op         VARCHAR2(10);
  v_rec_id     NUMBER;
  v_reason     VARCHAR2(400);
  v_blocked    NUMBER;
  v_old_val    VARCHAR2(400);
  v_new_val    VARCHAR2(400);
BEGIN
  IF INSERTING THEN
    v_op      := 'INSERT';
    v_rec_id  := :NEW.publication_id;
    v_new_val := 'title_id=' || :NEW.title_id || ', country=' || :NEW.country_code || ', status=' || :NEW.status;
  ELSIF UPDATING THEN
    v_op      := 'UPDATE';
    v_rec_id  := :NEW.publication_id;
    v_old_val := 'status=' || :OLD.status || ', country=' || :OLD.country_code;
    v_new_val := 'status=' || :NEW.status || ', country=' || :NEW.country_code;
  ELSE
    v_op      := 'DELETE';
    v_rec_id  := :OLD.publication_id;
    v_old_val := 'title_id=' || :OLD.title_id || ', country=' || :OLD.country_code;
  END IF;

  -- Check 1: Weekday or Upcoming-Month Holiday restriction
  v_blocked := fn_is_restricted_day(NULL, v_reason);
  IF v_blocked = 1 THEN
    pkg_audit_ctx.log_dml_attempt('PUBLICATION', v_op, v_rec_id, 'DENIED', v_old_val, v_reason);
    RAISE_APPLICATION_ERROR(-20102, 'ACCESS DENIED on PUBLICATION (' || v_op || '): ' || v_reason);
  END IF;

  -- Check 2: Core LicenseGuard geo-blocking & expiry rule when setting a title LIVE
  IF (INSERTING OR UPDATING) AND UPPER(:NEW.status) = 'LIVE' THEN
    IF fn_is_licensed(:NEW.title_id, :NEW.country_code, pkg_audit_ctx.get_effective_date) = 0 THEN
      v_reason := 'Geo-compliance block: Title ' || :NEW.title_id ||
                  ' has no active unexpired licence covering country ' || UPPER(:NEW.country_code);
      pkg_audit_ctx.log_dml_attempt('PUBLICATION', v_op, v_rec_id, 'DENIED', v_old_val, v_reason);
      RAISE_APPLICATION_ERROR(-20104, 'PUBLICATION BLOCKED: ' || v_reason);
    END IF;
  END IF;

  pkg_audit_ctx.log_dml_attempt('PUBLICATION', v_op, v_rec_id, 'ALLOWED', v_old_val, NVL(v_new_val, v_reason));
END;
/
