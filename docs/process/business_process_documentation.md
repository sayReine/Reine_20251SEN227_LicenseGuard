# Phase I — Business Process Model & Documentation

## 1. Overview & Diagram Reference
- **BPMN Diagram File:** `docs/process/business_process.svg` (source `docs/process/business_process.bpmn`)
- **System Name:** LicenseGuard — Streaming Licence Expiry and Country Compliance Monitor
- **Simulated Platform Context:** East African regional streaming platform operating across Rwanda (`RW`), Kenya (`KE`), Uganda (`UG`), Tanzania (`TZ`), and Burundi (`BI`).

> **Data Simulation Note:** While the catalogue metadata (titles, release years, ratings, and genres) is sourced from a public Netflix titles dataset, all licensor names, contract fees, territorial allocations, and licence start/end dates are simulated for academic demonstration purposes.

---

## 2. Process Scope & Objectives

### Scope
- **In Scope:**
  - Licence contract registration, validation, and territory assignment (`LICENCES`, `LICENCE_TERRITORIES`).
  - Pre-publication territorial and date compliance verification (`PUBLICATIONS`, `is_licensed`, `trg_check_publication`).
  - Automated nightly expiry monitoring and alert generation (`ALERTS`, `generate_expiry_alerts`, `DBMS_SCHEDULER`).
  - Contract renewal logging (`RENEWALS`, `renew_licence`) and automated takedown upon expiry.
  - Full audit trail recording (`AUDIT_LOG`) for all insertions, updates, and blocked publication attempts.
- **Out of Scope:**
  - Financial disbursement/payment gateway processing of licensing fees.
  - Video transcoding, CDN streaming delivery, and end-user subscription billing.

### Objectives
- **Main Objective:** Prevent unauthorized regional streaming and post-expiry content availability by enforcing automated country-level and date-level licence validation directly inside an Oracle PL/SQL database.
- **Specific Objectives:**
  1. Replace fragmented spreadsheets with a normalized (3NF) relational schema tracking titles, licensors, contracts, and covered territories.
  2. Enforce real-time pre-publication blocking whenever a target country is uncovered (`country_not_licensed`) or a contract has expired (`licence_expired`).
  3. Automate proactive 30-day expiry alerts via `DBMS_SCHEDULER` to prevent accidental content blackouts and support timely contract renewals.
  4. Maintain an immutable audit trail (`AUDIT_LOG`) capturing every state change and compliance violation.

---

## 3. Actors & Swimlanes (Mapped to BPMN)

| Pool / Swimlane | Role in BPMN | Responsibilities |
| :--- | :--- | :--- |
| **Streaming Platform — Content Administrator** | Initiates publication | Selects a title and target country, submits a publication request, and receives confirmation or block notifications. |
| **Streaming Platform — License Manager** | Governs rights & compliance | Evaluates licence compliance, approves valid publications, blocks unauthorized requests, and manages renewal workflows. |
| **Streaming Platform — Oracle PL/SQL Database** | System of record & rule engine | Stores `Titles, licenses and countries` and `Expiry alerts tables`; executes validation functions, triggers, procedures, and audit logging. |
| **Licensor / Automated Renewal Cycle** | External rights holder & scheduled monitor | Executes scheduled expiry checks (`Every night 00:00`), loops through licences expiring within 30 days, processes renewal requests, or flags expired items for removal. |

---

## 4. End-to-End Process Flows

### Sub-Process A: Per-Country Publication Compliance Check (Primary Pool)
1. **Start Event (`Request to publish title`):** The Content Administrator initiates a request to make a film or series available in a specific country.
2. **Task (`select title and country`):** The administrator chooses the target title and ISO country code (e.g., `RW`, `KE`).
3. **Task (`submit publication request`):** The request is submitted to the License Manager / LicenseGuard validation layer.
4. **Service Task (`check license for selected title and country`):** The system queries the Oracle PL/SQL database (`Titles, licenses and countries`) via `is_licensed(p_title_id, p_country, SYSDATE)` and `trg_check_publication`.
5. **Exclusive Gateway (`License valid and covers country?`):**
   - **Branch 1 — `Yes`:**
     - **Service Task (`Approve publication`):** Inserts an active `LIVE` record into `PUBLICATIONS` and writes to `AUDIT_LOG`.
     - **Send/Receive Tasks (`Notify content team` $\rightarrow$ `Receive notification`):** Confirms to the Content Administrator that the title is live.
     - **End Event (`Publication complete`).**
   - **Branch 2 — `No` (Missing territory or expired date):**
     - **Send Task (`Block publication and notify users`):** Raises a PL/SQL application exception (`country_not_licensed` or `licence_expired`), rolls back the publication insert, logs the denied attempt in `AUDIT_LOG`, and alerts the operator.
     - **End Event (`Publication blocked`).**

