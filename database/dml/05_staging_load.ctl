-- SQL*Loader control file for staging (Way B in 05_staging_load.sql)
-- Student: SAYINZOGA Reine Esther KEZA | 20251SEN227 | Group B | License Guard
LOAD DATA
CHARACTERSET UTF8
INFILE 'netflix_titles.csv' "str '\r\n'"
BADFILE 'stg_netflix.bad'
APPEND
INTO TABLE stg_netflix
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
TRAILING NULLCOLS
(
  show_id      CHAR(50),
  show_type    CHAR(50),
  title        CHAR(500),
  director     CHAR(1000),
  cast_list    CHAR(4000),
  country      CHAR(500),
  date_added   CHAR(100),
  release_year CHAR(20),
  rating       CHAR(50),
  duration     CHAR(50),
  listed_in    CHAR(500),
  description  CHAR(4000)
)
