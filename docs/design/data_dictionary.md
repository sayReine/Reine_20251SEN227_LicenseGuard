# Data dictionary (logical design)

Logical level only: no Oracle data types or sizes (added in Phase IV).

Raw-data tables: RATING, TITLE, GENRE, TITLE_GENRE, COUNTRY, TITLE_COUNTRY. Simulated-data tables: LICENSOR, LICENCE, LICENCE_TERRITORY, PUBLICATION, RENEWAL, ALERT, AUDIT_LOG.


## RATING
Audience rating labels (TV-MA, PG-13...) and who they suit.

| Column | Key | Meaning | Required | Unique |
|---|---|---|---|---|
| rating_code | PK | Rating label as published, e.g. TV-MA | Yes | Yes |
| audience_group | - | Plain-words audience, e.g. Adults | Yes | No |

## TITLE
One film or series. One record of the raw file becomes one row here.

| Column | Key | Meaning | Required | Unique |
|---|---|---|---|---|
| title_id | PK | Internal identifier of the title | Yes | Yes |
| source_show_id | - | show_id exactly as in the raw file (for example s13) | Yes | Yes |
| title_name | - | Name of the film or series | Yes | No |
| content_type | - | Movie or TV Show | Yes | No |
| release_year | - | Year the title was first released | No | No |
| date_added | - | Date the platform added the title | No | No |
| duration_value | - | Minutes for a Movie, number of seasons for a TV Show | No | No |
| description | - | Short text summary of the title | No | No |
| rating_code | FK to RATING | Audience rating of the title | No | No |

## GENRE
List of genres (Documentaries, TV Dramas...).

| Column | Key | Meaning | Required | Unique |
|---|---|---|---|---|
| genre_id | PK | Identifier of the genre | Yes | Yes |
| genre_name | - | Name of the genre | Yes | Yes |

## TITLE_GENRE
Junction: a title has many genres, a genre has many titles.

| Column | Key | Meaning | Required | Unique |
|---|---|---|---|---|
| title_id | PK, FK to TITLE | Title | Yes | No |
| genre_id | PK, FK to GENRE | Genre | Yes | No |

## COUNTRY
Reference list of countries (ISO 3166). Used for production country AND licensed territory.

| Column | Key | Meaning | Required | Unique |
|---|---|---|---|---|
| country_code | PK | Two-letter ISO code, e.g. RW | Yes | Yes |
| country_name | - | Country name | Yes | Yes |
| region | - | Region, e.g. East Africa | No | No |

## TITLE_COUNTRY
Junction: countries where a title was produced (not where it is licensed).

| Column | Key | Meaning | Required | Unique |
|---|---|---|---|---|
| title_id | PK, FK to TITLE | Title | Yes | No |
| country_code | PK, FK to COUNTRY | Production country | Yes | No |

## LICENSOR
Studio or distributor that owns the content. Simulated.

| Column | Key | Meaning | Required | Unique |
|---|---|---|---|---|
| licensor_id | PK | Identifier of the licensor | Yes | Yes |
| licensor_name | - | Company name | Yes | Yes |
| country_code | FK to COUNTRY | Country where the licensor is based | No | No |

## LICENCE
Contract allowing a title to be shown for a period. Simulated.

| Column | Key | Meaning | Required | Unique |
|---|---|---|---|---|
| licence_id | PK | Identifier of the licence | Yes | Yes |
| title_id | FK to TITLE | Licensed title | Yes | No |
| licensor_id | FK to LICENSOR | Who granted the licence | Yes | No |
| start_date | - | First day the licence is valid | Yes | No |
| end_date | - | Last day the licence is valid (must be after start_date) | Yes | No |
| fee | - | Agreed licence fee | Yes | No |
| status | - | ACTIVE, EXPIRED or CANCELLED | Yes | No |

## LICENCE_TERRITORY
Junction: countries a licence covers. Core table of the country rule.

