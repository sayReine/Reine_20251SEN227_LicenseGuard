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
| 8 | Innovation | Switch to the live Streamlit dashboard on the read-only viewer account. |
| 9 | Results & pipeline | Walk the 8-stage diagram left to right. |
| 10 | Conclusion | Challenges solved + future work (UTL_MAIL/ORDS, OML forecasting, audit partitioning). |

## Live demonstration order (exam Task 6)

1. Open the GitHub repository and scroll the README (identity, run order, innovation, pipeline).
2. Connect in SQL Developer to service `b_20251sen227_reine_lguard_db`; run `SHOW CON_NAME` / `SELECT SYS_CONTEXT('USERENV','CON_NAME') FROM dual` and show the PDB name.
3. Run one procedure and one function with visible results, e.g.:
   - `pkg_licence_guard.describe_licence(<an id>)` and `pkg_licence_guard.get_expiring_licences(30)` (print the ref cursor),
   - `fn_days_remaining(<licence_id>)` and `fn_licence_daily_cost(<licence_id>)`,
   - then show the rows they touched: `SELECT * FROM vw_licence_report ORDER BY end_date FETCH FIRST 10 ROWS ONLY;`
4. Trigger a denied action and show the audit log: simulate a weekday with `pkg_audit_ctx.set_simulated_date(DATE '2026-12-09');` then attempt an `INSERT INTO licence ...` -> expect ORA-20101 with the clear message; then `pkg_audit_ctx.clear_simulated_date;` and run the DENIED query from `database/queries/audit_log_queries.sql` to show user, date, table, operation, result.
5. Demonstrate the innovation live: `streamlit run innovation/dashboard.py` (banner = LIVE MODE), walk the four tabs; also show `SELECT job_name, enabled FROM user_scheduler_jobs WHERE job_name='NIGHTLY_LGUARD_JOB';`.
6. Present the data pipeline (slide 9 / `docs/pipeline/data_pipeline.png`) and answer code questions.

## Security demonstration script (exam Task 4)

- **Rule enforcement:** weekday INSERT/UPDATE/DELETE on LICENCE denied with -20101 and a readable message (also holiday denial -20103 and publication geo-block -20104).
- **Auditing:** immediately after the denial, query `AUDIT_LOG` - the DENIED row persists (autonomous transaction survived the rolled-back statement).
- **Access control:** connect as `lguard_viewer`; a `SELECT` works, an `INSERT` fails with insufficient privileges.
- **SQL injection:** call `sp_safe_search_titles(''' OR 1=1 --', 'RW', :rc);` -> rejected with -20121 and logged; point at the bind variables (`USING`) in `database/plsql/triggers/06_security_roles_and_sqli.sql`.
- **Innovation security:** the dashboard account is read-only; mention that even a tampered app cannot bypass the triggers.

## Email submission reminder

Send the .pptx plus the GitHub link to eric.maniraguha@auca.ac.rw before the exam; the deck is also stored in `docs/presentation/`.
