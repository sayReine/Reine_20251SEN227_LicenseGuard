"""
============================================================
Name        : SAYINZOGA Reine Esther KEZA
Student ID  : 20251SEN227
Group       : B
Project     : License Guard
Course      : INSY 8311 - Database Development with PL/SQL
Instructor  : Eric Maniraguha
Phase       : VII - Documentation, Innovation and Final Presentation
File        : scripts/make_presentation.py
Description : Builds the 10-slide final presentation
              docs/presentation/B_20251SEN227_Reine_LicenseGuard_presentation.pptx
              (title, problem, solution, data & design, business process,
              PL/SQL approach, security & auditing, innovation live demo,
              results & data pipeline, conclusion & future work).
Run         : python scripts/make_presentation.py  (from repo root)
============================================================
"""

from pathlib import Path

from pptx import Presentation
from pptx.dml.color import RGBColor
from pptx.enum.text import PP_ALIGN
from pptx.util import Inches, Pt

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "docs" / "presentation" / "B_20251SEN227_Reine_LicenseGuard_presentation.pptx"
OUT.parent.mkdir(parents=True, exist_ok=True)

INK = RGBColor(0x14, 0x20, 0x2B)
MUTED = RGBColor(0x5B, 0x6B, 0x7A)
ACCENT = RGBColor(0x1F, 0x6F, 0xB2)
CARD = RGBColor(0xF5, 0xF7, 0xFA)

prs = Presentation()
prs.slide_width = Inches(13.333)
prs.slide_height = Inches(7.5)
BLANK = prs.slide_layouts[6]


def new_slide():
    return prs.slides.add_slide(BLANK)


def add_text(slide, x, y, w, h, text, size=18, bold=False, color=INK,
             align=PP_ALIGN.LEFT, italic=False):
    box = slide.shapes.add_textbox(Inches(x), Inches(y), Inches(w), Inches(h))
    tf = box.text_frame
    tf.word_wrap = True
    first = True
    for line in text.split("\n"):
        p = tf.paragraphs[0] if first else tf.add_paragraph()
        first = False
        p.text = line
        p.alignment = align
        for run in p.runs:
            run.font.size = Pt(size)
            run.font.bold = bold
            run.font.italic = italic
            run.font.color.rgb = color
    return box


def add_bullets(slide, x, y, w, h, items, size=15, gap=6):
    box = slide.shapes.add_textbox(Inches(x), Inches(y), Inches(w), Inches(h))
    tf = box.text_frame
    tf.word_wrap = True
    first = True
    for it in items:
        p = tf.paragraphs[0] if first else tf.add_paragraph()
        first = False
        p.text = "- " + it
        p.space_after = Pt(gap)
        for run in p.runs:
            run.font.size = Pt(size)
            run.font.color.rgb = INK
    return box


def add_band(slide, title, subtitle):
    add_text(slide, 0.5, 0.28, 12.3, 0.75, title, size=28, bold=True, color=ACCENT)
    add_text(slide, 0.5, 1.02, 12.3, 0.4, subtitle, size=13, color=MUTED, italic=True)


def set_notes(slide, text):
    slide.notes_slide.notes_text_frame.text = text


# ---------------- Slide 1: Title ----------------
s = new_slide()
add_text(s, 0.7, 1.6, 12.0, 1.0, "LicenseGuard", size=54, bold=True, color=ACCENT)
add_text(s, 0.7, 2.7, 12.0, 0.6,
         "Streaming Licence Expiry and Country Compliance Monitor",
         size=22, color=INK)
add_text(s, 0.7, 3.6, 12.0, 2.6,
         "SAYINZOGA Reine Esther KEZA   |   Student ID: 20251SEN227   |   Group: B\n"
         "Course: INSY 8311 - Database Development with PL/SQL (Final Exam)\n"
         "Instructor: Eric Maniraguha\n"
         "GitHub: https://github.com/sayReine/Reine_20251SEN227_LicenseGuard\n"
         "PDB: b_20251sen227_reine_lguard_db   |   Schema: REINE_ADMIN",
         size=16, color=INK)
set_notes(s, "Introduce the project in one sentence: an Oracle PL/SQL rights-compliance "
             "system that blocks publishing a title in a country without a valid licence, "
             "monitors expiry, and audits everything. State identity exactly as on the slide.")

