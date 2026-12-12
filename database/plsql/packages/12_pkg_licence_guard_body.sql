/*
============================================================
Name        : SAYINZOGA Reine Esther KEZA
Student ID  : 20251SEN227
Group       : B
Project     : License Guard
Course      : INSY 8311 - Database Development with PL/SQL
Instructor  : Eric Maniraguha
Phase       : V - PL/SQL Development
File        : 12_pkg_licence_guard_body.sql
Description : Implements private licence lookup, expiry processing, reporting and nightly automation.
Run as      : REINE_ADMIN connected to service b_20251sen227_reine_lguard_db
============================================================
*/

CREATE OR REPLACE PACKAGE BODY pkg_licence_guard AS
  FUNCTION fetch_licence(p_licence_id IN licence.licence_id%TYPE)
    RETURN licence%ROWTYPE
  IS
    v_licence licence%ROWTYPE;
  BEGIN
    IF p_licence_id IS NULL THEN
      RAISE_APPLICATION_ERROR(-20001, 'Licence ID is required.');
    END IF;

    SELECT * INTO v_licence
      FROM licence
     WHERE licence_id = p_licence_id;

    RETURN v_licence;
  EXCEPTION
    WHEN NO_DATA_FOUND THEN
      RAISE_APPLICATION_ERROR(-20003, 'Licence was not found.');
  END fetch_licence;

  PROCEDURE expire_licences(p_expired_count OUT PLS_INTEGER) IS
  BEGIN
    UPDATE licence
       SET status = 'EXPIRED'
     WHERE status = 'ACTIVE'
       AND TRUNC(end_date) < TRUNC(SYSDATE);

    p_expired_count := SQL%ROWCOUNT;
  EXCEPTION
    WHEN OTHERS THEN
      RAISE_APPLICATION_ERROR(-20099, 'Could not expire licences: ' || SQLERRM);
  END expire_licences;

  FUNCTION describe_licence(p_licence_id IN licence.licence_id%TYPE)
    RETURN VARCHAR2
  IS
    v_licence licence%ROWTYPE;
    v_title   title.title_name%TYPE;
  BEGIN
    v_licence := fetch_licence(p_licence_id);
    SELECT title_name INTO v_title FROM title WHERE title_id = v_licence.title_id;
    RETURN 'Licence ' || v_licence.licence_id || ': ' || v_licence.status ||
           ' | Title: ' || v_title ||
           ' | Ends: ' || TO_CHAR(v_licence.end_date, 'YYYY-MM-DD');
  EXCEPTION
    WHEN OTHERS THEN
      IF SQLCODE BETWEEN -20999 AND -20000 THEN RAISE; END IF;
      RAISE_APPLICATION_ERROR(-20100, 'Could not describe licence: ' || SQLERRM);
  END describe_licence;

  FUNCTION get_expiring_licences(p_days IN PLS_INTEGER)
    RETURN SYS_REFCURSOR
  IS
    v_result SYS_REFCURSOR;
  BEGIN
    IF p_days IS NULL OR p_days < 0 THEN
      RAISE_APPLICATION_ERROR(-20001, 'Expiry window must be zero or positive.');
    END IF;

    OPEN v_result FOR
      SELECT l.licence_id,
             t.title_name,
             lr.licensor_name,
             l.end_date,
             TRUNC(l.end_date) - TRUNC(SYSDATE) AS days_left
        FROM licence l
        JOIN title t ON t.title_id = l.title_id
        JOIN licensor lr ON lr.licensor_id = l.licensor_id
       WHERE l.status = 'ACTIVE'
         AND TRUNC(l.end_date) BETWEEN TRUNC(SYSDATE) AND TRUNC(SYSDATE) + p_days
       ORDER BY l.end_date, l.licence_id;

    RETURN v_result;
  EXCEPTION
    WHEN OTHERS THEN
      IF SQLCODE BETWEEN -20999 AND -20000 THEN RAISE; END IF;
      RAISE_APPLICATION_ERROR(-20101, 'Could not open expiring licence report: ' || SQLERRM);
  END get_expiring_licences;

  PROCEDURE run_nightly_job(
    p_alerts_created OUT PLS_INTEGER,
    p_licences_expired OUT PLS_INTEGER
  )
  IS
  BEGIN
    sp_generate_alerts(c_default_alert_days, p_alerts_created);
    expire_licences(p_licences_expired);
    COMMIT;
  EXCEPTION
    WHEN OTHERS THEN
      ROLLBACK;
      RAISE_APPLICATION_ERROR(-20102, 'Nightly licence job failed: ' || SQLERRM);
  END run_nightly_job;
END pkg_licence_guard;
/
