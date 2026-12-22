# Purpose: Build the Chicago pilot tract/year panel used by the current ADU benchmark fit.
# Inputs: Observed dated Chicago applications, matched permits, eligible-site stock and assessor cards; ACS 2020-24 and TIGER tracts; estimated permit dates/units are the upstream construction-match proxy.
# Outputs: data/cache/chicago_adu_tract_panel.csv, chicago_adu_project_audit.csv and panel metadata JSON.
# Pipeline: scripts/rebuild.sh shared stage, after chicago-adus/scripts/rebuild_inputs.sh build.
# Supports: prototypes/adu_uptake_chicago/README.md and prototypes/adu_uptake_benchmarks/output/challenge_multilevel.md.
# Run: .venv/bin/python -I prototypes/adu_uptake_chicago/build_panel.py (after the documented shared inputs exist).
# Conversion: Python retained; R output parity is not verified. The file is a geospatial panel assembly with two Python helper dependencies.
"""Build the Chicago equivalent of the California tract/year ADU panel."""

import datetime as dt
import json
import re
import sys
from pathlib import Path

import geopandas as gpd
import numpy as np
import pandas as pd

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
CITY = ROOT / "chicago-adus"


def newest(pattern, fallback):
    """Newest dated chicago-adus folder that holds the file (chicago-adus/scripts/rebuild_inputs.sh makes them)."""
    found = sorted(CITY.glob(pattern))
    return found[-1].parent if found else CITY / fallback


STOCK = newest("processed_*/denominator_application_crosswalk.csv", "processed_20261018")
PROJECTS = newest("processed_*/construction_assumed_projects.csv", "processed_20261028")
SOURCE = newest("denominator_sources_*/property_site_crosswalk_2021.csv", "denominator_sources_20261018")
CACHE = ROOT / "data/cache"
TRACTS = ROOT / "data/raw/tiger/tl_2024_17_tract.zip"
ACS = ["log_value", "owner_share", "share_sf_detached", "share_ba_plus", "median_yr_built", "share_no_vehicle"]
RULES = ["owner_rule_share", "cap_share", "adjustment_share"]
LOTS = ["log_assessor_lot", "log_assessor_living_area", "garage_share", "basement_share"]
HOUSING = ["Single-family", "Multifamily"]
KEY = ["stage", "tract", "housing_group"]
FLAGS = {"owner_condition_applies": "owner_rule_share", "annual_cap_applies": "cap_share",
         "admin_adjustment_applies": "adjustment_share", "owner_condition_unknown": "owner_rule_unknown_share"}

sys.path.insert(0, str(CITY / "scripts"))
sys.path.insert(0, str(HERE.parent / "adu_uptake_ca"))
import analyze_development_rates as chicago
from build_tract_panel import covariates


# 1. Read the eligible stock and assign sites to Census tracts/community validation groups.
def load_stock():
    fields = ["stage", "site_id", "housing_group", "area", "zoning_family", "zoning", "longitude", "latitude",
              "eligible_in_principle", "some_route_building_rules_unknown", "principal_building_pin",
              "member_pin10_count", "max_cards_on_one_pin", *FLAGS]
    stock = pd.read_csv(STOCK / "property_eligibility_by_stage.csv", usecols=fields,
                        dtype={"site_id": str, "principal_building_pin": str})
    # Include ineligible SF stock for neighborhood lot summaries, but not exposure.
    spatial = stock[stock.housing_group.isin(HOUSING) & (stock.eligible_in_principle |
                     ((stock.stage == "Expansion") & (stock.housing_group == "Single-family")))].copy()
    tract_file = TRACTS if TRACTS.exists() else ROOT / "data/raw/tiger/cb_2024_us_tract_500k.zip"
    tracts = gpd.read_file(tract_file, columns=["GEOID"]).rename(columns={"GEOID": "tract"})
    tracts = tracts[tracts.tract.str[:5].isin(["17031", "17043"])].to_crs(26916)
    valid = spatial.longitude.notna() & spatial.latitude.notna()
    pts = gpd.GeoDataFrame(geometry=gpd.points_from_xy(spatial.loc[valid, "longitude"],
                           spatial.loc[valid, "latitude"]), index=spatial.index[valid], crs=4326).to_crs(26916)
    hits = gpd.sjoin(pts, tracts, predicate="within", how="inner")
    spatial["tract"] = hits.loc[~hits.index.duplicated(keep=False), "tract"]
    # Use community areas as validation groups. Keep all rows of a tract together.
    areas = gpd.read_file(sorted(SOURCE.glob("community_areas_*.geojson"))[-1])[["community", "geometry"]].to_crs(26916)
    available = tracts[tracts.tract.isin(spatial.tract)].copy()
    available.geometry = available.representative_point()
    groups = gpd.sjoin_nearest(available, areas, how="left", max_distance=5000)
    groups = groups.sort_values(["tract", "community"]).drop_duplicates("tract")
    spatial["community"] = spatial.tract.map(groups.set_index("tract").community).fillna(spatial.tract)
    return stock, spatial, tract_file


