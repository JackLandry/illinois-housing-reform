#!/usr/bin/env python3
# Purpose: Classify application records using reported dwelling units and assessor housing classes, preserving unresolved cases for review. Inputs: Cleaned application records and downloaded assessor records (observed); class groupings are analytic conventions. Outputs: application_housing_types.csv and summary/audit tables under the dated processed folder. Pipeline: rebuild_inputs.sh build. Supports: chicago-adus/README.md. Run: python chicago-adus/scripts/classify_application_housing.py --sources PATH.
"""Classify every ADU application by reported lot units and current assessor type."""

import argparse
import collections
import csv
import hashlib
import json
import math
import os
from pathlib import Path

from housing_type_helpers import application_address, situs_base

ROOT = Path(__file__).resolve().parents[1]
UNIT_GROUPS = ["1 unit (single-family proxy)", "2 units", "3 units", "4 units", "5–6 units", "7+ units", "0 reported units", "Unknown"]
SFH_CLASSES = {"202", "203", "204", "205", "206", "207", "208", "209", "234", "278"}
CLASS_GROUPS = {
    "Single-family residence": SFH_CLASSES,
    "Townhome / row house": {"210", "295"},
    "Apartment building: 2–6 units": {"211"},
    "Apartment building: 7+ units / corridor apartments": {"313", "314", "315", "391", "913", "914", "915", "991"},
    "Mixed residential / commercial": {"212", "236", "318", "418", "918"},
    "Condominium": {"299", "399", "959"},
    "Cooperative": {"213"},
    "Other residential building": {"218", "219", "225", "297", "396", "397", "996", "997"},
    "Vacant / supporting land": {"100", "190", "200", "239", "240", "241", "300", "400", "900"},
    "Ancillary structure / minor improvement": {"201", "290", "301", "401", "990"},
    "Tax-exempt; housing form unspecified": {"EX"},
}
SUPPORTING = {"Vacant / supporting land", "Ancillary structure / minor improvement"}
UNRESOLVED = {"No assessor match", "Multiple property types; review", "Unclassified code; review", "Coordinate conflict; review"}
APARTMENTS = {"One": 1, "Two": 2, "Three": 3, "Four": 4, "Five": 5, "Six": 6}


def read_csv(path):
    with path.open(newline="") as stream:
        return list(csv.DictReader(stream))


def write_csv(path, rows, fields=None):
    if fields is None:
        fields = list(dict.fromkeys(k for row in rows for k in row))
    with path.open("w", newline="") as stream:
        writer = csv.DictWriter(stream, fieldnames=fields)
        writer.writeheader()
        writer.writerows(rows)


def number(value):
    return float(value) if value not in (None, "") else None


def integer(value):
    n = number(value)
    if n is not None and n != int(n):
        raise ValueError(f"Non-integer count: {value}")
    return int(n) if n is not None else None


def unit_group(units):
    if units is None or units < 0:
        return "Unknown"
    if units == 0:
        return "0 reported units"
    if units == 1:
        return UNIT_GROUPS[0]
    if units <= 4:
        return f"{units} units"
    return "5–6 units" if units <= 6 else "7+ units"


def class_group(code):
    for label, codes in CLASS_GROUPS.items():
        if code in codes:
            return label
    if code and code[0] in "45678":
        return "Commercial / industrial / other nonresidential"
    return "Unclassified code; review"


def distance_m(lat1, lon1, lat2, lon2):
    if any(v is None for v in (lat1, lon1, lat2, lon2)):
        return None
    lat1, lon1, lat2, lon2 = map(math.radians, (lat1, lon1, lat2, lon2))
    a = math.sin((lat2-lat1)/2)**2 + math.cos(lat1)*math.cos(lat2)*math.sin((lon2-lon1)/2)**2
    return 6371000 * 2 * math.atan2(math.sqrt(a), math.sqrt(max(0, 1-a)))


