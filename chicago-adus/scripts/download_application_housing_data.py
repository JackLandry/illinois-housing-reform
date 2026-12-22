#!/usr/bin/env python3
# Purpose: Retrieve assessor housing-type records for application addresses so application records can be classified consistently. Inputs: Public Cook County assessor APIs and cleaned application addresses (observed address records). Outputs: dated housing-source files and metadata. Pipeline: rebuild_inputs.sh build, before classify_application_housing.py. Supports: chicago-adus/README.md. Run: python chicago-adus/scripts/download_application_housing_data.py --as-of YYYYMMDD --tax-year 2026 --applications PATH.
"""Download public assessor records for all ADU application addresses.

Only situs addresses and property characteristics are selected, excluding owner
and taxpayer mailing information. Exact normalized addresses generate candidate
PINs; this script never chooses a nearest neighboring parcel.
"""

import argparse
import concurrent.futures
import csv
import datetime as dt
import hashlib
import json
import re
import time
import urllib.error
import urllib.parse
import urllib.request
from pathlib import Path
from zoneinfo import ZoneInfo

from housing_type_helpers import address_search_pattern, application_address, situs_base, sql_text

ROOT = Path(__file__).resolve().parents[1]
BASE = "https://datacatalog.cookcountyil.gov/"
DATASETS = {
    "addresses": ("3723-97qp", "pin,pin10,year,prop_address_full,prop_address_city_name"),
    "parcels": ("nj4t-kc8j", "pin,pin10,year,class,lat,lon,cook_municipality_name"),
    "buildings": ("x54s-btds", "pin,year,card,class,pin_is_multicard,pin_num_cards,"
        "char_use,char_type_resd,char_apts,char_ncu,char_yrblt,char_bldg_sf,tieback_key_pin"),
}


def get_json(url):
    for attempt in range(4):
        try:
            request = urllib.request.Request(url, headers={"User-Agent": "Chicago ADU housing research"})
            with urllib.request.urlopen(request, timeout=180) as response:
                return json.load(response)
        except (TimeoutError, urllib.error.URLError):
            if attempt == 3:
                raise
            time.sleep(2 ** attempt)


