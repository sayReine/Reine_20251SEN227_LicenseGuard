"""
============================================================
Name        : SAYINZOGA Reine Esther KEZA
Student ID  : 20251SEN227
Group       : B
Project     : License Guard
Course      : INSY 8311 - Database Development with PL/SQL
Instructor  : Eric Maniraguha
Phase       : VII - Documentation, Innovation and Final Presentation
File        : scripts/make_pipeline_diagram.py
Description : Draws the end-to-end LicenseGuard data pipeline diagram
              (raw Kaggle CSV -> quality checks -> PDB -> clean/load ->
              PL/SQL rule engine -> triggers/audit -> innovation tool ->
              final results) and saves docs/pipeline/data_pipeline.png.
Run         : python scripts/make_pipeline_diagram.py  (from repo root)
============================================================
"""

from pathlib import Path

import matplotlib

matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib.patches import FancyArrowPatch, FancyBboxPatch

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "docs" / "pipeline" / "data_pipeline.png"
OUT.parent.mkdir(parents=True, exist_ok=True)

STAGES = [
    {
        "n": "1", "title": "Data source",
        "phase": "Phase 0 & II",
        "lines": [
            "Kaggle: Netflix Movies and TV Shows",
            "netflix_titles.csv - 8,809 records",
            "12 columns, 3.5 MB, licence CC0 1.0",
            "Raw file kept untouched in data/raw/",
        ],
        "color": "#5aa9e6",
    },
    {
        "n": "2", "title": "Quality check & design",
        "phase": "Phase II",
        "lines": [
            "scripts/profile_dataset.py (read-only)",
            "Issues counted in data/dataset_card.md:",
            "2,634 missing directors (29.9%),",
            "1,320 multi-country / 6,789 multi-genre cells,",
            "3 duplicate pairs, text dates & durations",
            "UNF -> 1NF -> 2NF -> 3NF walkthrough,",
            "ERD + data dictionary (docs/design/)",
        ],
        "color": "#7bc77e",
    },
    {
        "n": "3", "title": "Database (PDB)",
        "phase": "Phase III",
        "lines": [
            "PDB b_20251sen227_reine_lguard_db",
            "Admin user REINE_ADMIN",
            "Tablespaces LGUARD_DATA / LGUARD_IDX /",
            "LGUARD_TEMP (autoextend, quotas)",
            "Archive-log mode checked",
        ],
        "color": "#f0a94b",
    },
    {
        "n": "4", "title": "Cleaning & loading",
        "phase": "Phase IV",
        "lines": [
            "SQL*Loader (UTF8, CRLF ctl file) ->",
            "STG_NETFLIX staging table",
            "06_clean.sql: trim, split comma lists,",
            "text dates -> DATE, durations -> NUMBER,",
            "ISO country codes, drop director/cast",
            "07_load_tables.sql loads 13 tables",
            "parents-first + simulated licence data",
        ],
        "color": "#e08a1e",
    },
    {
        "n": "5", "title": "Business logic (PL/SQL)",
        "phase": "Phase V",
        "lines": [
            "5 functions incl. fn_is_licensed,",
            "fn_days_remaining, fn_licence_daily_cost",
            "5 procedures incl. sp_add_licence,",
            "sp_publish_title, sp_generate_alerts",
            "(explicit cursor + BULK COLLECT / FORALL)",
            "pkg_licence_guard + nightly job",
            "5 window-function analytics scripts",
        ],
        "color": "#c0463c",
    },
    {
        "n": "6", "title": "Rules, security & auditing",
        "phase": "Phase VI",
        "lines": [
            "fn_is_restricted_day: Mon-Fri +",
            "upcoming-month public holidays",
            "trg_licence / trg_publication guards",
            "deny DML (-20101/-20102/-20103)",
            "trg_publication geo-block (-20104)",
            "Compound trigger avoids ORA-04091",
            "pkg_audit_ctx autonomous DENIED audit",
            "RBAC roles + SQLi-safe bind search",
        ],
        "color": "#9b59b6",
    },
    {
        "n": "7", "title": "Innovation tool",
        "phase": "Phase VII",
        "lines": [
            "Streamlit app (innovation/dashboard.py)",
            "connected live to the PDB as the",
            "read-only viewer: KPIs, expiry radar,",
            "cost rankings and audit panels",
            "Publish tab calls sp_publish_title;",
            "DBMS_SCHEDULER nightly job runs",
            "pkg_licence_guard.run_nightly_job",
            "Rules stay in PL/SQL; the app calls",
            "procedures only (no direct DML)",
        ],
        "color": "#16a085",
    },
    {
        "n": "8", "title": "Final results",
        "phase": "Phase VII",
        "lines": [
            "Licence KPIs by status & daily cost",
            "30 / 60 / 90-day expiry radar + alerts",
            "Country & title licence rankings",
            "LIVE publications vs licence coverage",
            "DENIED audit trail per user and table",
            "Managers decide renewals & takedowns",
        ],
        "color": "#2c3e50",
    },
]

