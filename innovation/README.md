# LicenseGuard innovation layer (Phase VII)

**Student:** SAYINZOGA Reine Esther KEZA | **ID:** 20251SEN227 | **Group:** B | **PDB:** `b_20251sen227_reine_lguard_db`

## What the innovation is

LicenseGuard's innovation is **smart automation combined with an interactive interface**, exactly as announced in the Phase 0 proposal:

1. **Smart automation - the database acts on its own (`innovation/scheduler_nightly_job.sql`).** A `DBMS_SCHEDULER` job (`NIGHTLY_LGUARD_JOB`, daily at 00:00) calls a parameterless wrapper `sp_nightly_lguard_job`, which calls `pkg_licence_guard.run_nightly_job`: expiry alerts are created in bulk (`sp_generate_alerts`, explicit cursor + BULK COLLECT + FORALL), licences past their end date are marked `EXPIRED`, and the run is committed or rolled back inside the database - audited throughout. Nobody needs to be logged in for compliance monitoring to happen.
2. **Interactive interface - a Streamlit app that displays data and calls PL/SQL procedures (`innovation/dashboard.py`).** The app connects live to PDB `b_20251sen227_reine_lguard_db` and:
   - **Displays** licence KPIs by status, a 30/60/90-day expiry radar with fee-at-risk, the costliest contracts with fee-per-licensed-day, top licensed countries, publication/alert counts produced by the nightly job, sampled LIVE publications re-checked through the granted function `fn_is_licensed`, and the ALLOWED/DENIED audit trail.
   - **Calls procedures for the one write users need**: the *Publish (calls PL/SQL)* tab submits `sp_publish_title(title_id, country_code, publication_id OUT)`; the search box calls `sp_safe_search_titles`. The app issues **no INSERT/UPDATE/DELETE of its own** - its database account has only SELECTs and EXECUTE on those procedures.
   - Because every write goes through the procedure and the Phase VI triggers, the rules stay in PL/SQL: on a weekday or holiday the publish call is denied with the database's own message (ORA-20102/20103) and still recorded as DENIED in `AUDIT_LOG`; an unlicensed country is blocked with ORA-20104 ("PUBLICATION BLOCKED: Geo-compliance ...").

## Why it counts as connected (not a mock-up)

- The Streamlit app opens a real session to the PDB every run (`oracledb.connect(... service_name=b_20251sen227_reine_lguard_db ...)`); every KPI is a live `SELECT` against my tables, the coverage tab calls the granted PL/SQL function `fn_is_licensed` inside the query, and the publish tab performs a real procedure call that returns a real `publication_id`.
- The scheduler job is a real database object calling my Phase V package; `user_scheduler_jobs` shows it ENABLED (query it as `REINE_ADMIN`).
- Business rules stay in PL/SQL: the app connects as the **read-only viewer** (`SELECT` + `EXECUTE` on the procedures only). A direct INSERT from the app connection fails for lack of privilege; a publish attempt on a weekday/holiday or an unlicensed country is denied inside Oracle by `sp_publish_title` / `trg_publication_dml_guard` (ORA-20102/-20103/-20104) and audited as DENIED.

## Files

| File | Purpose |
|---|---|
| `dashboard.py` | Streamlit app: displays live data and calls `sp_publish_title` / `sp_safe_search_titles` (live mode + offline snapshot mode) |
| `oracle_export.py` | Exports the same queries from the PDB to `data/dashboard_data.json` (offline fallback / demo backup) |
| `grants_for_dashboard.sql` | Viewer-role grants: read-only SELECTs + EXECUTE only on the procedures the app calls; proof queries |
| `apply_grants.py` | Applies the same grants through python-oracledb (`LG_DB_*` env credentials), for machines without SQL Developer open |
| `scheduler_nightly_job.sql` | Parameterless wrapper + `DBMS_SCHEDULER` nightly job (`NIGHTLY_LGUARD_JOB`) |
| `requirements.txt` | Python dependencies |
| `screenshots/` | Evidence screenshots (see below) |

## Tools and versions

- Oracle Database 19c/21c PDB `b_20251sen227_reine_lguard_db` (schema `REINE_ADMIN`)
- Python 3.12, Streamlit 1.45, python-oracledb (thin mode), pandas 2.2
- `DBMS_SCHEDULER` (built into the database)

## How to connect it to the PDB

1. Install the dependencies: `pip install -r innovation/requirements.txt` (for live mode also `pip install python-oracledb`).
2. As `REINE_ADMIN`, apply the viewer grants either by running `innovation/grants_for_dashboard.sql` in SQL Developer or by running `innovation/apply_grants.py` (set the `LG_DB_*` variables for `REINE_ADMIN` first).
3. Run `innovation/scheduler_nightly_job.sql` as `REINE_ADMIN` to create the nightly `DBMS_SCHEDULER` job.
4. Set the connection details as environment variables (never commit passwords). PowerShell:

```powershell
$env:LG_DB_USER     = "lguard_viewer"
$env:LG_DB_PWD      = "<the-viewer-password-you-set-in-Phase-VI>"
$env:LG_DB_HOST     = "localhost"
$env:LG_DB_PORT     = "1521"
$env:LG_DB_SERVICE  = "b_20251sen227_reine_lguard_db"
```

CMD equivalent:

```bat
set LG_DB_USER=lguard_viewer
set LG_DB_PWD=<the-viewer-password-you-set-in-Phase-VI>
set LG_DB_HOST=localhost
set LG_DB_PORT=1521
set LG_DB_SERVICE=b_20251sen227_reine_lguard_db
```

5. Optional offline snapshot: `python innovation/oracle_export.py` writes `innovation/data/dashboard_data.json`; the dashboard uses it automatically if `LG_DB_PWD` is not set or the live connection fails (publishing is live-mode only).

