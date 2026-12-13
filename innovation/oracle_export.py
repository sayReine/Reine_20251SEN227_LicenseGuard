"""
============================================================
Name        : SAYINZOGA Reine Esther KEZA
Student ID  : 20251SEN227
Group       : B
Project     : License Guard
Course      : INSY 8311 - Database Development with PL/SQL
Instructor  : Eric Maniraguha
Phase       : VII - Innovation
File        : innovation/oracle_export.py
Description : Exports the dashboard datasets from the live PDB
              b_20251sen227_reine_lguard_db into
              innovation/data/dashboard_data.json so the Streamlit
              dashboard can run in offline mode (same queries, same
              data, exported from the real database).
Run         : python innovation/oracle_export.py
Security    : Credentials come ONLY from environment variables:
              LG_DB_USER / LG_DB_PWD / LG_DB_HOST / LG_DB_PORT /
              LG_DB_SERVICE (see innovation/README.md).
============================================================
"""

import json
import os
from pathlib import Path

import oracledb  # thin mode: no Oracle client installation required
import pandas as pd

SCHEMA = os.environ.get("LG_DB_SCHEMA", "REINE_ADMIN")
OUT = Path(__file__).resolve().parent / "data" / "dashboard_data.json"
OUT.parent.mkdir(parents=True, exist_ok=True)

QUERIES = {
    "kpi": f"""
        SELECT (SELECT COUNT(*) FROM {SCHEMA}.title)                                          AS titles,
               (SELECT COUNT(*) FROM {SCHEMA}.licensor)                                       AS licensors,
               (SELECT COUNT(*) FROM {SCHEMA}.country)                                       AS countries,
               (SELECT COUNT(*) FROM {SCHEMA}.licence)                                       AS licences,
               (SELECT SUM(CASE WHEN status = 'ACTIVE'    THEN 1 ELSE 0 END)
                  FROM {SCHEMA}.licence)                                                      AS active_licences,
               (SELECT SUM(CASE WHEN status = 'EXPIRED'   THEN 1 ELSE 0 END)
                  FROM {SCHEMA}.licence)                                                      AS expired_licences,
               (SELECT SUM(CASE WHEN status = 'CANCELLED' THEN 1 ELSE 0 END)
                  FROM {SCHEMA}.licence)                                                      AS cancelled_licences,
               (SELECT ROUND(SUM(CASE WHEN status = 'ACTIVE' THEN fee ELSE 0 END), 2)
                  FROM {SCHEMA}.licence)                                                      AS active_portfolio_fee,
               (SELECT ROUND(AVG(fee), 2) FROM {SCHEMA}.licence)                             AS avg_fee
          FROM dual
    """,
    "expiry": f"""
        SELECT CASE WHEN d <= 30 THEN '0-30 days'
                    WHEN d <= 60 THEN '31-60 days'
                    WHEN d <= 90 THEN '61-90 days'
                    ELSE 'over 90 days' END AS horizon,
               COUNT(*) AS licences,
               SUM(fee) AS fee_at_risk
          FROM (SELECT l.fee,
                       TRUNC(l.end_date) - TRUNC(SYSDATE) AS d
                  FROM {SCHEMA}.licence l
                 WHERE l.status = 'ACTIVE')
         GROUP BY CASE WHEN d <= 30 THEN '0-30 days'
                       WHEN d <= 60 THEN '31-60 days'
                       WHEN d <= 90 THEN '61-90 days'
                       ELSE 'over 90 days' END
         ORDER BY 1
    """,
    "country_ranking": f"""
        SELECT lt.country_code,
               COUNT(DISTINCT l.title_id) AS licensed_titles,
               COUNT(*)                   AS active_licences
          FROM {SCHEMA}.licence_territory lt
          JOIN {SCHEMA}.licence l ON l.licence_id = lt.licence_id
         WHERE l.status = 'ACTIVE'
         GROUP BY lt.country_code
         ORDER BY licensed_titles DESC, lt.country_code
         FETCH FIRST 15 ROWS ONLY
    """,
    "costliest": f"""
        SELECT l.licence_id, t.title_name, lr.licensor_name,
               TO_CHAR(l.start_date,'YYYY-MM-DD') AS start_date,
               TO_CHAR(l.end_date,'YYYY-MM-DD')   AS end_date,
               l.fee,
               ROUND(l.fee / GREATEST(TRUNC(l.end_date) - TRUNC(l.start_date), 1), 2) AS fee_per_day
          FROM {SCHEMA}.licence l
          JOIN {SCHEMA}.title t     ON t.title_id     = l.title_id
          JOIN {SCHEMA}.licensor lr ON lr.licensor_id = l.licensor_id
         ORDER BY l.fee DESC
         FETCH FIRST 12 ROWS ONLY
    """,
    "alerts": f"SELECT status, COUNT(*) AS alerts FROM {SCHEMA}.alert GROUP BY status",
    "publications": f"SELECT status, COUNT(*) AS publications FROM {SCHEMA}.publication GROUP BY status",
    "coverage_check": f"""
        SELECT p.publication_id, p.title_id, p.country_code, p.status,
               {SCHEMA}.fn_is_licensed(p.title_id, p.country_code, TRUNC(SYSDATE)) AS still_licensed
          FROM {SCHEMA}.publication p
         WHERE p.status = 'LIVE'
         ORDER BY p.publication_id
         FETCH FIRST 12 ROWS ONLY
    """,
    "audit": f"""
        SELECT db_user, table_name, dml_operation, attempt_result, COUNT(*) AS attempts
          FROM {SCHEMA}.audit_log
         GROUP BY db_user, table_name, dml_operation, attempt_result
         ORDER BY attempts DESC
         FETCH FIRST 20 ROWS ONLY
    """,
    "denied_recent": f"""
        SELECT TO_CHAR(logged_at,'YYYY-MM-DD HH24:MI:SS') AS at_,
               db_user, table_name, dml_operation,
               SUBSTR(new_value, 1, 90) AS denial_reason
          FROM {SCHEMA}.audit_log
         WHERE attempt_result = 'DENIED'
         ORDER BY log_id DESC
         FETCH FIRST 15 ROWS ONLY
    """,
}


def main():
    if not os.environ.get("LG_DB_PWD"):
        raise SystemExit(
            "Set LG_DB_PWD (and optionally LG_DB_USER / LG_DB_HOST / LG_DB_PORT / "
            "LG_DB_SERVICE) before running. Never hard-code passwords."
        )
    conn = oracledb.connect(
        user=os.environ.get("LG_DB_USER", "lguard_viewer"),
        password=os.environ["LG_DB_PWD"],
        host=os.environ.get("LG_DB_HOST", "localhost"),
        port=int(os.environ.get("LG_DB_PORT", "1521")),
        service_name=os.environ.get("LG_DB_SERVICE", "b_20251sen227_reine_lguard_db"),
    )
    try:
        payload = {}
        for name, sql in QUERIES.items():
            df = pd.read_sql(sql, con=conn)
            payload[name] = (
                df.iloc[0].to_dict() if name == "kpi" else df.to_dict(orient="records")
            )
            print(f"exported {name}: {len(df)} row(s)")
        OUT.write_text(json.dumps(payload, indent=2, default=str), encoding="utf-8")
        print(f"Saved {OUT}")
    finally:
        conn.close()


if __name__ == "__main__":
    main()
