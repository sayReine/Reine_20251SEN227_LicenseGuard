/*
============================================================
Name        : SAYINZOGA Reine Esther KEZA
Student ID  : 20251SEN227
Group       : B
Project     : License Guard
Course      : INSY 8311 - Database Development with PL/SQL
Instructor  : Eric Maniraguha
Phase       : V - PL/SQL Development
File        : 09_sp_publish_title.sql
Description : Publishes a title only when an active licence covers the country and date.
Run as      : REINE_ADMIN connected to service b_20251sen227_reine_lguard_db
============================================================
*/

CREATE OR REPLACE PROCEDURE sp_publish_title(
  p_title_id IN title.title_id%TYPE,
  p_country_code IN country.country_code%TYPE,
  p_publication_id OUT publication.publication_id%TYPE
)
IS
  v_count PLS_INTEGER;
  v_id publication.publication_id%TYPE;
  PROCEDURE log_blocked(p_message IN VARCHAR2) IS
    PRAGMA AUTONOMOUS_TRANSACTION;
    v_log_id audit_log.log_id%TYPE;
  BEGIN
    SELECT NVL(MAX(log_id), 0) + 1 INTO v_log_id FROM audit_log;
    INSERT INTO audit_log(log_id, db_user, action, table_name, record_id, old_value, new_value, logged_at)
    VALUES (v_log_id, USER, 'BLOCKED', 'PUBLICATION', p_title_id, NULL, p_message, SYSDATE);
    COMMIT;
  EXCEPTION WHEN OTHERS THEN ROLLBACK;
  END;
BEGIN
  p_publication_id := NULL;
  IF p_title_id IS NULL OR p_country_code IS NULL THEN
    RAISE_APPLICATION_ERROR(-20001, 'Title ID and country code are required.');
  END IF;

  SELECT COUNT(*) INTO v_count FROM title WHERE title_id = p_title_id;
  IF v_count = 0 THEN RAISE_APPLICATION_ERROR(-20005, 'Title does not exist.'); END IF;

  IF fn_is_valid_country(p_country_code) = 0 THEN
    RAISE_APPLICATION_ERROR(-20006, 'Country code does not exist.');
  END IF;

  SELECT COUNT(*) INTO v_count FROM publication
   WHERE title_id = p_title_id
     AND UPPER(country_code) = UPPER(TRIM(p_country_code))
     AND status = 'LIVE';
  IF v_count > 0 THEN RAISE_APPLICATION_ERROR(-20010, 'Title is already LIVE in this country.'); END IF;

  IF fn_is_licensed(p_title_id, p_country_code, SYSDATE) = 0 THEN
    log_blocked('No current licence covers country ' || UPPER(TRIM(p_country_code)));
    RAISE_APPLICATION_ERROR(-20009, 'Publication blocked: no valid licence covers this country today.');
  END IF;

  SELECT NVL(MAX(publication_id), 0) + 1 INTO v_id FROM publication;
  INSERT INTO publication(publication_id, title_id, country_code, publish_date, status)
  VALUES (v_id, p_title_id, UPPER(TRIM(p_country_code)), SYSDATE, 'LIVE');

  p_publication_id := v_id;
EXCEPTION
  WHEN OTHERS THEN
    IF SQLCODE BETWEEN -20999 AND -20000 THEN RAISE; END IF;
    RAISE_APPLICATION_ERROR(-20096, 'Publication failed: ' || SQLERRM);
END;
/
