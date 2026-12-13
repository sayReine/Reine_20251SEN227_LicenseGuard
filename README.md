# LicenseGuard — Streaming Licence Expiry and Country Compliance Monitor

| Identity | |
|---|---|
| **Project title** | LicenseGuard — Streaming Licence Expiry and Country Compliance Monitor |
| **Student name** | SAYINZOGA Reine Esther KEZA |
| **Student ID** | 20251SEN227 |
| **Group** | B |
| **PDB name** | `b_20251sen227_reine_lguard_db` (schema / admin user `REINE_ADMIN`) |
| **Course** | INSY 8311 — Database Development with PL/SQL (Capstone, Final Exam Phase VII) |
| **Instructor** | Eric Maniraguha |
| **GitHub** | https://github.com/sayReine/Reine_20251SEN227_LicenseGuard |

## 1. Problem and objectives

**Problem statement.** Regional streaming platforms acquire distribution rights per title, per authorised country and per valid licence period. When those contracts are managed in disconnected spreadsheets and email threads, catalogue operators publish titles in territories the licence does not cover and leave content available after licences expire. The consequences are copyright-infringement penalties, breach-of-contract fines, strained licensor relationships and abrupt content removals that hurt viewers (see the research log, sources 1 and 2).

**Main objective.** Design and implement a normalized (3NF) Oracle relational database and PL/SQL rule engine that automatically blocks unauthorized country publications, monitors upcoming contract expirations, and audits all licensing operations.

**Specific objectives.**

1. Normalize catalogue and rights data to 3NF: separate title metadata, genres, licensors, ISO countries, licence contracts and multi-country territories to eliminate update anomalies and repeating groups.
2. Enforce pre-publication compliance in PL/SQL: `fn_is_licensed` plus database triggers verify territory coverage and active date ranges before any publication can become `LIVE`.
3. Automate expiry monitoring and renewals: `sp_generate_alerts` with an explicit cursor and bulk processing flags licences expiring within 30 days; `pkg_licence_guard.run_nightly_job` expires stale licences, and the Phase VII `DBMS_SCHEDULER` job runs it nightly.
4. Ensure security and tamper-evident auditing: least-privilege roles, SQL-injection safeguards and autonomous-transaction audit logging of every allowed and denied attempt.

Full proposal: [`docs/Proposal/project_proposal.md`](docs/Proposal/project_proposal.md).

## 2. Data source

- **Dataset:** *Netflix Movies and TV Shows* (`netflix_titles.csv`) — one row is one film or series (`show_id`, `type`, `title`, `country`, `date_added`, `release_year`, `rating`, `duration`, `listed_in`, `description`).
- **Link:** https://www.kaggle.com/datasets/rahulvyasm/netflix-movies-and-tv-shows
- **Licence:** CC0 1.0 Universal (public domain dedication) — https://creativecommons.org/publicdomain/zero/1.0/
- **Size:** 8,809 records, 12 data columns, 3.5 MB; the raw file is stored untouched at [`data/raw/netflix_titles.csv`](data/raw/netflix_titles.csv).
- **Dataset card (quality profile, personal-data handling, simulation disclosure):** [`data/dataset_card.md`](data/dataset_card.md) — measured issues include 2,634 missing directors (29.9%), 831 missing countries, 1,320 multi-valued country cells and 6,789 multi-valued genre cells, 3 duplicate title+year+type pairs, text-format dates and durations, and 12 invalid UTF-8 bytes.
- **Simulation disclosure:** the file has no licence data. Licensors, contract fees, territories and licence dates are **simulated by deterministic scripts** in Phase IV; titles are real. The `country` column of the file is the production country, not a licensed territory. `director` and `cast` are dropped as personal data not needed for licensing.

## 3. Business process (Phase I)

Modeled as BPMN swimlanes with **draw.io/BPMN tooling**; diagram and source are in the repository:

- Diagram: [`docs/process/business_process.svg`](docs/process/business_process.svg) (XML source: [`docs/process/business_process.bpmn`](docs/process/business_process.bpmn))
- Documentation: [`docs/process/business_process_documentation.md`](docs/process/business_process_documentation.md)

Two end-to-end flows: (A) the per-country publication compliance check with an exclusive gateway (licence valid and covering the country today? approve and audit : block and audit) and (B) the automated nightly expiry monitoring and renewal cycle at 00:00. Business rules BR1–BR6 are each mapped to a PL/SQL component in that document.

## 4. Database design (Phase II / IV)

