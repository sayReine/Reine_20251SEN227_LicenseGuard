/*
============================================================
Name        : SAYINZOGA Reine Esther KEZA
Student ID  : 20251SEN227
Group       : B
Project     : License Guard
Course      : INSY 8311 - Database Development with PL/SQL
Instructor  : Eric Maniraguha
Phase       : VI - Advanced Programming and Auditing
File        : 03_fn_is_restricted_day.sql
Description : Checks whether a date is a weekday (Mon-Fri) or a public holiday of the upcoming month.
Run as      : REINE_ADMIN connected to service b_20251sen227_reine_lguard_db
============================================================
*/

CREATE OR REPLACE FUNCTION fn_is_restricted_day(
  p_check_date IN DATE DEFAULT NULL,
  p_reason     OUT VARCHAR2
) RETURN NUMBER
IS
  v_date            DATE := TRUNC(NVL(p_check_date, pkg_audit_ctx.get_effective_date));
  v_day_iso         PLS_INTEGER;
  v_day_name        VARCHAR2(20);
  v_upcoming_start  DATE;
  v_upcoming_end    DATE;
  v_holiday_name    holidays.holiday_name%TYPE;
BEGIN
  -- 0=Mon, 1=Tue, 2=Wed, 3=Thu, 4=Fri, 5=Sat, 6=Sun (NLS-independent)
  v_day_iso  := TRUNC(v_date) - TRUNC(v_date, 'IW');
  v_day_name := TRIM(TO_CHAR(v_date, 'Day', 'NLS_DATE_LANGUAGE=ENGLISH'));

  IF v_day_iso BETWEEN 0 AND 4 THEN
    p_reason := 'Weekday restriction (' || v_day_name || ', ' || TO_CHAR(v_date, 'YYYY-MM-DD') ||
                '): DML changes on LicenseGuard tables are forbidden Monday through Friday.';
    RETURN 1;
  END IF;

  -- Upcoming month window (handles month-end and Dec -> Jan year rollover automatically)
  v_upcoming_start := ADD_MONTHS(TRUNC(v_date, 'MM'), 1);
  v_upcoming_end   := LAST_DAY(v_upcoming_start);

  BEGIN
    SELECT holiday_name
      INTO v_holiday_name
      FROM holidays
     WHERE TRUNC(holiday_date) = v_date
        OR (TRUNC(holiday_date) BETWEEN v_upcoming_start AND v_upcoming_end
            AND TO_CHAR(holiday_date, 'MM-DD') = TO_CHAR(v_date, 'MM-DD'))
     FETCH FIRST 1 ROW ONLY;

    p_reason := 'Public holiday restriction (' || v_holiday_name || ' on ' ||
                TO_CHAR(v_date, 'YYYY-MM-DD') || '): DML changes are forbidden.';
    RETURN 1;
  EXCEPTION
    WHEN NO_DATA_FOUND THEN
      p_reason := 'Allowed: Weekend (' || v_day_name || ') and not a public holiday.';
      RETURN 0;
  END;
END fn_is_restricted_day;
/
