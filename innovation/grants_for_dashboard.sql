/*
============================================================
Name        : SAYINZOGA Reine Esther KEZA
Student ID  : 20251SEN227
Group       : B
Project     : License Guard
Course      : INSY 8311 - Database Development with PL/SQL
Instructor  : Eric Maniraguha
Phase       : VII - Innovation
File        : innovation/grants_for_dashboard.sql
Description : Read-only grants so the Streamlit dashboard can query the
              reporting tables through the least-privilege viewer role.
              SELECT only - the innovation layer can never write.
Run as      : REINE_ADMIN connected to service b_20251sen227_reine_lguard_db
============================================================
*/

-- Extra read-only objects needed by innovation/dashboard.py.
-- role_lguard_viewer already has SELECT on title, country, licence,
-- publication and EXECUTE on fn_is_licensed / fn_days_remaining.
GRANT SELECT ON licence_territory TO role_lguard_viewer;
GRANT SELECT ON licensor           TO role_lguard_viewer;
GRANT SELECT ON alert              TO role_lguard_viewer;
GRANT SELECT ON renewal            TO role_lguard_viewer;
GRANT SELECT ON audit_log          TO role_lguard_viewer;
GRANT SELECT ON vw_licence_report         TO role_lguard_viewer;
GRANT SELECT ON vw_licence_status_summary TO role_lguard_viewer;
GRANT SELECT ON vw_expiring_licence      TO role_lguard_viewer;

-- Confirm what the dashboard account can and cannot do (screenshot this).
SELECT grantee, privilege, table_name
  FROM user_tab_privs
 WHERE grantee IN ('ROLE_LGUARD_VIEWER', 'LGUARD_VIEWER')
 ORDER BY grantee, table_name, privilege;

-- Proof that the viewer account cannot write (expected: ORA-01031 / ORA-00942):
--   CONNECT lguard_viewer/<set-the-password-interactively>
--   INSERT INTO reine_admin.licence ...   -> must fail
--   SELECT COUNT(*) FROM reine_admin.audit_log WHERE attempt_result='DENIED';  -> works
