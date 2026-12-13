/*
============================================================
Name        : SAYINZOGA Reine Esther KEZA
Student ID  : 20251SEN227
Group       : B
Project     : License Guard
Course      : INSY 8311 - Database Development with PL/SQL
Instructor  : Eric Maniraguha
Phase       : VII - Innovation (smart automation)
File        : innovation/scheduler_nightly_job.sql
Description : Wraps pkg_licence_guard.run_nightly_job in a parameterless
              procedure and schedules it with DBMS_SCHEDULER every night
              at 00:00. The database acts on its own: alerts are created,
              expired licences are marked EXPIRED, all changes audited.
Run as      : REINE_ADMIN connected to service b_20251sen227_reine_lguard_db
============================================================
*/

SET SERVEROUTPUT ON

-- 1) Parameterless wrapper (DBMS_SCHEDULER needs a callable block without OUT binds).
CREATE OR REPLACE PROCEDURE sp_nightly_lguard_job
IS
  v_alerts  PLS_INTEGER;
  v_expired PLS_INTEGER;
BEGIN
  pkg_licence_guard.run_nightly_job(v_alerts, v_expired);
  DBMS_OUTPUT.PUT_LINE('Nightly job: alerts created=' || v_alerts ||
                       ', licences expired=' || v_expired);
END sp_nightly_lguard_job;
/

-- 2) Scheduler job: nightly at 00:00 (FREQ=DAILY, BYHOUR=0).
BEGIN
  DBMS_SCHEDULER.DROP_JOB(job_name => 'NIGHTLY_LGUARD_JOB', force => TRUE);
  DBMS_SCHEDULER.CREATE_JOB(
    job_name        => 'NIGHTLY_LGUARD_JOB',
    job_type        => 'STORED_PROCEDURE',
    job_action      => 'SP_NIGHTLY_LGUARD_JOB',
    start_date      => SYSTIMESTAMP,
    repeat_interval => 'FREQ=DAILY; BYHOUR=0; BYMINUTE=0; BYSECOND=0;',
    enabled         => TRUE,
    comments        => 'LicenseGuard nightly expiry monitoring and alert generation (Phase VII innovation).'
  );
END;
/

-- 3) Evidence queries (screenshot these for innovation/screenshots/).
SELECT job_name, enabled, state, repeat_interval, TO_CHAR(start_date,'YYYY-MM-DD HH24:MI') AS starts
  FROM user_scheduler_jobs
 WHERE job_name = 'NIGHTLY_LGUARD_JOB';

-- Optional proof run without waiting for midnight (executes the same wrapper):
-- BEGIN DBMS_SCHEDULER.RUN_JOB('NIGHTLY_LGUARD_JOB', TRUE); END;
-- /

SELECT status, COUNT(*) AS alert_count
  FROM alert
 GROUP BY status
 ORDER BY status;
