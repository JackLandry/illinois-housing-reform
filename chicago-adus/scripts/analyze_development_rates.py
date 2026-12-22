#!/usr/bin/env python3
"""Annualize permit-linked ADU units using the matching stage's site stock."""

import argparse
import calendar
import collections
import csv
import datetime as dt
import hashlib
import json
import os
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
STAGES = {"Pilot": dt.date(2021, 5, 1), "Expansion": dt.date(2026, 4, 1)}
STOCK_YEARS = {"Pilot": 2021, "Expansion": 2026}
MAIN_TYPES = {"Single-family", "Multifamily"}
COMBINED = "Single-family + multifamily"
ALL_TYPES = "All residential types"
ALL_AREAS = "All areas"
SCOPES = ("All eligible zoning", "RS only")


def read(path):
    with path.open(newline="") as stream:
        return list(csv.DictReader(stream))


def write(path, rows):
    with path.open("w", newline="") as stream:
        writer = csv.DictWriter(stream, fieldnames=list(rows[0]))
        writer.writeheader()
        writer.writerows(rows)


def truth(value):
    return str(value).lower() == "true"


def number(value):
    return int(float(value or 0))


def stage_at(date):
    if date < STAGES["Pilot"]:
        return "Before pilot"
    return "Pilot" if date < STAGES["Expansion"] else "Expansion"


def exposure_years(start, end):
    """Inclusive observed days divided by the length of their calendar year."""
    total = 0.0
    for year in range(start.year, end.year + 1):
        first = max(start, dt.date(year, 1, 1))
        last = min(end, dt.date(year, 12, 31))
        total += ((last - first).days + 1) / (366 if calendar.isleap(year) else 365)
    return total


def memberships(area, housing):
    groups = [housing, ALL_TYPES]
    if housing in MAIN_TYPES:
        groups.append(COMBINED)
    return [(a, h) for a in (area, ALL_AREAS) for h in groups]


def table(headers, rows):
    return "\n".join([
        "| " + " | ".join(headers) + " |",
        "| " + " | ".join("---" for _ in headers) + " |",
        *["| " + " | ".join(str(v) for v in row) + " |" for row in rows],
    ])


def rate_text(row):
    value = row["adu_units_per_1000_site_years"]
    return f"{value:.3f}" if value != "" else "—"


def load_site_links(source, output, applications):
    wanted_pin10s = set()
    for app in applications.values():
        wanted_pin10s.update(re.findall(r"\d{10}", app["candidate_pin10s"]))
    crosswalks = {}
    wanted_sites = {}
    for stage, year in STOCK_YEARS.items():
        with (source / f"property_site_crosswalk_{year}.csv").open(newline="") as stream:
            links = {r["tax_pin10"]: r["site_id"] for r in csv.DictReader(stream)
                     if r["tax_pin10"] in wanted_pin10s}
        crosswalks[stage] = links
        wanted_sites[stage] = set(links.values())
    sites = {}
    with (output / "property_eligibility_by_stage.csv").open(newline="") as stream:
        for row in csv.DictReader(stream):
            if row["site_id"] in wanted_sites[row["stage"]]:
                sites[(row["stage"], row["site_id"])] = {
                    key: row[key] for key in ["housing_group", "area", "zoning", "zoning_family",
                        "eligible_in_principle", "some_route_building_rules_unknown"]}
    return crosswalks, sites


def link(app, stage, crosswalks, sites):
    if stage not in STAGES:
        return {"candidate_residential_sites": "", "site_id": "", "housing_group": "",
            "area": "", "zoning": "", "zoning_family": "", "eligible_in_principle": False,
            "some_route_building_rules_unknown": "",
            "coverage": "Permit predates pilot"}
    candidates = {crosswalks[stage].get(pin) for pin in re.findall(r"\d{10}", app["candidate_pin10s"])}
    candidates = sorted(site for site in candidates if (stage, site) in sites)
    result = {"candidate_residential_sites": "; ".join(candidates), "site_id": "", "housing_group": "",
        "area": "", "zoning": "", "zoning_family": "", "eligible_in_principle": False,
        "some_route_building_rules_unknown": "",
        "coverage": "No unique residential site link"}
    if len(candidates) != 1:
        return result
    result.update(sites[(stage, candidates[0])])
    result["site_id"] = candidates[0]
    result["eligible_in_principle"] = truth(result["eligible_in_principle"])
    result["coverage"] = ("Included: single-family or multifamily" if result["housing_group"] in MAIN_TYPES
        else "Included: other residential type") if result["eligible_in_principle"] else "Linked site outside eligibility screen"
    return result


