"""
============================================================
Name        : SAYINZOGA Reine Esther KEZA
Student ID  : 20251SEN227
Group       : B
Project     : License Guard
Course      : INSY 8311 - Database Development with PL/SQL
Instructor  : Eric Maniraguha
Phase       : VII - Innovation
File        : innovation/dashboard.py
Description : LicenseGuard innovation layer - Streamlit interface over the
              Oracle PDB b_20251sen227_reine_lguard_db.

              Innovation = smart automation + an interactive app:
                * DBMS_SCHEDULER job NIGHTLY_LGUARD_JOB runs
                  pkg_licence_guard.run_nightly_job every night
                  (expiry alerts + licence expiry, audited).
                * This Streamlit app DISPLAYS the data (read-only
                  SELECTs) and, for the one write users need, CALLS the
                  PL/SQL procedure sp_publish_title. All licensing rules
                  stay in PL/SQL: the publish call goes through the
                  procedure and the Phase VI triggers, so a weekday,
                  holiday or unlicensed-country attempt is denied with
                  the database's own message and audited in AUDIT_LOG.
                  The app itself has no INSERT/UPDATE/DELETE privilege.

Run         : streamlit run innovation/dashboard.py
Security    : Credentials come ONLY from environment variables.
                 LG_DB_USER    (default lguard_viewer)
                 LG_DB_PWD     (required for live mode)
                 LG_DB_HOST    (default localhost)
                 LG_DB_PORT    (default 1521)
                 LG_DB_SERVICE (default b_20251sen227_reine_lguard_db)
              Offline fallback reads innovation/data/dashboard_data.json
              exported by innovation/oracle_export.py from the same PDB.
============================================================
"""

import json
import os
from pathlib import Path

import pandas as pd
import streamlit as st

SCHEMA = os.environ.get("LG_DB_SCHEMA", "REINE_ADMIN")
HERE = Path(__file__).resolve().parent
FALLBACK_JSON = HERE / "data" / "dashboard_data.json"

st.set_page_config(page_title="LicenseGuard - live compliance dashboard",
                   page_icon="🛡️", layout="wide")


# ----------------------------------------------------------------- helpers
def connect():
    """Open a read-only session to the PDB with python-oracledb (thin mode)."""
    import oracledb  # imported lazily so offline mode works without the driver

    return oracledb.connect(
        user=os.environ.get("LG_DB_USER", "lguard_viewer"),
        password=os.environ["LG_DB_PWD"],
        host=os.environ.get("LG_DB_HOST", "localhost"),
        port=int(os.environ.get("LG_DB_PORT", "1521")),
        service_name=os.environ.get("LG_DB_SERVICE", "b_20251sen227_reine_lguard_db"),
    )


def q(conn, sql, params=None):
    df = pd.read_sql(sql, con=conn, params=params)
    # Oracle returns UPPERCASE column names; normalise so tabs read lowercase keys.
    df.columns = [str(c).lower() for c in df.columns]
    return df


