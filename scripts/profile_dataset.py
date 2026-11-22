"""Phase II data-quality profiler. READ-ONLY: never edits the raw file.
Usage: python profile_dataset.py data/raw/netflix_titles.csv
Prints counts you can paste into data/dataset_card.md."""
import sys, re
import pandas as pd

path = sys.argv[1]
raw = open(path, "rb").read()
text = raw.decode("utf-8", errors="replace")
print("== File structure ==")
print("Invalid UTF-8 bytes (shown as replacement characters):", text.count("\ufffd"))
print("CRLF line endings:", raw.count(b"\r\n"))
df = pd.read_csv(path, dtype=str, keep_default_na=False, encoding_errors="replace")
extra = [c for c in df.columns if c.startswith("Unnamed")]
print("Empty extra columns (trailing commas):", len(extra), "| all empty:", all((df[c].str.strip() == "").all() for c in extra))
df = df.drop(columns=extra)
n = len(df)
print(f"File: {path}\nRecords: {n}\nColumns ({len(df.columns)}): {', '.join(df.columns)}\n")

print("== Missing or blank values per column ==")
for c in df.columns:
    k = (df[c].str.strip() == "").sum()
    print(f"{c:15s} {k:6d}  ({k/n:.1%})")

print("\n== Duplicates ==")
print("Fully duplicated rows:", df.duplicated().sum())
if "show_id" in df: print("Repeated show_id:", df["show_id"].duplicated().sum())
if {"title", "release_year", "type"} <= set(df.columns):
    print("Same title + year + type:", df.duplicated(["title", "release_year", "type"]).sum())

print("\n== Multi-valued columns (repeating groups) ==")
for c in ("country", "listed_in", "cast", "director"):
    if c in df:
        multi = df[c].str.contains(",").sum()
        print(f"{c}: {multi} rows hold more than one value (comma separated)")

if "country" in df:
    vals = df["country"].str.split(",").explode().str.strip()
    vals = vals[vals != ""]
    print("\n== Country spellings ==")
    print("Distinct country values after splitting:", vals.nunique())
    low = vals.str.lower()
    groups = vals.groupby(low).nunique()
    print("Names with more than one spelling (case only):", (groups > 1).sum())
    print("Values with stray spaces in raw column:", (df["country"] != df["country"].str.strip()).sum())

if "date_added" in df:
    s = df["date_added"]
    print("\n== date_added (stored as text) ==")
    print("Values with leading/trailing spaces:", (s != s.str.strip()).sum())
    ok = pd.to_datetime(s.str.strip(), format="%B %d, %Y", errors="coerce")
    bad = ((s.str.strip() != "") & ok.isna()).sum()
    print("Non-empty values not matching 'Month D, YYYY':", bad)

if "duration" in df:
    d = df["duration"].str.strip()
    print("\n== duration (text with units) ==")
    print("Minutes format ('90 min'):", d.str.fullmatch(r"\d+ min").sum())
    print("Seasons format ('2 Seasons'):", d.str.fullmatch(r"\d+ Seasons?").sum())
    print("Other non-empty formats:", ((d != "") & ~d.str.fullmatch(r"\d+ (min|Seasons?)")).sum())

if "rating" in df:
    r = df["rating"].str.strip()
    print("\n== rating ==")
    print("Distinct values:", r[r != ""].nunique())
    print("Values that look like a duration (misplaced):", r.str.contains(r"\d+ min").sum())

if "release_year" in df:
    y = pd.to_numeric(df["release_year"], errors="coerce")
    print("\n== release_year ==")
    print("Not numeric:", y.isna().sum(), "| range:", y.min(), "-", y.max())
print("\nReminder: report these counts in the dataset card. Do NOT fix anything yet.")
