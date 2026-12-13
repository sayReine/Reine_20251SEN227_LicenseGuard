"""
============================================================
Name        : SAYINZOGA Reine Esther KEZA
Student ID  : 20251SEN227
Group       : B
Project     : License Guard
Course      : INSY 8311 - Database Development with PL/SQL
Instructor  : Eric Maniraguha
Phase       : VII - Innovation
File        : innovation/apply_grants.py
Description : Applies the same statements as innovation/grants_for_dashboard.sql
              through python-oracledb, so the Streamlit app's least-privilege
              account (lguard_viewer / role_lguard_viewer) can display data
              (SELECT grants) and call the audited procedures
              (EXECUTE on sp_publish_title and sp_safe_search_titles).
              The account still has no INSERT/UPDATE/DELETE privilege.
Run         : set LG_DB_* environment variables for REINE_ADMIN, then
              python innovation/apply_grants.py
Security    : Credentials come ONLY from environment variables
              (LG_DB_USER / LG_DB_PWD / LG_DB_HOST / LG_DB_PORT /
              LG_DB_SERVICE). Never hard-code passwords.
============================================================
"""

import os

import oracledb  # thin mode

GRANTS = [
    # ---- read-only SELECTs for the display layer ----
    "GRANT SELECT ON licence_territory TO role_lguard_viewer",
    "GRANT SELECT ON licensor TO role_lguard_viewer",
    "GRANT SELECT ON alert TO role_lguard_viewer",
    "GRANT SELECT ON renewal TO role_lguard_viewer",
    "GRANT SELECT ON audit_log TO role_lguard_viewer",
    "GRANT SELECT ON vw_licence_report TO role_lguard_viewer",
    "GRANT SELECT ON vw_licence_status_summary TO role_lguard_viewer",
    "GRANT SELECT ON vw_expiring_licence TO role_lguard_viewer",
    # ---- EXECUTE only: the app calls procedures, never raw DML ----
    "GRANT EXECUTE ON sp_publish_title TO role_lguard_viewer",
    "GRANT EXECUTE ON sp_safe_search_titles TO role_lguard_viewer",
]


def main():
    if not os.environ.get("LG_DB_PWD"):
        raise SystemExit(
            "Set LG_DB_USER / LG_DB_PWD (REINE_ADMIN) and the LG_DB_* connection "
            "variables before running. Never hard-code passwords."
        )
    conn = oracledb.connect(
        user=os.environ.get("LG_DB_USER", "reine_admin"),
        password=os.environ["LG_DB_PWD"],
        host=os.environ.get("LG_DB_HOST", "localhost"),
        port=int(os.environ.get("LG_DB_PORT", "1521")),
        service_name=os.environ.get(
            "LG_DB_SERVICE", "b_20251sen227_reine_lguard_db"
        ),
    )
    try:
        cur = conn.cursor()
        for stmt in GRANTS:
            cur.execute(stmt)
            print("applied:", stmt)
        conn.commit()
        cur.execute(
            """
            SELECT grantee, privilege, table_name
              FROM user_tab_privs
             WHERE grantee = 'ROLE_LGUARD_VIEWER'
             ORDER BY table_name, privilege
            """
        )
        print("\nViewer-role privileges now held:")
        for row in cur:
            print("  ", row)
    finally:
        conn.close()


if __name__ == "__main__":
    main()
