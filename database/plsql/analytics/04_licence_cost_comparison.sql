/*
============================================================
Name        : SAYINZOGA Reine Esther KEZA
Student ID  : 20251SEN227
Group       : B
Project     : License Guard
Course      : INSY 8311 - Database Development with PL/SQL
Instructor  : Eric Maniraguha
Phase       : V - PL/SQL Development
File        : 04_licence_cost_comparison.sql
Description : Compares licence fees with the overall average fee.
Run as      : REINE_ADMIN connected to service b_20251sen227_reine_lguard_db
============================================================
*/

-- Business question: Which licences cost more or less than the average licence fee?
SELECT l.licence_id, t.title_name, l.fee,
       ROUND(AVG(l.fee) OVER (), 2) AS average_licence_fee,
       ROUND(l.fee - AVG(l.fee) OVER (), 2) AS difference_from_average
FROM licence l
JOIN title t ON t.title_id = l.title_id
ORDER BY l.fee DESC;