def project_audit(projects, applications, crosswalks, sites, cutoff):
    audit = []
    for project in projects:
        app = applications[project["application_key"]]
        date = dt.date.fromisoformat(project["assumed_construction_date"])
        app_date = dt.date.fromisoformat(project["submission_date"])
        stage = stage_at(date)
        app_stage = stage_at(app_date)
        mapped = link(app, stage, crosswalks, sites)
        cohort = link(app, app_stage, crosswalks, sites)
        if date > cutoff:
            mapped["coverage"] = "Permit after observation cutoff"
        # Reproduce the existing application-to-denominator mapping before
        # assigning each project to the stock in effect at permit issuance.
        if cohort["site_id"] != app["site_id"] or cohort["eligible_in_principle"] != truth(app["eligible_in_principle"]):
            raise ValueError(f"Application stock link changed: {app['application_key']}")
        row = {"application_key": project["application_key"], "address": project["address"],
            "assumed_developed_adu_units": number(project["assumed_constructed_units"]),
            "permit_issue_date_proxy": date.isoformat(), "permit_year": date.year,
            "permit_stage": stage, "application_submission_date": app_date.isoformat(),
            "application_stage": app_stage, "earlier_stage_application": STAGES.get(app_stage, dt.date.min) < STAGES.get(stage, dt.date.min),
            "stock_tax_year": STOCK_YEARS.get(stage, ""), "source_assessor_pins": app["assessor_pins"],
            **mapped, "included_in_all_type_rates": mapped["eligible_in_principle"] and date <= cutoff,
            "included_in_sfh_mf_rates": mapped["eligible_in_principle"] and mapped["housing_group"] in MAIN_TYPES and date <= cutoff,
            "application_stage_site_id": cohort["site_id"], "application_stage_area": cohort["area"],
            "application_stage_housing_group": cohort["housing_group"],
            "application_stage_eligible": cohort["eligible_in_principle"],
            "any_legalization": truth(project["any_legalization"]),
            "later_removal_flag": truth(project["later_removal_flag"]),
            "all_root_permits": project["all_root_permits"],
            "differing_application_unit_counts": truth(project["differing_application_unit_counts"])}
        audit.append(row)
    # Different address-based projects can legitimately share a tax site.
    site_counts = collections.Counter((r["permit_stage"], r["site_id"]) for r in audit if r["site_id"])
    for row in audit:
        row["selected_projects_on_same_stage_site"] = site_counts[(row["permit_stage"], row["site_id"])] if row["site_id"] else ""
    return audit


def pool_sizes(denominators, by_zoning):
    pools = collections.Counter()
    for scope, rows in [(SCOPES[0], denominators), (SCOPES[1], by_zoning)]:
        for row in rows:
            if scope == SCOPES[1] and row["zoning_family"] != "RS":
                continue
            count = number(row["eligible_in_principle"])
            if not count:
                continue
            for area, housing in memberships(row["area"], row["housing_group"]):
                pools[(scope, row["stage"], area, housing)] += count
    return pools


