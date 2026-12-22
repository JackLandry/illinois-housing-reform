#!/usr/bin/env python3
# Purpose: Collapse condo PINs and assessor-linked parcels into a canonical property-site identifier. Inputs: Observed assessor parcel/condo tables created by denominator download. Outputs: property_site_crosswalk_2021.csv, property_site_crosswalk_2026.csv, and crosswalk metadata. Pipeline: rebuild_inputs.sh download. Supports: chicago-adus/README.md. Run: python chicago-adus/scripts/build_property_site_crosswalk.py after source download.
"""Collapse condo PINs and explicitly tied assessment parcels to property sites."""

import collections
import csv
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


def rows(path):
    with path.open(newline="") as stream:
        yield from csv.DictReader(stream)


def main():
    source = sorted(ROOT.glob("denominator_sources_*/metadata.json"))[-1].parent
    summary = []
    for year in [2021, 2026]:
        pin10s = {r["pin10"] for r in rows(source / f"assessor_parcels_{year}.csv")}
        parent = {}

        def find(value):
            while value in parent and parent[value] != value:
                parent[value] = parent.get(parent[value], parent[value])
                value = parent[value]
            return value

        edge_count = unresolved = 0
        for kind in ["buildings", "condos"]:
            for row in rows(source / f"assessor_{kind}_{year}.csv"):
                key = row["tieback_key_pin"]
                if len(key) != 14 or not key.isdigit():
                    continue
                left, right = row["pin"][:10], key[:10]
                if left == right:
                    continue
                if right not in pin10s:
                    unresolved += 1
                    continue
                a, b = find(left), find(right)
                if a != b:
                    parent[max(a, b)] = min(a, b)
                    edge_count += 1
        counts = collections.Counter(find(pin) for pin in pin10s)
        output = source / f"property_site_crosswalk_{year}.csv"
        with output.open("w", newline="") as stream:
            writer = csv.DictWriter(stream, fieldnames=["tax_pin10", "site_id", "member_pin10_count"])
            writer.writeheader()
            for pin in sorted(pin10s):
                site = find(pin)
                writer.writerow({"tax_pin10": pin, "site_id": site, "member_pin10_count": counts[site]})
        summary.append({"year": year, "tax_pin10s": len(pin10s), "property_sites": len(counts),
            "tieback_edges_collapsed": edge_count, "tiebacks_to_missing_city_pin10": unresolved,
            "sites_with_multiple_pin10s": sum(n > 1 for n in counts.values())})
        print(summary[-1], flush=True)
    (source / "property_site_crosswalk_metadata.json").write_text(json.dumps({
        "method": "PIN10 groups condominium units; explicit assessor tieback links merge prorated property PIN10s. Site ID is smallest PIN10 in each connected component. No merges based only on addresses or proximity.",
        "years": summary}, indent=2) + "\n")


if __name__ == "__main__":
    main()