# 2. Link assumed construction projects to the stock in effect at the permit date.
def linked_projects(stock, spatial, cutoff):
    projects = chicago.read(PROJECTS / "construction_assumed_projects.csv")
    apps = {r["application_key"]: r for r in chicago.read(STOCK / "denominator_application_crosswalk.csv")}
    wanted = {pin for row in projects for pin in re.findall(r"\d{10}",
              apps.get(row["application_key"], {}).get("candidate_pin10s", ""))}
    crosswalks, sites = {}, {}
    for stage, year in chicago.STOCK_YEARS.items():
        mapping = pd.read_csv(SOURCE / f"property_site_crosswalk_{year}.csv", dtype=str, usecols=["tax_pin10", "site_id"])
        crosswalks[stage] = mapping[mapping.tax_pin10.isin(wanted)].set_index("tax_pin10").site_id.to_dict()
        candidate = stock[(stock.stage == stage) & stock.site_id.isin(crosswalks[stage].values())]
        sites.update({(stage, r["site_id"]): r for r in candidate.to_dict("records")})
    geo = spatial.set_index(["stage", "site_id"]).tract
    rows = []
    for p in projects:
        date = dt.date.fromisoformat(p["assumed_construction_date"])
        submitted = dt.date.fromisoformat(p["submission_date"])
        stage = chicago.stage_at(date)
        app = apps.get(p["application_key"], {"candidate_pin10s": ""})
        link = chicago.link(app, stage, crosswalks, sites)
        tract = geo.get((stage, link["site_id"]), None)
        if date > cutoff:
            reason = "Outside permit cutoff"
        elif p["application_key"] not in apps:
            reason = "No stock crosswalk for application"
        elif not p["assumed_constructed_units"]:
            reason = "No unit count reported"  # flagged, not imputed
        elif not (link["eligible_in_principle"] and link["housing_group"] in HOUSING):
            reason = link["coverage"]
        elif pd.isna(tract):
            reason = "No unique census tract"
        else:
            reason = "In panel"
        rows.append(dict(application_key=p["application_key"], stage=stage, tract=tract, site_id=link["site_id"],
                         housing_group=link["housing_group"], year=date.year, issue_date=date.isoformat(),
                         units=int(p["assumed_constructed_units"] or 0), legalization_flag=chicago.truth(p["any_legalization"]),
                         carryover=stage == "Expansion" and chicago.stage_at(submitted) == "Pilot",
                         permit_families=p["all_root_permits"], coverage=reason))
    return pd.DataFrame(rows)


# 3. Summarize assessor lot/building traits after removing matched outcome sites.
def assessor_features(spatial, projects):
    # Use one PIN/building card with a reported lot size per single-family site.
    # Exclude all matched outcome sites in either vintage, including changed
    # canonical IDs whose principal PIN is still shared between vintages.
    used = pd.MultiIndex.from_frame(projects[["stage", "site_id"]].drop_duplicates())
    used_pin = set(spatial.loc[pd.MultiIndex.from_frame(spatial[["stage", "site_id"]]).isin(used),
                               "principal_building_pin"].dropna())
    homes = spatial[(spatial.stage == "Expansion") & (spatial.housing_group == "Single-family") &
                    spatial.tract.notna() & (spatial.member_pin10_count == 1) & (spatial.max_cards_on_one_pin == 1)]
    homes = homes[~homes.site_id.isin(set(projects.site_id)) & ~homes.principal_building_pin.isin(used_pin)]
    names = ["pin", "char_land_sf", "char_bldg_sf", "char_gar1_size", "char_bsmt"]
    cards = pd.read_csv(ROOT / "data/raw/cook_assessor/cook_residential_characteristics_2026.csv",
                        usecols=names, dtype={"pin": str})
    cards = cards[cards.pin.isin(homes.principal_building_pin)].drop_duplicates("pin", keep=False)
    x = homes[["tract", "principal_building_pin"]].merge(cards, left_on="principal_building_pin", right_on="pin")
    x = x[(x.char_land_sf > 0) & (x.char_bldg_sf > 0) & x.char_gar1_size.notna() & x.char_bsmt.notna()].copy()
    x["garage"] = x.char_gar1_size.str.split().str[0].astype(float) > 0
    x["basement"] = x.char_bsmt.isin(["Full", "Partial"])
    out = x.groupby("tract").agg(lot_n=("pin", "size"), log_assessor_lot=("char_land_sf", "median"),
                                 log_assessor_living_area=("char_bldg_sf", "median"),
                                 garage_share=("garage", "mean"), basement_share=("basement", "mean"))
    out[LOTS[:2]] = np.log(out[LOTS[:2]])
    return out


