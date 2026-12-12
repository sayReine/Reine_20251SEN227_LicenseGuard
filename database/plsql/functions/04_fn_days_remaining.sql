/*
============================================================
Name        : SAYINZOGA Reine Esther KEZA
Student ID  : 20251SEN227
Group       : B
Project     : License Guard
Course      : INSY 8311 - Database Development with PL/SQL
Instructor  : Eric Maniraguha
Phase       : V - PL/SQL Development
File        : 04_fn_days_remaining.sql
Description : Calculates calendar days remaining until a licence end date.
Run as      : REINE_ADMIN connected to service b_20251sen227_reine_lguard_db
============================================================
*/

CREATE OR REPLACE FUNCTION fn_days_remaining(
  p_licence_id IN licence.licence_id%TYPE
) RETURN NUMBER
IS
  v_end_date licence.end_date%TYPE;
BEGIN
  IF p_licence_id IS NULL THEN
    RAISE_APPLICATION_ERROR(-20001, 'Licence ID is required.');
  END IF;

  SELECT end_date INTO v_end_date
    FROM licence
   WHERE licence_id = p_licence_id;

  RETURN TRUNC(v_end_date) - TRUNC(SYSDATE);
EXCEPTION
  WHEN NO_DATA_FOUND THEN
    RAISE_APPLICATION_ERROR(-20003, 'Licence was not found.');
  WHEN OTHERS THEN
    IF SQLCODE BETWEEN -20999 AND -20000 THEN RAISE; END IF;
    RAISE_APPLICATION_ERROR(-20092, 'Could not calculate days remaining: ' || SQLERRM);
END;
/
