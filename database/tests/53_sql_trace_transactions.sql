/*
============================================================
Name        : SAYINZOGA Reine Esther KEZA
Student ID  : 20251SEN227
Group       : B
Project     : License Guard
Course      : INSY 8311 - Database Development with PL/SQL
Instructor  : Eric Maniraguha
Phase       : VI - Advanced Programming and Auditing
File        : 53_sql_trace_transactions.sql
Description : Traces Transaction A (bulk expiry alert job) and Transaction B (4-table join analytics + triggered weekend DML).
Run as      : REINE_ADMIN connected to service b_20251sen227_reine_lguard_db
============================================================
*/

SET SERVEROUTPUT ON SIZE UNLIMITED
SET DEFINE OFF

SHOW CON_NAME;

SELECT value AS trace_directory
  FROM v$diag_info
 WHERE name = 'Diag Trace';

-- TRANSACTION A: Nightly Expiry Alert Bulk Job (sp_generate_alerts)
ALTER SESSION SET TRACEFILE_IDENTIFIER = 'LGUARD_TX1_ALERTS';
ALTER SESSION SET EVENTS '10046 trace name context forever, level 12';

DECLARE
  v_alerts_created PLS_INTEGER;

  PROCEDURE run_sp_generate_alerts (p_days IN PLS_INTEGER, p_out OUT PLS_INTEGER) IS
    v_arg1_mode VARCHAR2(20);
    v_arg2_mode VARCHAR2(20);
    v_arg1_name VARCHAR2(128);
    v_arg2_name VARCHAR2(128);
    v_cnt_args  PLS_INTEGER := 0;
  BEGIN
    SELECT COUNT(*)
      INTO v_cnt_args
      FROM user_arguments
     WHERE object_name = 'SP_GENERATE_ALERTS'
       AND package_name IS NULL;

    IF v_cnt_args = 0 THEN
      -- 0-argument procedure
      EXECUTE IMMEDIATE 'BEGIN sp_generate_alerts; END;';
      p_out := 0;
    ELSIF v_cnt_args = 1 THEN
      SELECT argument_name, in_out
        INTO v_arg1_name, v_arg1_mode
        FROM user_arguments
       WHERE object_name = 'SP_GENERATE_ALERTS'
         AND package_name IS NULL
         AND position = 1;

      IF v_arg1_mode IN ('OUT', 'IN/OUT') THEN
        EXECUTE IMMEDIATE 'BEGIN sp_generate_alerts(:1); END;' USING OUT p_out;
      ELSE
        EXECUTE IMMEDIATE 'BEGIN sp_generate_alerts(:1); END;' USING IN p_days;
        p_out := 0;
      END IF;
    ELSE
      -- 2-argument procedure: determine which parameter is IN and which is OUT/IN-OUT
      SELECT argument_name, in_out
        INTO v_arg1_name, v_arg1_mode
        FROM user_arguments
       WHERE object_name = 'SP_GENERATE_ALERTS'
         AND package_name IS NULL
         AND position = 1;

      SELECT argument_name, in_out
        INTO v_arg2_name, v_arg2_mode
        FROM user_arguments
       WHERE object_name = 'SP_GENERATE_ALERTS'
         AND package_name IS NULL
         AND position = 2;

      IF v_arg1_mode = 'IN' AND v_arg2_mode IN ('OUT', 'IN/OUT') THEN
        EXECUTE IMMEDIATE 'BEGIN sp_generate_alerts(' || v_arg1_name || ' => :1, ' || v_arg2_name || ' => :2); END;'
          USING IN p_days, OUT p_out;
      ELSIF v_arg2_mode = 'IN' AND v_arg1_mode IN ('OUT', 'IN/OUT') THEN
        EXECUTE IMMEDIATE 'BEGIN sp_generate_alerts(' || v_arg2_name || ' => :1, ' || v_arg1_name || ' => :2); END;'
          USING IN p_days, OUT p_out;
      ELSE
        -- Fallback if both are IN or positional
        EXECUTE IMMEDIATE 'BEGIN sp_generate_alerts(:1, :2); END;' USING IN p_days, OUT p_out;
      END IF;
    END IF;
  END run_sp_generate_alerts;
BEGIN
  run_sp_generate_alerts(90, v_alerts_created);
  DBMS_OUTPUT.PUT_LINE('TX1 Alerts Created: ' || NVL(v_alerts_created, 0));
  ROLLBACK;
END;
/

ALTER SESSION SET EVENTS '10046 trace name context off';

-- TRANSACTION B: 4-Table Portfolio Analytics + Triggered Weekend DML
ALTER SESSION SET TRACEFILE_IDENTIFIER = 'LGUARD_TX2_DML_ANALYTICS';
ALTER SESSION SET EVENTS '10046 trace name context forever, level 12';

DECLARE
  v_total_fee NUMBER := 0;
  v_title_id  title.title_id%TYPE;
  v_lic_id    licensor.licensor_id%TYPE;
BEGIN
  SELECT NVL(SUM(l.fee), 0)
    INTO v_total_fee
    FROM licence l
    JOIN title t ON t.title_id = l.title_id
    JOIN licensor lr ON lr.licensor_id = l.licensor_id
    JOIN licence_territory lt ON lt.licence_id = l.licence_id
   WHERE l.status = 'ACTIVE';

  pkg_audit_ctx.set_simulated_date(DATE '2026-12-12');
  SELECT MIN(title_id) INTO v_title_id FROM title WHERE title_id NOT IN (SELECT title_id FROM licence);
  SELECT MIN(licensor_id) INTO v_lic_id FROM licensor;

  INSERT INTO licence(licence_id, title_id, licensor_id, start_date, end_date, fee, status)
  VALUES (999992, v_title_id, v_lic_id, DATE '2026-12-12', DATE '2027-06-12', 2500, 'ACTIVE');

  INSERT INTO licence_territory(licence_id, country_code) VALUES (999992, 'RW');

  DELETE FROM licence_territory WHERE licence_id = 999992;
  DELETE FROM licence WHERE licence_id = 999992;
  COMMIT;

  pkg_audit_ctx.clear_simulated_date;
  DBMS_OUTPUT.PUT_LINE('TX2 Total Active Portfolio Fee: ' || v_total_fee);
END;
/

ALTER SESSION SET EVENTS '10046 trace name context off';

SELECT value AS latest_session_trace_file
  FROM v$diag_info
 WHERE name = 'Default Trace File';