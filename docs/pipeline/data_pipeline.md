# Data pipeline - LicenseGuard (Phase VII)

**Student:** SAYINZOGA Reine Esther KEZA | **ID:** 20251SEN227 | **Group:** B | **PDB:** `b_20251sen227_reine_lguard_db`

Diagram: [`docs/pipeline/data_pipeline.png`](data_pipeline.png) (drawn with the committed script `scripts/make_pipeline_diagram.py`, matplotlib 3.9). The same image is embedded on slide 9 of the final presentation.

## The eight stages

| # | Stage | Phase | What happened (with evidence) |
|---|---|---|---|
| 1 | Data source | 0, II | Kaggle dataset *Netflix Movies and TV Shows* (`netflix_titles.csv`), CC0 1.0 licence, 8,809 records, 12 columns, 3.5 MB. The raw file is kept untouched in `data/raw/`; the measured quality profile lives in [`data/dataset_card.md`](../../data/dataset_card.md). |
| 2 | Quality check & design | II | `scripts/profile_dataset.py` counted the issues (2,634 missing directors, 831 missing countries, 1,320 multi-country and 6,789 multi-genre cells, 3 duplicate pairs, text dates/durations, 12 invalid UTF-8 bytes). UNF -> 1NF -> 2NF -> 3NF walkthrough in `docs/design/normalization.md`; final model in `docs/design/erd.png` and `docs/design/data_dictionary.md`. |
| 3 | Database | III | Pluggable database `b_20251SEN227_reine_lguard_db` with admin user `REINE_ADMIN`, tablespaces `LGUARD_DATA` (100M autoextend to 1G), `LGUARD_IDX` (50M to 500M) and `LGUARD_TEMP`; archive-log mode checked (`database/setup/`). |
| 4 | Cleaning & loading | IV | SQL*Loader control file (`05_staging_load.ctl`, UTF8, CRLF-aware) loads the raw CSV into `STG_NETFLIX`; `06_clean.sql` trims text, splits comma lists into link rows, converts `date_added` text to DATE and durations to numbers, maps country names to ISO codes, moves the 3 misplaced durations out of `rating`, drops `director`/`cast` (personal data) and the 14 empty columns; `07_load_tables.sql` loads the 13 tables parents-first and generates the disclosed simulated licence data (600 licences, ~1,500 territories, ~1,400 publications, ~80 renewals, alerts). |
| 5 | Business logic | V | 5 functions (`fn_is_licensed`, `fn_days_remaining`, `fn_licence_daily_cost`, `fn_is_valid_country`, `fn_get_title_id`), 5 procedures (`sp_add_licence`, `sp_renew_licence`, `sp_publish_title`, `sp_cancel_licence`, `sp_generate_alerts` with explicit cursor + BULK COLLECT/FORALL), the package `pkg_licence_guard` (constants, expiry update, ref-cursor reports, nightly orchestration) and 5 window-function analytics scripts (`database/plsql/`). |
| 6 | Rules, security & auditing | VI | `fn_is_restricted_day` (Mon-Fri + upcoming-month public holidays), simple DML-guard triggers on LICENCE/PUBLICATION (-20101/-20102), the compound territory trigger (-20103, avoids ORA-04091), the publication geo-compliance block (-20104), autonomous-transaction audit logging of ALLOWED/DENIED attempts (`pkg_audit_ctx`), least-privilege roles and the SQL-injection-safe bind-variable search (`database/plsql/triggers/`). |
| 7 | Innovation | VII | The Streamlit app (`innovation/dashboard.py`) connects live to the PDB through the least-privilege viewer account: it **displays** licence KPIs, expiry horizons, cost rankings, coverage spot-checks through `fn_is_licensed` and the DENIED audit trail, and its Publish tab **calls the PL/SQL procedure `sp_publish_title`** (the search box calls `sp_safe_search_titles`); the `DBMS_SCHEDULER` job `NIGHTLY_LGUARD_JOB` runs `pkg_licence_guard.run_nightly_job` every night (`innovation/`). |
| 8 | Final results | VII | What the user finally sees: the dashboard tabs (overview KPIs, 30/60/90-day expiry radar, costliest contracts with fee-per-day, LIVE publications vs licence coverage, DENIED audit trail) and the alert/renewal decisions managers take from them; plus the ranked analytics queries for titles, countries and cumulative spend. |

## Reading the diagram

Stages 1-4 move the data (source -> profiled design -> PDB -> cleaned and loaded tables), stages 5-6 enforce the rules inside Oracle (PL/SQL engine, triggers, RBAC, audit), and stages 7-8 expose live results (read-only dashboard, nightly scheduler, manager decisions).
