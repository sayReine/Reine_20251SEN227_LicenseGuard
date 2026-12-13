/*
============================================================
Name        : SAYINZOGA Reine Esther KEZA
Student ID  : 20251SEN227
Group       : B
Project     : License Guard
Course      : INSY 8311 - Database Development with PL/SQL
Instructor  : Eric Maniraguha
Phase       : VI - Advanced Programming and Auditing
File        : 06_security_roles_and_sqli.sql
Description : Least-privilege RBAC roles/users and SQL-injection-hardened search procedure for LicenseGuard.
Run as      : REINE_ADMIN connected to service b_20251sen227_reine_lguard_db
============================================================
*/

SET DEFINE OFF

DECLARE
  PROCEDURE exec_ignore(p_sql IN VARCHAR2) IS
  BEGIN
    EXECUTE IMMEDIATE p_sql;
  EXCEPTION
    WHEN OTHERS THEN NULL;
  END;
BEGIN
  exec_ignore('CREATE ROLE role_lguard_viewer');
  exec_ignore('CREATE ROLE role_lguard_operator');
  -- Placeholder passwords: replace interactively before running (SET DEFINE ON
  -- prompts for &viewer_pwd / &operator_pwd). Never commit real credentials.
  exec_ignore('CREATE USER lguard_viewer IDENTIFIED BY "CHANGE_ME_VIEWER_PWD_INTERACTIVELY" DEFAULT TABLESPACE users QUOTA 0M ON users');
  exec_ignore('CREATE USER lguard_operator IDENTIFIED BY "CHANGE_ME_OPERATOR_PWD_INTERACTIVELY" DEFAULT TABLESPACE users QUOTA 10M ON users');
END;
/

GRANT CREATE SESSION TO role_lguard_viewer;
GRANT SELECT ON title TO role_lguard_viewer;
GRANT SELECT ON country TO role_lguard_viewer;
GRANT SELECT ON licence TO role_lguard_viewer;
GRANT SELECT ON publication TO role_lguard_viewer;
GRANT EXECUTE ON fn_is_licensed TO role_lguard_viewer;
GRANT EXECUTE ON fn_days_remaining TO role_lguard_viewer;

GRANT CREATE SESSION TO role_lguard_operator;
GRANT SELECT, INSERT, UPDATE ON licence TO role_lguard_operator;
GRANT SELECT, INSERT, UPDATE ON licence_territory TO role_lguard_operator;
GRANT SELECT, INSERT, UPDATE ON publication TO role_lguard_operator;
GRANT SELECT ON title TO role_lguard_operator;
GRANT SELECT ON licensor TO role_lguard_operator;
GRANT SELECT ON country TO role_lguard_operator;
GRANT SELECT ON holidays TO role_lguard_operator;
GRANT EXECUTE ON pkg_licence_guard TO role_lguard_operator;
GRANT EXECUTE ON sp_add_licence TO role_lguard_operator;
GRANT EXECUTE ON sp_publish_title TO role_lguard_operator;

GRANT role_lguard_viewer TO lguard_viewer;
GRANT role_lguard_operator TO lguard_operator;

CREATE OR REPLACE PROCEDURE sp_safe_search_titles(
  p_title_keyword IN  VARCHAR2,
  p_country_code  IN  VARCHAR2,
  p_result_cursor OUT SYS_REFCURSOR
)
IS
  v_clean_country VARCHAR2(10);
  v_clean_keyword VARCHAR2(100);
BEGIN
  IF p_country_code IS NOT NULL AND NOT REGEXP_LIKE(TRIM(p_country_code), '^[A-Za-z]{2,3}$') THEN
    pkg_audit_ctx.log_dml_attempt('TITLE', 'SELECT_SEARCH', NULL, 'DENIED', NULL,
      'Suspected SQLi payload in country_code: ' || SUBSTR(p_country_code, 1, 100));
    RAISE_APPLICATION_ERROR(-20120, 'Security Alert: Invalid country code format rejected.');
  END IF;

  IF p_title_keyword IS NOT NULL AND REGEXP_LIKE(p_title_keyword, '(--|;|''|"|/\*|\*/| UNION | DROP | OR \s+1=1)', 'i') THEN
    pkg_audit_ctx.log_dml_attempt('TITLE', 'SELECT_SEARCH', NULL, 'DENIED', NULL,
      'Suspected SQLi payload in title_keyword: ' || SUBSTR(p_title_keyword, 1, 100));
    RAISE_APPLICATION_ERROR(-20121, 'Security Alert: Malicious SQL pattern detected and blocked.');
  END IF;

  v_clean_country := UPPER(TRIM(p_country_code));
  v_clean_keyword := '%' || UPPER(TRIM(NVL(p_title_keyword, ''))) || '%';

  OPEN p_result_cursor FOR
    'SELECT t.title_id, t.source_show_id, t.title_name, l.licence_id, l.status
       FROM title t
       LEFT JOIN licence l ON l.title_id = t.title_id
       LEFT JOIN licence_territory lt ON lt.licence_id = l.licence_id
      WHERE UPPER(t.title_name) LIKE :1
        AND (:2 IS NULL OR lt.country_code = :3)
      FETCH FIRST 20 ROWS ONLY'
    USING v_clean_keyword, v_clean_country, v_clean_country;
END sp_safe_search_titles;
/
