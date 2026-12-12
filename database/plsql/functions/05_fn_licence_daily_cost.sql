/*
============================================================
Name        : SAYINZOGA Reine Esther KEZA
Student ID  : 20251SEN227
Group       : B
Project     : License Guard
Course      : INSY 8311 - Database Development with PL/SQL
Instructor  : Eric Maniraguha
Phase       : V - PL/SQL Development
File        : 05_fn_licence_daily_cost.sql
Description : Calculates licence fee divided by the number of licensed days.
Run as      : REINE_ADMIN connected to service b_20251sen227_reine_lguard_db
============================================================
*/

CREATE OR REPLACE FUNCTION fn_licence_daily_cost(
  p_licence_id IN licence.licence_id%TYPE
) RETURN NUMBER
IS
  v_fee       licence.fee%TYPE;
  v_start     licence.start_date%TYPE;
  v_end       licence.end_date%TYPE;
  v_days      NUMBER;
BEGIN
  IF p_licence_id IS NULL THEN
    RAISE_APPLICATION_ERROR(-20001, 'Licence ID is required.');
  END IF;

  SELECT fee, start_date, end_date
    INTO v_fee, v_start, v_end
    FROM licence
   WHERE licence_id = p_licence_id;

  v_days := TRUNC(v_end) - TRUNC(v_start);
  IF v_days <= 0 THEN
    RAISE_APPLICATION_ERROR(-20002, 'Licence period must be at least one day.');
  END IF;

  RETURN ROUND(v_fee / v_days, 2);
EXCEPTION
  WHEN NO_DATA_FOUND THEN
    RAISE_APPLICATION_ERROR(-20003, 'Licence was not found.');
  WHEN OTHERS THEN
    IF SQLCODE BETWEEN -20999 AND -20000 THEN RAISE; END IF;
    RAISE_APPLICATION_ERROR(-20093, 'Could not calculate daily licence cost: ' || SQLERRM);
END;
/