- **ERD:** [`docs/design/erd.png`](docs/design/erd.png)
- **Data dictionary (13 tables, every constraint named, FK delete rules, indexes, views):** [`docs/design/data_dictionary.md`](docs/design/data_dictionary.md)
- **Normalization walkthrough UNF → 1NF → 2NF → 3NF with real dataset rows:** [`docs/design/normalization.md`](docs/design/normalization.md)

Core tables: `TITLE`, `RATING`, `GENRE`, `TITLE_GENRE`, `COUNTRY`, `TITLE_COUNTRY`, `LICENSOR`, `LICENCE`, `LICENCE_TERRITORY`, `PUBLICATION`, `RENEWAL`, `ALERT`, `HOLIDAYS`, `AUDIT_LOG` (staging helpers exist only to load and clean). Views include `vw_licence_report`, `vw_licence_status_summary`, `vw_genre_title_count`, and the protected `vw_expiring_licence` (`WITH READ ONLY`) and `vw_active_licence` (`WITH CHECK OPTION`).

## 5. How to run everything, in order

Every script starts with a comment header (name, student ID, group, project, phase, file, description, "run as"). Connect with **SQL Developer / SQL\*Plus**; scripts say which container to run in. Passwords are entered interactively (SQL\*Plus substitution prompts) — never stored in this repository.

**Phase II — profile the raw data (read-only)**

```text
python scripts/profile_dataset.py data/raw/netflix_titles.csv   # prints the counts in the dataset card
```

**Phase III — create the database environment (`database/setup/`)**

1. `01_create_pdb.sql` — as `SYS` in the CDB root: create PDB `b_20251sen227_reine_lguard_db` with admin user `reine_admin` (enter the password at the `&PDB_ADMIN_PWD` prompt), open it, save its state.
2. `02_create_user.sql` — switch container, grant DBA to `reine_admin`.
3. `03_tablespaces.sql` — create `LGUARD_DATA`, `LGUARD_IDX`, `LGUARD_TEMP`; assign defaults and quotas.
4. `04_archive_log.sql` — check archive-log mode.
5. `05_verify.sql` — verify PDB, user, tablespaces, data/temp files and quotas (screenshot `screenshots/05_verification_*.png`).

**Phase IV — tables, load and validation (`database/ddl/`, `database/dml/`)**

6. `ddl/01_create_tables.sql`, `ddl/02_constraints.sql`, `ddl/03_indexes.sql` — as `REINE_ADMIN` in the PDB (13 tables parents-first; all constraints named; indexes in `LGUARD_IDX`).
7. `dml/05_staging_load.sql` (or the SQL\*Loader route with `dml/05_staging_load.ctl`, UTF8, CRLF-aware) — load the raw CSV into `STG_NETFLIX`.
8. `dml/06_clean.sql` — clean into `STG_CLEAN` / link staging tables (trim, split comma lists, text→DATE, duration→NUMBER, ISO country mapping, move the 3 misplaced durations, drop personal and empty columns, flag duplicates).
9. `dml/07_load_tables.sql` — load the 13 tables parents-first and generate the disclosed simulated licence data (600 licences, ~1,500 territories, ~1,400 publications, ~80 renewals, alerts).
10. `ddl/04_views.sql` — create and query the five views (run after loading so they show results).

**Phase V — PL/SQL objects (`database/plsql/`)**

11. `00_run_all.sql` — compiles the package spec, 5 functions, 5 procedures and the package body in dependency order (`@@procedures/...` maps to the `Procedures/` folder).

**Phase VI — triggers, auditing, security (`database/plsql/triggers/`)**

12. `00_run_phase6.sql` — self-contained: HOLIDAYS + AUDIT_LOG upgrade, `pkg_audit_ctx` (autonomous audit + simulated-date helper), `fn_is_restricted_day`, the simple licence/publication guards, the compound territory trigger, the RBAC roles/users and the SQLi-safe search procedure, then inline tests T-01…T-10, audit queries, the SQL-injection test and the two traced transactions. (The numbered files `01`–`06` hold the same objects individually.)

**Tests (`database/tests/`)**

13. `00_run_tests.sql` and `00_run_phase6_tests.sql` — runners over: `08_constraint_tests.sql`, `09_cascade_tests.sql`, `10_validation.sql`, `31_test_functions.sql`, `32_test_procedures.sql`, `33_test_package.sql`, `34_test_transactions.sql`, `40_verify_compile.sql` (12 valid PL/SQL objects), `51_test_triggers_and_audit.sql`, `52_test_security_and_sqli.sql`, `53_sql_trace_transactions.sql` (10046 trace for TKPROF, see `database/trace/`).

