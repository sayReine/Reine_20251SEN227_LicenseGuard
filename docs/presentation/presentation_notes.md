# Final presentation notes and live-demo script (Phase VII)

**Student:** SAYINZOGA Reine Esther KEZA | **ID:** 20251SEN227 | **Group:** B | **PDB:** `b_20251sen227_reine_lguard_db`
Slides: `B_20251SEN227_Reine_LicenseGuard_presentation.pptx` (10 slides). Speaker notes are embedded in the file itself.

## Slide-by-slide timings (2.5-minute-per-slide pace)

| # | Slide | Key line to say |
|---|---|---|
| 1 | Title | "LicenseGuard: the database itself enforces streaming licence compliance." |
| 2 | Problem | Spreadsheets + email cause wrong-country publication and post-expiry availability. |
| 3 | Solution | 3NF schema + PL/SQL rule engine + automated expiry monitoring + tamper-evident audit. |
| 4 | Data & design | 8,809 CC0 titles; quality profile counted; UNF->3NF; 13 tables; ERD on screen. |
| 5 | Business process | Two BPMN flows: publication gate and nightly monitoring (swimlanes). |
| 6 | PL/SQL approach | Each subprogram solves one named business task; 12 valid objects at compile check. |
| 7 | Security | Weekday/holiday denial, geo block -20104, autonomous DENIED audit, RBAC, SQLi binds. |
| 8 | Innovation | Smart automation (DBMS_SCHEDULER) + Streamlit interface that calls `sp_publish_title`. |
| 9 | Results & pipeline | Walk the 8-stage diagram left to right. |
| 10 | Conclusion | Challenges solved + future work (UTL_MAIL/ORDS, OML forecasting, audit partitioning). |

## How I run the innovation live (slide 8)

Preparation (once, before the demo):

1. In SQL Developer, connected as `REINE_ADMIN` to service `b_20251sen227_reine_lguard_db`, run `innovation/grants_for_dashboard.sql` (viewer-role SELECTs + EXECUTE only on `sp_publish_title` and `sp_safe_search_titles`) and `innovation/scheduler_nightly_job.sql` (creates job `NIGHTLY_LGUARD_JOB`).
2. In a terminal, from the repository root: `pip install -r innovation/requirements.txt`.
3. Set the connection as environment variables (the password is typed here, never stored anywhere in the repository). PowerShell:

```powershell
$env:LG_DB_USER    = "lguard_viewer"
$env:LG_DB_PWD     = "<the-viewer-password>"
$env:LG_DB_HOST    = "localhost"
$env:LG_DB_PORT    = "1521"
$env:LG_DB_SERVICE = "b_20251sen227_reine_lguard_db"
```

CMD equivalent:

```bat
set LG_DB_USER=lguard_viewer
set LG_DB_PWD=<the-viewer-password>
set LG_DB_HOST=localhost
set LG_DB_PORT=1521
set LG_DB_SERVICE=b_20251sen227_reine_lguard_db
```

4. Start the app and view it in the browser:

```text
python -m streamlit run innovation/dashboard.py
```

Open **http://localhost:8501**. The green banner must read **LIVE MODE - reading PDB b_20251sen227_reine_lguard_db as read-only lguard_viewer.**

Live demo order inside the app:

1. **Overview** tab: KPIs, publication/alert charts - point out the note that the alert counts are produced by the `DBMS_SCHEDULER` nightly job, not by the app.
2. **Expiry radar** tab: 30/60/90-day horizons with fee-at-risk.
3. **Cost analytics** tab: costliest licences with fee-per-day and top licensed countries.
4. **Publish (calls PL/SQL)** tab: use the search box (it calls `sp_safe_search_titles`), then publish a title in a licensed country (e.g. `RW`) - the app shows the `publication_id` returned by `sp_publish_title`. Retry with an unlicensed country (e.g. `KE`) - the app displays the database's own ORA-20104 denial ("PUBLICATION BLOCKED: Geo-compliance ...").
5. **Compliance & audit** tab: the successful publish appears as a new LIVE row with an ALLOWED audit entry; the denied KE attempt appears as DENIED with user, table, operation and reason.
6. Back in SQL Developer (as `REINE_ADMIN`): `SELECT job_name, enabled, state FROM user_scheduler_jobs WHERE job_name='NIGHTLY_LGUARD_JOB';` shows the nightly automation ENABLED.

Offline fallback (only if the network fails): `python innovation/oracle_export.py` exports the same queries to `innovation/data/dashboard_data.json`; the app then shows an OFFLINE MODE banner (publishing is live-mode only).

## Live demonstration order (exam Task 6)

1. Open the GitHub repository and scroll the README (identity, run order, innovation, pipeline).
2. Connect in SQL Developer to service `b_20251sen227_reine_lguard_db`; run `SHOW CON_NAME` / `SELECT SYS_CONTEXT('USERENV','CON_NAME') FROM dual` and show the PDB name.
3. Run one procedure and one function with visible results, e.g.:
   - `pkg_licence_guard.describe_licence(<an id>)` and `pkg_licence_guard.get_expiring_licences(30)` (print the ref cursor),
   - `fn_days_remaining(<licence_id>)` and `fn_licence_daily_cost(<licence_id>)`,
   - then show the rows they touched: `SELECT * FROM vw_licence_report ORDER BY end_date FETCH FIRST 10 ROWS ONLY;`
4. Trigger a denied action and show the audit log: simulate a weekday with `pkg_audit_ctx.set_simulated_date(DATE '2026-12-09');` then attempt an `INSERT INTO licence ...` -> expect ORA-20101 with the clear message; then `pkg_audit_ctx.clear_simulated_date;` and run the DENIED query from `database/queries/audit_log_queries.sql` to show user, date, table, operation, result. Also demonstrate the same denial *through the app*: with the simulated weekday still set, press publish in the Streamlit Publish tab and show the ORA-20102 message plus the DENIED audit row.
5. Demonstrate the innovation live (the "How I run the innovation live" section above).
6. Present the data pipeline (slide 9 / `docs/pipeline/data_pipeline.png`) and answer code questions.

## Security demonstration script (exam Task 4)

- **Rule enforcement:** weekday INSERT/UPDATE/DELETE on LICENCE denied with -20101 and a readable message (also holiday denial -20103 and publication geo-block -20104); the same denial reproduced through the Streamlit Publish tab (ORA-20102) proves the innovation cannot bypass the rules.
- **Auditing:** immediately after each denial, query `AUDIT_LOG` - the DENIED row persists (autonomous transaction survived the rolled-back statement).
- **Access control:** connect as `lguard_viewer`; a `SELECT` works, an `INSERT` fails with insufficient privileges - exactly why the app's only write path is the `sp_publish_title` procedure call.
- **SQL injection:** call `sp_safe_search_titles(''' OR 1=1 --', 'RW', :rc);` -> rejected with -20121 and logged; point at the bind variables (`USING`) in `database/plsql/triggers/06_security_roles_and_sqli.sql`. The app's search box uses this same procedure.
- **Innovation security:** the dashboard account is read-only; even a tampered app cannot bypass the triggers, and credentials live only in environment variables.

## Email submission reminder

Send the .pptx plus the GitHub link to eric.maniraguha@auca.ac.rw before the exam; the deck is also stored in `docs/presentation/`.
