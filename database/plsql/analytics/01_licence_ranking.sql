/*
============================================================
Name        : SAYINZOGA Reine Esther KEZA
Student ID  : 20251SEN227
Group       : B
Project     : License Guard
Course      : INSY 8311 - Database Development with PL/SQL
Instructor  : Eric Maniraguha
Phase       : V - PL/SQL Development
File        : 01_licence_ranking.sql
Description : Ranks titles by number of licences.
Run as      : REINE_ADMIN connected to service b_20251sen227_reine_lguard_db
============================================================
*/

-- Business question: Which titles have the greatest number of licensing agreements?
SELECT t.title_id, t.title_name, COUNT(l.licence_id) AS licence_count,
       RANK() OVER (ORDER BY COUNT(l.licence_id) DESC) AS licence_rank
FROM title t
LEFT JOIN licence l ON l.title_id = t.title_id
GROUP BY t.title_id, t.title_name
ORDER BY licence_rank, t.title_name;