**Queries (`database/queries/`)**

14. `audit_log_queries.sql` — recent ALLOWED/DENIED audit entries, audit summary per user/table/operation/outcome, denied/blocked security violations, registered holidays.

**Phase VII — innovation (`innovation/`)**

15. As `REINE_ADMIN`, run `innovation/grants_for_dashboard.sql` (viewer-role SELECTs plus EXECUTE only on `sp_publish_title` and `sp_safe_search_titles`) and `innovation/scheduler_nightly_job.sql` (the nightly `DBMS_SCHEDULER` job).
16. `pip install -r innovation/requirements.txt`; set the `LG_DB_*` environment variables (password from your Phase VI viewer account — placeholder only, never commit it) and run `streamlit run innovation/dashboard.py`, then open http://localhost:8501. The Publish tab calls `sp_publish_title`; the search box calls `sp_safe_search_titles`. For the offline snapshot: `python innovation/oracle_export.py` writes `innovation/data/dashboard_data.json`. Full instructions and demo script: [`innovation/README.md`](innovation/README.md).

**Documentation artifacts**

- `python scripts/make_pipeline_diagram.py` — regenerates `docs/pipeline/data_pipeline.png`.
- `python scripts/make_presentation.py` — regenerates the 10-slide deck in `docs/presentation/`.

## 6. PL/SQL, triggers and security — summary

**Functions:** `fn_is_valid_country` (country exists), `fn_is_licensed` (core compliance predicate: active licence covering the country on the date), `fn_days_remaining`, `fn_licence_daily_cost` (fee per licensed day), `fn_get_title_id` (dataset `show_id` → internal id).

**Procedures:** `sp_add_licence` (atomic licence + territories insert with SAVEPOINT, country-list parsing, duplicate-contract check), `sp_renew_licence` (SELECT … FOR UPDATE, renewal history, closes open alerts), `sp_publish_title` (licence gate before LIVE publication, writes a BLOCKED audit row), `sp_cancel_licence` (unpublishes covered territories, closes alerts), `sp_generate_alerts` (explicit cursor + BULK COLLECT + FORALL bulk alerts).

**Package `pkg_licence_guard`:** business constants (`c_default_renewal_days`, `c_default_alert_days`), private `fetch_licence`, set-based `expire_licences`, `describe_licence`, ref-cursor `get_expiring_licences`, and `run_nightly_job` (alerts + expiry + commit, rollback with `-20102` on failure). Window-function analytics (RANK, DENSE_RANK, LAG, AVG OVER, running SUM OVER) answer: most-licensed titles, top licensed countries, licence gap analysis, cost vs average, cumulative spend.

**Triggers (Phase VI):** `fn_is_restricted_day` denies Mon–Fri and upcoming-month public holidays (NLS-independent weekday math; month/year rollover-safe window); `trg_licence_dml_guard` and `trg_publication_dml_guard` deny DML with `-20101/-20102`; the publication guard also blocks unlicensed LIVE publications with `-20104`; the compound trigger `trg_licence_territory_compound` denies with `-20103` and audits after the statement to avoid `ORA-04091`.

**Audit log:** `AUDIT_LOG` stores user, action/table/record, old/new values, `dml_operation` and `attempt_result` (ALLOWED/DENIED). `pkg_audit_ctx.log_dml_attempt` is a `PRAGMA AUTONOMOUS_TRANSACTION`, so DENIED attempts survive the rolled-back statement — proven in tests and screenshots 18–19. Compliance queries: `database/queries/audit_log_queries.sql`.

**Access control:** least-privilege roles `role_lguard_viewer` (read-only SELECTs + EXECUTE on two functions) and `role_lguard_operator` (EXECUTE on the package and the add/publish procedures, scoped DML), mapped to the `lguard_viewer` and `lguard_operator` accounts.

**SQL injection:** static SQL everywhere possible; `sp_safe_search_titles` validates the country code with a regexp whitelist, rejects payloads (`--`, `;`, quotes, `UNION`, `DROP`, `OR 1=1`) with `-20120/-20121` while logging the DENIED attempt, and opens the cursor with bind variables (`USING`). Tested in `database/tests/52_test_security_and_sqli.sql`.

