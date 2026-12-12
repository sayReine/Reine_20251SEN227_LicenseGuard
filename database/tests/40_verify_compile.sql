/*
============================================================
Name        : SAYINZOGA Reine Esther KEZA
Student ID  : 20251SEN227
Group       : B
Project     : License Guard
Course      : INSY 8311 - Database Development with PL/SQL
Instructor  : Eric Maniraguha
Phase       : V - PL/SQL Development
File        : 40_verify_compile.sql
Description : Proves that every PL/SQL object compiled without errors
Run as      : REINE_ADMIN connected to service b_20251sen227_reine_lguard_db
============================================================
*/

SET LINESIZE 200
SET DEFINE OFF
SHOW CON_NAME;

-- 1. Recompile everything once (harmless if all is valid)
BEGIN DBMS_UTILITY.COMPILE_SCHEMA(schema => USER, compile_all => FALSE); END;
/

-- 2. All 12 objects must be VALID: 5 functions, 5 procedures, 1 package, 1 package body
COLUMN object_name FORMAT A30
SELECT object_name, object_type, status, TO_CHAR(last_ddl_time, 'YYYY-MM-DD HH24:MI') AS last_compiled
FROM   user_objects
WHERE  object_type IN ('FUNCTION', 'PROCEDURE', 'PACKAGE', 'PACKAGE BODY')
ORDER  BY object_type, object_name;

SELECT COUNT(*) AS valid_plsql_objects        -- expect 12
FROM   user_objects
WHERE  object_type IN ('FUNCTION', 'PROCEDURE', 'PACKAGE', 'PACKAGE BODY') AND status = 'VALID';

-- 3. The error list must be EMPTY
SELECT name, type, line, position, text
FROM   user_errors
ORDER  BY name, type, sequence;                -- expect: no rows selected

-- 4. Nothing invalid anywhere in the schema
SELECT object_name, object_type, status FROM user_objects WHERE status <> 'VALID';   -- expect: no rows

-- 5. Which objects depend on the package (proof of grouping)
SELECT name, type FROM user_dependencies
WHERE  referenced_name = 'PKG_LICENCE_GUARD' AND referenced_type = 'PACKAGE'
ORDER  BY name;
