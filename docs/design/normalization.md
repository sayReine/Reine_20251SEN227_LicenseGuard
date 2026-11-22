# Step-by-step logical design: UNF to 3NF (LicenseGuard)

Source: `netflix_titles.csv`, 8,809 records. All rows below are real rows from the file. `director` and `cast` are dropped (names of people, not needed). `description` is left out of the sample rows only to keep them narrow.

## 0. Entities found (task 3)
| Raw field | What it is | Becomes |
|---|---|---|
| show_id, type, title, release_year, date_added, duration, description | One film or series | TITLE |
| rating | Repeated label with a meaning | RATING |
| listed_in | List of genres (many-to-many) | GENRE + junction TITLE_GENRE |
| country | List of countries (many-to-many) | COUNTRY + junction TITLE_COUNTRY |
| (not in file) | Licensing rules | LICENSOR, LICENCE, LICENCE_TERRITORY, PUBLICATION, RENEWAL, ALERT, AUDIT_LOG (simulated) |

## 1. Unnormalised form (UNF)
Everything sits in one wide row. Cells can hold lists.

**Netflix_Raw**

| show_id | type | title | country | date_added | release_year | rating | duration | listed_in |
|---|---|---|---|---|---|---|---|---|
| s1 | Movie | Dick Johnson Is Dead | United States | September 25, 2021 | 2020 | PG-13 | 90 min | Documentaries |
| s2 | TV Show | Blood & Water | South Africa | September 24, 2021 | 2021 | TV-MA | 2 Seasons | International TV Shows, TV Dramas, TV Mysteries |
| s13 | Movie | Je Suis Karl | Germany, Czech Republic | September 23, 2021 | 2021 | TV-MA | 127 min | Dramas, International Movies |
| s95 | Movie | Show Dogs | United Kingdom, United States | September 8, 2021 | 2018 | PG | 90 min | Children & Family Movies, Comedies |

**Flaw:** `country` and `listed_in` hold lists (1,320 rows have several countries, 6,789 have several genres). `duration` mixes a number and a unit. You cannot count or join by genre or country.
**Dependency problem:** repeating group.

## 2. First Normal Form (1NF)
**Rule:** one value per cell, no repeating groups, every row identified by a key.
**Why:** SQL (WHERE, JOIN, COUNT) cannot work on "Germany, Czech Republic".
**Change:** one row per genre and country; `duration` split into number and unit. Key: (show_id, genre, country).

**Netflix_1NF** (title s13 shown: 2 genres x 2 countries = 4 rows)

| show_id | genre | country | type | title | date_added | release_year | rating | duration_value | duration_unit |
|---|---|---|---|---|---|---|---|---|---|
| s13 | Dramas | Germany | Movie | Je Suis Karl | September 23, 2021 | 2021 | TV-MA | 127 | min |
| s13 | Dramas | Czech Republic | Movie | Je Suis Karl | September 23, 2021 | 2021 | TV-MA | 127 | min |
| s13 | International Movies | Germany | Movie | Je Suis Karl | September 23, 2021 | 2021 | TV-MA | 127 | min |
| s13 | International Movies | Czech Republic | Movie | Je Suis Karl | September 23, 2021 | 2021 | TV-MA | 127 | min |

**Dependency removed:** repeating group (lists split into single values).
**Remaining flaw:** one film now takes 4 rows, and its title and date are copied 4 times.

## 3. Second Normal Form (2NF)
**Rule:** be in 1NF, and every column depends on the whole key, not part of it.
**Why:** `title`, `type`, `date_added`, `rating` and the duration depend only on `show_id`, not on genre or country. This causes update anomalies (change a title in 4 places) and the film vanishes if its genre rows are deleted.
**Change:** split by what each column depends on.

**TITLE** (PK: show_id)

| show_id | type | title | date_added | release_year | rating | duration_value | duration_unit |
|---|---|---|---|---|---|---|---|
| s1 | Movie | Dick Johnson Is Dead | September 25, 2021 | 2020 | PG-13 | 90 | min |
| s2 | TV Show | Blood & Water | September 24, 2021 | 2021 | TV-MA | 2 | Seasons |
| s13 | Movie | Je Suis Karl | September 23, 2021 | 2021 | TV-MA | 127 | min |
| s95 | Movie | Show Dogs | September 8, 2021 | 2018 | PG | 90 | min |

**TITLE_GENRE** (PK: show_id, genre)

| show_id | genre |
|---|---|
| s13 | Dramas |
| s13 | International Movies |
| s95 | Children & Family Movies |
| s95 | Comedies |

**TITLE_COUNTRY** (PK: show_id, country)

| show_id | country |
|---|---|
| s13 | Germany |
| s13 | Czech Republic |
| s95 | United Kingdom |
| s95 | United States |

**Dependency removed:** partial dependency (title columns depended only on show_id).
**Remaining flaw:** inside TITLE, `rating` decides the audience, and `type` decides the unit. Genre and country names are repeated text.

## 4. Third Normal Form (3NF)
**Rule:** be in 2NF, and no non-key column depends on another non-key column (A -> B -> C).
**Why:** show_id -> rating -> audience group. If "TV-MA" meant something else, 3,208 rows would need changing.