def make_rates(pools, audit, cutoff, annual):
    rows = []
    for (scope, stage, area, housing), count in sorted(pools.items()):
        start = STAGES[stage]
        end = min(cutoff, STAGES["Expansion"] - dt.timedelta(days=1)) if stage == "Pilot" else cutoff
        if end < start:
            continue
        periods = [(max(start, dt.date(year, 1, 1)), min(end, dt.date(year, 12, 31)), year)
            for year in range(start.year, end.year + 1)] if annual else [(start, end, "")]
        for first, last, year in periods:
            selected = [r for r in audit if r["included_in_all_type_rates"] and r["permit_stage"] == stage
                and first.isoformat() <= r["permit_issue_date_proxy"] <= last.isoformat()
                and (scope != SCOPES[1] or r["zoning_family"] == "RS")
                and (area, housing) in memberships(r["area"], r["housing_group"])]
            units = sum(r["assumed_developed_adu_units"] for r in selected)
            sites = len({r["site_id"] for r in selected})
            years = exposure_years(first, last)
            site_years = count * years
            rows.append({"scope": scope, "stage": stage, "calendar_year": year, "area": area,
                "housing_group": housing, "stock_tax_year": STOCK_YEARS[stage],
                "observation_start": first.isoformat(), "observation_end": last.isoformat(),
                "observed_days": (last-first).days + 1, "observed_years": years,
                "eligible_property_sites": count, "eligible_site_years": site_years,
                "assumed_developed_adu_units": units, "selected_address_projects": len(selected),
                "distinct_developed_property_sites": sites,
                "adu_units_per_site_year": units / site_years,
                "adu_units_per_1000_site_years": 1000 * units / site_years,
                "distinct_sites_per_1000_site_years": 1000 * sites / site_years,
                "earlier_stage_application_adu_units": sum(r["assumed_developed_adu_units"] for r in selected if r["earlier_stage_application"]),
                "same_stage_application_adu_units": sum(r["assumed_developed_adu_units"] for r in selected if not r["earlier_stage_application"]),
                "legalization_flag_adu_units": sum(r["assumed_developed_adu_units"] for r in selected if r["any_legalization"]),
                "partial_calendar_year": annual and (first != dt.date(first.year, 1, 1) or last != dt.date(last.year, 12, 31))})
    return rows


