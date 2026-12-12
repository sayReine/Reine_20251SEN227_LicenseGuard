/*
============================================================
Name        : SAYINZOGA Reine Esther KEZA
Student ID  : 20251SEN227
Group       : B
Project     : License Guard
Course      : INSY 8311 - Database Development with PL/SQL
Instructor  : Eric Maniraguha
Phase       : V - PL/SQL Development
File        : 07_sp_add_licence.sql
Description : Creates a licence and all its country-territory rows atomically.
Run as      : REINE_ADMIN connected to service b_20251sen227_reine_lguard_db
============================================================
*/

CREATE OR REPLACE PROCEDURE sp_add_licence(
  p_title_id    IN  licence.title_id%TYPE,
  p_licensor_id IN  licence.licensor_id%TYPE,
  p_start_date  IN  licence.start_date%TYPE,
  p_end_date    IN  licence.end_date%TYPE,
  p_fee         IN  licence.fee%TYPE,
  p_countries   IN  VARCHAR2,
  p_licence_id  OUT licence.licence_id%TYPE
)
IS
  v_count       PLS_INTEGER;
  v_country     country.country_code%TYPE;
  v_token       VARCHAR2(30);
  v_pos         PLS_INTEGER := 1;
  v_max_id      licence.licence_id%TYPE;
  v_seen        VARCHAR2(4000) := ',';
  v_inserted    PLS_INTEGER := 0;
BEGIN
  p_licence_id := NULL;
  SAVEPOINT sp_add_licence_start;

  IF p_title_id IS NULL OR p_licensor_id IS NULL OR p_start_date IS NULL
     OR p_end_date IS NULL OR p_fee IS NULL THEN
    RAISE_APPLICATION_ERROR(-20001, 'Title, licensor, dates and fee are required.');
  END IF;
  IF TRUNC(p_end_date) <= TRUNC(p_start_date) THEN
    RAISE_APPLICATION_ERROR(-20002, 'Licence end date must be after start date.');
  END IF;
  IF p_fee < 0 THEN
    RAISE_APPLICATION_ERROR(-20001, 'Licence fee cannot be negative.');
  END IF;
  SELECT COUNT(*) INTO v_count FROM title WHERE title_id = p_title_id;
  IF v_count = 0 THEN RAISE_APPLICATION_ERROR(-20005, 'Title does not exist.'); END IF;
  SELECT COUNT(*) INTO v_count FROM licensor WHERE licensor_id = p_licensor_id;
  IF v_count = 0 THEN RAISE_APPLICATION_ERROR(-20007, 'Licensor does not exist.'); END IF;

  SELECT COUNT(*) INTO v_count
    FROM licence
   WHERE title_id = p_title_id
     AND licensor_id = p_licensor_id
     AND TRUNC(start_date) = TRUNC(p_start_date);
  IF v_count > 0 THEN
    RAISE_APPLICATION_ERROR(-20011, 'A licence already exists for this title, licensor and start date.');
  END IF;

  IF p_countries IS NULL OR REGEXP_REPLACE(p_countries, '[,[:space:]]', '') IS NULL THEN
    RAISE_APPLICATION_ERROR(-20008, 'At least one country must be supplied.');
  END IF;

  SELECT NVL(MAX(licence_id), 0) + 1 INTO v_max_id FROM licence;
  INSERT INTO licence(licence_id, title_id, licensor_id, start_date, end_date, fee, status)
  VALUES (v_max_id, p_title_id, p_licensor_id, TRUNC(p_start_date), TRUNC(p_end_date), p_fee, 'ACTIVE');

  LOOP
    v_token := TRIM(REGEXP_SUBSTR(p_countries, '[^,]+', 1, v_pos));
    EXIT WHEN v_token IS NULL;
    v_country := UPPER(v_token);

    IF fn_is_valid_country(v_country) = 0 THEN
      RAISE_APPLICATION_ERROR(-20006, 'Unknown country code: ' || v_country);
    END IF;

    IF INSTR(v_seen, ',' || v_country || ',') = 0 THEN
      INSERT INTO licence_territory(licence_id, country_code)
      VALUES (v_max_id, v_country);
      v_seen := v_seen || v_country || ',';
      v_inserted := v_inserted + 1;
    END IF;
    v_pos := v_pos + 1;
  END LOOP;

  IF v_inserted = 0 THEN
    RAISE_APPLICATION_ERROR(-20008, 'At least one valid country must be supplied.');
  END IF;

  p_licence_id := v_max_id;
EXCEPTION
  WHEN OTHERS THEN
    ROLLBACK TO sp_add_licence_start;
    p_licence_id := NULL;
    RAISE;
END;
/
