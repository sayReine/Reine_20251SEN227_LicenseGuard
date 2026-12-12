/*
============================================================
Name        : SAYINZOGA Reine Esther KEZA
Student ID  : 20251SEN227
Group       : B
Project     : License Guard
Course      : INSY 8311 - Database Development with PL/SQL
Instructor  : Eric Maniraguha
Phase       : V - PL/SQL Development
File        : 10_sp_cancel_licence.sql
Description : Cancels a licence, removes its LIVE publications and closes open alerts.
Run as      : REINE_ADMIN connected to service b_20251sen227_reine_lguard_db
============================================================
*/

CREATE OR REPLACE PROCEDURE sp_cancel_licence(
  p_licence_id IN licence.licence_id%TYPE,
  p_reason IN VARCHAR2,
  p_unpublished_count OUT PLS_INTEGER
)
IS
  v_status licence.status%TYPE;
BEGIN
  p_unpublished_count := 0;
  IF p_licence_id IS NULL THEN
    RAISE_APPLICATION_ERROR(-20001, 'Licence ID is required.');
  END IF;

  SELECT status INTO v_status
    FROM licence WHERE licence_id = p_licence_id
    FOR UPDATE;

  IF v_status = 'CANCELLED' THEN
    RAISE_APPLICATION_ERROR(-20004, 'Licence is already cancelled.');
  END IF;

  UPDATE publication
     SET status = 'UNPUBLISHED'
   WHERE title_id = (SELECT title_id FROM licence WHERE licence_id = p_licence_id)
     AND country_code IN (SELECT country_code FROM licence_territory WHERE licence_id = p_licence_id)
     AND status = 'LIVE';

  p_unpublished_count := SQL%ROWCOUNT;

  UPDATE licence SET status = 'CANCELLED'
   WHERE licence_id = p_licence_id;

  UPDATE alert SET status = 'CLOSED'
   WHERE licence_id = p_licence_id AND status = 'OPEN';

EXCEPTION
  WHEN NO_DATA_FOUND THEN
    RAISE_APPLICATION_ERROR(-20003, 'Licence was not found.');
  WHEN OTHERS THEN
    IF SQLCODE BETWEEN -20999 AND -20000 THEN RAISE; END IF;
    RAISE_APPLICATION_ERROR(-20097, 'Licence cancellation failed: ' || SQLERRM);
END;
/
