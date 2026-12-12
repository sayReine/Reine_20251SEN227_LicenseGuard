/*
============================================================
Name        : SAYINZOGA Reine Esther KEZA
Student ID  : 20251SEN227
Group       : B
Project     : License Guard
Course      : INSY 8311 - Database Development with PL/SQL
Instructor  : Eric Maniraguha
Phase       : V - PL/SQL Development
File        : 06_fn_get_title_id.sql
Description : Looks up the internal title ID using the source dataset ID.
Run as      : REINE_ADMIN connected to service b_20251sen227_reine_lguard_db
============================================================
*/

CREATE OR REPLACE FUNCTION fn_get_title_id(
  p_source_show_id IN title.source_show_id%TYPE
) RETURN title.title_id%TYPE
IS
  v_title_id title.title_id%TYPE;
BEGIN
  IF p_source_show_id IS NULL OR TRIM(p_source_show_id) IS NULL THEN
    RAISE_APPLICATION_ERROR(-20001, 'Source show ID is required.');
  END IF;

  SELECT title_id INTO v_title_id
    FROM title
   WHERE UPPER(TRIM(source_show_id)) = UPPER(TRIM(p_source_show_id));

  RETURN v_title_id;
EXCEPTION
  WHEN NO_DATA_FOUND THEN
    RAISE_APPLICATION_ERROR(-20005, 'No title matches the supplied source show ID.');
  WHEN TOO_MANY_ROWS THEN
    RAISE_APPLICATION_ERROR(-20011, 'Source show ID is not unique.');
  WHEN OTHERS THEN
    IF SQLCODE BETWEEN -20999 AND -20000 THEN RAISE; END IF;
    RAISE_APPLICATION_ERROR(-20094, 'Title lookup failed: ' || SQLERRM);
END;
/
