/*
============================================================
Name        : SAYINZOGA Reine Esther KEZA
Student ID  : 20251SEN227
Group       : B
Project     : License Guard
Course      : INSY 8311 - Database Development with PL/SQL
Instructor  : Eric Maniraguha
Phase       : V - PL/SQL Development
File        : 00_run_tests.sql
Description : Runs Phase V verification and test scripts in the recommended order.
Run as      : REINE_ADMIN connected to service b_20251sen227_reine_lguard_db
============================================================
*/

SET DEFINE OFF
SET SERVEROUTPUT ON

@@40_verify_compile.sql
@@31_test_functions.sql
@@32_test_procedures.sql
@@34_test_transactions.sql
-- Run 33_test_package.sql manually and last because PART 2 commits the nightly job.
PROMPT Run 33_test_package.sql separately as the final test.
