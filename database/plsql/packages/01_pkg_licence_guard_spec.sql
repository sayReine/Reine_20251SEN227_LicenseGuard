/*
============================================================
Name        : SAYINZOGA Reine Esther KEZA
Student ID  : 20251SEN227
Group       : B
Project     : License Guard
Course      : INSY 8311 - Database Development with PL/SQL
Instructor  : Eric Maniraguha
Phase       : V - PL/SQL Development
File        : 01_pkg_licence_guard_spec.sql
Description : Public interface for License Guard expiry and reporting operations.
Run as      : REINE_ADMIN connected to service b_20251sen227_reine_lguard_db
============================================================
*/

CREATE OR REPLACE PACKAGE pkg_licence_guard AS
  c_default_renewal_days CONSTANT PLS_INTEGER := 365;
  c_default_alert_days   CONSTANT PLS_INTEGER := 30;

  e_invalid_input EXCEPTION;
  PRAGMA EXCEPTION_INIT(e_invalid_input, -20001);

  PROCEDURE expire_licences(p_expired_count OUT PLS_INTEGER);

  FUNCTION describe_licence(p_licence_id IN licence.licence_id%TYPE)
    RETURN VARCHAR2;

  FUNCTION get_expiring_licences(p_days IN PLS_INTEGER)
    RETURN SYS_REFCURSOR;

  PROCEDURE run_nightly_job(
    p_alerts_created OUT PLS_INTEGER,
    p_licences_expired OUT PLS_INTEGER
  );
END pkg_licence_guard;
/