fig, ax = plt.subplots(figsize=(16.5, 9.2), dpi=200)
ax.set_xlim(0, 100)
ax.set_ylim(0, 100)
ax.axis("off")

ax.text(50, 97, "LicenseGuard data pipeline: from the raw Netflix CSV to live compliance results",
        ha="center", va="center", fontsize=17, fontweight="bold", color="#14202b")
ax.text(50, 93.2, "SAYINZOGA Reine Esther KEZA  |  20251SEN227  |  Group B  |  PDB b_20251sen227_reine_lguard_db  |  INSY 8311 - Phase VII",
        ha="center", va="center", fontsize=10.5, color="#5b6b7a")

BOX_W, BOX_H = 21.5, 34.5
COL_X = [2.5, 27.0, 51.5, 76.0]
ROW_Y = [50.0, 8.0]


def draw_box(x, y, st):
    ax.add_patch(FancyBboxPatch((x, y), BOX_W, BOX_H,
                                boxstyle="round,pad=0.6,rounding_size=1.2",
                                linewidth=1.4, edgecolor=st["color"],
                                facecolor="#ffffff", zorder=2))
    ax.add_patch(FancyBboxPatch((x, y + BOX_H - 7.2), BOX_W, 7.2,
                                boxstyle="round,pad=0.6,rounding_size=1.2",
                                linewidth=0, facecolor=st["color"], zorder=3))
    ax.text(x + 1.2, y + BOX_H - 3.6, f"Stage {st['n']} - {st['title']}",
            fontsize=11.5, fontweight="bold", color="#ffffff", va="center", zorder=4)
    ax.text(x + BOX_W - 1.2, y + BOX_H - 3.6, st["phase"], fontsize=8.5,
            color="#ffffff", va="center", ha="right", style="italic", zorder=4)
    for i, line in enumerate(st["lines"]):
        ax.text(x + 1.2, y + BOX_H - 10.5 - i * 3.05, line,
                fontsize=8.3, color="#14202b", va="top", zorder=4)


def arrow(x1, y1, x2, y2):
    ax.add_patch(FancyArrowPatch((x1, y1), (x2, y2), arrowstyle="-|>",
                                 mutation_scale=22, linewidth=2.0,
                                 color="#5b6b7a", zorder=1))


for i, st in enumerate(STAGES):
    col, row = i % 4, i // 4
    draw_box(COL_X[col], ROW_Y[row], st)

for col in range(3):
    top_cx = COL_X[col] + BOX_W
    arrow(top_cx + 0.4, ROW_Y[0] + BOX_H / 2, COL_X[col + 1] - 0.6, ROW_Y[0] + BOX_H / 2)
    bot_cx = COL_X[col] + BOX_W
    arrow(bot_cx + 0.4, ROW_Y[1] + BOX_H / 2, COL_X[col + 1] - 0.6, ROW_Y[1] + BOX_H / 2)

# Connector from stage 4 (top-right) down to stage 5 (bottom-left)
start = (COL_X[3] + BOX_W / 2, ROW_Y[0] - 0.6)
end = (COL_X[0] + BOX_W / 2, ROW_Y[1] + BOX_H + 0.6)
ax.add_patch(FancyArrowPatch(start, (start[0], ROW_Y[0] - 4.0), arrowstyle="-",
                             linewidth=2.0, color="#5b6b7a", zorder=1))
ax.add_patch(FancyArrowPatch((COL_X[0] + BOX_W / 2, ROW_Y[0] - 4.0),
                             (COL_X[0] + BOX_W / 2, ROW_Y[1] + BOX_H + 0.6),
                             arrowstyle="-|>", mutation_scale=22, linewidth=2.0,
                             color="#5b6b7a", zorder=1))
ax.plot([start[0], COL_X[0] + BOX_W / 2], [ROW_Y[0] - 4.0, ROW_Y[0] - 4.0],
        color="#5b6b7a", linewidth=2.0, zorder=1)
ax.text((start[0] + COL_X[0] + BOX_W / 2) / 2, ROW_Y[0] - 2.6,
        "cleaned, loaded data + PL/SQL rule engine", ha="center", fontsize=9,
        color="#5b6b7a", style="italic")

ax.text(50, 2.0,
        "Stages 1-4 move the data; stages 5-6 enforce the rules inside Oracle; stages 7-8 expose live results.",
        ha="center", fontsize=10, color="#5b6b7a")

fig.savefig(OUT, bbox_inches="tight", facecolor="#f5f7fa")
print(f"Saved {OUT}")
