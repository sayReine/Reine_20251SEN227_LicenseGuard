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
Description : Grants for the Streamlit innovation layer.
              (1) Read-only SELECTs so the dashboard can display data
              through the least-privilege viewer role, and
              (2) EXECUTE only on the audited PL/SQL procedures the app
              calls (sp_publish_title for publishing, sp_safe_search_titles
              for the search box). The app can never write tables
              directly: all writes happen inside definer-rights
              procedures, and the Phase VI triggers still deny
              weekday/holiday/unlicensed attempts.
Run as      : REINE_ADMIN connected to service b_20251sen227_reine_lguard_db
============================================================
*/

-- ---------- (1) Read-only SELECTs for the display layer ----------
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

-- ---------- (2) EXECUTE only: the app calls procedures, never raw DML ----------
GRANT EXECUTE ON sp_publish_title     TO role_lguard_viewer;
GRANT EXECUTE ON sp_safe_search_titles TO role_lguard_viewer;

-- Confirm what the dashboard account can and cannot do (screenshot this).
SELECT grantee, privilege, table_name
  FROM user_tab_privs
 WHERE grantee IN ('ROLE_LGUARD_VIEWER', 'LGUARD_VIEWER')
 ORDER BY grantee, table_name, privilege;

-- Proof that the viewer account cannot write tables directly:
--   CONNECT lguard_viewer/<set-the-password-interactively>
--   INSERT INTO reine_admin.licence ...                    -> must fail (no privilege)
--   EXEC reine_admin.sp_publish_title(1,'RW',:b1)         -> allowed (procedure, audited)
--   On a weekday/holiday the same call raises ORA-20102/-20104 and the
--   DENIED attempt still appears in reine_admin.audit_log.
