/*
============================================================
Name        : SAYINZOGA Reine Esther KEZA
Student ID  : 20251SEN227
Group       : B
Project     : License Guard
Course      : INSY 8311 - Database Development with PL/SQL
Instructor  : Eric Maniraguha
Phase       : V - PL/SQL Development
File        : 03_fn_is_licensed.sql
Description : Checks whether a title is licensed for a country on a specified date.
Run as      : REINE_ADMIN connected to service b_20251sen227_reine_lguard_db
============================================================
*/

CREATE OR REPLACE FUNCTION fn_is_licensed(
  p_title_id   IN title.title_id%TYPE,
  p_country    IN country.country_code%TYPE,
  p_check_date IN DATE
) RETURN NUMBER
IS
  v_count PLS_INTEGER;
BEGIN
  IF p_title_id IS NULL OR p_country IS NULL OR p_check_date IS NULL THEN
    RAISE_APPLICATION_ERROR(-20001, 'Title, country and check date are required.');
  END IF;

  SELECT COUNT(*)
    INTO v_count
    FROM licence l
    JOIN licence_territory lt ON lt.licence_id = l.licence_id
   WHERE l.title_id = p_title_id
     AND UPPER(TRIM(lt.country_code)) = UPPER(TRIM(p_country))
     AND l.status = 'ACTIVE'
     AND TRUNC(p_check_date) BETWEEN TRUNC(l.start_date) AND TRUNC(l.end_date);

  RETURN CASE WHEN v_count > 0 THEN 1 ELSE 0 END;
EXCEPTION
  WHEN OTHERS THEN
    IF SQLCODE BETWEEN -20999 AND -20000 THEN RAISE; END IF;
    RAISE_APPLICATION_ERROR(-20091, 'Licence check failed: ' || SQLERRM);
END;
/
