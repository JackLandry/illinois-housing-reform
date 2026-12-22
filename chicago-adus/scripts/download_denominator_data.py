#!/usr/bin/env python3
# Purpose: Download Cook County parcels, buildings, condo records, zoning and Chicago-area geography for eligibility denominators. Inputs: Public County/City APIs and archived zoning snapshots. Outputs: denominator_sources_YYYYMMDD/ source tables and metadata. Pipeline: rebuild_inputs.sh download. Supports: chicago-adus/README.md. Run: python chicago-adus/scripts/download_denominator_data.py --as-of YYYYMMDD.
"""Download Chicago property stock and zoning inputs for ADU denominators."""

import argparse
import concurrent.futures
import csv
import datetime as dt
import gzip
import hashlib
import http.client
import io
import json
import re
import shutil
import time
import urllib.error
import urllib.parse
import urllib.request
from pathlib import Path
from zoneinfo import ZoneInfo

from download_adu_stage_maps import COMMUNITY_URL, PILOT_URL, arcgis_geojson

ROOT = Path(__file__).resolve().parents[1]
BASE = "https://datacatalog.cookcountyil.gov/"
DATASETS = {
    "parcels": ("nj4t-kc8j", "pin,pin10,year,class,township_code,township_name,lat,lon,cook_municipality_name"),
    "buildings": ("x54s-btds", "pin,year,card,class,township_code,char_yrblt,char_bldg_sf,char_apts,char_use,"
        "pin_num_cards,pin_is_multicard,char_ncu,tieback_key_pin"),
    "condos": ("3r7i-mrz4", "pin,pin10,year,class,township_code,char_yrblt,char_building_pins,"
        "char_building_non_units,is_parking_space,is_common_area,tieback_key_pin"),
}
PAGE_SIZE = 100000


def request(url):
    return urllib.request.urlopen(urllib.request.Request(url, headers={
        "User-Agent": "Chicago ADU property denominator research", "Accept-Encoding": "gzip"}), timeout=90)


def get_json(url):
    with request(url) as response:
        data = gzip.decompress(response.read()) if response.headers.get("Content-Encoding") == "gzip" else response.read()
        return json.loads(data)


def query(dataset, params, extension="json"):
    return BASE + "resource/" + dataset + "." + extension + "?" + urllib.parse.urlencode(params)


