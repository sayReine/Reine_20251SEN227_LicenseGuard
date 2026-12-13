/*
============================================================
Name        : SAYINZOGA Reine Esther KEZA
Student ID  : 20251SEN227
Group       : B
Project     : License Guard
Course      : INSY 8311 - Database Development with PL/SQL
Instructor  : Eric Maniraguha
Phase       : VI - Advanced Programming and Auditing
File        : audit_log_queries.sql
Description : Audit log compliance queries showing ALLOWED vs DENIED attempts across LicenseGuard tables.
Run as      : REINE_ADMIN connected to service b_20251sen227_reine_lguard_db
============================================================
*/

SET LINESIZE 200
SET PAGESIZE 100

SHOW CON_NAME;

-- 1. Recent DML audit entries (ALLOWED vs DENIED)
SELECT log_id,
       db_user,
       table_name,
       dml_operation,
       attempt_result,
       record_id,
       SUBSTR(new_value, 1, 75) AS details,
       TO_CHAR(logged_at, 'YYYY-MM-DD HH24:MI:SS') AS event_time
  FROM audit_log
 ORDER BY log_id DESC
 FETCH FIRST 25 ROWS ONLY;

-- 2. Audit summary grouped by user, table, operation, and outcome
SELECT db_user,
       table_name,
       dml_operation,
       attempt_result,
       COUNT(*) AS total_attempts
  FROM audit_log
 WHERE dml_operation IS NOT NULL
 GROUP BY db_user, table_name, dml_operation, attempt_result
 ORDER BY table_name, dml_operation, attempt_result;

-- 3. Denied DML and security violations only
SELECT log_id,
       db_user,
       table_name,
       dml_operation,
       new_value AS denial_reason,
       TO_CHAR(logged_at, 'YYYY-MM-DD HH24:MI:SS') AS attempt_timestamp
  FROM audit_log
 WHERE attempt_result = 'DENIED'
    OR action LIKE '%BLOCKED%'
 ORDER BY log_id DESC;

-- 4. Public holidays registered in HOLIDAYS
SELECT holiday_id,
       TO_CHAR(holiday_date, 'YYYY-MM-DD (Dy)') AS holiday_date,
       holiday_name,
       country_code,
       is_recurring
  FROM holidays
 ORDER BY holiday_date;