# ---------------- Slide 2: Problem ----------------
s = new_slide()
add_band(s, "The problem", "Licence compliance managed by hand fails at catalogue scale")
add_bullets(s, 0.7, 1.7, 12.0, 4.9, [
    "Regional streaming platforms buy rights per title, per country, per period - contracts live in disconnected spreadsheets and email threads.",
    "Catalogue operators publish titles in countries the licence does not cover: copyright infringement penalties and breach-of-contract fines.",
    "Content stays available after a licence expires: sudden takedowns and broken viewer trust (Gomez-Uribe & Hunt, 2016: catalogue churn hurts retention).",
    "Territorial rights are the rule, not the exception: VOD catalogues are segmented by national borders (Lobato, 2019).",
    "East African multi-country catalogues (RW, KE, UG, TZ, BI) are growing with broadband expansion (ITU, 2023) - manual checks no longer scale.",
    "Who it affects: licence managers, catalogue operators, legal/compliance teams, and finally viewers.",
], size=16)
set_notes(s, "Anchor the problem in the beneficiaries. One concrete failure mode per bullet: "
             "wrong-country publication, post-expiry availability, missed renewals.")

# ---------------- Slide 3: Solution & objectives ----------------
s = new_slide()
add_band(s, "The solution: LicenseGuard", "The database itself enforces the rules")
add_bullets(s, 0.7, 1.7, 7.6, 5.0, [
    "3NF Oracle schema (13 tables) for titles, licensors, ISO countries, licences, territories, publications, renewals, alerts, holidays and audit log.",
    "PL/SQL rule engine: fn_is_licensed + publication trigger block any LIVE publication whose country/date is not covered.",
    "Automated monitoring: sp_generate_alerts (cursor + BULK COLLECT) and pkg_licence_guard.run_nightly_job expire licences and raise alerts.",
    "Tamper-evident auditing: every ALLOWED and DENIED attempt is written by an autonomous transaction.",
    "Security: least-privilege roles, SQL-injection-safe bind-variable search, weekday/holiday DML windows.",
    "Innovation: live Streamlit compliance dashboard + DBMS_SCHEDULER nightly job, both running on my own PDB.",
], size=15)
set_notes(s, "Main objective: a 3NF Oracle database and PL/SQL rule engine that blocks "
             "unauthorized country publications, monitors expiry and audits operations. "
             "The four specific objectives come straight from the proposal.")

# ---------------- Slide 4: Data & database design ----------------
s = new_slide()
add_band(s, "Data and database design", "Real Netflix catalogue metadata + simulated contracts, modelled to 3NF")
add_bullets(s, 0.55, 1.7, 5.9, 5.2, [
    "Dataset: Netflix Movies and TV Shows (Kaggle), netflix_titles.csv, 8,809 records, 3.5 MB, CC0 1.0 licence.",
    "Quality profile (data/dataset_card.md): 2,634 missing directors, 831 missing countries, 1,320 multi-country and 6,789 multi-genre cells, 3 duplicate pairs, text dates and durations.",
    "UNF -> 1NF -> 2NF -> 3NF documented with real rows (docs/design/normalization.md).",
    "Simulated, disclosed: licensors, fees, territories and licence dates - the file has none.",
    "13 tables, all named constraints, 15 FKs with deliberate delete rules, composite + function-based indexes, 5 views (READ ONLY / CHECK OPTION).",
], size=13.5)
img = ROOT / "docs" / "design" / "erd.png"
if img.exists():
    s.shapes.add_picture(str(img), Inches(6.7), Inches(1.55), height=Inches(5.3))
    add_text(s, 6.7, 6.95, 6.1, 0.3, "ERD (full dictionary: docs/design/data_dictionary.md)",
             size=11, color=MUTED, italic=True)
set_notes(s, "Point at the ERD: TITLE in the middle; junction tables resolve the "
             "many-to-many genre/country lists; LICENCE -> LICENCE_TERRITORY is the "
             "compliance backbone. Mention that director/cast were dropped as personal "
             "data not needed for licensing.")

# ---------------- Slide 5: Business process ----------------
s = new_slide()
add_band(s, "Business process (Phase I)", "Two BPMN swimlane flows - publication gate and nightly monitoring")
add_bullets(s, 0.7, 1.7, 12.0, 5.0, [
    "Swimlanes: Content Administrator, License Manager, Oracle PL/SQL database (rule engine), Licensor / scheduled renewal cycle.",
    "Flow A - publication compliance: request -> select title and country -> fn_is_licensed + trg_publication_dml_guard -> gateway: valid licence covering country today? YES: LIVE publication + audit ALLOWED; NO: block (-20104) + audit DENIED.",
    "Flow B - nightly monitoring: DBMS_SCHEDULER timer at 00:00 -> sp_generate_alerts loops licences expiring within 30 days -> renewal branch calls sp_renew_licence (history in RENEWAL, alerts closed) or expiry branch unpublishes and marks EXPIRED.",
    "Business rules BR1-BR6 are each mapped to a PL/SQL component (docs/process/business_process_documentation.md).",
    "Diagram: docs/process/business_process.svg (BPMN source: business_process.bpmn).",
], size=15)
set_notes(s, "Walk flow A on screen in SQL Developer during the demo: it is exactly the "
             "trigger path shown on slide 7. Keep this slide under one minute.")

