/*
============================================================
Name        : SAYINZOGA Reine Esther KEZA
Student ID  : 20251SEN227
Group       : B
Project     : License Guard
Course      : INSY 8311 - Database Development with PL/SQL
Instructor  : Eric Maniraguha
Phase       : VI - Advanced Programming and Auditing
File        : 52_test_security_and_sqli.sql
Description : Tests SQL injection protection and least-privilege user restrictions.
Run as      : REINE_ADMIN connected to service b_20251sen227_reine_lguard_db
============================================================
*/

SET SERVEROUTPUT ON SIZE UNLIMITED
SET DEFINE OFF

SHOW CON_NAME;
SELECT SYS_CONTEXT('USERENV','CON_NAME') AS pdb, USER AS connected_user FROM dual;

DECLARE
  v_cur   SYS_REFCURSOR;
  v_code  NUMBER;
  v_msg   VARCHAR2(400);
  v_id    NUMBER;
  v_show  VARCHAR2(30);
  v_name  VARCHAR2(300);
  v_lic   NUMBER;
  v_stat  VARCHAR2(30);
BEGIN
  DBMS_OUTPUT.PUT_LINE('=== TEST 1: SAFE PARAMETERIZED SEARCH (VALID INPUT) ===');
  sp_safe_search_titles('Karl', 'RW', v_cur);
  FETCH v_cur INTO v_id, v_show, v_name, v_lic, v_stat;
  CLOSE v_cur;
  DBMS_OUTPUT.PUT_LINE('PASS | Valid search executed safely via bind variables.');

  DBMS_OUTPUT.PUT_LINE('=== TEST 2: SQL INJECTION ATTEMPT IN KEYWORD ===');
  BEGIN
    sp_safe_search_titles(''' OR 1=1 --', 'RW', v_cur);
    DBMS_OUTPUT.PUT_LINE('FAIL | SQL injection payload was not blocked!');
  EXCEPTION
    WHEN OTHERS THEN
      v_code := SQLCODE;
      v_msg  := SQLERRM;
      DBMS_OUTPUT.PUT_LINE('PASS | SQL injection blocked with ' || v_code || ': ' || v_msg);
  END;

  DBMS_OUTPUT.PUT_LINE('=== TEST 3: SQL INJECTION ATTEMPT IN COUNTRY CODE ===');
  BEGIN
    sp_safe_search_titles('Movie', 'RW'' UNION SELECT * FROM dual--', v_cur);
    DBMS_OUTPUT.PUT_LINE('FAIL | Country SQLi payload was not blocked!');
  EXCEPTION
    WHEN OTHERS THEN
      v_code := SQLCODE;
      v_msg  := SQLERRM;
      DBMS_OUTPUT.PUT_LINE('PASS | Country SQL injection blocked with ' || v_code || ': ' || v_msg);
  END;
END;
/