@st.cache_data(show_spinner=False, ttl=60)
def load_live(db_user, db_host, db_port, db_service):
    """Every number on the dashboard comes from these live PDB queries."""
    conn = connect()
    try:
        data = {}
        data["kpi"] = q(
            conn,
            f"""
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
        ).iloc[0].to_dict()
        data["kpi"] = {str(k).lower(): v for k, v in data["kpi"].items()}

        data["expiry"] = q(
            conn,
            f"""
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
        )

        data["country_ranking"] = q(
            conn,
            f"""
            SELECT lt.country_code,
                   COUNT(DISTINCT l.title_id) AS licensed_titles,
                   COUNT(*)                    AS active_licences
              FROM {SCHEMA}.licence_territory lt
              JOIN {SCHEMA}.licence l ON l.licence_id = lt.licence_id
             WHERE l.status = 'ACTIVE'
             GROUP BY lt.country_code
             ORDER BY licensed_titles DESC, lt.country_code
             FETCH FIRST 15 ROWS ONLY
            """,
        )

        data["costliest"] = q(
            conn,
            f"""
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
        )

        data["alerts"] = q(
            conn,
            f"""
            SELECT status, COUNT(*) AS alerts
              FROM {SCHEMA}.alert
             GROUP BY status
            """,
        )

        data["publications"] = q(
            conn,
            f"""
            SELECT status, COUNT(*) AS publications
              FROM {SCHEMA}.publication
             GROUP BY status
            """,
        )

        # Compliance spot-check THROUGH the database function granted to the
        # viewer role: proves the tool uses PL/SQL logic, not its own rules.
        data["coverage_check"] = q(
            conn,
            f"""
            SELECT p.publication_id,
                   p.title_id,
                   p.country_code,
                   p.status,
                   {SCHEMA}.fn_is_licensed(p.title_id, p.country_code, TRUNC(SYSDATE)) AS still_licensed
              FROM {SCHEMA}.publication p
             WHERE p.status = 'LIVE'
             ORDER BY p.publication_id
             FETCH FIRST 12 ROWS ONLY
            """,
        )

        data["audit"] = q(
            conn,
            f"""
            SELECT db_user, table_name, dml_operation, attempt_result, COUNT(*) AS attempts
              FROM {SCHEMA}.audit_log
             GROUP BY db_user, table_name, dml_operation, attempt_result
             ORDER BY attempts DESC
             FETCH FIRST 20 ROWS ONLY
            """,
        )

        data["denied_recent"] = q(
            conn,
            f"""
            SELECT TO_CHAR(logged_at,'YYYY-MM-DD HH24:MI:SS') AS at_,
                   db_user, table_name, dml_operation,
                   SUBSTR(new_value, 1, 90) AS denial_reason
              FROM {SCHEMA}.audit_log
             WHERE attempt_result = 'DENIED'
             ORDER BY log_id DESC
             FETCH FIRST 15 ROWS ONLY
            """,
        )
        return data
    finally:
        conn.close()


def load_offline():
    """Fallback: JSON exported from the same PDB by innovation/oracle_export.py."""
    if not FALLBACK_JSON.exists():
        return None
    raw = json.loads(FALLBACK_JSON.read_text())
    out = {}
    for key, value in raw.items():
        if isinstance(value, dict):  # the kpi row
            out[key] = {str(k).lower(): v for k, v in value.items()}
        elif isinstance(value, list):
            df = pd.DataFrame(value)
            df.columns = [str(c).lower() for c in df.columns]
            out[key] = df
    return out


def call_sp_publish_title(title_id, country_code):
    """
    The ONLY write path of the app: call the PL/SQL procedure, never raw DML.
    Returns (publication_id, None) on success or (None, message) when the
    database denies it (weekday/holiday -20102, unlicensed country -20104,
    duplicate LIVE -20010, ...). The DENIED attempt is still audited.
    """
    import oracledb

    conn = connect()
    try:
        cur = conn.cursor()
        out_pub = cur.var(oracledb.DB_TYPE_NUMBER)
        try:
            cur.callproc(f"{SCHEMA}.SP_PUBLISH_TITLE",
                         [int(title_id), country_code.upper().strip(), out_pub])
            pub_id = out_pub.getvalue()
            conn.commit()
            return (pub_id[0] if isinstance(pub_id, list) else pub_id), None
        finally:
            cur.close()
    except Exception as exc:  # noqa: BLE001 - surface the database's own verdict
        return None, str(exc)
    finally:
        conn.close()


def call_sp_safe_search_titles(keyword, country_code):
    """Search box also goes through a PL/SQL procedure (bind-variable safe)."""
    import oracledb

    conn = connect()
    try:
        cur = conn.cursor()
        out_cur = cur.var(oracledb.DB_TYPE_CURSOR)
        cur.callproc(f"{SCHEMA}.SP_SAFE_SEARCH_TITLES",
                     [keyword, country_code, out_cur])
        rows = out_cur.getvalue().fetchall()
        cols = [d[0] for d in out_cur.getvalue().description]
        return pd.DataFrame(rows, columns=cols)
    finally:
        conn.close()


# ----------------------------------------------------------------- loading
st.title("LicenseGuard - live compliance dashboard")
st.caption(
    "Student: SAYINZOGA Reine Esther KEZA | 20251SEN227 | Group B | "
    "PDB b_20251sen227_reine_lguard_db | Innovation for Phase VII"
)

mode = "offline"
data = None
if os.environ.get("LG_DB_PWD"):
    try:
        data = load_live(
            os.environ.get("LG_DB_USER", "lguard_viewer"),
            os.environ.get("LG_DB_HOST", "localhost"),
            os.environ.get("LG_DB_PORT", "1521"),
            os.environ.get("LG_DB_SERVICE", "b_20251sen227_reine_lguard_db"),
        )
        mode = "live"
    except Exception as exc:  # noqa: BLE001 - show the reason, fall back safely
        st.warning(f"Live connection failed ({exc}). Using the exported snapshot.")
if data is None:
    data = load_offline()
    if data is None:
        # No live credentials and no exported snapshot yet (typical for the
        # Streamlit Community Cloud copy). Render the app shell instead of
        # stopping, so the deployment boots and every panel explains itself.
        data = {}
        mode = "awaiting_snapshot"

if data is None:
    st.error(
        "No data source yet. For the local LIVE demo set LG_DB_PWD and restart; "
        "to feed the deployed cloud app, run `python innovation/oracle_export.py` "
        "on your machine (it reads the PDB) and commit the resulting "
        "innovation/data/dashboard_data.json - the app will then show OFFLINE MODE."
    )
    st.stop()

if mode == "live":
    st.success(
        "LIVE MODE - reading PDB b_20251sen227_reine_lguard_db as read-only lguard_viewer."
    )
elif mode == "offline":
    st.success(
        "OFFLINE MODE - snapshot exported from the PDB by innovation/oracle_export.py "
        "(this is the expected mode for the Streamlit Community Cloud deployment)."
    )
else:
    st.warning(
        "AWAITING SNAPSHOT - no live credentials and no exported data yet. "
        "For the local LIVE demo set LG_DB_PWD and restart; to feed the deployed "
        "cloud app run `python innovation/oracle_export.py` and commit "
        "innovation/data/dashboard_data.json. Panels stay empty until then."
    )

# Explicit dynamic refresh: clears the 60-second cache and pulls fresh rows
# from the PDB on the next run (new publications, alerts, audit rows ...).
if st.button("Refresh live data (clears the 60-second cache)"):
    st.cache_data.clear()
    st.rerun()

# ----------------------------------------------------------------- tabs
tab_over, tab_expiry, tab_cost, tab_publish, tab_compliance = st.tabs(
    ["Overview", "Expiry radar", "Cost analytics", "Publish (calls PL/SQL)", "Compliance & audit"]
)

with tab_over:
    kpi = data.get("kpi", {}) or {}
    if mode == "awaiting_snapshot":
        st.info(
            "KPI cards appear as soon as a snapshot is exported "
            "(`python innovation/oracle_export.py`) or the app runs in LIVE MODE."
        )
    else:
        c1, c2, c3, c4, c5 = st.columns(5)
        c1.metric("Titles in catalogue", int(kpi.get("titles", 0) or 0))
        c2.metric("Licensors", int(kpi.get("licensors", 0) or 0))
        c3.metric("Countries", int(kpi.get("countries", 0) or 0))
        c4.metric("Licences total", int(kpi.get("licences", 0) or 0))
        c5.metric("Active portfolio fee", f"{float(kpi.get('active_portfolio_fee', 0) or 0):,.0f}")

        c1, c2, c3, c4 = st.columns(4)
        c1.metric("ACTIVE licences", int(kpi.get("active_licences", 0) or 0))
        c2.metric("EXPIRED licences", int(kpi.get("expired_licences", 0) or 0))
        c3.metric("CANCELLED licences", int(kpi.get("cancelled_licences", 0) or 0))
        c4.metric("Average licence fee", f"{float(kpi.get('avg_fee', 0) or 0):,.0f}")

    st.info(
        "Smart automation: the DBMS_SCHEDULER job NIGHTLY_LGUARD_JOB runs "
        "pkg_licence_guard.run_nightly_job every night at 00:00 - the alert "
        "counts below are produced by that database job, not by this app."
    )

    pub = data.get("publications")
    if pub is not None and len(pub):
        st.subheader("Publications by status")
        st.bar_chart(pub.set_index("status")["publications"])

    alerts = data.get("alerts")
    if alerts is not None and len(alerts):
        st.subheader("Alerts by status (nightly job output)")
        st.bar_chart(alerts.set_index("status")["alerts"])

with tab_expiry:
    st.subheader("Active licences by expiry horizon")
    exp = data.get("expiry")
    if exp is not None and len(exp):
        st.bar_chart(exp.set_index("horizon")["licences"])
        st.dataframe(exp, use_container_width=True)
        risky = exp[exp["horizon"].isin(["0-30 days", "31-60 days"])]
        n_risky = int(risky["licences"].sum()) if len(risky) else 0
        fee_risky = float(risky["fee_at_risk"].sum()) if len(risky) else 0.0
        st.info(
            f"Licences inside the 60-day renewal window: {n_risky} "
            f"(fee at risk: {fee_risky:,.0f})"
        )
    else:
        st.info("No active licences inside the measured horizons.")

with tab_cost:
    st.subheader("Costliest licences (with fee per licensed day)")
    costly = data.get("costliest")
    if costly is not None and len(costly):
        st.dataframe(costly, use_container_width=True)
        st.bar_chart(costly.set_index("licence_id")["fee"])
    country = data.get("country_ranking")
    if country is not None and len(country):
        st.subheader("Top licensed countries (active licences)")
        st.bar_chart(country.set_index("country_code")["licensed_titles"])
        st.dataframe(country, use_container_width=True)

with tab_publish:
    st.subheader("Publish a title - the app calls sp_publish_title, rules stay in PL/SQL")
    st.markdown(
        "This form has **no SQL of its own**: it calls the stored procedure "
        "`sp_publish_title(title_id, country_code, publication_id OUT)`. "
        "The procedure validates the licence and the Phase VI trigger "
        "`trg_publication_dml_guard` enforces the weekday/holiday window and "
        "the licensed-territory rule. If the database denies the publish, the "
        "app only shows the database's message - and the DENIED attempt is "
        "already recorded in AUDIT_LOG (see the Compliance tab)."
    )
    if mode != "live":
        st.info(
            "Publishing needs a live connection to the PDB "
            "(set LG_DB_PWD and restart the app). Offline snapshots are read-only."
        )
    else:
        left, right = st.columns(2)
        with left.form("publish_form"):
            st.number_input("Title ID", min_value=1, value=1, key="pub_title_id")
            st.text_input("Country code (ISO, e.g. RW)", value="RW", max_chars=2, key="pub_country")
            st.form_submit_button("Publish title (calls the procedure)", type="primary")
            st.caption("Tip: try a weekday date scenario in SQL Developer first, or an "
                       "unlicensed country such as KE, to see the database deny it.")
        with right:
            kw = st.text_input("Find a title ID first (calls sp_safe_search_titles)",
                               value="Karl", key="search_kw")
            if st.button("Search titles (procedure call)"):
                try:
                    res = call_sp_safe_search_titles(
                        kw, st.session_state.get("pub_country", "RW"))
                    st.dataframe(res, use_container_width=True)
                except Exception as exc:  # noqa: BLE001
                    st.error(f"Search denied by the database: {exc}")

        if st.button("Run publish (sp_publish_title)", type="primary"):
            tid = int(st.session_state.get("pub_title_id", 1))
            ccode = str(st.session_state.get("pub_country", "RW"))
            with st.spinner("Calling sp_publish_title on the PDB ..."):
                pub_id, err = call_sp_publish_title(tid, ccode)
            if pub_id is not None:
                st.success(
                    f"Published: the procedure returned publication_id = {pub_id}. "
                    "Refresh the Compliance tab to see the new LIVE row and its "
                    "ALLOWED audit entry."
                )
            else:
                st.error(f"The database denied this publish:\n\n{err}")
                st.info(
                    "Check the Compliance tab: the same attempt appears in AUDIT_LOG "
                    "as DENIED with user, table, operation and reason."
                )

with tab_compliance:
    st.subheader("LIVE publications vs licence coverage (checked with fn_is_licensed)")
    cov = data.get("coverage_check")
    if cov is not None and len(cov):
        st.dataframe(cov, use_container_width=True)
        bad = cov[cov["still_licensed"] == 0] if "still_licensed" in cov else cov.iloc[0:0]
        if len(bad):
            st.error(f"{len(bad)} LIVE publications no longer covered by an active licence - "
                     "the nightly job will expire/unpublish these.")
        else:
            st.success("Every sampled LIVE publication is still covered by an active licence.")
    else:
        st.info("No LIVE publications to sample.")

    st.subheader("Audit attempts by user, table and outcome")
    aud = data.get("audit")
    if aud is not None and len(aud):
        st.dataframe(aud, use_container_width=True)
    denied = data.get("denied_recent")
    st.subheader("Recent DENIED attempts (trigger blocks, SQLi, weekday DML)")
    if denied is not None and len(denied):
        st.dataframe(denied, use_container_width=True)
    else:
        st.info("No denied attempts recorded yet.")

st.divider()
st.caption(
    "Read-only innovation layer: the app displays data and calls procedures "
    "(sp_publish_title, sp_safe_search_titles, fn_is_licensed). All licensing "
    "rules stay in PL/SQL - pkg_licence_guard, sp_* procedures and the Phase VI "
    "triggers. This dashboard account has no INSERT/UPDATE/DELETE privilege."
)
