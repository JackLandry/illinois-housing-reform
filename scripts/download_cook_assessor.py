"""Download Cook County Assessor residential improvement characteristics.

Purpose: acquire the public Socrata x54s-btds extract for a selected tax year.
Inputs are observed assessor characteristics (PIN, tax year/card, building and
lot attributes); the requested year is an explicit selection parameter. The
extract supports physical-feasibility work (lot/building size, garage and
multi-building indicators); it is not itself an eligibility determination.
Output: ``data/raw/cook_assessor/cook_residential_characteristics_<year>.csv``.
Position: live prerequisite in the ``download`` stage of ``scripts/rebuild.sh``.
Source/authority: https://datacatalog.cookcountyil.gov/d/x54s-btds . The script
The source page was not independently reviewed in full here; the script does
not verify data licensing or completeness.
Run from the repository root: ``python3 scripts/download_cook_assessor.py [--year 2026]``.
"""
import argparse
import csv
import time
import urllib.parse
import urllib.request
from pathlib import Path

URL = "https://datacatalog.cookcountyil.gov/resource/x54s-btds.csv"
COLS = ["pin", "year", "card", "class", "township_code", "pin_is_multicard", "pin_num_cards", "pin_is_multiland",
        "pin_num_landlines", "char_yrblt", "char_bldg_sf", "char_land_sf", "char_type_resd", "char_apts",
        "char_gar1_att", "char_gar1_area", "char_gar1_size", "char_bsmt", "char_use", "char_ncu"]
PAGE = 50_000
OUT = Path(__file__).resolve().parents[1] / "data/raw/cook_assessor"


def fetch(year: int, offset: int) -> bytes:
    """Fetch one ordered page of assessor records for the requested year and offset; retries transient failures."""
    q = urllib.parse.urlencode({"$select": ",".join(COLS), "$where": f"year={year}", "$order": "pin,card",
                                "$limit": PAGE, "$offset": offset})
    for attempt in range(5):
        try:
            with urllib.request.urlopen(f"{URL}?{q}", timeout=180) as r:
                return r.read()
        except Exception:
            time.sleep(5 * (attempt + 1))
    raise RuntimeError(f"failed at offset {offset}")


def main():
    """Parse the tax year, download all pages, and write the resulting Cook County characteristics CSV."""
    ap = argparse.ArgumentParser()
    ap.add_argument("--year", type=int, default=2026)
    year = ap.parse_args().year
    OUT.mkdir(parents=True, exist_ok=True)
    dest = OUT / f"cook_residential_characteristics_{year}.csv"
    rows, offset = 0, 0
    with open(dest, "w", newline="") as f:
        while True:
            chunk = fetch(year, offset).decode("utf-8").splitlines()
            data = list(csv.reader(chunk))
            if len(data) <= 1:
                break
            w = csv.writer(f)
            if offset == 0:
                w.writerow(data[0])
            w.writerows(data[1:])
            rows += len(data) - 1
            offset += PAGE
            print(f"{rows:,} rows", flush=True)
    print(f"wrote {dest} ({rows:,} rows)")


if __name__ == "__main__":
    main()