# ---------------- Slide 6: PL/SQL approach ----------------
s = new_slide()
add_band(s, "PL/SQL approach", "Subprograms that each solve one business task")
rows = [
    ("fn_is_licensed", "1/0: is this title licensed for this country on this date? Core compliance predicate."),
    ("fn_days_remaining / fn_licence_daily_cost", "Expiry countdown and fee-per-day cost metrics."),
    ("fn_is_valid_country / fn_get_title_id", "Reference validation and dataset-ID to internal-ID mapping."),
    ("sp_add_licence", "Atomic licence + territories insert (SAVEPOINT, country-list parsing, duplicate-contract check)."),
    ("sp_renew_licence", "FOR UPDATE lock, renewal history row, closes open alerts."),
    ("sp_publish_title", "License gate before inserting a LIVE publication; writes BLOCKED audit row."),
    ("sp_cancel_licence", "Cancels contract, unpublishes covered territories, closes alerts."),
    ("sp_generate_alerts", "Explicit cursor + BULK COLLECT + FORALL bulk alert creation."),
    ("pkg_licence_guard", "Constants, expiry UPDATE, describe/ref-cursor reports, run_nightly_job orchestration."),
    ("Analytics (Phase V)", "RANK, DENSE_RANK, LAG, AVG OVER, SUM OVER running total - ranked titles, countries, cost trends."),
]
y = 1.65
for name, desc in rows:
    add_text(s, 0.55, y, 4.6, 0.42, name, size=13.5, bold=True, color=ACCENT)
    add_text(s, 5.2, y, 7.6, 0.42, desc, size=13, color=INK)
    y += 0.52
set_notes(s, "Name the task each object solves, not the syntax. Compile proof: "
             "database/tests/40_verify_compile.sql reports 12 valid PL/SQL objects.")

# ---------------- Slide 7: Triggers, security, auditing ----------------
s = new_slide()
add_band(s, "Triggers, security and auditing", "Rules enforced inside Oracle - provable, not claimed")
add_bullets(s, 0.7, 1.7, 12.0, 5.1, [
    "DML windows: fn_is_restricted_day blocks Mon-Fri and upcoming-month public holidays; trg_licence_dml_guard and trg_publication_dml_guard deny with -20101/-20102; the compound territory trigger denies with -20103 (and avoids ORA-04091 mutating-table errors).",
    "Geo-compliance: any INSERT/UPDATE setting status LIVE without licence coverage is blocked with -20104 and audited.",
    "Auditing: pkg_audit_ctx.log_dml_attempt is PRAGMA AUTONOMOUS_TRANSACTION - DENIED rows survive the rolled-back statement (user, date, table, operation, result).",
    "Access control: role_lguard_viewer (read-only) and role_lguard_operator ( EXECUTE on package/procedures, no direct unrestricted DML ) - least privilege.",
    "SQL injection: sp_safe_search_titles validates input (regexp whitelist) and uses bind variables; ' OR 1=1 -- is rejected with -20121 and logged.",
    "Demo evidence: database/tests/51 and 52, audit queries in database/queries/audit_log_queries.sql, screenshots 18-19.",
], size=14.5)
set_notes(s, "This is the 'show, don't tell' slide. During the live demo: try an INSERT on "
             "Monday-simulated date, show the error message, then query AUDIT_LOG for the "
             "DENIED row with user, table, operation and reason.")

