/*
============================================================
Name        : SAYINZOGA Reine Esther KEZA
Student ID  : 20251SEN227
Group       : B
Project     : License Guard
Course      : INSY 8311 - Database Development with PL/SQL
Instructor  : Eric Maniraguha
Phase       : V - PL/SQL Development
File        : 05_licence_cost_running_total.sql
Description : Calculates cumulative licence fees by start date.
Run as      : REINE_ADMIN connected to service b_20251sen227_reine_lguard_db
============================================================
*/

-- Business question: How does the total value of licence fees accumulate over time?
SELECT l.licence_id, l.start_date, t.title_name, l.fee,
       SUM(l.fee) OVER (
         ORDER BY l.start_date, l.licence_id
         ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
       ) AS cumulative_licence_fees
FROM licence l
JOIN title t ON t.title_id = l.title_id
ORDER BY l.start_date, l.licence_id;