**Phase VI report:** [`docs/Phase6_report.md`](docs/Phase6_report.md) (PDF: [`docs/Reports/LicenseGuard Phase VI Report and Execution Guide.pdf`](docs/Reports/LicenseGuard%20Phase%20VI%20Report%20and%20Execution%20Guide.pdf)).

## 7. Innovation (Phase VII)

The innovation is **smart automation combined with an interactive interface**:

- **Smart automation:** the `DBMS_SCHEDULER` job `NIGHTLY_LGUARD_JOB` (`innovation/scheduler_nightly_job.sql`) runs `pkg_licence_guard.run_nightly_job` every night at 00:00, so expiry alerts are created in bulk and stale licences are marked `EXPIRED` inside the database, audited, with nobody logged in.
- **Interactive interface:** the Streamlit app (`innovation/dashboard.py`, python-oracledb thin mode) connects live to PDB `b_20251sen227_reine_lguard_db` as the least-privilege viewer account. It **displays** licence KPIs by status, a 30/60/90-day expiry radar with fee-at-risk, the costliest contracts with fee-per-day, top licensed countries, LIVE-publication coverage spot-checks through `fn_is_licensed`, and the ALLOWED/DENIED audit trail — and it **calls PL/SQL procedures** for the one write users need: the *Publish (calls PL/SQL)* tab submits `sp_publish_title(title_id, country_code, publication_id OUT)` and the search box calls `sp_safe_search_titles`.
- **All licensing rules stay in PL/SQL; the app only displays data and calls procedures.** Its account has no INSERT/UPDATE/DELETE privilege: a publish on a weekday/holiday is denied by the trigger through the app (ORA-20102/20103), an unlicensed country is blocked with ORA-20104, and both outcomes appear as DENIED in `AUDIT_LOG` — visible live on the app's Compliance tab.
- Documentation, connection instructions (environment variables only), run steps, the screenshot list and the **Streamlit Community Cloud deployment workflow** (offline snapshot mode for the cloud copy, live mode for the exam demo): [`innovation/README.md`](innovation/README.md). Evidence screenshots belong in `innovation/screenshots/`.
- Deployment tip: `python-oracledb` is deliberately excluded from `innovation/requirements.txt` because the cloud runtime's Python version has no wheels for it; the cloud app therefore runs from the PDB-exported snapshot `innovation/data/dashboard_data.json`, refreshed by re-running `python innovation/oracle_export.py` and pushing.

## 8. Data pipeline, challenges and future work

**Pipeline diagram:** [`docs/pipeline/data_pipeline.png`](docs/pipeline/data_pipeline.png) — stage-by-stage explanation in [`docs/pipeline/data_pipeline.md`](docs/pipeline/data_pipeline.md). In short: (1) CC0 Kaggle CSV kept raw in `data/raw/`; (2) read-only profiling and UNF→3NF design; (3) PDB with admin user and tablespaces; (4) SQL\*Loader staging → cleaning → parents-first load of the 13 tables; (5) the PL/SQL rule engine (functions, procedures, package, cursors, window analytics); (6) triggers that allow or deny actions plus the autonomous audit log; (7) the Streamlit dashboard and nightly scheduler reading the same PDB; (8) the final results a manager sees: KPIs, expiry radar, coverage checks, rankings and the audit trail.

**Challenges and how I solved them.**

- *Repeating groups* (1,320 multi-country and 6,789 multi-genre cells): split during staging cleaning into `TITLE_COUNTRY` / `TITLE_GENRE` junction rows instead of lists.
- *Mutating-table errors (`ORA-04091`)* when validating territory rules inside a row trigger: replaced with a compound trigger that collects affected keys in `AFTER EACH ROW` and validates/audits in `AFTER STATEMENT`.
- *DENIED audits disappearing* because the denied statement rolls back: audit logging moved into an autonomous transaction that commits independently.
- *Holiday-window correctness*: restriction window computed with `ADD_MONTHS`/`LAST_DAY` over the upcoming calendar month so month-end and December→January rollovers are safe; weekday detection uses ISO-week arithmetic so it is NLS/language independent; deterministic testing uses the simulated-date override in `pkg_audit_ctx`.
- *Data quality*: duplicate and Excel-damaged titles flagged in the dataset card and handled during cleaning; text dates converted with `TO_DATE(TRIM(...))`; durations split into numbers; 3 misplaced durations moved out of `rating`; invalid UTF-8 bytes isolated to one row and the personal `cast` column dropped anyway.
- *Loading reliability*: SQL\*Loader control file pins `CHARACTERSET UTF8` and CRLF record terminators to match the raw file exactly.
- *Maintainability*: `%TYPE`/`%ROWTYPE` anchoring, configurable business constants in the package, and a strict naming convention (`sp_ fn_ pkg_ cur_ ex_ p_ v_ c_`).

