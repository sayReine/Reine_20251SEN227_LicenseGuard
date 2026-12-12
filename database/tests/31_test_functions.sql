
/*
============================================================
Name        : SAYINZOGA Reine Esther KEZA
Student ID  : 20251SEN227
Group       : B
Project     : License Guard
Course      : INSY 8311 - Database Development with PL/SQL
Instructor  : Eric Maniraguha
Phase       : V - PL/SQL Development
File        : 31_test_functions.sql

Description :
Tests the five PL/SQL functions using normal, edge-case
and invalid inputs.

Temporary test data:
- Creates a test licensor if LICENSOR is empty.
- Creates temporary licences when needed.
- Removes transactional test data using ROLLBACK.

Run as      : REINE_ADMIN
============================================================
*/

SET SERVEROUTPUT ON SIZE UNLIMITED
SET DEFINE OFF
SET LINESIZE 200

SHOW CON_NAME;

SELECT SYS_CONTEXT('USERENV','CON_NAME') AS pdb,
       USER AS connected_user,
       SYSDATE AS run_time
FROM dual;

DECLARE

  ----------------------------------------------------------------
  -- 1. VARIABLES
  ----------------------------------------------------------------

  v_pass    PLS_INTEGER := 0;
  v_fail    PLS_INTEGER := 0;
  v_code    NUMBER;

  v_lic     licence.licence_id%TYPE;
  v_title   licence.title_id%TYPE;
  v_country licence_territory.country_code%TYPE;
  v_other   country.country_code%TYPE;

  v_start   DATE;
  v_end     DATE;
  v_fee     licence.fee%TYPE;

  v_n       NUMBER;
  v_new_id  licence.licence_id%TYPE;

  v_t1      title.title_id%TYPE;
  v_lr      licensor.licensor_id%TYPE;

  v_count   NUMBER;

  ----------------------------------------------------------------
  -- 2. TEST COMPARISON PROCEDURE
  ----------------------------------------------------------------

  PROCEDURE check_eq (
    p_id       VARCHAR2,
    p_desc     VARCHAR2,
    p_expected VARCHAR2,
    p_actual   VARCHAR2
  ) IS
  BEGIN

    IF p_expected = p_actual
       OR (p_expected IS NULL AND p_actual IS NULL)
    THEN

      v_pass := v_pass + 1;

      DBMS_OUTPUT.PUT_LINE(
        'PASS | ' || RPAD(p_id, 6) ||
        ' | ' || p_desc ||
        ' | expected=' || p_expected ||
        ' | actual=' || p_actual
      );

    ELSE

      v_fail := v_fail + 1;

      DBMS_OUTPUT.PUT_LINE(
        'FAIL | ' || RPAD(p_id, 6) ||
        ' | ' || p_desc ||
        ' | expected=' || p_expected ||
        ' | actual=' || p_actual
      );

    END IF;

  END check_eq;