## How to run and view it

```text
cd <repository root>
streamlit run innovation/dashboard.py
```

Then open the printed address in a browser (default **http://localhost:8501**). The banner shows **LIVE MODE** (reading the PDB) or **OFFLINE MODE** (snapshot exported from the same PDB). Tabs: Overview, Expiry radar, Cost analytics, **Publish (calls PL/SQL)**, Compliance & audit.

Demo script for the Publish tab:

1. Use the search box (it calls `sp_safe_search_titles`) to find a title and its `title_id`.
2. Enter the title ID and a licensed country (e.g. `RW`) and press **Run publish (sp_publish_title)** - the app shows the `publication_id` the procedure returned, and the Compliance tab shows the new LIVE row with its ALLOWED audit entry.
3. Repeat with an unlicensed country (e.g. `KE`) - the app shows the database's own denial (`PUBLICATION BLOCKED: ... -20104`) and the Compliance tab shows the same attempt as DENIED in `AUDIT_LOG`.
4. For the weekday/holiday proof, set the simulated date in SQL Developer first (`EXEC pkg_audit_ctx.set_simulated_date(DATE '2026-12-09');`), press publish again to see ORA-20102 from the trigger through the app, then clear it (`EXEC pkg_audit_ctx.clear_simulated_date;`).

## Deploying to Streamlit Community Cloud (snapshot mode)

The deployed app at `licenseguard.streamlit.app` runs on Streamlit's servers, so it cannot open a TCP session to the Oracle PDB that lives on your own machine - and its runtime (Python 3.14) cannot install `python-oracledb` at all (no wheels published yet). The deployment therefore runs in **OFFLINE snapshot mode** using data exported from your real PDB:

1. **Push the repository to GitHub first** - Streamlit Cloud clones `main` from GitHub, not your local disk. Until the fixed `innovation/requirements.txt` (no `python-oracledb`) is pushed, every reboot rebuilds the old file and keeps failing with *"No matching distribution found for python-oracledb"*.
2. On your machine, with the PDB running: `python innovation/oracle_export.py` (after setting the `LG_DB_*` variables). This writes `innovation/data/dashboard_data.json` - a snapshot of the same live queries.
3. Commit and push that JSON file (it is real data from your PDB; refresh and re-push it whenever you want the deployed app updated). Before the snapshot exists the cloud app still boots and shows an "AWAITING SNAPSHOT" banner with empty, self-explaining panels.
4. In the Streamlit Cloud app settings, keep the main module path `innovation/dashboard.py`. The dependency step installs only `streamlit` and `pandas` (see `innovation/requirements.txt`), so the build succeeds.
5. Reboot the cloud app. Its banner will read **OFFLINE MODE - snapshot exported from the PDB ...**, which is the expected and honest behaviour for a cloud copy; the Publish tab shows its live-mode-only notice there.
6. The final exam demo is performed **locally in LIVE MODE** (previous section), where the app calls `sp_publish_title` and the triggers deny/audit in real time. If you ever want the cloud app live as well, host the database on a reachable endpoint (or an Oracle Cloud ADB), then add `python-oracledb` back to `requirements.txt` and set the connection details in the app's **Secrets** (never in code).

## How to run

```text
cd <repository root>
streamlit run innovation/dashboard.py
```

The banner shows **LIVE MODE** (reading the PDB) or **OFFLINE MODE** (snapshot exported from the same PDB). During the final presentation the tool is demonstrated live against my PDB.

## Security of the innovation layer

- Connects through the least-privilege account `lguard_viewer` (role `role_lguard_viewer`): SELECT on reporting tables/views, EXECUTE on `fn_is_licensed`, `fn_days_remaining`, `sp_publish_title` and `sp_safe_search_titles` - no direct DML, no DDL.
- The app's only write path is the definer-rights procedure `sp_publish_title`; its inserts happen inside `REINE_ADMIN`, under the Phase VI triggers. A rogue INSERT from the app connection fails for lack of privilege, and a publish attempt on a weekday/holiday or unlicensed country is still denied inside Oracle (`-20102/-20103/-20104`) and audited as DENIED.
- Credentials are read from environment variables only; placeholders such as `<the-viewer-password>` are used in every documented command. No passwords are committed.
- The audit tab itself demonstrates monitoring: DENIED attempts per user, table and operation.

## Screenshots

Capture the following during the final demo (SQL Developer + browser), showing the PDB name and the LIVE MODE banner, and save them in `innovation/screenshots/`:

1. `01_live_mode_banner.png` - dashboard header with LIVE MODE banner and PDB connection line.
2. `02_kpi_overview.png` - Overview tab KPIs, publication/alert charts and the nightly-job note.
3. `03_expiry_radar.png` - Expiry radar tab with 30/60/90-day horizons.
4. `04_cost_analytics.png` - costliest licences + top licensed countries.
5. `05_publish_calls_plsql.png` - Publish tab showing the returned `publication_id` after calling `sp_publish_title`.
6. `06_publish_denied_geo_block.png` - Publish tab showing the database's ORA-20104 denial for an unlicensed country, with the Compliance tab open on the matching DENIED audit row.
7. `07_compliance_fn_is_licensed.png` - compliance tab showing `still_licensed` results from `fn_is_licensed`.
8. `08_audit_denied_panel.png` - audit tab with DENIED attempts and reasons.
9. `09_scheduler_job_enabled.png` - SQL Developer result of `user_scheduler_jobs` showing `NIGHTLY_LGUARD_JOB` ENABLED.
10. `10_viewer_insert_denied.png` - an INSERT attempted as `lguard_viewer` failing with insufficient privileges (access-control proof).
