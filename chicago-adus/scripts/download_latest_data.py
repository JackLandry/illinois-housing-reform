#!/usr/bin/env python3
# Purpose: Download dated City of Chicago ADU application and permit snapshots. Inputs: Public Socrata API responses (observed); snapshot date is a run setting. Outputs: dated source CSVs and metadata under chicago-adus/. Pipeline: rebuild_inputs.sh download. Supports: chicago-adus/README.md. Run: python chicago-adus/scripts/download_latest_data.py [--as-of YYYYMMDD].
"""Download the current Chicago ADU analysis inputs from the Socrata API.

Usage:
    python3 scripts/download_latest_data.py
    python3 scripts/download_latest_data.py --as-of 20261016

Each run keeps a dated snapshot in this directory. The historical application
and issued views remain useful alongside the replacement applications view,
which only covers records created after the underlying data change.
"""

import argparse
import csv
import datetime as dt
import io
import json
import subprocess
import sys
from urllib.parse import urlencode
import urllib.request
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
UA = "Mozilla/5.0 (Chicago ADU research)"
SOURCES = [
    ("xbwc-ntpx", "Additional_Dwelling_Unit_Preapproval_Applications_Historical"),
    ("j4h8-ug9m", "Additional_Dwelling_Unit_Preapproval_Applications_Current"),
    ("pzvt-tadb", "Additional_Dwelling_Unit_Preapprovals_Issued_Historical"),
    ("ydr8-5enu", "Building_Permits"),
]
PAGE_SIZE = 50000


def get_json(url):
    request = urllib.request.Request(url, headers={"User-Agent": UA})
    with urllib.request.urlopen(request, timeout=60) as response:
        return json.load(response)


def compact_metadata(dataset_id, downloaded_utc):
    metadata = get_json(f"https://data.cityofchicago.org/api/views/{dataset_id}.json")
    id_column = next((c for c in metadata.get("columns", []) if c.get("fieldName") == "id"), {})
    cached = id_column.get("cachedContents", {})
    count_query = urlencode({"$select": "count(*) as row_count"})
    count_result = get_json(f"https://data.cityofchicago.org/resource/{dataset_id}.json?{count_query}")
    updated = metadata.get("rowsUpdatedAt")
    return {
        "id": dataset_id,
        "name": metadata.get("name"),
        "description": metadata.get("description"),
        "created_at_utc": dt.datetime.fromtimestamp(metadata["createdAt"], dt.timezone.utc).isoformat(),
        "rows_updated_at_utc": dt.datetime.fromtimestamp(updated, dt.timezone.utc).isoformat() if updated else None,
        "row_count": count_result[0].get("row_count") if count_result else None,
        "cached_id_non_null_count": cached.get("count"),
        "downloaded_at_utc": downloaded_utc,
        "download_url": f"https://data.cityofchicago.org/resource/{dataset_id}.csv",
        "columns": [
            {
                "field_name": c.get("fieldName"),
                "name": c.get("name"),
                "type": c.get("dataTypeName"),
                "description": c.get("description"),
            }
            for c in metadata.get("columns", [])
            if c.get("fieldName") and not c["fieldName"].startswith(":@computed_region_")
        ],
    }


def download(dataset_id, basename, snapshot_date):
    """Save every row through the SODA API. The portal's bulk rows.csv export returns 410 Gone since October 2026."""
    destination = ROOT / f"{basename}_{snapshot_date}.csv"
    partial = destination.with_name(destination.name + ".part")
    if destination.exists() and destination.stat().st_size > 0:
        print(f"  exists {destination.name} ({destination.stat().st_size:,} bytes)", flush=True)
        return destination

    base = f"https://data.cityofchicago.org/resource/{dataset_id}"
    # Keep the display names the bulk export used as headers.
    columns = [c for c in get_json(f"https://data.cityofchicago.org/api/views/{dataset_id}.json")["columns"]
               if not c["fieldName"].startswith(":")]
    count = int(get_json(f"{base}.json?" + urlencode({"$select": "count(*) as n"}))[0]["n"])
    select = ",".join(c["fieldName"] for c in columns)
    saved = 0
    print(f"  fetching {dataset_id} -> {destination.name}", flush=True)
    with partial.open("w", newline="", encoding="utf-8") as stream:
        writer = csv.writer(stream)
        writer.writerow([c["name"] for c in columns])
        for offset in range(0, count, PAGE_SIZE):
            query = urlencode({"$select": select, "$order": "id", "$limit": PAGE_SIZE, "$offset": offset})
            result = subprocess.run(["curl", "--fail", "--location", "--silent", "--show-error", "--user-agent", UA,
                                     "--retry", "5", "--retry-all-errors", "--retry-delay", "3",
                                     "--connect-timeout", "30", f"{base}.csv?{query}"], capture_output=True)
            if result.returncode:
                raise RuntimeError(f"curl failed for {dataset_id}: {result.stderr.decode().strip()}")
            rows = list(csv.reader(io.StringIO(result.stdout.decode("utf-8-sig"), newline="")))
            writer.writerows(rows[1:])
            saved += len(rows) - 1
    if saved != count:
        raise RuntimeError(f"{dataset_id}: expected {count} rows, received {saved}; rerun")
    partial.replace(destination)
    print(f"  saved {destination.name} ({saved:,} rows)", flush=True)
    return destination


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--as-of", help="Snapshot date in YYYYMMDD form (defaults to local date)")
    parser.add_argument("--applications-only", action="store_true",
                        help="Refresh application feeds only; use download_adu_permit_candidates.py for permit matching")
    args = parser.parse_args()
    snapshot_date = args.as_of or dt.datetime.now().astimezone().strftime("%Y%m%d")
    if len(snapshot_date) != 8 or not snapshot_date.isdigit():
        parser.error("--as-of must use YYYYMMDD")

    metadata = []
    for dataset_id, basename in SOURCES:
        if args.applications_only and dataset_id == "ydr8-5enu":
            continue
        print(f"{dataset_id}: {basename}", flush=True)
        path = download(dataset_id, basename, snapshot_date)
        downloaded_utc = dt.datetime.fromtimestamp(path.stat().st_mtime, dt.timezone.utc).isoformat(timespec="seconds")
        metadata.append(compact_metadata(dataset_id, downloaded_utc))

    manifest = ROOT / f"source_metadata_{snapshot_date}.json"
    manifest.write_text(json.dumps(metadata, indent=2) + "\n", encoding="utf-8")
    print(f"metadata saved to {manifest.name}", flush=True)


if __name__ == "__main__":
    try:
        main()
    except Exception as error:
        print(f"ERROR: {error}", file=sys.stderr)
        raise
