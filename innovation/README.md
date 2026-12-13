# LicenseGuard innovation layer (Phase VII)

**Student:** SAYINZOGA Reine Esther KEZA | **ID:** 20251SEN227 | **Group:** B | **PDB:** `b_20251sen227_reine_lguard_db`

## What the innovation is

LicenseGuard makes the database interactive in two connected ways, exactly as announced in the Phase 0 proposal ("smart database automation" + "interactive BI & compliance dashboard"):

1. **Live compliance dashboard** (`innovation/dashboard.py`) - an interactive analytics dashboard built with **Streamlit** (1.45) and **python-oracledb** (thin mode) that connects to my Oracle PDB `b_20251sen227_reine_lguard_db` and lets a manager see, filter and drill into licence compliance:
   - Overview tab: catalogue/licence KPIs (titles, licensors, countries, licences by ACTIVE/EXPIRED/CANCELLED, active portfolio fee, average fee), publications by status, alerts by status.
   - Expiry radar tab: active licences grouped into 0-30 / 31-60 / 61-90 / 90+ day horizons with fee-at-risk, so renewals can be prioritised before content goes dark.
   - Cost analytics tab: the costliest contracts with fee-per-licensed-day and the top licensed countries.
   - Compliance & audit tab: sampled LIVE publications re-checked **through the database function `fn_is_licensed`** (the tool reuses PL/SQL logic instead of rewriting rules), plus ALLOWED/DENIED audit summaries and the most recent DENIED attempts with their reasons.
2. **Smart automation** (`innovation/scheduler_nightly_job.sql`) - a `DBMS_SCHEDULER` job (`NIGHTLY_LGUARD_JOB`, daily at 00:00) that runs `pkg_licence_guard.run_nightly_job`, so expiry alerts are generated and licences expired automatically even when nobody is logged in.

## Why it counts as connected (not a mock-up)

- The dashboard opens a real session to the PDB every run (`oracledb.connect(... service_name=b_20251sen227_reine_lguard_db ...)`); every KPI is a live `SELECT` against my tables, and the compliance tab calls the granted PL/SQL function `fn_is_licensed` inside the query.
- The scheduler job is a real database object calling my Phase V package; `user_scheduler_jobs` shows it ENABLED.
- Business rules stay in PL/SQL: the tool connects as the **read-only viewer** and cannot insert, update or delete. An INSERT issued through the app layer would still be denied by the Phase VI triggers (weekday/holiday windows, geo-compliance `-20104`) and audited.

## Files

| File | Purpose |
|---|---|
| `dashboard.py` | Streamlit dashboard (live mode + offline snapshot mode) |
| `oracle_export.py` | Exports the same queries from the PDB to `data/dashboard_data.json` (offline fallback / demo backup) |
| `grants_for_dashboard.sql` | Read-only SELECT grants for the viewer role; proof queries |
| `scheduler_nightly_job.sql` | Parameterless wrapper + `DBMS_SCHEDULER` nightly job |
| `requirements.txt` | Python dependencies |
| `screenshots/` | Evidence screenshots (see below) |

## Tools and versions

- Oracle Database 19c/21c PDB `b_20251sen227_reine_lguard_db` (schema `REINE_ADMIN`)
- Python 3.12, Streamlit 1.45, python-oracledb (thin mode), pandas 2.2
- `DBMS_SCHEDULER` (built into the database)

## How to connect it to the PDB

1. Install the dependencies: `pip install -r innovation/requirements.txt`.
2. In SQL Developer, as `REINE_ADMIN`, run `innovation/grants_for_dashboard.sql` (read-only grants for `role_lguard_viewer`).
3. Set the connection details as environment variables (never commit passwords):

```text
set LG_DB_USER=lguard_viewer
set LG_DB_PWD=<the-viewer-password-you-set-in-Phase-VI>
set LG_DB_HOST=localhost
set LG_DB_PORT=1521
set LG_DB_SERVICE=b_20251sen227_reine_lguard_db
```

4. Optional: create the nightly job with `innovation/scheduler_nightly_job.sql`.
5. Optional offline snapshot: `python innovation/oracle_export.py` writes `innovation/data/dashboard_data.json`; the dashboard uses it automatically if `LG_DB_PWD` is not set or the live connection fails.

## How to run

```text
cd <repository root>
streamlit run innovation/dashboard.py
```

The banner shows **LIVE MODE** (reading the PDB) or **OFFLINE MODE** (snapshot exported from the same PDB). During the final presentation the tool is demonstrated live against my PDB.

## Security of the innovation layer

- Connects through the least-privilege account `lguard_viewer` (role `role_lguard_viewer`): SELECT on reporting tables/views and EXECUTE on read-only functions only - no DML, no DDL.
- Credentials are read from environment variables only; placeholders such as `<the-viewer-password>` are used in every documented command. No passwords are committed.
- Because the rules live in triggers and procedures inside Oracle, the dashboard cannot bypass them even if modified: a rogue INSERT through any connection path still raises `-20101/-20102/-20103/-20104` and lands in `AUDIT_LOG`.
- The audit tab itself demonstrates monitoring: DENIED attempts per user, table and operation.

## Screenshots

Capture the following during the final demo (SQL Developer + browser), showing the PDB name and the LIVE MODE banner, and save them in `innovation/screenshots/`:

1. `01_live_mode_banner.png` - dashboard header with LIVE MODE banner and PDB connection line.
2. `02_kpi_overview.png` - Overview tab KPIs and publication/alert charts.
3. `03_expiry_radar.png` - Expiry radar tab with 30/60/90-day horizons.
4. `04_cost_analytics.png` - costliest licences + top licensed countries.
5. `05_compliance_fn_is_licensed.png` - compliance tab showing `still_licensed` results from `fn_is_licensed`.
6. `06_audit_denied_panel.png` - audit tab with DENIED attempts and reasons.
7. `07_scheduler_job_enabled.png` - SQL Developer result of `user_scheduler_jobs` showing `NIGHTLY_LGUARD_JOB` ENABLED.
8. `08_viewer_insert_denied.png` - an INSERT attempted as `lguard_viewer` failing with insufficient privileges (access-control proof).
