#!/usr/bin/env python3
"""Download every permit at the addresses of incomplete linked ADU permits.

The ADU candidate extract only holds permits with ADU wording plus referenced
revision parents. A stalled ADU permit can continue under a reinstatement, a
replacement permit or trade permits whose descriptions never mention an ADU.
This pulls all permits sharing each incomplete permit's exact City address
fields, plus any permit whose description cites the incomplete permit number.
"""

import argparse
import csv
import datetime as dt
import hashlib
import json
import urllib.parse
import urllib.request
from pathlib import Path
from zoneinfo import ZoneInfo

ROOT = Path(__file__).resolve().parents[1]
FIELDS = {
    "permit_": "PERMIT#", "application_start_date": "APPLICATION_START_DATE",
    "issue_date": "ISSUE_DATE", "street_number": "STREET_NUMBER",
    "street_direction": "STREET_DIRECTION", "street_name": "STREET_NAME",
    "permit_type": "PERMIT_TYPE", "work_type": "WORK_TYPE",
    "work_description": "WORK_DESCRIPTION", "permit_status": "PERMIT_STATUS",
    "permit_milestone": "PERMIT_MILESTONE", "subtotal_paid": "SUBTOTAL_PAID",
    "subtotal_unpaid": "SUBTOTAL_UNPAID", "pin_list": "PIN_LIST",
}
BATCH = 20


def query(params):
    url = "https://data.cityofchicago.org/resource/ydr8-5enu.json?" + urllib.parse.urlencode(params)
    request = urllib.request.Request(url, headers={"User-Agent": "Chicago ADU research"})
    with urllib.request.urlopen(request, timeout=180) as response:
        return json.load(response)


def quote(value):
    return "'" + value.replace("'", "''") + "'"


def fetch(where_clauses):
    rows = {}
    for start in range(0, len(where_clauses), BATCH):
        where = " OR ".join(where_clauses[start:start + BATCH])
        page = query({"$select": ",".join(FIELDS), "$where": where, "$limit": 50000})
        rows.update((r["permit_"], r) for r in page)
    return rows


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--as-of", default=dt.datetime.now(ZoneInfo("America/Chicago")).strftime("%Y%m%d"))
    parser.add_argument("--incomplete", help="incomplete_linked_permits.csv; defaults to the newest processed directory")
    args = parser.parse_args()
    dt.datetime.strptime(args.as_of, "%Y%m%d")
    source = Path(args.incomplete) if args.incomplete else sorted(ROOT.glob("processed_*/incomplete_linked_permits.csv"))[-1]
    with source.open(newline="", encoding="utf-8") as handle:
        roots = sorted({row["root_permit"] for row in csv.DictReader(handle)})

    # Use the City's own address fields for each root permit, so the address
    # query matches the dataset's spelling rather than the application's.
    root_rows = fetch([f"permit_={quote(p)}" for p in roots])
    addresses = sorted({(r.get("street_number", ""), r.get("street_direction", ""), r.get("street_name", ""))
        for r in root_rows.values()})
    address_rows = fetch([
        f"(street_number={quote(n)} AND street_direction={quote(d)} AND street_name={quote(s)})"
        for n, d, s in addresses])
    reference_rows = fetch([f"work_description like {quote('%' + p + '%')}" for p in roots])

    rows = {**address_rows, **reference_rows}
    destination = ROOT / f"Building_Permits_Incomplete_ADU_Addresses_{args.as_of}.csv"
    with destination.open("w", newline="", encoding="utf-8") as handle:
        writer = csv.DictWriter(handle, fieldnames=list(FIELDS.values()))
        writer.writeheader()
        for permit in sorted(rows):
            writer.writerow({FIELDS[k]: rows[permit].get(k, "") for k in FIELDS})
    manifest = {
        "dataset": "ydr8-5enu", "retrieved_at": dt.datetime.now(ZoneInfo("America/Chicago")).isoformat(),
        "incomplete_source": str(source.relative_to(ROOT)), "root_permits": len(roots),
        "root_permits_found": len(root_rows), "missing_root_permits": sorted(set(roots) - set(root_rows)),
        "addresses": len(addresses), "address_records": len(address_rows),
        "reference_records": len(reference_rows), "total_records": len(rows),
        "sha256": hashlib.sha256(destination.read_bytes()).hexdigest(),
    }
    (ROOT / f"incomplete_address_permit_metadata_{args.as_of}.json").write_text(
        json.dumps(manifest, indent=2) + "\n", encoding="utf-8")
    print(f"{len(root_rows)}/{len(roots)} root permits found; {len(addresses)} addresses; "
          f"{len(address_rows):,} address permits; {len(reference_rows):,} citing a root number; "
          f"saved {len(rows):,} to {destination.name}")


if __name__ == "__main__":
    main()
