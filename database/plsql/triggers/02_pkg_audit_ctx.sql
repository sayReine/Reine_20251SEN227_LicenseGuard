/*
============================================================
Name        : SAYINZOGA Reine Esther KEZA
Student ID  : 20251SEN227
Group       : B
Project     : License Guard
Course      : INSY 8311 - Database Development with PL/SQL
Instructor  : Eric Maniraguha
Phase       : VI - Advanced Programming and Auditing
File        : 02_pkg_audit_ctx.sql
Description : Autonomous audit logger and date simulation helper for weekday/weekend/holiday testing.
Run as      : REINE_ADMIN connected to service b_20251sen227_reine_lguard_db
============================================================
*/

CREATE OR REPLACE PACKAGE pkg_audit_ctx AS
  g_simulated_date DATE := NULL;

  FUNCTION get_effective_date RETURN DATE;
  PROCEDURE set_simulated_date(p_date IN DATE);
  PROCEDURE clear_simulated_date;

  PROCEDURE log_dml_attempt(
    p_table_name   IN VARCHAR2,
    p_operation    IN VARCHAR2,
    p_record_id    IN NUMBER,
    p_result       IN VARCHAR2,
    p_old_value    IN VARCHAR2 DEFAULT NULL,
    p_new_value    IN VARCHAR2 DEFAULT NULL
  );
END pkg_audit_ctx;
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
    v_log_id audit_log.log_id%TYPE;
  BEGIN
    SELECT NVL(MAX(log_id), 0) + 1 INTO v_log_id FROM audit_log;

    INSERT INTO audit_log (
      log_id, db_user, action, dml_operation, attempt_result,
      table_name, record_id, old_value, new_value, logged_at
    ) VALUES (
      v_log_id,
      SYS_CONTEXT('USERENV', 'SESSION_USER'),
      p_result || '_' || p_operation,
      p_operation,
      p_result,
      UPPER(p_table_name),
      p_record_id,
      SUBSTR(p_old_value, 1, 500),
      SUBSTR(p_new_value, 1, 500),
      SYSDATE
    );
    COMMIT;
  EXCEPTION
    WHEN OTHERS THEN
      ROLLBACK;
  END log_dml_attempt;
END pkg_audit_ctx;
/
