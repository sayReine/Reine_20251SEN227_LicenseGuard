/*
============================================================
Name        : SAYINZOGA Reine Esther KEZA
Student ID  : 20251SEN227
Group       : B
Project     : License Guard
Course      : INSY 8311 - Database Development with PL/SQL
Instructor  : Eric Maniraguha
Phase       : VI - Advanced Programming and Auditing
File        : 05_trg_territory_compound.sql
Description : Compound trigger on LICENCE_TERRITORY preventing ORA-04091 mutating table errors and auditing territory coverage.
Run as      : REINE_ADMIN connected to service b_20251sen227_reine_lguard_db
============================================================
*/

CREATE OR REPLACE TRIGGER trg_licence_territory_compound
FOR INSERT OR UPDATE OR DELETE ON licence_territory
COMPOUND TRIGGER

  TYPE t_audit_rec IS RECORD (
    operation   VARCHAR2(10),
    licence_id  NUMBER,
    old_val     VARCHAR2(300),
    new_val     VARCHAR2(300)
  );
  TYPE t_audit_tab IS TABLE OF t_audit_rec INDEX BY PLS_INTEGER;

  g_rows        t_audit_tab;
  g_is_blocked  NUMBER := 0;
  g_reason      VARCHAR2(400);
  g_op          VARCHAR2(10);

  BEFORE STATEMENT IS
  BEGIN
    g_rows.DELETE;
    IF INSERTING THEN
      g_op := 'INSERT';
    ELSIF UPDATING THEN
      g_op := 'UPDATE';
    ELSE
      g_op := 'DELETE';
    END IF;

    g_is_blocked := fn_is_restricted_day(NULL, g_reason);

    IF g_is_blocked = 1 THEN
      pkg_audit_ctx.log_dml_attempt('LICENCE_TERRITORY', g_op, NULL, 'DENIED', NULL, g_reason);
      RAISE_APPLICATION_ERROR(-20103, 'ACCESS DENIED on LICENCE_TERRITORY (' || g_op || '): ' || g_reason);
    END IF;
  END BEFORE STATEMENT;

  AFTER EACH ROW IS
    v_idx PLS_INTEGER := g_rows.COUNT + 1;
  BEGIN
    IF INSERTING THEN
      g_rows(v_idx).operation  := 'INSERT';
      g_rows(v_idx).licence_id := :NEW.licence_id;
      g_rows(v_idx).old_val    := NULL;
      g_rows(v_idx).new_val    := 'licence_id=' || :NEW.licence_id || ', country=' || :NEW.country_code;
    ELSIF UPDATING THEN
      g_rows(v_idx).operation  := 'UPDATE';
      g_rows(v_idx).licence_id := :NEW.licence_id;
      g_rows(v_idx).old_val    := 'country=' || :OLD.country_code;
      g_rows(v_idx).new_val    := 'country=' || :NEW.country_code;
    ELSE
      g_rows(v_idx).operation  := 'DELETE';
      g_rows(v_idx).licence_id := :OLD.licence_id;
      g_rows(v_idx).old_val    := 'licence_id=' || :OLD.licence_id || ', country=' || :OLD.country_code;
      g_rows(v_idx).new_val    := NULL;
    END IF;
  END AFTER EACH ROW;

  AFTER STATEMENT IS
    v_remaining_cnt NUMBER;
  BEGIN
    FOR i IN 1 .. g_rows.COUNT LOOP
      SELECT COUNT(*)
        INTO v_remaining_cnt
        FROM licence_territory
       WHERE licence_id = g_rows(i).licence_id;

      pkg_audit_ctx.log_dml_attempt(
        p_table_name => 'LICENCE_TERRITORY',
        p_operation  => g_rows(i).operation,
        p_record_id  => g_rows(i).licence_id,
        p_result     => 'ALLOWED',
        p_old_value  => g_rows(i).old_val,
        p_new_value  => NVL(g_rows(i).new_val, 'DELETE') || ' (active_territories=' || v_remaining_cnt || ')'
      );
    END LOOP;
    g_rows.DELETE;
  END AFTER STATEMENT;

END trg_licence_territory_compound;
/
