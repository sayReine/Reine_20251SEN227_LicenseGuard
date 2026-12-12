/*
============================================================
Name        : SAYINZOGA Reine Esther KEZA
Student ID  : 20251SEN227
Group       : B
Project     : License Guard
Course      : INSY 8311 - Database Development with PL/SQL
Instructor  : Eric Maniraguha
Phase       : V - PL/SQL Development
File        : 11_sp_generate_alerts.sql
Description : Uses an explicit cursor, BULK COLLECT and FORALL to create territory-level expiry alerts.
Run as      : REINE_ADMIN connected to service b_20251sen227_reine_lguard_db
============================================================
*/

CREATE OR REPLACE PROCEDURE sp_generate_alerts(
  p_days_ahead IN PLS_INTEGER,
  p_alerts_created OUT PLS_INTEGER
)
IS
  CURSOR cur_expiring IS
    SELECT l.licence_id,
           lt.country_code,
           TRUNC(l.end_date) - TRUNC(SYSDATE) AS days_left
      FROM licence l
      JOIN licence_territory lt ON lt.licence_id = l.licence_id
     WHERE l.status = 'ACTIVE'
       AND TRUNC(l.end_date) BETWEEN TRUNC(SYSDATE) AND TRUNC(SYSDATE) + p_days_ahead
       AND NOT EXISTS (
         SELECT 1 FROM alert a
          WHERE a.licence_id = l.licence_id
            AND a.country_code = lt.country_code
            AND a.status = 'OPEN'
       )
     ORDER BY l.licence_id, lt.country_code;

  TYPE t_licence_ids IS TABLE OF licence.licence_id%TYPE;
  TYPE t_country_codes IS TABLE OF licence_territory.country_code%TYPE;
  TYPE t_days IS TABLE OF NUMBER;
  TYPE t_alert_ids IS TABLE OF alert.alert_id%TYPE;

  v_licence_ids t_licence_ids;
  v_country_codes t_country_codes;
  v_days t_days;
  v_alert_ids t_alert_ids;
  v_next_id alert.alert_id%TYPE;
BEGIN
  p_alerts_created := 0;
  IF p_days_ahead IS NULL OR p_days_ahead < 0 THEN
    RAISE_APPLICATION_ERROR(-20001, 'Alert window must be zero or a positive number of days.');
  END IF;

  OPEN cur_expiring;
  FETCH cur_expiring BULK COLLECT INTO v_licence_ids, v_country_codes, v_days;
  CLOSE cur_expiring;

  IF v_licence_ids.COUNT > 0 THEN
    SELECT NVL(MAX(alert_id), 0) + 1 INTO v_next_id FROM alert;
    v_alert_ids := t_alert_ids();
    v_alert_ids.EXTEND(v_licence_ids.COUNT);
    FOR i IN 1 .. v_licence_ids.COUNT LOOP
      v_alert_ids(i) := v_next_id + i - 1;
    END LOOP;

    FORALL i IN 1 .. v_licence_ids.COUNT
      INSERT INTO alert(alert_id, licence_id, country_code, alert_date, days_left, status)
      VALUES (v_alert_ids(i), v_licence_ids(i), v_country_codes(i), SYSDATE, v_days(i), 'OPEN');

    p_alerts_created := SQL%ROWCOUNT;
  END IF;
EXCEPTION
  WHEN OTHERS THEN
    IF cur_expiring%ISOPEN THEN CLOSE cur_expiring; END IF;
    IF SQLCODE BETWEEN -20999 AND -20000 THEN RAISE; END IF;
    RAISE_APPLICATION_ERROR(-20098, 'Expiry alert generation failed: ' || SQLERRM);
END;
/