| Split | Dependency removed | Result |
|---|---|---|
| rating to audience | Transitive: show_id -> rating -> audience group | RATING table |
| country name to code and region | Transitive: show_id -> country -> code, region | COUNTRY table (code and region added from ISO 3166) |
| genre text | Repeated text (update anomaly): 19,329 genre links repeat 48 names | GENRE table with genre_id |
| duration_unit | Transitive: show_id -> type -> unit (Movie = min, TV Show = Seasons) | Column removed; unit is read from content_type |

**RATING** (PK: rating_code)

| rating_code | audience_group |
|---|---|
| PG | Parental guidance |
| PG-13 | Teens 13+ |
| TV-MA | Adults |

**TITLE** (PK: title_id; FK: rating_code) - title_id is a new number we generate

| title_id | source_show_id | title_name | content_type | release_year | date_added | duration_value | rating_code |
|---|---|---|---|---|---|---|---|
| 1 | s1 | Dick Johnson Is Dead | Movie | 2020 | September 25, 2021 | 90 | PG-13 |
| 2 | s2 | Blood & Water | TV Show | 2021 | September 24, 2021 | 2 | TV-MA |
| 3 | s13 | Je Suis Karl | Movie | 2021 | September 23, 2021 | 127 | TV-MA |
| 4 | s95 | Show Dogs | Movie | 2018 | September 8, 2021 | 90 | PG |

**GENRE** (PK: genre_id): (1, Documentaries), (2, International TV Shows), (3, TV Dramas), (4, TV Mysteries), (5, Dramas), (6, International Movies), (7, Children & Family Movies), (8, Comedies)

**TITLE_GENRE** (PK: title_id, genre_id; both FK)

| title_id | genre_id |
|---|---|
| 1 | 1 |
| 2 | 2 |
| 2 | 3 |
| 2 | 4 |
| 3 | 5 |
| 3 | 6 |
| 4 | 7 |
| 4 | 8 |

**COUNTRY** (PK: country_code)

| country_code | country_name | region |
|---|---|---|
| US | United States | Northern America |
| ZA | South Africa | Southern Africa |
| DE | Germany | Western Europe |
| CZ | Czech Republic | Eastern Europe |
| GB | United Kingdom | Northern Europe |

**TITLE_COUNTRY** (PK: title_id, country_code; both FK)

| title_id | country_code |
|---|---|
| 1 | US |
| 2 | ZA |
| 3 | DE |
| 3 | CZ |
| 4 | GB |
| 4 | US |

Now every table is about one thing, and every column depends on the key, the whole key and nothing but the key.

## 5. Simulated licensing tables
LICENSOR, LICENCE, LICENCE_TERRITORY, PUBLICATION, RENEWAL, ALERT and AUDIT_LOG are not in the file. They are generated in Phase IV. They are already 3NF: each licensed country is its own row in LICENCE_TERRITORY, not a list inside LICENCE.
**Total: 13 related tables** (6 from the raw file, 7 simulated). The minimum is 5.

## 6. Field mapping and cleaning checklist (task 5)
| Raw field | Target | Conversion needed (Phase IV) | Real issue found |
|---|---|---|---|
| (14 empty columns) | Dropped | Remove | 14 columns, all empty |
| show_id | TITLE.source_show_id | Keep as text | 0 repeats |
| type | TITLE.content_type | None (Movie / TV Show) | 6,132 / 2,677 |
| title | TITLE.title_name | Trim spaces | 1 with spaces; 6 Excel-damaged |
| director | Dropped | Names of people, not needed | 2,634 missing |
| cast | Dropped | Names of people, not needed | 12 invalid bytes in s8809 |
| country | COUNTRY + TITLE_COUNTRY | Split on comma, trim, map to ISO code | 831 missing, 7 stray commas |
| date_added | TITLE.date_added | Text to DATE: `TO_DATE(TRIM(x),'Month DD, YYYY')` | 10 missing, 88 with spaces |
| release_year | TITLE.release_year | Text to NUMBER | 0 problems (1925-2024) |
| rating | TITLE.rating_code | Trim; move 3 durations out | 4 missing, 3 misplaced |
| duration | TITLE.duration_value | Text to NUMBER ("90 min" -> 90) | 3 missing |
| listed_in | GENRE + TITLE_GENRE | Split on comma, trim | 48 genres |
| description | TITLE.description | Keep text | 0 missing |

## 7. Five-minute class demo (record s13 "Je Suis Karl")
1. Open `data/raw/netflix_titles.csv` and find row s13.
2. Show where each value goes:

| Raw value | Ends up in |
|---|---|
| s13 | TITLE.source_show_id (title_id 3) |
| Movie | TITLE.content_type |
| Je Suis Karl | TITLE.title_name |
| September 23, 2021 | TITLE.date_added (text to DATE) |
| 2021 | TITLE.release_year |
| TV-MA | TITLE.rating_code, linked to RATING (Adults) |
| 127 min | TITLE.duration_value = 127 (unit "min" comes from Movie) |
| Dramas, International Movies | 2 rows in TITLE_GENRE (genre 5 and 6) |
| Germany, Czech Republic | 2 rows in TITLE_COUNTRY (DE and CZ) |
| director, cast | Dropped (names of people) |

3. Say: the licence tables are simulated; the country in the file is where the film was made, not where it is licensed.
