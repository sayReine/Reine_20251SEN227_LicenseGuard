/*
============================================================
Name        : SAYINZOGA Reine Esther KEZA
Student ID  : 20251SEN227
Group       : B
Project     : License Guard
Course      : INSY 8311 - Database Development with PL/SQL
Instructor  : Eric Maniraguha
Phase       : V - PL/SQL Development
File        : 02_country_licence_ranking.sql
Description : Ranks countries by the number of titles licensed there.
Run as      : REINE_ADMIN connected to service b_20251sen227_reine_lguard_db
============================================================
*/

-- Business question: Which countries have the largest licensed catalogue?
SELECT c.country_code, c.country_name, COUNT(DISTINCT l.title_id) AS licensed_titles,
       DENSE_RANK() OVER (ORDER BY COUNT(DISTINCT l.title_id) DESC) AS country_rank
FROM country c
LEFT JOIN licence_territory lt ON lt.country_code = c.country_code
LEFT JOIN licence l ON l.licence_id = lt.licence_id AND l.status = 'ACTIVE'
GROUP BY c.country_code, c.country_name
ORDER BY country_rank, c.country_name;