### Sub-Process B: Automated Nightly Expiry Monitoring & Renewal (Secondary Pool)
1. **Timer Start Event (`Every night 00:00`):** `DBMS_SCHEDULER` triggers the automated compliance job.
2. **Service Task (`Runs expiry check procedure`):** Invokes `sp_generate_alerts` / `generate_expiry_alerts`.
3. **Script Task (`Loop through license expiring in 30 days`):** Opens a cursor over active licence-territory pairs in the `Expiry alerts tables` (`LICENCES` + `ALERTS`) where `end_date - SYSDATE <= 30`.
4. **Exclusive Gateway (`Renewal needed?`):**
   - **Branch 1 — `Yes`:**
     - **Send Task (`Send renewal request to the licensor`):** Alerts the Licensing Manager and dispatches a renewal inquiry to the Licensor.
     - **Task (`Receive renewal response`):** Receives confirmation of extended dates and approved fees.
     - **Task (`update license dates/status`):** Calls `sp_renew_licence` to update `LICENCES.end_date`, record history in `RENEWALS`, close the alert in `ALERTS`, and log to `AUDIT_LOG`.
     - **End Event:** Renewal cycle complete.
   - **Branch 2 — `No`:**
     - **Task (`Mark for removal`):** Flags the licence as `EXPIRED` once past its end date and marks affected `PUBLICATIONS` as `UNPUBLISHED`.
     - **End Event (`Monitoring completed`).**

---

## 5. Business Rules & PL/SQL Mapping

| Rule ID | Business Rule | PL/SQL Enforcement Component |
| :--- | :--- | :--- |
| **BR1** | A title can be `LIVE` in a country only if an `ACTIVE` licence covers that specific country. | `fn_is_licensed`, `trg_check_publication` |
| **BR2** | The publication date must fall inclusively between the licence `start_date` and `end_date`. | `fn_is_licensed`, `sp_publish_title` |
| **BR3** | Every licence must have a valid positive fee, `end_date > start_date`, and at least one assigned territory. | Table `CHECK` constraints, `sp_add_licence`, `trg_territory_compound` |
| **BR4** | Expiration warnings are generated automatically 30 days prior to `end_date`. | `sp_generate_alerts` (explicit cursor) + `DBMS_SCHEDULER` |
| **BR5** | Every insertion, modification, renewal, or blocked attempt is recorded with user and timestamp. | `pkg_audit_ctx` (`PRAGMA AUTONOMOUS_TRANSACTION`) + audit triggers on `LICENCES` & `PUBLICATIONS` |
| **BR6** | Overlapping active licences for the same title and territory are rejected to preserve single-contract clarity. | `sp_add_licence` & compound territory validation trigger |

---

## 6. Beneficiaries, MIS Relevance & Analytics Opportunities
- **Who Benefits:** Licensing Managers (proactive renewal visibility), Catalogue Operators (instant guardrails against accidental geo-leaks), Legal/Compliance Teams (zero contract breach fines and complete audit logs), and Viewers (uninterrupted availability of popular regional titles).
- **MIS Relevance:** Transforms operational rights data into actionable management alerts (`ALERTS`) and compliance audit trails (`AUDIT_LOG`), shifting decision-making from reactive dispute resolution to proactive contract governance.
- **Analytics Opportunities:**
  - Expiring titles grouped by country (`RW`, `KE`, `UG`, `TZ`, `BI`) and licensor over 30/60/90-day horizons.
  - Frequency and root causes of blocked publication attempts (`country_not_licensed` vs. `licence_expired`).
  - Daily licence cost efficiency (`fn_licence_daily_cost`) and cumulative spend ranking via SQL window functions.