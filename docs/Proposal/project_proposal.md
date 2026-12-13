# Project Proposal: LicenseGuard — Streaming Licence Expiry and Country Compliance Monitor

**Course:** INSY 8311 — Database Development with PL/SQL (Capstone Project)  
**Student Name:** SAYINZOGA Reine Esther KEZA  
**Student ID:** 20251SEN227  
**Repository:** `Reine_20251SEN227_LicenseGuard`  

---

## 1. Problem Statement
Regional streaming platforms acquire distribution rights for films and television series from external content licensors under strict contractual constraints specifying the **title**, **authorized countries**, and **valid licence period**. When licensing records are maintained manually across disconnected spreadsheets and email threads, catalogue operators frequently publish titles in unauthorized territories or fail to unpublish content after a licence expires. These compliance failures expose the platform to copyright infringement penalties, breach-of-contract fines, strained licensor relationships, and sudden content removals when renewal deadlines are missed.

---

## 2. Proposed Solution & Objectives
**LicenseGuard** is an Oracle Database and PL/SQL-driven rights compliance system designed to enforce territorial and temporal licensing rules at the database layer.

### Main Objective
To design and implement a normalized (3NF) Oracle relational database and PL/SQL rule engine that automatically blocks unauthorized country publications, monitors upcoming contract expirations, and audits all licensing operations.

### Specific Objectives
1. **Normalize Catalogue & Rights Data (3NF):** Separate title metadata, genres, licensors, ISO countries, licence contracts, and multi-country territories (`LICENCE_TERRITORIES`) to eliminate update anomalies and repeating groups.
2. **Enforce Pre-Publication Compliance in PL/SQL:** Implement reusable validation functions (`fn_is_licensed`) and database triggers (`trg_check_publication`) that verify both territory coverage and active date ranges before any `PUBLICATIONS` record can transition to `LIVE`.
3. **Automate Expiry Monitoring & Renewals:** Deploy a scheduled PL/SQL procedure (`sp_generate_alerts`) using explicit cursors and `DBMS_SCHEDULER` to flag licences expiring within 30 days and streamline contract extensions (`sp_renew_licence`).
4. **Ensure Security & Tamper-Evident Auditing:** Implement role-based access control (RBAC), SQL injection safeguards, and autonomous-transaction audit logging (`AUDIT_LOG`) to record every data change and blocked publication attempt.

---

## 3. Data Source & Simulation Disclosure
- **Primary Catalogue Dataset:** *Netflix Movies and TV Shows* (`netflix_titles.csv`, ~8,800 records) sourced from Kaggle, providing authentic film/series titles, types, release years, ratings, durations, and genres.
- **Reference Data:** ISO 3166-1 country codes covering East African target markets (`RW`, `KE`, `UG`, `TZ`, `BI`) alongside international markets.
- **Simulation Disclosure:** Because commercial streaming licensing contracts are proprietary, licensor entities, contract fees, licensed territories, and start/end dates are synthetically generated via deterministic SQL scripts while preserving real-world title metadata.

---

## 4. Database Architecture & PL/SQL Design
- **Core 3NF Tables:** `TITLES`, `GENRES`, `TITLE_GENRES`, `LICENSORS`, `COUNTRIES`, `LICENCES`, `LICENCE_TERRITORIES`, `PUBLICATIONS`, `RENEWALS`, `ALERTS`, `HOLIDAYS`, and `AUDIT_LOG`.
- **PL/SQL Subprograms & Triggers:**
  - `pkg_licence_guard`: Encapsulates core business procedures (`sp_add_licence`, `sp_renew_licence`, `sp_publish_title`, `sp_cancel_licence`, `sp_generate_alerts`) and functions (`fn_is_licensed`, `fn_is_valid_country`, `fn_days_remaining`, `fn_licence_daily_cost`, `fn_get_title_id`).
  - `trg_check_publication` & `trg_licence_simple`: Enforce business rules, weekday/holiday operational restrictions, and custom `RAISE_APPLICATION_ERROR` exceptions (`-20001` to `-20099`).
  - `trg_territory_compound`: Prevents mutating-table errors (`ORA-04091`) while validating multi-territory contract rules.
  - `pkg_audit_ctx`: Persists `ALLOWED` and `DENIED` audit entries via `PRAGMA AUTONOMOUS_TRANSACTION`.

---

## 5. Innovation Component
LicenseGuard combines **smart database automation** (`DBMS_SCHEDULER` running nightly cursor-based expiry checks in `sp_generate_alerts`) with an **interactive BI & compliance dashboard** (`analytics/netflix_bi_dashboard.html`) that visualizes catalogue distribution, upcoming 30/60/90-day licence expirations, cost rankings, and publication compliance status while keeping 100% of business rules enforced inside Oracle PL/SQL.