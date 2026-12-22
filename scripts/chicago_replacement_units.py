"""ARCHIVED / EXPLORATORY diagnostic: link Chicago demolitions to new permits.

This is not called by ``scripts/rebuild.sh`` and does not feed a canonical
model output. It queries public Chicago permit records, identifies apparent
replacement permits by address/PIN and a fixed time window, and prints grouped
counts. Observed inputs: dataset ``ydr8-5enu``; assumed mechanics: address/PIN
matching and the one-year-before/three-years-after window. ``residential_unit_change``
is only available for permits from 2024 onward, so older demolition cohorts are
not included in the unit-removal diagnostic. Output: standard output only; no
files are written. Recent demolitions are right-censored because a replacement permit may not yet exist. The source page was not read in full for this task. Source: https://data.cityofchicago.org/resource/ydr8-5enu.json .
Run: ``python scripts/chicago_replacement_units.py`` (requires existing
``requests`` and ``pandas`` dependencies). See ``prototypes/missing_middle/README.md``.
"""
import re

import pandas as pd
import requests

URL = "https://data.cityofchicago.org/resource/ydr8-5enu.json"
COLS = ("permit_,permit_type,issue_date,street_number,street_direction,street_name,"
        "residential_unit_change,pin_list,work_description")
LINK_BEFORE_DAYS, LINK_AFTER_DAYS = 365, 1095
NEW, DEMO = "PERMIT - NEW CONSTRUCTION", "PERMIT - WRECKING/DEMOLITION"


def fetch():
    """Page recent Chicago new-construction and demolition permit records from the public Socrata API."""
    rows, offset = [], 0
    while True:
        page = requests.get(URL, timeout=120, params={
            "$select": COLS, "$order": "permit_", "$limit": 50000, "$offset": offset,
            "$where": f"issue_date>='2023-01-01' AND permit_type in ('{NEW}','{DEMO}')"}).json()
        rows += page
        offset += 50000
        if len(page) < 50000:
            return pd.DataFrame(rows)


def pin10s(text):
    """Extract the first ten digits of each supported PIN format from permit text; return no identifiers for non-text input."""
    if not isinstance(text, str):
        return set()
    return {p.replace("-", "")[:10] for p in re.findall(r"\d{14}|\d{2}-\d{2}-\d{3}-\d{3}", text)}


def main():
    """Link dated demolitions to nearby-in-time unit-adding permits and print grouped diagnostics; save no data."""
    df = fetch()
    df["date"] = pd.to_datetime(df.issue_date)
    df["units"] = pd.to_numeric(df.residential_unit_change, errors="coerce")
    df["addr"] = (df.street_number.fillna("") + " " + df.street_direction.fillna("") + " "
                  + df.street_name.fillna("")).str.upper().str.replace(r"\s+", " ", regex=True).str.strip()
    df["pins"] = df.pin_list.map(pin10s)

    new = df[(df.permit_type == NEW) & (df.units > 0)]
    demo = df[(df.permit_type == DEMO) & (df.date >= "2024-01-01") & (df.units < 0)].copy()
    by_addr = new.groupby("addr").groups
    by_pin = {}
    for i, pins in new.pins.items():
        for p in pins:
            by_pin.setdefault(p, []).append(i)

    linked, new_units = [], []
    for _, r in demo.iterrows():
        ids = set(by_addr.get(r.addr, []))
        for p in r.pins:
            ids |= set(by_pin.get(p, []))
        ids = [j for j in ids if -LINK_BEFORE_DAYS <= (new.loc[j, "date"] - r.date).days <= LINK_AFTER_DAYS]
        linked.append(bool(ids))
        new_units.append(new.loc[ids, "units"].sum() if ids else 0)
    demo["linked"], demo["new_units"] = linked, new_units
    demo["removed"] = -demo.units
    demo["emergency"] = demo.work_description.str.upper().str.contains("EMERG|EMRG", na=False)
    demo["year"] = demo.date.dt.year

    print(demo.groupby(["year", "linked"]).agg(
        permits=("removed", "size"), removed=("removed", "sum"), new_units=("new_units", "sum")))
    print(demo.groupby("linked").agg(
        permits=("removed", "size"), removed=("removed", "sum"), new_units=("new_units", "sum"),
        emergency_share=("emergency", "mean")))
    rep = demo[demo.linked]
    print("replaced with more units:", (rep.new_units > rep.removed).sum(),
          "same:", (rep.new_units == rep.removed).sum(), "fewer:", (rep.new_units < rep.removed).sum())


if __name__ == "__main__":
    main()
