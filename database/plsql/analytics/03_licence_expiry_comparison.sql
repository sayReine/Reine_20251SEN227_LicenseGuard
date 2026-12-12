/*
============================================================
Name        : SAYINZOGA Reine Esther KEZA
Student ID  : 20251SEN227
Group       : B
Project     : License Guard
Course      : INSY 8311 - Database Development with PL/SQL
Instructor  : Eric Maniraguha
Phase       : V - PL/SQL Development
File        : 03_licence_expiry_comparison.sql
Description : Compares each licence end date with the previous licence for the same title.
Run as      : REINE_ADMIN connected to service b_20251sen227_reine_lguard_db
============================================================
*/

-- Business question: How does each licence end date compare with the previous licence for that title?
SELECT l.title_id, t.title_name, l.licence_id, l.end_date,
       LAG(l.end_date) OVER (PARTITION BY l.title_id ORDER BY l.start_date, l.licence_id) AS previous_end_date,
       l.end_date - LAG(l.end_date) OVER (PARTITION BY l.title_id ORDER BY l.start_date, l.licence_id) AS days_between_end_dates
FROM licence l
JOIN title t ON t.title_id = l.title_id
ORDER BY t.title_name, l.start_date;
