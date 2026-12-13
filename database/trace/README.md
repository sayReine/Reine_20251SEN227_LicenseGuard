# SQL trace and TKPROF evidence (Phase VI/VII)

**Student:** SAYINZOGA Reine Esther KEZA | **ID:** 20251SEN227 | **Group:** B | **PDB:** `b_20251sen227_reine_lguard_db`

## What was traced

`database/tests/53_sql_trace_transactions.sql` and Part 10 of `database/plsql/triggers/00_run_phase6.sql` enable a level-12 10046 trace for two named transactions and turn it off afterwards:

- `LGUARD_TX1_ALERTS` - bulk alert generation through `sp_generate_alerts` (explicit cursor + BULK COLLECT + FORALL).
- `LGUARD_TX2_DML_ANALYTICS` - set-based fee aggregation over the joined licence/title/licensor/territory tables plus traced DML.

Trace directory shown by: `SELECT value FROM v$diag_info WHERE name = 'Diag Trace';`

## How to produce the TKPROF output

Run TKPROF on the two trace files found in the diagnostic trace directory (names contain the identifiers above), for example:

```text
tkprof <diag_trace_path>_<sid>_LGUARD_TX1_ALERTS.trc tkprof_tx1_alerts.txt explain=reine_admin/<password>@b_20251sen227_reine_lguard_db sys=no sorts=prsela
tkprof <diag_trace_path>_<sid>_LGUARD_TX2_DML_ANALYTICS.trc tkprof_tx2_dml_analytics.txt sys=no
```

Store the resulting `.txt` summaries in this folder (`tkprof_tx1_alerts.txt`, `tkprof_tx2_dml_analytics.txt`).

## What the comparison shows

The Phase VI findings (see `docs/Phase6_report.md`): the bulk/set-based transaction parses once and executes with bind variables, giving a lower parse-to-execute ratio, fewer recursive SQL calls and less CPU/elapsed time than row-by-row processing. Screenshots `20_sql_trace_transactions_1.png` and `20_sql_trace_transactions_2.png` in `screenshots/` show the traced transactions running against the PDB.