# ---------------- Slide 8: Innovation (live demo) ----------------
s = new_slide()
add_band(s, "Innovation - live demo", "Smart automation + a Streamlit interface that calls PL/SQL procedures")
add_bullets(s, 0.7, 1.7, 12.0, 5.1, [
    "Smart automation: DBMS_SCHEDULER job NIGHTLY_LGUARD_JOB (innovation/scheduler_nightly_job.sql) runs pkg_licence_guard.run_nightly_job nightly - bulk expiry alerts (cursor + BULK COLLECT + FORALL) and licence expiry, audited, with nobody logged in.",
    "Interactive interface: Python Streamlit + python-oracledb (innovation/dashboard.py) connects live to PDB b_20251sen227_reine_lguard_db.",
    "The app displays data: licence KPIs by status, 30/60/90-day expiry radar with fee-at-risk, costliest contracts with fee-per-day, top licensed countries, LIVE-publication coverage re-checked through fn_is_licensed, and the ALLOWED/DENIED audit trail.",
    "The app calls procedures, never raw DML: the Publish tab submits sp_publish_title(title_id, country_code, publication_id OUT) and the search box calls sp_safe_search_titles - the account holds SELECT + EXECUTE grants only.",
    "All licensing rules stay in PL/SQL: publishing on a weekday/holiday is denied through the app with ORA-20102/20103, an unlicensed country with ORA-20104 - and each denial appears as DENIED in AUDIT_LOG on the Compliance tab.",
    "Run it: set LG_DB_* environment variables (no committed secrets), then streamlit run innovation/dashboard.py and open http://localhost:8501.",
], size=14)
set_notes(s, "Run the app exactly this way in the demo: (1) python -m streamlit run "
             "innovation/dashboard.py from the repository root, (2) open "
             "http://localhost:8501, (3) show the LIVE MODE banner naming the PDB, "
             "(4) walk Overview -> Expiry radar -> Cost analytics, (5) in the Publish "
             "tab search a title via sp_safe_search_titles, publish it in RW to show "
             "the publication_id returned by sp_publish_title, then retry with KE to "
             "show the database's ORA-20104 denial displayed by the app, (6) finish on "
             "the Compliance tab showing the matching DENIED audit row, and in SQL "
             "Developer show user_scheduler_jobs with NIGHTLY_LGUARD_JOB ENABLED.")

# ---------------- Slide 9: Results & data pipeline ----------------
s = new_slide()
add_band(s, "Results and data pipeline", "How the data travelled from Kaggle CSV to live decisions")
img = ROOT / "docs" / "pipeline" / "data_pipeline.png"
if img.exists():
    s.shapes.add_picture(str(img), Inches(0.55), Inches(1.45), width=Inches(12.2))
set_notes(s, "Use the diagram left to right: source (CC0 Kaggle CSV) -> profiled quality + "
             "3NF design -> my PDB with REINE_ADMIN and tablespaces -> SQL*Loader staging, "
             "cleaning, parents-first load -> PL/SQL rule engine -> triggers, RBAC, audit -> "
             "Streamlit dashboard + nightly scheduler -> KPIs, expiry radar, compliance and "
             "audit results for managers.")

# ---------------- Slide 10: Conclusion & future work ----------------
s = new_slide()
add_band(s, "Conclusion and future work", "What I built, what I fought, what comes next")
add_text(s, 0.7, 1.6, 5.9, 0.4, "Challenges and how I solved them", size=17, bold=True, color=ACCENT)
add_bullets(s, 0.7, 2.1, 5.9, 4.4, [
    "Repeating groups (multi-value country/genre cells) -> junction tables after splitting in staging.",
    "Mutating-table ORA-04091 on territory validation -> compound trigger collecting rows in AFTER EACH ROW, validating in AFTER STATEMENT.",
    "DENIED audits vanishing with the rolled-back statement -> autonomous transaction in pkg_audit_ctx.",
    "Holiday window month/year rollover -> upcoming-month window via ADD_MONTHS/LAST_DAY arithmetic; NLS-independent weekday math.",
    "Damaged/duplicate titles and text dates -> flagged in the dataset card, trimmed/converted/deduplicated during cleaning.",
], size=12.5, gap=4)
add_text(s, 7.0, 1.6, 5.9, 0.4, "Future work", size=17, bold=True, color=ACCENT)
add_bullets(s, 7.0, 2.1, 5.9, 4.4, [
    "Email renewal alerts to managers via UTL_MAIL and expose REST endpoints through ORDS.",
    "Forecast renewal risk per licensor/country with Oracle Machine Learning to prioritise negotiations.",
    "Partition and purge AUDIT_LOG by time; add TDE encryption and per-department roles.",
    "Load real contract data through the same staging pipeline when licensor avails become available.",
], size=12.5, gap=4)
set_notes(s, "Close with the value sentence: LicenseGuard turns reactive, spreadsheet-based "
             "rights management into proactive, database-enforced compliance with a full "
             "audit trail - and the same pipeline can absorb real contracts without redesign.")

prs.save(OUT)
print(f"Saved {OUT} ({len(prs.slides.__iter__.__self__._sldIdLst)} slides)")
