/*
============================================================
Name        : SAYINZOGA Reine Esther KEZA
Student ID  : 20251SEN227
Group       : B
Project     : License Guard
Course      : INSY 8311 - Database Development with PL/SQL
Instructor  : Eric Maniraguha
Phase       : V - PL/SQL Development
File        : 02_fn_is_valid_country.sql
Description : Returns 1 when a country code exists, otherwise 0.
Run as      : REINE_ADMIN connected to service b_20251sen227_reine_lguard_db
============================================================
*/

CREATE OR REPLACE FUNCTION fn_is_valid_country(
  p_country_code IN country.country_code%TYPE
) RETURN NUMBER
IS
  v_count PLS_INTEGER;
BEGIN
  IF p_country_code IS NULL OR TRIM(p_country_code) IS NULL THEN
    RETURN 0;
  END IF;

  SELECT COUNT(*)
    INTO v_count
    FROM country
   WHERE UPPER(TRIM(country_code)) = UPPER(TRIM(p_country_code));

  RETURN CASE WHEN v_count > 0 THEN 1 ELSE 0 END;
EXCEPTION
  WHEN OTHERS THEN
    RAISE_APPLICATION_ERROR(-20090, 'Country validation failed: ' || SQLERRM);
END;
/
