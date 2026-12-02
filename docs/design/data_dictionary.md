# Data dictionary - License Guard (Phase IV: Oracle design)

**Name:** SAYINZOGA Reine Esther KEZA | **Student ID:** 20251SEN227 | **Group:** B | **Project:** License Guard
**Course:** INSY 8311 - Database Development with PL/SQL | **Database:** `b_20251sen227_reine_lguard_db` (schema `REINE_ADMIN`)

This file extends the Phase II data dictionary. Phase II had no data types; Phase IV adds data type, size, NULL / NOT NULL, constraint name and the reason for each column. Every constraint has a name (no `SYS_C...`) and is ENABLED and VALIDATED.

## 1. The 13 tables at a glance

| # | Table | Source | Rows (expected after load) | Why it exists (one line) |
|---|---|---|---|---|
| 1 | COUNTRY | reference | 124 | Countries (production and licence territory) |
| 2 | RATING | raw file | 15 | Audience labels and their meaning |
| 3 | GENRE | raw file | 42 | List of genres |
| 4 | TITLE | raw file | 8,805 | One film or series |
| 5 | TITLE_GENRE | raw file | 19,319 | Links titles and genres (many-to-many) |
| 6 | TITLE_COUNTRY | raw file | 10,009 | Links titles and production countries (many-to-many) |
| 7 | LICENSOR | simulated | 24 | Companies that give licences |
| 8 | LICENCE | simulated | 600 | Contract: a title may be shown for a period |
| 9 | LICENCE_TERRITORY | simulated | about 1,500 | Countries covered by a licence |
| 10 | PUBLICATION | simulated | about 1,400 | Where a title is live |
| 11 | RENEWAL | simulated | about 80 | History of licence extensions |
| 12 | ALERT | simulated | varies (depends on today's date) | Expiry warnings |
| 13 | AUDIT_LOG | simulated | 12 | Record of changes and blocked actions |

Helper tables that are **not** part of the ERD (they only exist to load and clean the data): `STG_NETFLIX` (raw staging), `STG_CLEAN`, `STG_GENRE_LINK`, `STG_COUNTRY_LINK`, `CLEAN_LOG`.

## 2. Table by table

### COUNTRY

**Purpose:** One row per country. Used for where a title was made AND where a licence is allowed.

**Normalization (3NF):** 3NF. Country name and region depend only on the country code. In the raw file the name was typed again and again (transitive dependency), so it was moved to its own table.

**Keys:** Natural primary key: the 2-letter ISO code. It is short, official and never repeats, so an extra number is not needed. Unique: country_code and country_name.

| Column | Data type | Null? | Constraint | Why / description |
|---|---|---|---|---|
| country_code | VARCHAR2(2) | No | PK pk_country; CK ck_country_country_code (2 capital letters) | The official 2-letter code, for example RW. It is the key, so it can never be empty or repeated. The check blocks wrong codes like 'rwa' or '1A'. |
| country_name | VARCHAR2(100) | No | NOT NULL nn_country_country_name; UQ uq_country_country_name | The name people read. Required, and unique so the same country cannot be listed twice. |
| region | VARCHAR2(60) | Yes | - | The world area (UN sub-region), used for reports. Optional because it is extra information. |

### RATING

**Purpose:** One row per audience label (TV-MA, PG-13 ...) with a plain-words meaning.

**Normalization (3NF):** 3NF. In the raw file the audience depends on the rating, not on the title (title -> rating -> audience is a transitive dependency), so it was moved here.

**Keys:** Natural primary key: the label itself (TV-MA). It is short, official and unique.

| Column | Data type | Null? | Constraint | Why / description |
|---|---|---|---|---|
| rating_code | VARCHAR2(10) | No | PK pk_rating | The label exactly as published. It is the key, so it is required and unique. |
| audience_group | VARCHAR2(60) | No | NOT NULL nn_rating_audience_group | Plain words (Adults, Teens 14+). Required: a label without a meaning is useless. |

### GENRE

**Purpose:** One row per genre (Dramas, Comedies ...).

**Normalization (3NF):** 3NF. 19,319 title-genre links used only 42 names (after merging 6 spellings). The names were repeated text (update anomaly), so each name is stored once.

**Keys:** Surrogate key (identity number): the name is text and could be corrected later; a number never changes. Unique: genre_name.

| Column | Data type | Null? | Constraint | Why / description |
|---|---|---|---|---|
| genre_id | NUMBER(10) | No | PK pk_genre (identity) | Automatic number. Small and fast for joins, and it never changes even if the name is corrected. |
| genre_name | VARCHAR2(80) | No | NOT NULL nn_genre_genre_name; UQ uq_genre_genre_name | Name of the genre. Required and unique so the same genre is not stored twice. |

### TITLE

**Purpose:** One film or series. One record of the raw file becomes one row.

**Normalization (3NF):** 3NF. Every column describes the title only. The repeating lists (genre, country) went to junction tables; the rating meaning went to RATING; the duration unit is not stored because it is decided by content_type (Movie = minutes, TV Show = seasons).

**Keys:** Surrogate key title_id (identity). source_show_id (s1, s2 ...) is the key from the raw file, kept UNIQUE so every title can be traced back to its source row.

| Column | Data type | Null? | Constraint | Why / description |
|---|---|---|---|---|
| title_id | NUMBER(10) | No | PK pk_title (identity) | Our own automatic number. Other tables point to it. |
| source_show_id | VARCHAR2(20) | No | NOT NULL nn_title_source_show_id; UQ uq_title_source_show_id | The show_id of the raw file (s13). Unique so the same source row cannot be loaded twice; it also proves where the data came from. |
| title_name | VARCHAR2(300) | No | NOT NULL nn_title_title_name | Name of the film or series. Required; the longest name in the file is 104 characters. |
| content_type | VARCHAR2(20) | No | NOT NULL nn_title_content_type; CK ck_title_content_type | Movie or TV Show. The check allows only these two values and also tells us the unit of duration_value. |
| release_year | NUMBER(4) | Yes | CK ck_title_release_year (1888-2100) | Year it was first released. Optional. The check blocks impossible years (1888 is the first film ever made). |
| date_added | DATE | Yes | - | Day the platform added the title (text in the raw file, converted to DATE). Optional: 10 titles have no date. |
| duration_value | NUMBER(4) | Yes | CK ck_title_duration_value (> 0) | Minutes for a Movie, seasons for a TV Show. A number, so we can calculate with it. Optional because it could be missing. |
| description | VARCHAR2(1000) | Yes | - | Short summary text. The longest in the file is 248 characters, so 1000 is safe. |
| rating_code | VARCHAR2(10) | Yes | FK fk_title_rating -> RATING (ON DELETE SET NULL) | The audience rating. Optional because 7 titles have no valid rating. |

### TITLE_GENRE

**Purpose:** Junction: a title has many genres, a genre has many titles.

**Normalization (3NF):** 3NF. Resolves the many-to-many link and removes the repeating group (the genre list in one cell). Has no other column.

**Keys:** Composite primary key (title_id, genre_id): the pair is already unique, so no extra number is needed. It also blocks the same genre twice on one title.

| Column | Data type | Null? | Constraint | Why / description |
|---|---|---|---|---|
| title_id | NUMBER(10) | No | PK pk_title_genre (part 1); FK fk_title_genre_title -> TITLE (CASCADE) | The title. Part of the key. |
| genre_id | NUMBER(10) | No | PK pk_title_genre (part 2); FK fk_title_genre_genre -> GENRE (NO ACTION) | The genre. Part of the key. |

### TITLE_COUNTRY

**Purpose:** Junction: the countries where a title was MADE (not where it is licensed).

**Normalization (3NF):** 3NF. Resolves the many-to-many link and removes the repeating group (the country list in one cell).

**Keys:** Composite primary key (title_id, country_code).

| Column | Data type | Null? | Constraint | Why / description |
|---|---|---|---|---|
| title_id | NUMBER(10) | No | PK pk_title_country (part 1); FK fk_title_country_title -> TITLE (CASCADE) | The title. Part of the key. |
| country_code | VARCHAR2(2) | No | PK pk_title_country (part 2); FK fk_title_country_country -> COUNTRY (NO ACTION) | The production country. Part of the key. |

### LICENSOR

**Purpose:** Studio or distributor that owns the content. Simulated (invented companies).

**Normalization (3NF):** 3NF. Company data is stored once here, not repeated on every licence (transitive dependency removed).

**Keys:** Surrogate key licensor_id. Unique: licensor_name.

| Column | Data type | Null? | Constraint | Why / description |
|---|---|---|---|---|
| licensor_id | NUMBER(10) | No | PK pk_licensor (identity) | Automatic number. |
| licensor_name | VARCHAR2(200) | No | NOT NULL nn_licensor_licensor_name; UQ uq_licensor_licensor_name | Company name. Required and unique so a company is not stored twice. |
| country_code | VARCHAR2(2) | Yes | FK fk_licensor_country -> COUNTRY (ON DELETE SET NULL) | Country where the company is based. Optional. |

### LICENCE

**Purpose:** Contract that allows one title to be shown for a period. Simulated.

**Normalization (3NF):** 3NF. Every column depends on licence_id only. The licensed countries are NOT a list in this table: they are rows in LICENCE_TERRITORY.

**Keys:** Surrogate key licence_id. Unique combination (title_id, licensor_id, start_date) so the same contract cannot be entered twice.

| Column | Data type | Null? | Constraint | Why / description |
|---|---|---|---|---|
| licence_id | NUMBER(10) | No | PK pk_licence (identity) | Automatic number. |
| title_id | NUMBER(10) | No | NOT NULL; FK fk_licence_title -> TITLE (NO ACTION); UQ uq_licence_title_licensor_start (part) | The licensed title. Required: a licence is always for one title. |
| licensor_id | NUMBER(10) | No | NOT NULL; FK fk_licence_licensor -> LICENSOR (NO ACTION); UQ uq_licence_title_licensor_start (part) | Who gave the licence. Required. |
| start_date | DATE | No | NOT NULL nn_licence_start_date; UQ uq_licence_title_licensor_start (part) | First day the licence is valid. |
| end_date | DATE | No | NOT NULL nn_licence_end_date; CK ck_licence_end_date (end_date > start_date) | Last day the licence is valid. The check protects business rule: end must be after start. |
| fee | NUMBER(12,2) | No | NOT NULL nn_licence_fee; CK ck_licence_fee (>= 0) | Agreed price. Money needs 2 decimals. It cannot be negative. |
| status | VARCHAR2(20) | No | NOT NULL nn_licence_status; CK ck_licence_status; DEFAULT 'ACTIVE' | ACTIVE, EXPIRED or CANCELLED. The check blocks other words. New licences start as ACTIVE. |

### LICENCE_TERRITORY

**Purpose:** Junction: the countries a licence covers. This table decides where a title may be shown.

**Normalization (3NF):** 3NF. Resolves the many-to-many link between LICENCE and COUNTRY; one row per country instead of a list.

**Keys:** Composite primary key (licence_id, country_code).

| Column | Data type | Null? | Constraint | Why / description |
|---|---|---|---|---|
| licence_id | NUMBER(10) | No | PK pk_licence_territory (part 1); FK fk_licence_territory_licence -> LICENCE (CASCADE) | The licence. Part of the key. |
| country_code | VARCHAR2(2) | No | PK pk_licence_territory (part 2); FK fk_licence_territory_country -> COUNTRY (NO ACTION) | The country covered. Part of the key. |

### PUBLICATION

**Purpose:** Where a title is live (or was). The Phase V publication trigger will check this table.

**Normalization (3NF):** 3NF. One row = one title live in one country. Date and status describe that event only.

**Keys:** Surrogate key publication_id: the same title can be published, removed and published again in one country, so (title, country) is not unique.

| Column | Data type | Null? | Constraint | Why / description |
|---|---|---|---|---|
| publication_id | NUMBER(10) | No | PK pk_publication (identity) | Automatic number. |
| title_id | NUMBER(10) | No | NOT NULL; FK fk_publication_title -> TITLE (NO ACTION) | The published title. Publication history must be kept. |
| country_code | VARCHAR2(2) | No | NOT NULL; FK fk_publication_country -> COUNTRY (NO ACTION) | The country where it is live. This is the country the licence must cover. |
| publish_date | DATE | No | NOT NULL nn_publication_publish_date; DEFAULT SYSDATE | Day it went live. Default is today, so the person does not need to type it. |
| status | VARCHAR2(20) | No | NOT NULL nn_publication_status; CK ck_publication_status; DEFAULT 'LIVE' | LIVE or UNPUBLISHED. The check blocks other words. |

### RENEWAL

**Purpose:** History of licence extensions.

**Normalization (3NF):** 3NF. Each row describes one renewal event of one licence.

**Keys:** Surrogate key renewal_id: a licence can be renewed many times.

| Column | Data type | Null? | Constraint | Why / description |
|---|---|---|---|---|
| renewal_id | NUMBER(10) | No | PK pk_renewal (identity) | Automatic number. |
| licence_id | NUMBER(10) | No | NOT NULL; FK fk_renewal_licence -> LICENCE (CASCADE) | The licence that was renewed. A renewal means nothing without its licence. |
| old_end_date | DATE | No | NOT NULL nn_renewal_old_end_date | End date before the renewal. |
| new_end_date | DATE | No | NOT NULL nn_renewal_new_end_date; CK ck_renewal_new_end_date (> old_end_date) | End date after the renewal. The check makes sure a renewal really makes the licence longer. |
| renewal_date | DATE | No | NOT NULL nn_renewal_renewal_date; DEFAULT SYSDATE | Day the renewal was recorded (today by default). |
| approved_by | VARCHAR2(100) | No | NOT NULL nn_renewal_approved_by | Username of the approver (no real names). |

### ALERT

**Purpose:** Expiry warnings made by the nightly job.

**Normalization (3NF):** 3NF. Each row is one warning for one licence in one country.

**Keys:** Surrogate key alert_id: the same licence can raise many alerts.

| Column | Data type | Null? | Constraint | Why / description |
|---|---|---|---|---|
| alert_id | NUMBER(10) | No | PK pk_alert (identity) | Automatic number. |
| licence_id | NUMBER(10) | No | NOT NULL; FK fk_alert_licence -> LICENCE (CASCADE) | The licence about to end. An alert is useless without its licence. |
| country_code | VARCHAR2(2) | No | NOT NULL; FK fk_alert_country -> COUNTRY (NO ACTION) | The country concerned. |
| alert_date | DATE | No | NOT NULL nn_alert_alert_date; DEFAULT SYSDATE | Day the alert was created (today by default). |
| days_left | NUMBER(6) | No | NOT NULL nn_alert_days_left; CK ck_alert_days_left (>= 0) | Days left on that day. Cannot be negative. |
| status | VARCHAR2(20) | No | NOT NULL nn_alert_status; CK ck_alert_status; DEFAULT 'OPEN' | OPEN or CLOSED. New alerts start as OPEN. |

### AUDIT_LOG

**Purpose:** Record of changes and blocked actions. Has NO foreign key on purpose, so a log line survives when the row it talks about is deleted.

**Normalization (3NF):** 3NF. Each row describes one event. record_id is plain text, not a key.

**Keys:** Surrogate key log_id (identity). Nothing else is unique: many events can look the same.

| Column | Data type | Null? | Constraint | Why / description |
|---|---|---|---|---|
| log_id | NUMBER(10) | No | PK pk_audit_log (identity) | Automatic number; also shows the order of events. |
| db_user | VARCHAR2(128) | No | NOT NULL nn_audit_log_db_user; DEFAULT SYS_CONTEXT('USERENV','SESSION_USER') | Database user who acted. Filled automatically so nobody can forget it. |
| action | VARCHAR2(30) | No | NOT NULL nn_audit_log_action; CK ck_audit_log_action | INSERT, UPDATE, DELETE or BLOCKED. The check blocks other words. |
| table_name | VARCHAR2(128) | No | NOT NULL nn_audit_log_table_name | Table concerned. |
| record_id | VARCHAR2(100) | Yes | - | Identifier of the affected row, as text so it works for every table. |
| old_value | CLOB | Yes | - | Value before the change. CLOB because it can be long. |
| new_value | CLOB | Yes | - | Value after the change. |
| logged_at | TIMESTAMP | No | NOT NULL nn_audit_log_logged_at; DEFAULT SYSTIMESTAMP | Exact date and time. Filled automatically. |

## 3. Referential actions: what Oracle supports (completed in my own words)

| Rule | Oracle support | What happens to the child rows when the parent changes | When and why I would use it |
|---|---|---|---|
| ON DELETE CASCADE | Supported | When I delete the parent row, Oracle deletes all its child rows automatically. | When the child is only a detail of the parent and has no meaning alone. Example: the genre links of a title, or the renewals of a licence. |
| ON DELETE SET NULL | Supported (FK column must allow NULL) | When I delete the parent row, the child rows stay and their FK column becomes NULL. | When the child is important by itself and the link is optional. Example: a title stays even if its rating label is deleted. |
| NO ACTION / RESTRICT | NO ACTION is the Oracle default (I write nothing). RESTRICT is not supported in Oracle. | Oracle refuses to delete the parent while child rows exist (error ORA-02292). | When history must never be lost: licences, publications, and reference lists that are in use. |
| ON UPDATE CASCADE | Not supported in Oracle | Not available: Oracle does not change the child keys when a parent key changes. | I avoid the need for it (see section 5). |

## 4. Foreign-key decision table (all 15 foreign keys)

| Foreign key name | Child table | Parent table | Rule chosen | Why this rule |
|---|---|---|---|---|
| fk_title_rating | TITLE | RATING | ON DELETE SET NULL | A title must stay on record even if a rating label is removed; it just becomes 'no rating'. |
| fk_title_genre_title | TITLE_GENRE | TITLE | ON DELETE CASCADE | A genre link cannot exist without its title, so it goes away with it. |
| fk_title_genre_genre | TITLE_GENRE | GENRE | NO ACTION | A genre that is in use must not disappear silently from many titles. |
| fk_title_country_title | TITLE_COUNTRY | TITLE | ON DELETE CASCADE | A country link cannot exist without its title. |
| fk_title_country_country | TITLE_COUNTRY | COUNTRY | NO ACTION | A country used by titles must not be deleted by mistake. |
| fk_licensor_country | LICENSOR | COUNTRY | ON DELETE SET NULL | The licensor stays; we only lose the country detail (it was optional). |
| fk_licence_title | LICENCE | TITLE | NO ACTION | Licence history (money and dates) must never be lost because a title was deleted. |
| fk_licence_licensor | LICENCE | LICENSOR | NO ACTION | Contracts must never be lost because a licensor was deleted. |
| fk_licence_territory_licence | LICENCE_TERRITORY | LICENCE | ON DELETE CASCADE | The countries of a licence have no meaning without the licence. |
| fk_licence_territory_country | LICENCE_TERRITORY | COUNTRY | NO ACTION | A country covered by a licence must not be deleted. |
| fk_publication_title | PUBLICATION | TITLE | NO ACTION | Publication history must be kept (audit and legal proof). |
| fk_publication_country | PUBLICATION | COUNTRY | NO ACTION | A country with publications must not be deleted. |
| fk_renewal_licence | RENEWAL | LICENCE | ON DELETE CASCADE | Renewal lines are details of one licence and have no meaning alone. |
| fk_alert_licence | ALERT | LICENCE | ON DELETE CASCADE | An alert about a deleted licence is useless. |
| fk_alert_country | ALERT | COUNTRY | NO ACTION | A country with alerts must not be deleted. |

Count: 5 x ON DELETE CASCADE, 2 x ON DELETE SET NULL, 8 x NO ACTION. Both SET NULL columns (`title.rating_code`, `licensor.country_code`) are nullable, as Oracle requires.

Demonstrated in `database/tests/09_cascade_tests.sql`.

## 5. How I handle key updates in Oracle (no ON UPDATE CASCADE)

Oracle cannot change child keys automatically, so I avoid changing keys. Most of my primary keys are identity numbers (title_id, licence_id ...) that nobody edits. For the two natural keys (country_code and rating_code), if a code ever had to change, I would do it in one transaction: insert the new parent row, update the child rows to the new key, then delete the old parent row. A second option is to create the foreign key as DEFERRABLE INITIALLY DEFERRED so Oracle checks only at COMMIT. This is why surrogate keys are the safer choice for data that changes.

## 6. Indexes (Task 5)

All indexes are stored in `LGUARD_IDX`. Primary-key and UNIQUE constraints get their own index automatically (also in `LGUARD_IDX`).

| Index | Table | Column(s) | Why |
|---|---|---|---|
| idx_title_rating_code | TITLE | rating_code | FK to RATING; faster joins and SET NULL delete |
| idx_title_genre_genre_id | TITLE_GENRE | genre_id | FK to GENRE (the primary key starts with title_id) |
| idx_title_country_country_code | TITLE_COUNTRY | country_code | FK to COUNTRY (the primary key starts with title_id) |
| idx_licensor_country_code | LICENSOR | country_code | FK to COUNTRY |
| idx_licence_title_id | LICENCE | title_id | FK to TITLE; find all licences of a title |
| idx_licence_licensor_id | LICENCE | licensor_id | FK to LICENSOR; find all licences of a licensor |
| idx_licence_territory_country_code | LICENCE_TERRITORY | country_code | FK to COUNTRY; which licences cover a country |
| idx_publication_country_code | PUBLICATION | country_code | FK to COUNTRY |
| idx_publication_title_country | PUBLICATION | title_id, country_code | COMPOSITE; also covers FK title_id; question 'is this title published here?' |
| idx_renewal_licence_id | RENEWAL | licence_id | FK to LICENCE; fast CASCADE delete |
| idx_alert_licence_id | ALERT | licence_id | FK to LICENCE; fast CASCADE delete |
| idx_alert_country_code | ALERT | country_code | FK to COUNTRY |
| idx_licence_status_end_date | LICENCE | status, end_date | COMPOSITE; the nightly expiry job filters on status and sorts by end_date |
| idx_title_name_upper | TITLE | UPPER(title_name) | FUNCTION-BASED; search a name without caring about capital letters |

Composite indexes: `idx_publication_title_country`, `idx_licence_status_end_date`. Function-based index: `idx_title_name_upper`. Execution-plan comparison: `queries/12_index_plan.sql`.

## 7. Views (Task 6)

| View | Type | What it is for |
|---|---|---|
| vw_licence_report | Reporting (joins 4 tables) | One readable line per licence: title, licensor, dates, days left, fee, countries covered |
| vw_licence_status_summary | Summary (GROUP BY) | Number of licences and total / average fee per status |
| vw_genre_title_count | Summary (GROUP BY) | Number of titles per genre |
| vw_expiring_licence | Protected: WITH READ ONLY | Licences ending in 90 days. Read only because a report must not change contracts |
| vw_active_licence | Protected: WITH CHECK OPTION | Active licences. An edit that would take a row out of the view (status changed to EXPIRED) is refused |

## 8. Changes from my first schema script (and why)

| Change | Reason |
|---|---|
| All constraints named (`nn_`, `pk_`, `uq_`, `ck_`, `fk_`) | Task 3 forbids system names (SYS_C...) |
| `country_code` is VARCHAR2(2) (was 3) | ISO codes have 2 letters; a check makes sure they are 2 capital letters |
| `title.duration_value` is NUMBER(4) (was VARCHAR2(40)); `description` is VARCHAR2(1000) (was CLOB) | Phase II said convert duration to NUMBER; the longest description is 248 characters |
| `fee`, `approved_by`, `days_left` are NOT NULL | The Phase II dictionary says they are required |
| `PUBLICATION` and `ALERT` use separate FKs to TITLE / LICENCE and COUNTRY | This is what the Phase II ERD and dictionary say. My first script tied PUBLICATION to TITLE_COUNTRY (where a title was MADE), which would wrongly forbid publishing a title where it is licensed but not made. |
| Delete rules added to all 15 FKs | Task 4 |
| UNIQUE added on country_name, licensor_name and (title, licensor, start_date); more CHECK rules | Phase II said these are unique; Task 3 asks for project-specific constraints |