def sha(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--as-of", default=dt.datetime.now(ZoneInfo("America/Chicago")).strftime("%Y%m%d"))
    parser.add_argument("--years", nargs="+", type=int, default=[2021, 2026])
    args = parser.parse_args()
    output = ROOT / f"denominator_sources_{args.as_of}"
    output.mkdir(exist_ok=True)
    manifest_path = output / "metadata.json"
    manifest = json.loads(manifest_path.read_text()) if manifest_path.exists() else {"sources": {}, "extracts": {}}
    manifest.update({"snapshot": args.as_of, "years": args.years,
        "downloaded_at_utc": dt.datetime.now(dt.timezone.utc).isoformat()})

    def save_manifest():
        manifest_path.write_text(json.dumps(manifest, indent=2) + "\n")

    for kind, (dataset, fields) in DATASETS.items():
        info = get_json(BASE + "api/views/" + dataset + ".json")
        manifest["sources"][kind] = {"dataset_id": dataset, "name": info["name"],
            "rows_updated_at_utc": dt.datetime.fromtimestamp(info["rowsUpdatedAt"], dt.timezone.utc).isoformat(),
            "description": info.get("description"),
            "columns": [{k: c.get(k) for k in ("fieldName", "description", "dataTypeName")}
                for c in info["columns"] if c["fieldName"] in fields.split(",")]}

    def download(kind, year, where, allowed_pins=None):
        dataset, fields = DATASETS[kind]
        filename = f"assessor_{kind}_{year}.csv"
        path = output / filename
        cached = manifest["extracts"].get(filename)
        if cached and path.exists() and cached["where"] == where and cached["fields"] == fields.split(",") and cached["sha256"] == sha(path):
            print(f"Reusing {filename}: {cached['retained_rows']:,} rows", flush=True)
            return
        count = int(get_json(query(dataset, {"$select": "count(*) as n", "$where": where}))[0]["n"])
        order = "year,pin,card" if kind == "buildings" else "year,pin"

        def fetch(offset):
            part = output / f".{filename}.{offset}.part"
            receipt = part.with_suffix(".receipt.json")
            if part.exists() and receipt.exists():
                saved = json.loads(receipt.read_text())
                if saved["sha256"] == sha(part) and saved["fields"] == fields:
                    return part, saved["received"], saved["retained"]
            # Parcel chunks from an interrupted run can be reconciled directly:
            # there is no local PIN filter, so retained and queried rows coincide.
            if kind == "parcels" and part.exists():
                with part.open(newline="") as source:
                    reader = csv.DictReader(source)
                    cached_fields = reader.fieldnames
                    received = sum(1 for _ in reader)
                if cached_fields == fields.split(",") and received == min(PAGE_SIZE, count-offset):
                    return part, received, received
            params = {"$select": fields, "$where": where, "$order": order, "$offset": offset, "$limit": PAGE_SIZE}
            # The portal times out on the first parcel page unless the query has an
            # upper PIN bound. Page two starts at that bound, so it is fetched first.
            next_part = output / f".{filename}.{PAGE_SIZE}.part"
            if offset == 0 and kind == "parcels" and next_part.exists():
                with next_part.open(newline="") as source:
                    upper_pin = next(csv.DictReader(source))["pin"]
                params["$where"] = where + " AND pin < '" + upper_pin + "'"
            for attempt in range(4):
                try:
                    received = retained = 0
                    with request(query(dataset, params, "csv")) as response, part.open("w", newline="") as stream:
                        body = gzip.GzipFile(fileobj=response) if response.headers.get("Content-Encoding") == "gzip" else response
                        reader = csv.DictReader(io.TextIOWrapper(body, encoding="utf-8", newline=""))
                        writer = csv.DictWriter(stream, fieldnames=fields.split(","))
                        writer.writeheader()
                        for row in reader:
                            received += 1
                            if allowed_pins is None or row["pin"] in allowed_pins:
                                writer.writerow(row)
                                retained += 1
                    receipt.write_text(json.dumps({"sha256": sha(part), "fields": fields,
                        "received": received, "retained": retained}))
                    return part, received, retained
                except (OSError, http.client.HTTPException):  # timeouts, resets, cut-off bodies
                    if attempt == 3:
                        raise
                    time.sleep(2 ** attempt)
        with concurrent.futures.ThreadPoolExecutor(max_workers=3) as pool:
            later = list(pool.map(fetch, range(PAGE_SIZE, count, PAGE_SIZE)))
        parts = [fetch(0), *later]
        if sum(p[1] for p in parts) != count:
            raise RuntimeError("Source count changed while downloading; rerun")
        partial = path.with_suffix(".csv.part")
        with partial.open("w", newline="") as stream:
            writer = csv.DictWriter(stream, fieldnames=fields.split(","))
            writer.writeheader()
            for part, _, _ in parts:
                with part.open(newline="") as source:
                    writer.writerows(csv.DictReader(source))
                part.unlink()
                part.with_suffix(".receipt.json").unlink(missing_ok=True)
        partial.replace(path)
        manifest["extracts"][filename] = {"dataset_id": dataset, "fields": fields.split(","),
            "where": where, "order": order, "queried_rows": count,
            "retained_rows": sum(p[2] for p in parts), "sha256": sha(path),
            "local_filter": "PIN in the same-year Chicago parcel universe" if allowed_pins is not None else None}
        save_manifest()
        print(f"Saved {filename}: {sum(p[2] for p in parts):,} Chicago rows ({count:,} queried)", flush=True)

    for year in args.years:
        download("parcels", year, f"year={year} AND cook_municipality_name='CITY OF CHICAGO'")
        with (output / f"assessor_parcels_{year}.csv").open(newline="") as stream:
            pins, townships = set(), set()
            for row in csv.DictReader(stream):
                pins.add(row["pin"])
                townships.add(row["township_code"])
        where = f"year={year} AND township_code in (" + ",".join("'" + t + "'" for t in sorted(townships)) + ")"
        for kind in ("buildings", "condos"):
            download(kind, year, where, allowed_pins=pins)

    zoning_layer = "https://gisapps.chicago.gov/arcgis/rest/services/ExternalApps/Zoning/MapServer/"
    for filename, layer, fields in [("zoning_current.geojson", "15", "OBJECTID,ZONE_CLASS"),
        ("rs_areas_current.geojson", "17", "OBJECTID,ADU_AREA,ZONE,TEXT")]:
        path = output / filename
        if not path.exists():
            payload = arcgis_geojson(zoning_layer + layer, "1=1", fields)
            path.write_text(json.dumps(payload, separators=(",", ":")) + "\n")
        manifest["extracts"][filename] = {"source_url": zoning_layer + layer,
            "where": "1=1", "sha256": sha(path), "features": len(json.loads(path.read_text())["features"])}
        save_manifest()
    for stamp in ["29MAY2020", "17DEC2021"]:
        filename = f"Zoning_asof_{stamp}.zip"
        path = output / filename
        url = "https://raw.githubusercontent.com/ChicagoCityscape/gis-data/master/zoning_chicago/" + filename
        if not path.exists():
            with request(url) as response, path.open("wb") as stream:
                shutil.copyfileobj(response, stream)
        manifest["extracts"][filename] = {"source_url": url, "sha256": sha(path),
            "note": "Archived City zoning shapefile distributed by Chicago Cityscape; dates are snapshot dates, not exact ordinance commencement dates"}
        save_manifest()
    for stem, url in [("adu_pilot_areas", PILOT_URL), ("community_areas", COMMUNITY_URL)]:
        filename = f"{stem}_{args.as_of}.geojson"
        path = output / filename
        if not path.exists():
            path.write_text(json.dumps(get_json(url), ensure_ascii=False, separators=(",", ":")) + "\n")
        manifest["extracts"][filename] = {"source_url": url, "sha256": sha(path)}
    manifest["completed_at_utc"] = dt.datetime.now(dt.timezone.utc).isoformat()
    save_manifest()
    print("Completed denominator source bundle:", output, flush=True)


if __name__ == "__main__":
    main()