BEGIN

  ----------------------------------------------------------------
  -- 3. CHECK REQUIRED TEST DATA
  ----------------------------------------------------------------

  DBMS_OUTPUT.PUT_LINE('====================================');
  DBMS_OUTPUT.PUT_LINE('LICENSE GUARD - FUNCTION TESTS');
  DBMS_OUTPUT.PUT_LINE('====================================');

  -- Confirm Rwanda exists
  IF fn_is_valid_country('RW') <> 1 THEN
    RAISE_APPLICATION_ERROR(
      -20020,
      'Test setup failed: country RW does not exist.'
    );
  END IF;

  -- Find an existing licensor
  SELECT MIN(licensor_id)
  INTO v_lr
  FROM licensor;

  -- If no licensor exists, create a temporary one
  IF v_lr IS NULL THEN

    DBMS_OUTPUT.PUT_LINE(
      'INFO: LICENSOR is empty. Creating temporary test licensor.'
    );

    INSERT INTO licensor (
      licensor_name,
      country_code
    )
    VALUES (
      'LICENSE GUARD TEST LICENSOR',
      'RW'
    )
    RETURNING licensor_id INTO v_lr;

  END IF;

  IF v_lr IS NULL THEN
    RAISE_APPLICATION_ERROR(
      -20021,
      'Test setup failed: no licensor ID available.'
    );
  END IF;

  -- Check that there are enough titles
  SELECT COUNT(*)
  INTO v_count
  FROM title
  WHERE title_id NOT IN (
    SELECT title_id FROM licence
  );

  IF v_count < 2 THEN
    RAISE_APPLICATION_ERROR(
      -20022,
      'Test setup failed: at least two unlicensed titles required.'
    );
  END IF;

  ----------------------------------------------------------------
  -- 4. FIND AN ACTIVE LICENCE
  ----------------------------------------------------------------

  BEGIN

    SELECT l.licence_id,
           l.title_id,
           lt.country_code,
           l.start_date,
           l.end_date,
           l.fee

    INTO   v_lic,
           v_title,
           v_country,
           v_start,
           v_end,
           v_fee

    FROM licence l

    JOIN licence_territory lt
      ON lt.licence_id = l.licence_id

    WHERE l.status = 'ACTIVE'

      AND TRUNC(SYSDATE)
          BETWEEN TRUNC(l.start_date)
          AND TRUNC(l.end_date)

    FETCH FIRST 1 ROW ONLY;

  EXCEPTION

    WHEN NO_DATA_FOUND THEN

      DBMS_OUTPUT.PUT_LINE(
        'INFO: No active licence found. Creating temporary licence.'
      );

      -- Select an unlicensed title
      SELECT MIN(title_id)
      INTO v_t1
      FROM title
      WHERE title_id NOT IN (
        SELECT title_id FROM licence
      );

      -- Create a temporary licence valid today
      sp_add_licence(
        v_t1,
        v_lr,
        TRUNC(SYSDATE) - 10,
        TRUNC(SYSDATE) + 30,
        1000,
        'RW',
        v_new_id
      );

      -- Retrieve the created licence
      SELECT l.licence_id,
             l.title_id,
             lt.country_code,
             l.start_date,
             l.end_date,
             l.fee

      INTO   v_lic,
             v_title,
             v_country,
             v_start,
             v_end,
             v_fee

      FROM licence l

      JOIN licence_territory lt
        ON lt.licence_id = l.licence_id

      WHERE l.licence_id = v_new_id;

  END;

  -- Find a country not covered by this licence
  SELECT MIN(country_code)
  INTO v_other
  FROM country
  WHERE country_code NOT IN (
    SELECT country_code
    FROM licence_territory
    WHERE licence_id = v_lic
  );

  IF v_other IS NULL THEN
    v_other := 'XX';
  END IF;

  ----------------------------------------------------------------
  -- 5. TEST FN_IS_LICENSED
  ----------------------------------------------------------------

  DBMS_OUTPUT.PUT_LINE(' ');
  DBMS_OUTPUT.PUT_LINE('--- fn_is_licensed ---');

  check_eq(
    'F-01',
    'NORMAL: licensed today',
    '1',
    TO_CHAR(fn_is_licensed(v_title, v_country, SYSDATE))
  );

  check_eq(
    'F-02',
    'EDGE: on the start date',
    '1',
    TO_CHAR(fn_is_licensed(v_title, v_country, v_start))
  );

  check_eq(
    'F-03',
    'EDGE: on the end date',
    '1',
    TO_CHAR(fn_is_licensed(v_title, v_country, v_end))
  );

  check_eq(
    'F-04',
    'EDGE: day after expiry',
    '0',
    TO_CHAR(fn_is_licensed(v_title, v_country, v_end + 1))
  );

  check_eq(
    'F-05',
    'EDGE: day before start',
    '0',
    TO_CHAR(fn_is_licensed(v_title, v_country, v_start - 1))
  );

  check_eq(
    'F-06',
    'NORMAL: country not covered',
    '0',
    TO_CHAR(fn_is_licensed(v_title, v_other, SYSDATE))
  );

  check_eq(
    'F-07',
    'NORMAL: lowercase country code',
    '1',
    TO_CHAR(fn_is_licensed(v_title, LOWER(v_country), SYSDATE))
  );

  BEGIN
    v_n := fn_is_licensed(NULL, v_country, SYSDATE);
    v_code := 0;
  EXCEPTION
    WHEN OTHERS THEN
      v_code := SQLCODE;
  END;

  check_eq(
    'F-08',
    'INVALID: NULL title',
    '-20001',
    TO_CHAR(v_code)
  );

  ----------------------------------------------------------------
  -- 6. TEST FN_IS_VALID_COUNTRY
  ----------------------------------------------------------------

  DBMS_OUTPUT.PUT_LINE(' ');
  DBMS_OUTPUT.PUT_LINE('--- fn_is_valid_country ---');

  check_eq(
    'F-09',
    'NORMAL: RW exists',
    '1',
    TO_CHAR(fn_is_valid_country('RW'))
  );

  check_eq(
    'F-10',
    'EDGE: lowercase and spaces',
    '1',
    TO_CHAR(fn_is_valid_country(' rw '))
  );

  check_eq(
    'F-11',
    'INVALID: unknown country XX',
    '0',
    TO_CHAR(fn_is_valid_country('XX'))
  );

  check_eq(
    'F-12',
    'INVALID: NULL country',
    '0',
    TO_CHAR(fn_is_valid_country(NULL))
  );

  ----------------------------------------------------------------
  -- 7. TEST FN_DAYS_REMAINING
  ----------------------------------------------------------------

  DBMS_OUTPUT.PUT_LINE(' ');
  DBMS_OUTPUT.PUT_LINE('--- fn_days_remaining ---');

  check_eq(
    'F-13',
    'NORMAL: days until expiry',
    TO_CHAR(TRUNC(v_end) - TRUNC(SYSDATE)),
    TO_CHAR(fn_days_remaining(v_lic))
  );

  BEGIN
    v_n := fn_days_remaining(0);
    v_code := 0;
  EXCEPTION
    WHEN OTHERS THEN
      v_code := SQLCODE;
  END;

  check_eq(
    'F-14',
    'INVALID: unknown licence',
    '-20003',
    TO_CHAR(v_code)
  );

  BEGIN
    v_n := fn_days_remaining(NULL);
    v_code := 0;
  EXCEPTION
    WHEN OTHERS THEN
      v_code := SQLCODE;
  END;

  check_eq(
    'F-15',
    'INVALID: NULL licence',
    '-20001',
    TO_CHAR(v_code)
  );

  -- Create a second temporary licence ending today
  SELECT MIN(title_id)
  INTO v_t1
  FROM title
  WHERE title_id NOT IN (
    SELECT title_id FROM licence
  );

  sp_add_licence(
    v_t1,
    v_lr,
    TRUNC(SYSDATE) - 10,
    TRUNC(SYSDATE),
    1000,
    'RW',
    v_new_id
  );

  check_eq(
    'F-16',
    'EDGE: licence ending today = 0 days',
    '0',
    TO_CHAR(fn_days_remaining(v_new_id))
  );

  ----------------------------------------------------------------
  -- 8. TEST FN_LICENCE_DAILY_COST
  ----------------------------------------------------------------

  DBMS_OUTPUT.PUT_LINE(' ');
  DBMS_OUTPUT.PUT_LINE('--- fn_licence_daily_cost ---');

  check_eq(
    'F-17',
    'NORMAL: fee divided by licence days',
    TO_CHAR(ROUND(v_fee / (TRUNC(v_end) - TRUNC(v_start)), 2)),
    TO_CHAR(fn_licence_daily_cost(v_lic))
  );

  check_eq(
    'F-18',
    'EDGE: 1000 over 10 days = 100',
    '100',
    TO_CHAR(fn_licence_daily_cost(v_new_id))
  );

  BEGIN
    v_n := fn_licence_daily_cost(0);
    v_code := 0;
  EXCEPTION
    WHEN OTHERS THEN
      v_code := SQLCODE;
  END;

  check_eq(
    'F-19',
    'INVALID: unknown licence',
    '-20003',
    TO_CHAR(v_code)
  );

  ----------------------------------------------------------------
  -- 9. TEST FN_GET_TITLE_ID
  ----------------------------------------------------------------

  DBMS_OUTPUT.PUT_LINE(' ');
  DBMS_OUTPUT.PUT_LINE('--- fn_get_title_id ---');

  SELECT title_id
  INTO v_n
  FROM title
  WHERE source_show_id = 's13';

  check_eq(
    'F-20',
    'NORMAL: s13 (Je Suis Karl)',
    TO_CHAR(v_n),
    TO_CHAR(fn_get_title_id('s13'))
  );

  check_eq(
    'F-21',
    'EDGE: spaces around show ID',
    TO_CHAR(v_n),
    TO_CHAR(fn_get_title_id('  s13 '))
  );

  BEGIN
    v_n := fn_get_title_id('s0');
    v_code := 0;
  EXCEPTION
    WHEN OTHERS THEN
      v_code := SQLCODE;
  END;

  check_eq(
    'F-22',
    'INVALID: unknown show ID',
    '-20005',
    TO_CHAR(v_code)
  );

  BEGIN
    v_n := fn_get_title_id(NULL);
    v_code := 0;
  EXCEPTION
    WHEN OTHERS THEN
      v_code := SQLCODE;
  END;

  check_eq(
    'F-23',
    'INVALID: NULL show ID',
    '-20001',
    TO_CHAR(v_code)
  );

  ----------------------------------------------------------------
  -- 10. FINAL SUMMARY
  ----------------------------------------------------------------

  DBMS_OUTPUT.PUT_LINE(' ');
  DBMS_OUTPUT.PUT_LINE('====================================');

  DBMS_OUTPUT.PUT_LINE(
    'SUMMARY | passed=' || v_pass ||
    ' | failed=' || v_fail
  );

  DBMS_OUTPUT.PUT_LINE('====================================');

  -- Remove temporary test records
  ROLLBACK;

  DBMS_OUTPUT.PUT_LINE(
    'INFO: Temporary test data rolled back.'
  );

END;
/