**Future work.**

- Email renewal alerts to managers (`UTL_MAIL`) and REST endpoints through ORDS so the dashboard and external systems share one secure API.
- Renewal-risk forecasting per licensor and country with Oracle Machine Learning to prioritise negotiations before expiry.
- Partition and time-purge `AUDIT_LOG`, add TDE encryption at rest, and finer per-department roles.
- Replace simulated licence data with real licensor avails through the same staging/cleaning pipeline — the schema and rule engine are already shaped for it.

## 9. References (APA 7th)

Bansal, S. (2021). *Netflix movies and TV shows* [Data set]. Kaggle. https://www.kaggle.com/datasets/shivamb/netflix-shows

Gomez-Uribe, C. A., & Hunt, N. (2016). The Netflix recommender system: Algorithms, business value, and innovation. *ACM Transactions on Management Information Systems, 6*(4), 1–19. https://doi.org/10.1145/2843948

International Telecommunication Union. (2023). *Measuring digital development: Facts and figures 2023*. ITU Publications. https://www.itu.int/en/ITU-D/Statistics/Pages/facts/default.aspx

Lobato, R. (2019). *Netflix nations: The geography of digital distribution*. New York University Press.

MovieLens / GroupLens Research & Open Rights Management Systems (e.g., Rightsline / Whip Media). (2024). *Content rights & avails management workflows in OTT distribution*. https://grouplens.org/datasets/movielens/

Oracle Corporation. (2023). *Oracle Database PL/SQL language reference (19c / 21c): Triggers, autonomous transactions, and DBMS_SCHEDULER*. Oracle Help Center. https://docs.oracle.com/en/database/oracle/oracle-database/19/lnpls/

The full research log with per-source relevance notes is [`docs/research_log/research_log.md`](docs/research_log/research_log.md).

## 10. Repository structure

```text
Reine_20251SEN227_LicenseGuard/
├── README.md                      # this file
├── data/
│   ├── raw/netflix_titles.csv     # raw CC0 dataset, untouched
│   ├── dataset_card.md            # source, licence, size, quality counts, disclosures
│   └── quality_report.txt         # profiler output backing the card
├── docs/
│   ├── research_log/research_log.md
│   ├── Proposal/project_proposal.md
│   ├── process/                   # Phase I BPMN (svg + bpmn source + documentation)
│   ├── design/                    # erd.png, data_dictionary.md, normalization.md
│   ├── pipeline/                  # data_pipeline.png + data_pipeline.md (Phase VII)
│   ├── presentation/              # B_20251SEN227_Reine_LicenseGuard_presentation.pptx + notes
│   ├── Phase6_report.md           # Phase VI report (PDF under docs/Reports/)
│   └── Reports/                   # Phase VI report and execution guide (PDF)
├── database/
│   ├── setup/                     # 01_create_pdb … 05_verify (Phase III)
│   ├── ddl/                        # 01_create_tables … 04_views (Phase IV)
│   ├── dml/                        # 05_staging_load(.ctl/.sql), 06_clean, 07_load_tables
│   ├── plsql/
│   │   ├── 00_run_all.sql, Readme.md (Phase V report)
│   │   ├── functions/  procedures/ (folder `Procedures/`)  packages/  analytics/  triggers/
│   ├── queries/audit_log_queries.sql
│   ├── tests/                     # constraint/cascade/validation/function/procedure/package/
│   │                              # transaction/compile/trigger-audit/security-SQLi/trace tests
│   └── trace/                     # SQL trace & TKPROF evidence notes
├── innovation/                    # Phase VII: dashboard.py, oracle_export.py,
│   │                              # grants_for_dashboard.sql, scheduler_nightly_job.sql,
│   │                              # requirements.txt, README.md, data/, screenshots/
├── analytics/netflix_bi_dashboard.html   # Phase II catalogue BI snapshot (static)
├── scripts/                       # profile_dataset.py, make_pipeline_diagram.py,
│                                  # make_presentation.py
└── screenshots/                   # PDB, tablespaces, DDL/load, tests, audit and trace evidence
```

> Security note: no passwords or connection secrets are committed. Setup scripts prompt for the PDB admin password, and the Phase VI viewer/operator accounts carry clearly marked placeholders that must be replaced interactively before use. The innovation layer reads credentials only from environment variables.