def query(dataset, params):
    return get_json(BASE + "resource/" + dataset + ".json?" + urllib.parse.urlencode(params))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--as-of", default=dt.datetime.now(ZoneInfo("America/Chicago")).strftime("%Y%m%d"))
    parser.add_argument("--tax-year", type=int, help="Default: latest year common to all three sources")
    parser.add_argument("--applications", type=Path, help="Default: newest processed applications_clean.csv")
    args = parser.parse_args()
    dt.datetime.strptime(args.as_of, "%Y%m%d")
    applications_path = args.applications or sorted(ROOT.glob("processed_*/applications_clean.csv"))[-1]
    with applications_path.open(newline="") as stream:
        apps = list(csv.DictReader(stream))
    destination = ROOT / f"housing_sources_{args.as_of}"
    destination.mkdir(exist_ok=True)
    metadata = {}
    for kind, (dataset, fields) in DATASETS.items():
        info = get_json(BASE + "api/views/" + dataset + ".json")
        metadata[kind] = {
            "dataset_id": dataset, "name": info["name"], "selected_fields": fields.split(","),
            "rows_updated_at_utc": dt.datetime.fromtimestamp(info["rowsUpdatedAt"], dt.timezone.utc).isoformat(),
            "source_url": BASE + "d/" + dataset,
            "columns": [{k: c.get(k) for k in ("fieldName", "description", "dataTypeName")}
                for c in info["columns"] if not c["fieldName"].startswith(":")],
        }
        latest = query(dataset, {"$select": "max(year) as max_year"})
        metadata[kind]["latest_tax_year"] = int(float(latest[0]["max_year"]))
    tax_year = args.tax_year or min(v["latest_tax_year"] for v in metadata.values())

    def download_batches(kind, predicates, existing=()):
        dataset, fields = DATASETS[kind]

        def fetch(where):
            params = {"$select": fields, "$where": where, "$order": "pin" + (",card" if kind == "buildings" else ""), "$limit": 50000}
            rows = query(dataset, params)
            if len(rows) >= 50000:
                raise RuntimeError("Batch reached row limit; use smaller batches")
            return rows

        rows = list(existing)
        with concurrent.futures.ThreadPoolExecutor(max_workers=4) as pool:
            for batch in pool.map(fetch, predicates):
                rows.extend(batch)
        key_fields = ("pin", "year", "card") if kind == "buildings" else ("pin", "year")
        unique = {tuple(r.get(k, "") for k in key_fields): r for r in rows}
        rows = [unique[key] for key in sorted(unique)]
        output = destination / f"assessor_{kind}.csv"
        with output.open("w", newline="") as stream:
            writer = csv.DictWriter(stream, fieldnames=fields.split(","))
            writer.writeheader()
            writer.writerows(rows)
        metadata[kind].update({"queries": predicates, "row_count": len(rows),
            "sha256": hashlib.sha256(output.read_bytes()).hexdigest()})
        print(f"Saved {len(rows):,} {kind} records", flush=True)
        return rows

    addresses = sorted({address_search_pattern(application_address(r)) for r in apps if application_address(r)})
    predicates = [f"year={tax_year} AND prop_address_city_name='CHICAGO' AND ("
        + " OR ".join("prop_address_full like " + sql_text(p) for p in addresses[i:i+35]) + ")"
        for i in range(0, len(addresses), 35)]
    address_rows = download_batches("addresses", predicates)
    matched_addresses = {situs_base(r["prop_address_full"]) for r in address_rows}
    missing_addresses = {application_address(r) for r in apps} - matched_addresses - {""}
    permit_paths = sorted(ROOT.glob("Building_Permits_ADU_Candidates_*.csv"))
    crosswalk = []
    if permit_paths:
        permit_path = permit_paths[-1]
        with permit_path.open(newline="") as stream:
            for row in csv.DictReader(stream):
                address = application_address({k.lower(): v for k, v in row.items()})
                if address not in missing_addresses:
                    continue
                for pin in re.findall(r"(?<!\d)\d{14}(?!\d)|(?<!\d)\d{10}(?!\d)", row.get("PIN_LIST", "")):
                    crosswalk.append({"address_key": address, "pin10": pin[:10], "permit_number": row["PERMIT#"]})
        metadata["permit_pin_crosswalk"] = {"source_file": permit_path.name,
            "sha256": hashlib.sha256(permit_path.read_bytes()).hexdigest(),
            "rule": "City permit PIN at an exact normalized application address, used only when no assessor base address matches"}
    crosswalk_path = destination / "permit_pin_crosswalk.csv"
    with crosswalk_path.open("w", newline="") as stream:
        writer = csv.DictWriter(stream, fieldnames=["address_key", "pin10", "permit_number"])
        writer.writeheader()
        writer.writerows(crosswalk)
    pin10s = sorted({r["pin10"] for r in crosswalk})
    if pin10s:
        predicates = [f"year={tax_year} AND pin10 in (" + ",".join(map(sql_text, pin10s[i:i+100])) + ")"
            for i in range(0, len(pin10s), 100)]
        original_queries = metadata["addresses"]["queries"]
        address_rows = download_batches("addresses", predicates, existing=address_rows)
        metadata["addresses"]["queries"] = original_queries + predicates
    pins = sorted({r["pin"] for r in address_rows})
    if not pins:
        raise RuntimeError("No assessor addresses matched")
    predicates = [f"year={tax_year} AND pin in (" + ",".join(map(sql_text, pins[i:i+100])) + ")"
        for i in range(0, len(pins), 100)]
    for kind in ("parcels", "buildings"):
        download_batches(kind, predicates)
    manifest = {"downloaded_at_utc": dt.datetime.now(dt.timezone.utc).isoformat(),
        "tax_year": tax_year, "applications_path": str(applications_path.relative_to(ROOT)),
        "applications_sha256": hashlib.sha256(applications_path.read_bytes()).hexdigest(),
        "application_records": len(apps), "nonblank_normalized_addresses": len({application_address(r) for r in apps} - {""}),
        "match_scope": "Street-prefix retrieval in Chicago, followed by exact normalized base-address matching; no nearest-parcel assignments",
        "sources": metadata}
    (destination / "metadata.json").write_text(json.dumps(manifest, indent=2) + "\n")
    print(f"Saved tax year {tax_year} source bundle to {destination}", flush=True)


if __name__ == "__main__":
    main()