def joined(values):
    return "; ".join(sorted({str(v) for v in values if v not in (None, "")}))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--output-dir", type=Path)
    parser.add_argument("--sources", type=Path)
    args = parser.parse_args()
    configured = os.environ.get("ADU_OUTPUT_DIR")
    output = args.output_dir or (Path(configured) if configured else sorted(ROOT.glob("processed_*/applications_clean.csv"))[-1].parent)
    if not output.is_absolute():
        output = ROOT / output
    sources = args.sources or sorted(ROOT.glob("housing_sources_*/metadata.json"))[-1].parent
    apps_path = output / "applications_clean.csv"
    apps = read_csv(apps_path)
    metadata = json.loads((sources / "metadata.json").read_text())
    if hashlib.sha256(apps_path.read_bytes()).hexdigest() != metadata["applications_sha256"]:
        raise RuntimeError("Assessor extract was prepared for a different application snapshot; refresh it first")
    for kind in ("addresses", "parcels", "buildings"):
        actual = hashlib.sha256((sources / f"assessor_{kind}.csv").read_bytes()).hexdigest()
        if actual != metadata["sources"][kind]["sha256"]:
            raise RuntimeError(f"Source hash mismatch: {kind}")
    by_address, by_pin10, buildings = (collections.defaultdict(list) for _ in range(3))
    for row in read_csv(sources / "assessor_addresses.csv"):
        by_address[situs_base(row["prop_address_full"])].append(row)
        by_pin10[row["pin10"]].append(row)
    parcels = {r["pin"]: r for r in read_csv(sources / "assessor_parcels.csv")}
    for row in read_csv(sources / "assessor_buildings.csv"):
        buildings[row["pin"]].append(row)
    permit_pins, permit_numbers = collections.defaultdict(set), collections.defaultdict(set)
    for row in read_csv(sources / "permit_pin_crosswalk.csv"):
        permit_pins[row["address_key"]].add(row["pin10"])
        permit_numbers[row["address_key"]].add(row["permit_number"])
    construction = {r["application_key"]: r for r in read_csv(output / "construction_application_status.csv")}
    selected = {r["application_key"]: r for r in read_csv(output / "construction_assumed_projects.csv")}
    rows = []
    for app in apps:
        key = app["source_dataset_id"] + ":" + app["id"]
        address = application_address(app)
        addresses = by_address.get(address, [])
        method = "Normalized base address" if addresses else "No match"
        if not addresses:
            addresses = [r for pin10 in permit_pins[address] for r in by_pin10.get(pin10, [])]
            if addresses:
                method = "City permit PIN at exact application address"
        pins = sorted({r["pin"] for r in addresses})
        parcel_rows = [parcels[p] for p in pins if p in parcels]
        cards = [r for p in pins for r in buildings[p]]
        categories = {class_group(r["class"]) for r in parcel_rows}
        # A home and its separately assessed side lot can have the same situs
        # address. Keep all PINs but do not let the side lot replace its use.
        improved_categories = categories - SUPPORTING
        active_categories = improved_categories or categories
        housing_type = next(iter(active_categories)) if len(active_categories) == 1 else (
            "Multiple property types; review" if active_categories else "No assessor match")
        distances = [d for r in parcel_rows if (d := distance_m(number(app["latitude"]), number(app["longitude"]), number(r["lat"]), number(r["lon"]))) is not None]
        closest_distance = min(distances) if distances else None
        coordinate_conflict = closest_distance is not None and closest_distance > 150
        if coordinate_conflict:
            housing_type = "Coordinate conflict; review"
        num_cards = max([integer(r["pin_num_cards"]) or 0 for r in cards] + [0])
        observed_units = []
        for card in cards:
            count = APARTMENTS.get(card["char_apts"])
            if count is None and card["char_use"] == "Single-Family" and card["char_apts"] in ("", "None"):
                count = 1
            observed_units.append(count)
        assessor_units = sum(observed_units) if (len(pins) == 1 and cards and
            all(n is not None for n in observed_units) and len(cards) == num_cards and not coordinate_conflict) else None
        units = integer(app["current_dus"])
        if app["application_vintage"] == "historical":
            unit_source, definition = "CURRENT_DUS", "Legally established dwelling units on lot at application; excludes unrecognized units"
        else:
            unit_source, definition = "dwelling_units_in_lot", "Existing or planned principal-building units on lot at application; excludes proposed ADUs"
        c = construction.get(key, {})
        row = {"application_key": key, "source_dataset_id": app["source_dataset_id"],
            "application_id": app["id"], "application_vintage": app["application_vintage"],
            "submission_date": app["submission_date"], "status": app["status"],
            "address": app["address"], "address_key": address, "ward": app["ward"],
            "adu_zone": app["adu_zone"], "zoning": app["zoning"], "adu_type": app["adu_type"],
            "application_existing_units": units, "application_unit_group": unit_group(units),
            "application_single_family_proxy": units == 1 if units is not None and units > 0 else None,
            "existing_unit_source_field": unit_source, "existing_unit_definition": definition,
            "proposed_adu_units": integer(app["new_adus"]), "assessor_tax_year": metadata["tax_year"],
            "assessor_housing_type": housing_type, "assessor_match_method": method,
            "assessor_single_family_class": housing_type == "Single-family residence" if housing_type not in
                (UNRESOLVED | SUPPORTING | {"Tax-exempt; housing form unspecified"}) else None,
            "assessor_pin_count": len(pins), "assessor_pins": joined(pins),
            "assessor_situs_addresses": joined(r["prop_address_full"] for r in addresses),
            "assessor_classes": joined(r["class"] for r in parcel_rows),
            "assessor_building_classes": joined(r["class"] for r in cards),
            "assessor_building_uses": joined(r["char_use"] for r in cards),
            "assessor_apartment_counts": joined(r["char_apts"] for r in cards),
            "assessor_building_cards_observed": len(cards), "assessor_max_cards_per_pin": num_cards,
            "assessor_multiple_building_cards": num_cards > 1,
            "assessor_units_on_single_pin": assessor_units,
            "assessor_closest_centroid_distance_m": round(closest_distance, 1) if closest_distance is not None else None,
            "coordinate_conflict": coordinate_conflict,
            "permit_pin_lookup_permits": joined(permit_numbers[address]) if method.startswith("City permit") else "",
            "units_differ_across_sources": units != assessor_units if units is not None and assessor_units is not None else None,
            "assumed_constructed": c.get("assumed_constructed", ""),
            "primary_unit_record": key in selected,
            "assumed_constructed_units_counted": integer(c.get("assumed_constructed_units_counted")) or 0,
        }
        reasons = []
        if units is None:
            reasons.append("Missing application unit count")
        if housing_type in UNRESOLVED:
            reasons.append(housing_type)
        if len(pins) > 1:
            reasons.append("Multiple PINs; do not sum duplicated or condominium records")
        if num_cards > 1:
            reasons.append("Multiple building cards; single-family class does not mean one unit on the lot")
        if row["units_differ_across_sources"]:
            reasons.append("Application and assessor counts differ; dates and legal recognition can differ")
        row["review_notes"] = "; ".join(reasons)
        rows.append(row)
    keys = {r["application_key"] for r in rows}
    assert len(keys) == len(apps) == len(rows)
    assert set(selected) <= keys
    assert sum(r["assumed_constructed_units_counted"] for r in rows) == sum(integer(r["assumed_constructed_units"]) or 0 for r in selected.values())
    write_csv(output / "application_housing_types.csv", rows)
    write_csv(output / "housing_type_review.csv", [r for r in rows if r["review_notes"]], fields=list(rows[0]))
    # This join retains the original selected construction quantities and rules.
    housing_by_key = {r["application_key"]: r for r in rows}
    write_csv(output / "construction_assumed_housing.csv", [{**project, **housing_by_key[key]} for key, project in selected.items()])
    summary = []
    for group in UNIT_GROUPS:
        subset = [r for r in rows if r["application_unit_group"] == group]
        summary.append({"application_unit_group": group, "applications": len(subset),
            "share_of_all_applications": len(subset)/len(rows),
            "approved_applications": sum(r["status"] == "Issued" or r["status"].startswith("Pre-Certified") for r in subset),
            "permit_linked_applications": sum(r["assumed_constructed"] == "TRUE" for r in subset),
            "selected_constructed_properties": sum(r["primary_unit_record"] for r in subset),
            "assumed_constructed_adu_units": sum(r["assumed_constructed_units_counted"] for r in subset)})
    write_csv(output / "housing_type_summary.csv", summary)
    current_counts = collections.Counter(r["assessor_housing_type"] for r in rows)
    write_csv(output / "housing_type_assessor_summary.csv", [{"assessor_housing_type": k, "applications": n,
        "share_of_all_applications": n/len(rows)} for k, n in current_counts.most_common()])
    for group_fields, name in [(("application_vintage", "application_unit_group"), "by_vintage"),
        (("application_unit_group", "assessor_housing_type"), "crosscheck")]:
        counts = collections.Counter(tuple(r[f] for f in group_fields) for r in rows)
        write_csv(output / f"housing_type_{name}.csv", [{**dict(zip(group_fields, values)), "applications": n}
            for values, n in sorted(counts.items())])
    property_groups = collections.defaultdict(list)
    for row in rows:
        if row["address_key"]:
            property_groups[row["address_key"]].append(row)
    property_rows = []
    for address, records in sorted(property_groups.items()):
        latest = max(records, key=lambda r: (r["submission_date"], int(r["application_id"])))
        property_rows.append({**latest, "application_records_at_address": len(records),
            "all_application_keys": joined(r["application_key"] for r in records),
            "reported_existing_unit_counts": joined(r["application_existing_units"] for r in records),
            "conflicting_reported_existing_units": len({r["application_existing_units"] for r in records if r["application_existing_units"] is not None}) > 1})
    write_csv(output / "housing_unique_properties.csv", property_rows)
    matched = sum(r["assessor_match_method"] != "No match" for r in rows)
    current_unresolved = sum(current_counts[k] for k in UNRESOLVED)
    sfh = current_counts["Single-family residence"]
    sfh_multicard = sum(r["assessor_housing_type"] == "Single-family residence" and r["assessor_multiple_building_cards"] for r in rows)
    lines = ["# Housing type of Chicago ADU application properties", "",
        f"Application snapshot: {output.name.removeprefix('processed_')}; assessor tax year: {metadata['tax_year']}; assessor retrieval: {metadata['downloaded_at_utc']}.", "",
        "## Results in plain language", "",
        f"All **{len(rows):,} application records** have a classification row. The applications report **{summary[0]['applications']:,} one-unit lots** ({summary[0]['share_of_all_applications']:.1%}), **{sum(r['applications'] for r in summary[1:6]):,} lots with two or more units**, **{summary[6]['applications']} with zero reported units**, and **{summary[7]['applications']} with no unit count**.", "",
        "Use one reported unit as the single-family proxy for the property's situation when applying. Two reported units do not establish a two-flat: they could be in one building or separate buildings. Zero legally reported units does not prove a vacant lot.", "",
        f"The latest assessor match covers **{matched:,} applications ({matched/len(rows):.1%})**. **{sfh:,} application records** match a single-family tax classification; **{sfh_multicard}** of these have multiple building cards. There are **{current_unresolved} records requiring review for an unresolved current type**, including unmatched addresses and ambiguous/unknown class codes. Tax-exempt and ancillary classifications can also leave housing form unspecified.", "",
        "### Units reported on the lot when applying", "",
        "| Reported units | Applications | Share | Properties assumed constructed | ADUs assumed constructed |",
        "|---|---:|---:|---:|---:|"]
    for row in summary:
        lines.append(f"| {row['application_unit_group']} | {row['applications']:,} | {row['share_of_all_applications']:.1%} | {row['selected_constructed_properties']} | {row['assumed_constructed_adu_units']} |")
    lines += ["", "The construction columns retain the permit-based construction assumption and application-based ADU quantities. They classify the selected application for each property; completion evidence is not required. Counts remain gross assumed delivery, including legalizations.", "",
        "### Latest assessor property classification", "", "| Assessor classification | Applications |", "|---|---:|"]
    lines += [f"| {k} | {n:,} |" for k, n in current_counts.most_common()]
    lines += ["", "## Method and interpretation", "",
        "1. Combine both application feeds and retain the source-plus-ID key, including denied, pending, and repeated applications. Historical `CURRENT_DUS` means legally established dwelling units on the lot. Current `dwelling_units_in_lot` includes existing units **or units planned for a principal building**, excluding proposed ADUs. Thus the current-feed measure is not always existing physical housing.",
        "2. Use the latest tax year common to the assessor's address, parcel, and residential-building datasets. Retrieve situs-address candidates by street prefix, normalize street abbreviations and Saint/St, and remove apartment suffixes after recognized street suffixes. Require an exact normalized base address. Match all PINs at the address, including condos and supporting side lots; keep ambiguity flags. Do not assign the nearest parcel.",
        "3. Where the assessor base address does not match, use a City permit PIN recorded at an exact normalized application address. Expand its ten-digit parcel number to current fourteen-digit PINs. Keep the alternate assessor address, permit number, and matching method for audit.",
        "4. Map official assessor class codes to single-family, row house, small apartment building, larger apartment building, mixed use, condo/cooperative, and other categories. When an address has both a residential PIN and a supporting land/garage PIN, retain the residential category and keep both PINs. Conflicting improved uses remain unresolved. Flag application coordinates more than 150 metres from every matched parcel centroid for review.",
        "5. Retain residential-building cards and the assessor's single/multi-family use and apartment count fields. A PIN may contain several buildings. Sum building-unit counts only for one PIN with a complete observed set of cards and known counts; do not sum across condo/tieback PINs. Single-family class codes can coexist with another building on the parcel, so the class is not proof of a one-unit lot.",
        "6. Keep application-time unit counts and latest assessor classifications in separate columns. The assessor can lag construction; legally recognized units, physical units, and tax classifications can differ. A difference is a review flag, not proof that either record is wrong. Do not use zoning as housing type, and do not relabel old application counts as verified present-day stock.", "",
        f"There are **{len(property_rows):,} distinct nonblank normalized addresses**. The all-application tables count repeat applications separately. `housing_unique_properties.csv` instead keeps the latest application at each address and flags changing reported counts; one application without an address is excluded from that property table.", "",
        "## Saved files", "",
        "- `application_housing_types.csv`: every application, source fields, current assessor class, PINs, match method, building cards, and construction flags.",
        "- `housing_type_summary.csv`, `housing_type_assessor_summary.csv`, `housing_type_by_vintage.csv`, `housing_type_crosscheck.csv`: summary tables.",
        "- `housing_type_review.csv`: missing/ambiguous matches, multiple PINs/cards, or differing unit counts; these are review flags rather than automatic exclusions.",
        "- `housing_unique_properties.csv`: latest application per normalized address, with repeat/conflict flags.",
        "- `construction_assumed_housing.csv`: the existing selected construction properties joined to housing classifications, preserving the ADU count.", "",
        f"Source bundle: `{sources.name}/`; metadata preserves the selected columns, exact queries, tax year, refresh timestamps, and SHA-256 hashes.", "",
        "## Sources", "",
        "- [Historical ADU applications](https://data.cityofchicago.org/d/xbwc-ntpx) and [current ADU applications](https://data.cityofchicago.org/d/j4h8-ug9m): lot-unit definitions are retained in `source_metadata_20261018.json`.",
        "- [Assessor Parcel Addresses](https://datacatalog.cookcountyil.gov/d/3723-97qp), [Parcel Universe](https://datacatalog.cookcountyil.gov/d/nj4t-kc8j), and [Single and Multi-Family Improvement Characteristics](https://datacatalog.cookcountyil.gov/d/x54s-btds).",
        "- [Official assessor class definitions, revised December 16, 2024](https://prodassets.cookcountyassessoril.gov/s3fs-public/form_documents/Class_codes_definitions_12.16.24_0.pdf). Codes 202–209, 234, and 278 identify single-family residence categories; 210/295 identify row houses; 211 identifies apartments with two to six units; 212/318 identify mixed use. Other codes are mapped explicitly in the script, with unknown codes flagged.", ""]
    (output / "housing_types.md").write_text("\n".join(lines))
    print(f"Classified {len(rows):,} application records; {matched:,} assessor matches; {len(property_rows):,} distinct addresses")
    print(f"Current assessor single-family class: {sfh}; multiple cards among these: {sfh_multicard}")
    print(f"Application one-unit proxy: {summary[0]['applications']}; total assumed constructed ADUs preserved: {sum(r['assumed_constructed_adu_units'] for r in summary)}")
    print(f"Report: {output / 'housing_types.md'}")


if __name__ == "__main__":
    main()