| Column | Key | Meaning | Required | Unique |
|---|---|---|---|---|
| licence_id | PK, FK to LICENCE | Licence | Yes | No |
| country_code | PK, FK to COUNTRY | Country covered by the licence | Yes | No |

## PUBLICATION
Where a title is live (or was). The publication trigger fires here.

| Column | Key | Meaning | Required | Unique |
|---|---|---|---|---|
| publication_id | PK | Identifier of the publication | Yes | Yes |
| title_id | FK to TITLE | Published title | Yes | No |
| country_code | FK to COUNTRY | Country where it is published | Yes | No |
| publish_date | - | Date it went live | Yes | No |
| status | - | LIVE or UNPUBLISHED | Yes | No |

## RENEWAL
History of licence extensions.

| Column | Key | Meaning | Required | Unique |
|---|---|---|---|---|
| renewal_id | PK | Identifier of the renewal | Yes | Yes |
| licence_id | FK to LICENCE | Renewed licence | Yes | No |
| old_end_date | - | End date before renewal | Yes | No |
| new_end_date | - | End date after renewal | Yes | No |
| renewal_date | - | Date the renewal was recorded | Yes | No |
| approved_by | - | Username of the approver (no real names) | Yes | No |

## ALERT
Expiry warnings created by the nightly job.

| Column | Key | Meaning | Required | Unique |
|---|---|---|---|---|
| alert_id | PK | Identifier of the alert | Yes | Yes |
| licence_id | FK to LICENCE | Licence about to expire | Yes | No |
| country_code | FK to COUNTRY | Country concerned | Yes | No |
| alert_date | - | Date the alert was created | Yes | No |
| days_left | - | Days until expiry on that date | Yes | No |
| status | - | OPEN or CLOSED | Yes | No |

## AUDIT_LOG
Record of changes and blocked actions. Not linked by foreign key on purpose, so it survives deletes.

| Column | Key | Meaning | Required | Unique |
|---|---|---|---|---|
| log_id | PK | Identifier of the log entry | Yes | Yes |
| db_user | - | Database user who acted | Yes | No |
| action | - | INSERT, UPDATE, DELETE or BLOCKED | Yes | No |
| table_name | - | Table concerned | Yes | No |
| record_id | - | Identifier of the affected row | No | No |
| old_value | - | Value before the change | No | No |
| new_value | - | Value after the change | No | No |
| logged_at | - | Date and time of the action | Yes | No |

## Relationships (crow's foot)

| Parent | Child | Cardinality | Optionality |
|---|---|---|---|
| RATING | TITLE | one to many | A title may have no rating (some are missing) |
| TITLE | TITLE_GENRE | one to many | A title may have no genre row |
| GENRE | TITLE_GENRE | one to many | A genre may have no titles |
| TITLE | TITLE_COUNTRY | one to many | Country is missing for some titles |
| COUNTRY | TITLE_COUNTRY | one to many | A country may have no titles |
| LICENSOR | LICENCE | one to many | A licence must have one licensor |
| TITLE | LICENCE | one to many | A licence must be for one title; a title may have no licence |
| LICENCE | LICENCE_TERRITORY | one to many | A licence must cover at least one country (rule BR3) |
| COUNTRY | LICENCE_TERRITORY | one to many | A country may be covered by no licence |
| TITLE | PUBLICATION | one to many | A publication must be for one title |
| COUNTRY | PUBLICATION | one to many | A publication must be in one country |
| LICENCE | RENEWAL | one to many | A licence may never be renewed |
| LICENCE | ALERT | one to many | A licence may never raise an alert |
| COUNTRY | ALERT | one to many | An alert concerns one country |
| COUNTRY | LICENSOR | one to many | Licensor country is optional |

## Business rules to enforce later (Phase IV and V)
- end_date must be after start_date.
- A licence needs at least one row in LICENCE_TERRITORY.
- A PUBLICATION can be LIVE only if is_licensed(title, country, today) is true (trigger).
- source_show_id is unique (it is the identifier from the raw file).