def write_report(output, cutoff, latest_issue, source_meta, stage_rates, year_rates, audit, coverage):
    primary = [r for r in stage_rates if r["scope"] == SCOPES[0] and r["area"] == ALL_AREAS
        and r["housing_group"] in MAIN_TYPES | {COMBINED}]
    primary.sort(key=lambda r: (STAGES[r["stage"]], ["Single-family", "Multifamily", COMBINED].index(r["housing_group"])))
    lines = ["# ADU development per year per potentially eligible site", "",
        "## Measure and headline rates", "",
        f"Observation cutoff: **{cutoff:%B %d, %Y}**. The permit extract was downloaded {source_meta['downloaded_at_utc'][:10]} and has issue dates through {latest_issue.isoformat()}. Development retains the agreed assumption: a matched ADU construction permit implies construction, and the number of units comes from the selected application. Permit issuance supplies a timing proxy; completion evidence is not required.", "",
        "**Annual rate = assumed ADU units ÷ (potentially eligible property sites × observed years).** Multiply by 1,000 to express units per 1,000 eligible sites per year. For example, 10 units across 10,000 sites over two years is 0.5 units per 1,000 sites per year. This measures units per property, not units per existing dwelling or the probability that an unused site develops.", "",
        table(["Permit stage", "Housing type", "Eligible sites", "Observed years", "ADU units", "Units / 1,000 sites / year"],
            [[r["stage"], r["housing_group"], f"{r['eligible_property_sites']:,}", f"{r['observed_years']:.3f}",
                r["assumed_developed_adu_units"], rate_text(r)] for r in primary]), "",
        "Stage 1 exposure runs May 1, 2021–March 31, 2026. Stage 2 runs April 1, 2026 through the cutoff. Each full calendar year contributes one year; a partial year contributes its inclusive observed days divided by 365 (366 in a leap year). The stock pool is held constant within each stage. These are average observed annual paces, with partial periods adjusted for exposure, and are not forecasts.", "",
        "## Calendar-year development", "",
        "The 2026 row is split at April 1 because the eligible geography and denominator change. The two 2026 rates should not be added. Every full-year row uses a full year of exposure, and zero-output areas remain in the CSVs.", "",
        table(["Year", "Permit stage", "Observed days", "SFH + MF ADUs", "Eligible sites", "Units / 1,000 sites / year"],
            [[r["calendar_year"], r["stage"], r["observed_days"], r["assumed_developed_adu_units"],
                f"{r['eligible_property_sites']:,}", rate_text(r)] for r in sorted(year_rates, key=lambda r: (r["calendar_year"], STAGES[r["stage"]]))
                if r["scope"] == SCOPES[0] and r["area"] == ALL_AREAS and r["housing_group"] == COMBINED]), "",
        "## Rates by area and housing type", "",
        "These geographic tables include all screened zoning inside each area polygon. The RS-only table and CSV subset should be used to examine the area-specific RS restrictions. Single-family and multifamily use the same assessor-stock definition in numerator and denominator. Townhomes, mixed-use and ambiguous types remain separate in the CSVs.", ""]
    for stage in STAGES:
        index = {(r["area"], r["housing_group"]): r for r in stage_rates if r["scope"] == SCOPES[0] and r["stage"] == stage}
        areas = ["North", "Northwest", "West", "South", "Southeast"] if stage == "Pilot" else [f"Zone {n}" for n in range(1, 11)] + ["Outside RS areas: RT/RM", "Outside RS areas: B/C"]
        lines += [f"### {stage}", "", table(["Area", "SFH ADUs", "SFH units / 1,000 / year", "MF ADUs", "MF units / 1,000 / year"],
            [[a, index[(a, "Single-family")]["assumed_developed_adu_units"], rate_text(index[(a, "Single-family")]),
                index[(a, "Multifamily")]["assumed_developed_adu_units"], rate_text(index[(a, "Multifamily")])] for a in areas]), ""]
    rs_index = {(r["area"], r["housing_group"]): r for r in stage_rates if r["scope"] == SCOPES[1] and r["stage"] == "Expansion"}
    lines += ["### Expansion: RS-zoned subset", "", table(["Area", "RS SFH ADUs", "SFH units / 1,000 / year", "RS MF ADUs", "MF units / 1,000 / year"],
        [[a, rs_index[(a, "Single-family")]["assumed_developed_adu_units"], rate_text(rs_index[(a, "Single-family")]),
            rs_index[(a, "Multifamily")]["assumed_developed_adu_units"], rate_text(rs_index[(a, "Multifamily")])]
            for a in [f"Zone {n}" for n in range(1, 11)]]), "",
        "## Older applications in the expansion's permit activity", "",
        "A project's permit stage is determined by the issue date, while its application stage is determined by submission. A permit issued after April 1 can come from a pilot-period application. Those units belong in the observed permit-date activity, but they do not establish an effect of the expansion.", ""]
    expansion_all = [r for r in audit if r["permit_stage"] == "Expansion" and r["permit_issue_date_proxy"] <= cutoff.isoformat()]
    expansion_main = next(r for r in primary if r["stage"] == "Expansion" and r["housing_group"] == COMBINED)
    lines += [f"Across the full matched construction sample, {sum(r['assumed_developed_adu_units'] for r in expansion_all)} ADUs have expansion-period permit dates: {sum(r['assumed_developed_adu_units'] for r in expansion_all if r['earlier_stage_application'])} from pilot applications and {sum(r['assumed_developed_adu_units'] for r in expansion_all if not r['earlier_stage_application'])} from expansion applications. Within the matched, eligible SFH/MF rate numerator, the corresponding counts are **{expansion_main['assumed_developed_adu_units']} total, {expansion_main['earlier_stage_application_adu_units']} older-pipeline and {expansion_main['same_stage_application_adu_units']} same-stage units**.", "",
        f"The expansion has only {expansion_main['observed_days']} days of observation, while the earlier matched timing analysis found a 166-day median from recorded approval to permit issuance among forward observed matches. Recent applications therefore have much less time to reach the permit stage. These stage averages are descriptive and do not establish that changing eligibility increased or reduced development.", "",
        "## Coverage and reconciliation", "",
        table(["Permit stage", "Coverage", "Address projects", "ADU units"],
            [[r["permit_stage"], r["coverage"], r["selected_address_projects"], r["assumed_developed_adu_units"]] for r in coverage]), ""]
    all_units = sum(r["assumed_developed_adu_units"] for r in audit)
    included = sum(r["assumed_developed_adu_units"] for r in audit if r["included_in_all_type_rates"])
    main_units = sum(r["assumed_developed_adu_units"] for r in audit if r["included_in_sfh_mf_rates"])
    lines += [f"The audit preserves all **{all_units} assumed ADUs at {len(audit)} selected addresses**. Of these, {included} units enter some residential-type rate and {main_units} enter the single-family/multifamily rates. Units without a unique property-site link or outside the denominator screen are retained in the audit and excluded from rate numerators. No units are assigned a housing type or geography by assumption.", "",
        "A property can have more than one selected address project. Unit quantities retain the existing address-based project selection, while distinct developed-site counts collapse repeated site identifiers within each reporting period. Different projects on a common site retain their separately matched permit families. Distinct site counts across years therefore need not sum to the stage-wide distinct-site count.", "",
        "## Reproducible method and limits", "",
        "1. Start with `construction_assumed_projects.csv`: select each address once using its latest linked approved application with a positive unit count, or its latest linked application with a count if none is approved. Retain the existing gross unit estimate and flags. Date the selected quantity using the earliest qualifying permit issue linked to that selected application, as in the construction follow-up.",
        "2. Link the application's recorded assessor PIN candidates to the canonical residential property site in the **permit stage's** stock. Pilot-period permits use 2021 stock; expansion-period permits use 2026 stock, including carryover pilot applications. Condo-unit PINs and explicit tiebacks use the same site collapse as the denominator. A supporting nonresidential parcel does not create a second residential candidate. Require one residential site, then the same eligibility screen as the denominator.",
        "3. Use that stock site's housing type, area and zoning in both numerator and denominator. The application's one-unit/multiple-unit field and current assessor type are not substituted for the chosen stage stock. Reproduce and check the existing application-stage crosswalk as a reconciliation step; retain both application and permit stages in the project audit.",
        "4. Aggregate units and distinct developed sites by permit stage, calendar year, area and housing type. Include every eligible denominator cell, even where it has zero linked development. The RS-only view restricts both numerator and denominator to RS zoning. The combined SFH/MF rate is total units divided by their summed site-years, not an unweighted average of subgroup rates.",
        "5. Divide by stage-specific site-years. These are rates against a fixed stock pool; previously used sites are not removed from the risk set, and eligibility is not reconstructed year by year. The first-year pilot stock/zoning and current expansion stock/zoning are approximations with the limits documented in `property_denominators.md`.", "",
        "Potentially eligible does not mean confirmed eligible for a specific owner/project. Owner occupancy, annual cap availability, administrative adjustments, remaining ADU capacity, lawful age/unit history and physical/code feasibility remain incompletely observed. Existing-unit legalizations are included, so this is gross assumed program delivery, not verified net new physical housing supply. Current stock can also reflect changes after an earlier project. Permit text/address matching misses some projects, and issued-permit records incompletely observe pending activity. These factors limit both the level and the comparison of rates.", "",
        "## Saved files", "",
        "- `development_rates_by_stage.csv`: annualized stage averages by area/type, geographic and RS-only views, with older-pipeline and legalization quantities.",
        "- `development_rates_by_year.csv`: calendar-year rates, with separate 2026 pilot and expansion exposure periods.",
        "- `development_project_site_audit.csv`: every selected project, both stage assignments, site/type links, quantities and exclusions.",
        "- `development_rate_coverage.csv`: exact reconciliation of all selected projects and units.",
        "- `development_rates_metadata.json`: observation dates, conventions and hashes of inputs.", "",
        "Recreate from the prepared construction and denominator outputs with `python3 scripts/analyze_development_rates.py`. The optional `--through YYYY-MM-DD` argument restricts permit observation; it cannot extend past the latest issue date in the selected permit-source manifest. `ADU_OUTPUT_DIR` chooses a prepared output directory.", "",
        "Related documentation: [construction follow-up](construction_followup.md), [property denominators](property_denominators.md), [approval-to-permit timing](approval_permit_timing.md). Raw source queries and source refresh dates remain in the dated metadata bundles referenced by those reports.", ""]
    (output / "development_per_eligible_site.md").write_text("\n".join(lines))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--through", type=dt.date.fromisoformat)
    args = parser.parse_args()
    configured = os.environ.get("ADU_OUTPUT_DIR")
    output = Path(configured) if configured else sorted(ROOT.glob("processed_*/eligible_property_denominators.csv"))[-1].parent
    if not output.is_absolute():
        output = ROOT / output
    snapshot = output.name.removeprefix("processed_")
    source = ROOT / f"denominator_sources_{snapshot}"
    manifest = ROOT / f"permit_candidate_metadata_{snapshot}.json"
    source_meta = json.loads(manifest.read_text())
    latest_issue = dt.date.fromisoformat(source_meta["latest_issue_date"][:10])
    cutoff = args.through or latest_issue
    if not STAGES["Expansion"] <= cutoff <= latest_issue:
        raise ValueError(f"Cutoff must be between expansion commencement and {latest_issue}")
    inputs = [output / name for name in ["construction_assumed_projects.csv", "denominator_application_crosswalk.csv",
        "eligible_property_denominators.csv", "eligible_property_denominators_by_zoning.csv", "property_eligibility_by_stage.csv"]]
    inputs += [source / f"property_site_crosswalk_{year}.csv" for year in STOCK_YEARS.values()] + [manifest]
    projects = read(inputs[0])
    applications = {r["application_key"]: r for r in read(inputs[1])}
    crosswalks, sites = load_site_links(source, output, applications)
    audit = project_audit(projects, applications, crosswalks, sites, cutoff)
    pools = pool_sizes(read(inputs[2]), read(inputs[3]))
    stage_rates = make_rates(pools, audit, cutoff, annual=False)
    year_rates = make_rates(pools, audit, cutoff, annual=True)
    coverage_counter = collections.defaultdict(lambda: [0, 0])
    for row in audit:
        cell = coverage_counter[(row["permit_stage"], row["coverage"])]
        cell[0] += 1
        cell[1] += row["assumed_developed_adu_units"]
    coverage = [{"permit_stage": stage, "coverage": status, "selected_address_projects": values[0],
        "assumed_developed_adu_units": values[1]} for (stage, status), values in sorted(coverage_counter.items())]
    expected = sum(number(r["assumed_constructed_units"]) for r in projects)
    assert sum(r["assumed_developed_adu_units"] for r in coverage) == expected
    for stage in STAGES:
        for housing in (COMBINED, ALL_TYPES):
            aggregate = next(r for r in stage_rates if r["stage"] == stage and r["scope"] == SCOPES[0]
                and r["area"] == ALL_AREAS and r["housing_group"] == housing)
            annual_units = sum(r["assumed_developed_adu_units"] for r in year_rates if r["stage"] == stage
                and r["scope"] == SCOPES[0] and r["area"] == ALL_AREAS and r["housing_group"] == housing)
            assert aggregate["assumed_developed_adu_units"] == annual_units
            assert aggregate["earlier_stage_application_adu_units"] + aggregate["same_stage_application_adu_units"] == annual_units
    write(output / "development_rates_by_stage.csv", stage_rates)
    write(output / "development_rates_by_year.csv", year_rates)
    write(output / "development_project_site_audit.csv", audit)
    write(output / "development_rate_coverage.csv", coverage)
    write_report(output, cutoff, latest_issue, source_meta, stage_rates, year_rates, audit, coverage)
    metadata = {"created_at_utc": dt.datetime.now(dt.timezone.utc).isoformat(), "observation_cutoff": cutoff.isoformat(),
        "stage_starts": {key: value.isoformat() for key, value in STAGES.items()}, "stock_tax_years": STOCK_YEARS,
        "development_assumption": "Matched construction permit implies construction; units from selected application",
        "timing_proxy": "Earliest qualifying permit issue linked to selected application",
        "exposure_convention": "Inclusive days / days in corresponding calendar year; sum across years",
        "denominator": "Fixed, potentially eligible property-site stock within each stage",
        "all_selected_address_projects": len(audit), "all_assumed_adu_units": expected,
        "inputs": [{"path": str(path.relative_to(ROOT)), "sha256": hashlib.file_digest(path.open("rb"), "sha256").hexdigest()}
            for path in inputs]}
    (output / "development_rates_metadata.json").write_text(json.dumps(metadata, indent=2) + "\n")
    for row in stage_rates:
        if row["scope"] == SCOPES[0] and row["area"] == ALL_AREAS and row["housing_group"] in MAIN_TYPES | {COMBINED}:
            print(row["stage"], row["housing_group"], row["assumed_developed_adu_units"], "units /",
                row["eligible_property_sites"], "sites /", round(row["observed_years"], 4), "years =", rate_text(row), "per 1,000 site-years")
    print("Coverage:", coverage)
    print("Report:", output / "development_per_eligible_site.md")


if __name__ == "__main__":
    main()
