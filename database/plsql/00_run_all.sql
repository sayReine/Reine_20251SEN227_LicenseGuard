/*
============================================================
Name        : SAYINZOGA Reine Esther KEZA
Student ID  : 20251SEN227
Group       : B
Project     : License Guard
Course      : INSY 8311 - Database Development with PL/SQL
Instructor  : Eric Maniraguha
Phase       : V - PL/SQL Development
File        : 00_run_all.sql
Description : Compiles all Phase V package, function and procedure objects in dependency order.
Run as      : REINE_ADMIN connected to service b_20251sen227_reine_lguard_db
============================================================
*/

SET DEFINE OFF
SET SERVEROUTPUT ON

@@packages/01_pkg_licence_guard_spec.sql
@@functions/02_fn_is_valid_country.sql
@@functions/03_fn_is_licensed.sql
@@functions/04_fn_days_remaining.sql
@@functions/05_fn_licence_daily_cost.sql
@@functions/06_fn_get_title_id.sql
@@procedures/07_sp_add_licence.sql
@@procedures/08_sp_renew_licence.sql
@@procedures/09_sp_publish_title.sql
@@procedures/10_sp_cancel_licence.sql
@@procedures/11_sp_generate_alerts.sql
@@packages/12_pkg_licence_guard_body.sql

PROMPT Phase V PL/SQL object creation finished. Run tests/40_verify_compile.sql next.
