#!/usr/bin/env python3
# Purpose: Supplement denominator building-age fields for apartment properties from public assessor records. Inputs: Public Cook County valuation records; matching township and building-type filters are documented in the script. Outputs: dated source CSV and metadata. Pipeline: rebuild_inputs.sh download. Supports: chicago-adus/README.md. Run: python chicago-adus/scripts/download_denominator_commercial_age.py --as-of YYYYMMDD.
"""Supplement apartment-building ages with public Chicago valuation records."""

import argparse
import csv
import datetime as dt
import gzip
import hashlib
import io
import json
import urllib.parse
from zoneinfo import ZoneInfo

from download_denominator_data import BASE, ROOT, get_json, query, request

DATASET = "csik-bsws"
FIELDS = "keypin,pins,year,class_es,yearbuilt,apt,tot_units,model,property_type_use,subclass2"
TOWNSHIPS = ["Jefferson", "Lake", "Lake View", "North Chicago", "Rogers Park", "South Chicago", "West Chicago", "Hyde Park"]


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--as-of", default=dt.datetime.now(ZoneInfo("America/Chicago")).strftime("%Y%m%d"))
    args = parser.parse_args()
    output = ROOT / f"denominator_sources_{args.as_of}"
    output.mkdir(exist_ok=True)
    info = get_json(BASE + "api/views/" + DATASET + ".json")
    where = "township in (" + ",".join("'" + t + "'" for t in TOWNSHIPS) + ")"
    years = get_json(query(DATASET, {"$select": "year,count(*) as n", "$where": where, "$group": "year", "$order": "year"}))
    count = sum(int(r["n"]) for r in years)
    if count >= 100000:
        raise RuntimeError("Commercial extract now needs pagination")
    params = {"$select": FIELDS, "$where": where, "$limit": 100000}
    path = output / "assessor_commercial_chicago.csv"
    partial = path.with_suffix(".csv.part")
    with request(query(DATASET, params, "csv")) as response, partial.open("w", newline="") as stream:
        body = gzip.GzipFile(fileobj=response) if response.headers.get("Content-Encoding") == "gzip" else response
        reader = csv.DictReader(io.TextIOWrapper(body, encoding="utf-8", newline=""))
        writer = csv.DictWriter(stream, fieldnames=FIELDS.split(","))
        writer.writeheader()
        received = 0
        for row in reader:
            writer.writerow(row)
            received += 1
    if received != count:
        raise RuntimeError("Commercial row count did not reconcile")
    partial.replace(path)
    metadata = {"dataset_id": DATASET, "source_url": BASE + "d/" + DATASET,
        "downloaded_at_utc": dt.datetime.now(dt.timezone.utc).isoformat(),
        "rows_updated_at_utc": dt.datetime.fromtimestamp(info["rowsUpdatedAt"], dt.timezone.utc).isoformat(),
        "fields": FIELDS.split(","), "where": where, "years_and_counts": years,
        "row_count": received, "sha256": hashlib.sha256(path.read_bytes()).hexdigest(),
        "note": "Select latest valuation year no later than each stock year; use a consensus year-built on the key PIN's site, never sum portfolio unit counts"}
    (output / "commercial_metadata.json").write_text(json.dumps(metadata, indent=2) + "\n")
    print(f"Saved {received:,} Chicago commercial valuation records: {years}", flush=True)


if __name__ == "__main__":
    main()