# 4. Build site-year exposures, reconcile events, add ACS/assessor covariates, and write audits.
def main():
    cutoff = dt.date.fromisoformat(json.loads((CITY / f"permit_candidate_metadata_{PROJECTS.name[-8:]}.json").read_text())[
        "latest_issue_date"][:10])
    stock, spatial, tract_file = load_stock()
    projects = linked_projects(stock, spatial, cutoff)
    all_eligible = spatial[spatial.eligible_in_principle].copy()
    eligible = all_eligible[all_eligible.tract.notna()]
    agg = {target: (src, "mean") for src, target in FLAGS.items()}
    base = eligible.groupby(KEY).agg(eligible_sites=("site_id", "size"), community=("community", "first"),
                                    **agg).reset_index()
    windows = []
    for stage, start in chicago.STAGES.items():
        stop = min(cutoff, chicago.STAGES["Expansion"] - dt.timedelta(days=1)) if stage == "Pilot" else cutoff
        for year in range(start.year, stop.year + 1):
            a, b = max(start, dt.date(year, 1, 1)), min(stop, dt.date(year, 12, 31))
            windows.append(dict(stage=stage, year=year, period=f"{year}_{stage}", start=a.isoformat(),
                                end=b.isoformat(), observed_years=chicago.exposure_years(a, b)))
    panel = base.merge(pd.DataFrame(windows), on="stage", validate="many_to_many")
    panel["site_years"] = panel.eligible_sites * panel.observed_years
    x = projects[projects.coverage == "In panel"].copy()
    x["without_legalization_flag"] = x.units.where(~x.legalization_flag, 0)
    x["carryover_units"] = x.units.where(x.carryover, 0)
    counts = x.groupby([*KEY, "year"]).agg(units=("units", "sum"), permit_events=("units", "size"),
        units_without_legalization_flag=("without_legalization_flag", "sum"), carryover_units=("carryover_units", "sum"))
    panel = panel.merge(counts, on=[*KEY, "year"], how="left", validate="one_to_one")
    panel[counts.columns] = panel[counts.columns].fillna(0).astype(int)
    if panel.units.sum() != x.units.sum() or panel.permit_events.sum() != len(x):
        raise ValueError("Project counts did not reconcile with tract/site exposure")
    cov = covariates(state="17")
    cov["log_value"] = np.log(cov.median_value.where(cov.median_value > 0))
    panel = panel.merge(cov[ACS], left_on="tract", right_index=True, how="left", validate="many_to_one")
    panel = panel.merge(assessor_features(spatial, projects), left_on="tract", right_index=True, how="left", validate="many_to_one")
    CACHE.mkdir(parents=True, exist_ok=True)
    panel.to_csv(CACHE / "chicago_adu_tract_panel.csv", index=False)
    projects.to_csv(CACHE / "chicago_adu_project_audit.csv", index=False)
    stock_audit = (all_eligible.assign(with_tract=all_eligible.tract.notna()).groupby(["stage", "housing_group"])
                   .agg(eligible_sites=("site_id", "size"), sites_with_tract=("with_tract", "sum")).reset_index())
    meta = dict(permit_cutoff=cutoff.isoformat(), permit_snapshot=PROJECTS.name[-8:], stock_snapshot=STOCK.name[-8:],
                tract_file=str(tract_file.relative_to(ROOT)), stock_coverage=stock_audit.to_dict("records"))
    (CACHE / "chicago_adu_panel_metadata.json").write_text(json.dumps(meta, indent=2) + "\n")
    print(panel.groupby(["stage", "housing_group"])[["units", "site_years", "carryover_units"]].sum())
    print(projects.groupby("coverage").units.agg(["size", "sum"]))


if __name__ == "__main__":
    main()
