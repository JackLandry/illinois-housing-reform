#!/usr/bin/env python3
# Purpose: Download the focused ADU-related permit candidate extract used by matching. Inputs: Public City permit API rows and documented text filters (observed records; keyword list is an assumed/search rule). Outputs: dated permit candidate CSV and metadata under chicago-adus/. Pipeline: rebuild_inputs.sh download. Supports: chicago-adus/README.md. Run: python chicago-adus/scripts/download_adu_permit_candidates.py [--as-of YYYYMMDD].
"""Refresh the complete keyword candidate set used by the ADU matchers.

The scoped snapshot includes every permit matching any existing ADU text flag,
then recursively adds referenced original permits, even when their descriptions
do not contain an ADU keyword. It avoids repeatedly exporting unrelated permits.
"""

import argparse
import csv
import datetime as dt
import hashlib
import json
import re
import urllib.parse
import urllib.request
from pathlib import Path
from zoneinfo import ZoneInfo

ROOT = Path(__file__).resolve().parents[1]
DATASET = "ydr8-5enu"
FIELDS = {
    "permit_": "PERMIT#", "application_start_date": "APPLICATION_START_DATE",
    "issue_date": "ISSUE_DATE", "street_number": "STREET_NUMBER",
    "street_direction": "STREET_DIRECTION", "street_name": "STREET_NAME",
    "permit_type": "PERMIT_TYPE", "work_type": "WORK_TYPE",
    "work_description": "WORK_DESCRIPTION", "ward": "WARD",
    "permit_status": "PERMIT_STATUS", "permit_milestone": "PERMIT_MILESTONE",
    "subtotal_paid": "SUBTOTAL_PAID", "subtotal_unpaid": "SUBTOTAL_UNPAID",
    "pin_list": "PIN_LIST", "latitude": "LATITUDE", "longitude": "LONGITUDE",
}
TERMS = ["adu", "additional dwelling", "accessory dwelling", "coach house",
    "backyard house", "carriage house", "coach-house", "coachhouse",
    "basement apartment", "basement unit", "garden unit", "basement dwelling",
    "garden apartment", "attic apartment", "attic unit", "attic dwelling", "a.d.u"]
REVISION = re.compile(
    r"(?:revisions? to|revises?|revising)\s+(?:building\s+)?permit\s*"
    r"(?:number|no\.?|#)?\s*([a-z]?[0-9]{9,10})", re.I)


def query(params):
    url = "https://data.cityofchicago.org/resource/ydr8-5enu.json?" + urllib.parse.urlencode(params)
    request = urllib.request.Request(url, headers={"User-Agent": "Chicago ADU research"})
    with urllib.request.urlopen(request, timeout=180) as response:
        return json.load(response)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--as-of", default=dt.datetime.now(ZoneInfo("America/Chicago")).strftime("%Y%m%d"))
    args = parser.parse_args()
    dt.datetime.strptime(args.as_of, "%Y%m%d")
    # Flags in the legacy matcher search type, work type and description together.
    where = " OR ".join(
        f"lower({field}) like '%{term}%'"
        for field in ["permit_type", "work_type", "work_description"] for term in TERMS)
    # A dotted ADU abbreviation may contain spaces between its letters.
    where = "(" + where + " OR lower(work_description) like '%a.%d.%u%')"
    count = int(query({"$select": "count(*) as n", "$where": where})[0]["n"])
    rows = {}
    for offset in range(0, count, 10000):
        page = query({"$select": ",".join(FIELDS), "$where": where,
            "$order": "permit_", "$limit": 10000, "$offset": offset})
        rows.update((r["permit_"], r) for r in page)
        print(f"Keyword candidates: {len(rows):,}/{count:,}", flush=True)
    if len(rows) != count:
        raise RuntimeError("Candidate count changed during extraction; rerun for a consistent snapshot")
    seed_count = len(rows)
    queried = set()
    while True:
        parents = {m.group(1).upper() for r in rows.values()
            if (m := REVISION.search(r.get("work_description", "")))}
        missing = sorted(parents - set(rows) - queried)
        if not missing:
            break
        for offset in range(0, len(missing), 100):
            batch = missing[offset:offset + 100]
            parent_where = "permit_ in (" + ",".join("'" + p + "'" for p in batch) + ")"
            page = query({"$select": ",".join(FIELDS), "$where": parent_where, "$limit": 10000})
            rows.update((r["permit_"], r) for r in page)
            queried.update(batch)
    destination = ROOT / f"Building_Permits_ADU_Candidates_{args.as_of}.csv"
    partial = destination.with_suffix(".csv.part")
    with partial.open("w", encoding="utf-8", newline="") as stream:
        writer = csv.DictWriter(stream, fieldnames=list(FIELDS.values()))
        writer.writeheader()
        for number in sorted(rows):
            row = rows[number]
            output = {alias: row.get(field, "") for field, alias in FIELDS.items()}
            for field in ["APPLICATION_START_DATE", "ISSUE_DATE"]:
                if output[field]:
                    output[field] = dt.date.fromisoformat(output[field][:10]).strftime("%m/%d/%Y")
            writer.writerow(output)
    partial.replace(destination)
    manifest = {
        "dataset_id": DATASET, "downloaded_at_utc": dt.datetime.now(dt.timezone.utc).isoformat(),
        "source_url": "https://data.cityofchicago.org/resource/ydr8-5enu.json",
        "keyword_where": where, "selected_fields": FIELDS, "keyword_records": seed_count,
        "additional_parent_records": len(rows) - seed_count,
        "unavailable_parent_numbers": sorted(queried - set(rows)), "total_records": len(rows),
        "latest_issue_date": max(r.get("issue_date", "") for r in rows.values()),
        "sha256": hashlib.sha256(destination.read_bytes()).hexdigest(),
    }
    (ROOT / f"permit_candidate_metadata_{args.as_of}.json").write_text(
        json.dumps(manifest, indent=2) + "\n", encoding="utf-8")
    print(f"Saved {len(rows):,} permits including {len(rows)-seed_count:,} added parents to {destination.name}")


if __name__ == "__main__":
    main()
