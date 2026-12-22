#!/usr/bin/env python3
"""Write plain-language area/type denominator tables and their limitations."""

import csv
import json
import os
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
PILOT_AREAS = ["North", "Northwest", "West", "South", "Southeast"]
EXPANSION_AREAS = [f"Zone {n}" for n in range(1, 11)] + ["Outside RS areas: RT/RM", "Outside RS areas: B/C"]


def read(path):
    with path.open(newline="") as stream:
        return list(csv.DictReader(stream))


def write(path, rows):
    with path.open("w", newline="") as stream:
        writer = csv.DictWriter(stream, fieldnames=list(rows[0]))
        writer.writeheader()
        writer.writerows(rows)


def n(row, key="eligible_in_principle"):
    return int(float(row.get(key) or 0))


def table(headers, rows):
    return "\n".join(["| " + " | ".join(headers) + " |", "| " + " | ".join("---" for _ in headers) + " |"] +
        ["| " + " | ".join(str(v) for v in row) + " |" for row in rows])


def main():
    configured = os.environ.get("ADU_OUTPUT_DIR")
    output = Path(configured) if configured else sorted(ROOT.glob("processed_*/eligible_property_denominators.csv"))[-1].parent
    if not output.is_absolute():
        output = ROOT / output
    denominators = read(output / "eligible_property_denominators.csv")
    rates = read(output / "applications_per_eligible_property.csv")
    by_zoning = read(output / "eligible_property_denominators_by_zoning.csv")
    source = sorted(ROOT.glob("denominator_sources_*/metadata.json"))[-1].parent
    source_meta = json.loads((source / "metadata.json").read_text())
    site_meta = json.loads((source / "property_site_crosswalk_metadata.json").read_text())
    coverage = read(output / "denominator_application_coverage.csv")
    index = {(r["stage"], r["area"], r["housing_group"]): r for r in denominators}
    rate_index = {(r["stage"], r["area"], r["housing_group"]): r for r in rates}
    zoning_index = {(r["stage"], r["area"], r["housing_group"], r["zoning_family"]): r for r in by_zoning}
    detail = read(output / "eligible_property_denominators_detail.csv")
    historical_sensitivity = read(output / "eligible_property_denominators_2020_zoning_sensitivity.csv")
    wide = []
    for stage, areas in [("Pilot", PILOT_AREAS), ("Expansion", EXPANSION_AREAS)]:
        for area in areas:
            sfh = index.get((stage, area, "Single-family"), {})
            mf = index.get((stage, area, "Multifamily"), {})
            townhomes = index.get((stage, area, "Townhome / rowhouse"), {})
            mixed = index.get((stage, area, "Mixed use"), {})
            condo = sum(n(r, "property_sites") for r in detail if r["stage"] == stage and r["area"] == area and
                r["housing_group"] == "Multifamily" and r["detailed_types"] == "Condominium / cooperative")
            row = {"stage": stage, "area": area, "stock_tax_year": 2021 if stage == "Pilot" else 2026,
                "single_family_property_sites": n(sfh), "multifamily_property_sites": n(mf),
                "multifamily_condo_coop_only_sites": condo,
                "townhome_rowhouse_sites_separate": n(townhomes), "mixed_use_sites_separate": n(mixed),
                "single_family_including_rowhouses_sensitivity": n(sfh)+n(townhomes),
                "single_family_owner_condition_applies": n(sfh, "owner_occupancy_condition_applies"),
                "single_family_owner_condition_unknown": n(sfh, "owner_occupancy_condition_unknown"),
                "multifamily_owner_condition_applies": n(mf, "owner_occupancy_condition_applies"),
                "multifamily_owner_condition_unknown": n(mf, "owner_occupancy_condition_unknown"),
                "single_family_rs_zoned_sites": n(zoning_index.get((stage, area, "Single-family", "RS"), {})),
                "multifamily_rs_zoned_sites": n(zoning_index.get((stage, area, "Multifamily", "RS"), {})),
                "single_family_building_rule_information_unknown": n(sfh, "building_rule_information_unknown"),
                "multifamily_building_rule_information_unknown": n(mf, "building_rule_information_unknown")}
            wide.append(row)
    write(output / "eligible_properties_by_area_housing_type.csv", wide)
    lines = ["# Eligible-property denominators by ADU area and housing type", "",
        "## What the denominator means", "",
        "These are **properties potentially eligible in principle under the observable area, zoning, and building-stock rules**. They are not a certification that every owner and proposed project currently qualifies. Owner occupancy, annual block caps, administrative adjustments, existing ADU capacity, lawful unit history, and physical/code feasibility are not fully observable citywide. Counts with those conditions remain flagged rather than being treated as proven eligible owners.", "",
        "Count one property site, not one dwelling unit, condo-unit PIN, or building card. Group condo tax PINs by their ten-digit building/parcel identifier, then merge explicitly linked assessor tieback parcels so a prorated building is not counted repeatedly. Keep sites with several buildings as one property. Different lots can still form one legal zoning lot, which is not comprehensively recorded in these data.", "",
        "**Single-family** means the assessor's detached single-family residence classes. **Multifamily** includes apartment properties and condo/cooperative sites. Townhomes/rowhouses and mixed-use properties are supplied separately; the wide CSV also gives a single-family-plus-rowhouse sensitivity count. These are tax classifications, not a zoning label or a guaranteed unit count. The property-type definition used in the rate numerator matches the stock denominator.", "",
        "## Stage 1: original five pilot areas", "",
        "Primary stock: tax year 2021, with the December 17, 2021 City zoning snapshot archived by Chicago Cityscape. This is a first-year denominator estimate, not a verified snapshot of every property on May 1. A second table applies the May 29, 2020 pre-pilot zoning snapshot to the same property stock; a separate sensitivity uses current stock in the old pilot footprints.", "",
        table(["Pilot area", "Single-family sites", "Multifamily sites", "SFH sites subject to owner condition", "MF sites subject to owner condition"],
            [[r["area"], f"{r['single_family_property_sites']:,}", f"{r['multifamily_property_sites']:,}",
                f"{r['single_family_owner_condition_applies']:,}", f"{r['multifamily_owner_condition_applies']:,}"] for r in wide if r["stage"] == "Pilot"]), "",
        "The pilot screening requires a location in one of the five areas and RS2/RS3/RT/RM zoning. At least one possible route must remain: conversion in a building at least 20 years old, or a coach-house route where the principal building has no more than four established units. Missing age/unit information remains explicitly uncertain. Assessor age and unit counts are proxies for the legal/code quantities. In West, South and Southeast, the owner condition applied to lots with three or fewer units, and an annual block cap also applied. Existing coach-house/conversion combinations and remaining physical space are not fully observed.", "",
        "Using the pre-pilot May 2020 zoning instead gives " + ", ".join(
            f"**{sum(n(r) for r in historical_sensitivity if r['housing_group'] == group):,} {label} sites**"
            for group, label in [("Single-family", "single-family"), ("Multifamily", "multifamily")]) +
            ". This aggregate sensitivity is small; it does not establish that every individual parcel's zoning was unchanged at commencement.", "",
        "## Stage 2: current expansion", "",
        "Primary stock: tax year 2026 and the current City zoning/RS-area layers downloaded October 18, 2026. The numbered areas are geographic polygons containing both RS and non-RS zoning. Owner, cap, and adjustment restrictions apply to the relevant RS-zoned properties within them. The by-zoning CSV separates this explicitly.", "",
        table(["Expansion area", "Single-family sites", "Multifamily sites", "SFH sites subject to owner condition"],
            [[r["area"], f"{r['single_family_property_sites']:,}", f"{r['multifamily_property_sites']:,}",
                f"{r['single_family_owner_condition_applies']:,}"] for r in wide if r["stage"] == "Expansion"]), "",
        "The current screening allows RS1–RS3 only inside a mapped RS area, and RT/RM or B1–B3/C1–C2 citywide. Current coach-house rules do not retain the pilot's four-unit ceiling, so the observable any-ADU route is not subject to that pilot restriction. Conversion units still have a 20-year condition. B/C floor/frontage and coach-house placement conditions, RS administrative adjustments, and physical feasibility still matter. Planned developments and other districts needing individual review are outside this standard-use screening; exclusion is not a legal conclusion about every individual property.", "",
        "### RS-zoned properties within the ten expansion areas", "",
        "Use this subset when studying the area-specific RS limitations. The broader geographic table above also includes RT/RM and B/C properties inside those same polygons, which do not acquire the RS limitations merely by being inside a numbered area.", "",
        table(["RS area", "RS-zoned single-family sites", "RS-zoned multifamily sites"],
            [[r["area"], f"{r['single_family_rs_zoned_sites']:,}", f"{r['multifamily_rs_zoned_sites']:,}"]
                for r in wide if r["stage"] == "Expansion" and r["area"].startswith("Zone ")]), "",
        "## Application rates using these denominators", "",
        "The rate file counts distinct application property sites, not repeated applications, divided by the corresponding potentially eligible property sites. It retains all application statuses in the application numerator and provides an approved-only numerator separately. A site is counted once per ordinance stage. The numerator uses 2021 stock type for the pilot and 2026 stock type for the expansion. An applicant's reported one-unit count is not silently mixed with an assessor-class denominator.", "",
        "Applications need a unique site link in the same stage's stock and must pass the same screening to enter a rate. Unlinked or out-of-screen applications are shown in the coverage table. The reported rate is therefore a matched application-site rate, not a complete take-up estimate or a causal policy effect. The pilot spans May 2021–March 2026; the expansion spans April–October 2026, so the cumulative rates also have different exposure periods.", ""]
    for stage, areas in [("Pilot", PILOT_AREAS), ("Expansion", EXPANSION_AREAS)]:
        lines += [f"### {stage}: application sites per 1,000 properties", "",
            table(["Area", "SFH application sites", "SFH rate / 1,000", "MF application sites", "MF rate / 1,000"],
                [[area, n(rate_index.get((stage, area, "Single-family"), {}), "unique_application_sites"),
                    f"{float(rate_index.get((stage, area, 'Single-family'), {}).get('application_sites_per_1000_properties') or 0):.2f}",
                    n(rate_index.get((stage, area, "Multifamily"), {}), "unique_application_sites"),
                    f"{float(rate_index.get((stage, area, 'Multifamily'), {}).get('application_sites_per_1000_properties') or 0):.2f}"] for area in areas]), ""]
    lines += ["### Application coverage", "",
        table(["Stage", "Coverage status", "Application records"], [[r["stage"], r["match_coverage"], r["application_records"]] for r in coverage]), "",
        "## Property and eligibility method", "",
        "1. Download the assessor's same-year Chicago Parcel Universe, residential-building cards, and condo-building/unit characteristics. Use the parcel file's spatial municipality label to select Chicago. Records with missing or conflicting coordinates/zoning cannot enter the mapped denominator and remain in site-level outputs.",
        "2. Use fourteen-digit PINs only as source identifiers. Collapse condo units to PIN10 building sites, remove sites consisting solely of identified parking/common-space condo records, and merge explicit tieback links across PIN10s. Retain all member PINs and original PIN10s. No sites are merged merely because their addresses resemble one another.",
        "3. Classify sites from residential tax classes. Multiple conflicting broad residential types remain separate/ambiguous. A single-family class can have another building on the parcel; that condition is retained. Condo ownership is not treated as hundreds of separate ADU-eligible buildings.",
        "4. Use the largest residential building card as the principal-building proxy (lowest card if floor area is missing). Use condo building age when applicable. Supplement missing ages with the latest commercial valuation year not later than the stock year, only where the key site's recorded years agree. Chicago commercial records here are 2021 and 2024, so 2026 supplemental ages can be older observations. Do not sum valuation portfolio unit counts.",
        "5. Assign the representative site centroid to zoning and area polygons in StatePlane coordinates. A single distinct polygon value is required; conflicting matches are flagged. Centroids and tax sites approximate legal zoning lots; boundaries and complex parcels need individual review.",
        "6. Apply stage-specific zoning/building screens and retain condition flags. Known failures are excluded; missing necessary age/unit information stays in an uncertain component of the potential pool. This is not a count of currently available permit slots after annual caps, nor a count of owners whose occupancy has been verified. Existing ADU status, unit age/lawful recognition, planning approvals, setbacks, interior space and code compliance remain unverified.", "",
        "### Site collapse audit", "",
        table(["Tax year", "Distinct tax PIN10s", "Sites after explicit tiebacks", "Tieback edges collapsed"],
            [[r["year"], f"{r['tax_pin10s']:,}", f"{r['property_sites']:,}", f"{r['tieback_edges_collapsed']:,}"] for r in site_meta["years"]]), "",
        "These audit counts include all property classes in the raw parcel universe. Residential screening is applied afterward.", "",
        "## Saved outputs", "",
        "- `eligible_properties_by_area_housing_type.csv`: the compact area-by-type denominator table and condition counts.",
        "- `eligible_property_denominators.csv`: all residential housing categories and known/unknown rule components.",
        "- `eligible_property_denominators_by_zoning.csv`: separates RS from RT/RM and B/C within each geographic area.",
        "- `eligible_property_denominators_detail.csv`: apartment versus condo/cooperative details.",
        "- `property_sites_2021.csv`, `property_sites_2026.csv`, `property_eligibility_by_stage.csv`: site identifiers, member PINs, type, age, zoning, area, and eligibility/condition flags.",
        "- `applications_per_eligible_property.csv`, `denominator_application_crosswalk.csv`, `denominator_application_coverage.csv`: matched site rates and numerator audit.",
        "- `eligible_property_denominators_2020_zoning_sensitivity.csv`: same 2021 stock under the pre-pilot zoning snapshot.",
        "- `pilot_footprint_current_stock_sensitivity.csv`: current property stock under the old pilot footprint/rules, kept separate from the first-year denominator.", "",
        "## Sources and dates", "",
        f"Source bundle: `{source.name}/`; main source retrieval completed {source_meta.get('completed_at_utc', 'unknown')}. Query, row-count, and file-hash manifests are retained there.", "",
        "- [Cook County Parcel Universe](https://datacatalog.cookcountyil.gov/d/nj4t-kc8j), [Single and Multi-Family Improvement Characteristics](https://datacatalog.cookcountyil.gov/d/x54s-btds), [Condominium Unit Characteristics](https://datacatalog.cookcountyil.gov/d/3r7i-mrz4), and [Commercial Valuation Data](https://datacatalog.cookcountyil.gov/d/csik-bsws).",
        "- [Original pilot polygons](https://data.cityofchicago.org/d/ttjb-ayff), [current City zoning layer](https://gisapps.chicago.gov/arcgis/rest/services/ExternalApps/Zoning/MapServer/15), and [current RS-area layer](https://gisapps.chicago.gov/arcgis/rest/services/ExternalApps/Zoning/MapServer/17).",
        "- [Archived City zoning snapshots distributed by Chicago Cityscape](https://github.com/ChicagoCityscape/gis-data/tree/master/zoning_chicago): May 29, 2020 and December 17, 2021.",
        "- [Original 2020 City ordinance, preserved by ProGov21](https://progov21.org/Download/Document/Q3K913), locally saved as `pilot_ordinance_2020.pdf`; relevant printed pages 9–15 were visually inspected.",
        "- Current code: [conversion density/age §17-2-0303-C](https://codelibrary.amlegal.com/codes/chicago/latest/chicago_il/0-0-0-2681113), [conversion-unit conditions §17-9-0131](https://codelibrary.amlegal.com/codes/chicago/latest/chicago_il/0-0-0-2682567), [coach houses §17-9-0201-F](https://codelibrary.amlegal.com/codes/chicago/latest/chicago_il/0-0-0-2682847), and [RS-area restrictions §17-7-0570](https://codelibrary.amlegal.com/codes/chicago/latest/chicago_il/0-0-0-2682215).", ""]
    (output / "property_denominators.md").write_text("\n".join(lines))
    for stage in ["Pilot", "Expansion"]:
        cohort = [r for r in wide if r["stage"] == stage]
        print(stage, "SFH", sum(r["single_family_property_sites"] for r in cohort), "MF", sum(r["multifamily_property_sites"] for r in cohort))
    print("Report:", output / "property_denominators.md")


if __name__ == "__main__":
    main()
