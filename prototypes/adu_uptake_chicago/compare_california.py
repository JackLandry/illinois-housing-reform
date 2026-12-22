# ARCHIVED / EXPLORATORY: legacy California-to-Chicago comparison; not called by scripts/rebuild.sh and not used for final statewide numbers.
"""Compare observed pilot delivery with the existing California tract model."""

import json
import sys
from pathlib import Path

import numpy as np
import pandas as pd

sys.path.insert(0, str(Path(__file__).resolve().parent))
from build_panel import CACHE, HERE, HOUSING, ROOT, load_stock
from fit_model import compare, deviance, folds, table

sys.path.insert(0, str(HERE.parent / "adu_uptake_il"))
from apply_il import rate_at

CA = HERE.parent / "adu_uptake_ca" / "output/ca_tract_model.json"
OUT = HERE / "output"
REFERENCE_YEARS = (2018, 2021, 2025)


def california_observed(features):
    p = pd.read_csv(CACHE / "ca_tract_adu_panel.csv", usecols=["year", "sf_homes", "in_scag_region", "in_bay_area",
        "adu_scag_sf", "adu_obi_sf_zoned", "median_value", *[f for f in features if f != "log_value"]])
    p["events"] = np.where(p.in_scag_region, p.adu_scag_sf, np.where(p.in_bay_area, p.adu_obi_sf_zoned, np.nan))
    p["log_value"] = np.log(p.median_value.where(p.median_value > 0))
    return p[p.sf_homes >= 20].dropna(subset=["events", *features]).groupby("year")[["events", "sf_homes"]].sum()


def main():
    model = json.loads(CA.read_text())
    features = model["features"]
    p = pd.read_csv(CACHE / "chicago_adu_tract_panel.csv", dtype={"tract": str})
    pilot = p[(p.stage == "Pilot") & (p.housing_group == HOUSING[0])].copy()
    complete = pilot.dropna(subset=features).copy()
    clipped = complete.copy()
    clipped[features] = clipped[features].clip(pd.Series(model["clip_lo"]), pd.Series(model["clip_hi"]), axis=1)
    y, exposure = int(pilot.permit_events.sum()), pilot.site_years.sum()
    n_sites = int(pilot.drop_duplicates("tract").eligible_sites.sum())
    exposure_cc = complete.site_years.sum()
    y_cc = int(complete.permit_events.sum())
    ca = california_observed(features)
    ca["rate"] = 1000 * ca.events / ca.sf_homes

    for yr in REFERENCE_YEARS:
        complete[f"ca_{yr}"] = rate_at(clipped, model, yr) * complete.site_years
        complete[f"ca_{yr}_unclipped"] = rate_at(complete, model, yr) * complete.site_years
        complete[f"ca_{yr}_mean_county"] = rate_at(clipped, model, yr, "mean_county_effect") * complete.site_years
    full = complete[complete.year.between(2022, 2025)].copy()
    full_clipped = clipped.loc[full.index]
    full["ca_same_year"] = 0.0
    for yr in range(2022, 2026):
        selected = full.year == yr
        full.loc[selected, "ca_same_year"] = rate_at(full_clipped.loc[full.index[selected]], model, yr) * full.loc[selected, "site_years"]
    scores, _, preds = compare(full, {"Chicago year effects": [], "Chicago year effects + ACS": features}, "permit_events")
    split = folds(full)
    calibrated = np.empty(len(full))
    for fold in range(5):
        hold = (split == fold).to_numpy()
        train = full.loc[~hold].groupby("year")[["permit_events", "ca_same_year"]].sum()
        multipliers = train.permit_events / train.ca_same_year
        calibrated[hold] = full.loc[hold, "ca_same_year"] * full.loc[hold, "year"].map(multipliers)
    scores["California ACS coefficients + Chicago year levels"] = deviance(full.permit_events, calibrated)
    full["ca_locally_calibrated_heldout"] = calibrated
    for k, pred in preds.items():
        full[k] = pred

    # Allocate each tract's fitted rate to the actual eligible sites in each pilot polygon.
    # The entire tract does not enter the exposure just because it touches a zone.
    _, spatial, _ = load_stock()
    sites = spatial[(spatial.stage == "Pilot") & spatial.eligible_in_principle & (spatial.housing_group == HOUSING[0])]
    zone_sites = sites.groupby(["area", "tract"]).size().rename("zone_sites").reset_index()
    zones = zone_sites.merge(complete[["tract", "year", "eligible_sites", *[f"ca_{yr}" for yr in REFERENCE_YEARS]]], on="tract")
    for yr in REFERENCE_YEARS:
        zones[f"ca_{yr}"] *= zones.zone_sites / zones.eligible_sites
    project = pd.read_csv(CACHE / "chicago_adu_project_audit.csv", dtype={"site_id": str, "tract": str})
    project = project[(project.coverage == "In panel") & (project.stage == "Pilot") & (project.housing_group == HOUSING[0])]
    actual_area = project.merge(sites[["site_id", "area"]], on="site_id", validate="many_to_one").groupby("area").units.sum()
    zone_result = (zone_sites.groupby("area").zone_sites.sum().to_frame("all_eligible_sites")
                   .join(zone_sites[zone_sites.tract.isin(complete.tract)].groupby("area").zone_sites.sum().rename("sites_modeled"))
                   .join(actual_area.rename("actual_units")).fillna(0)
                   .join(zones.groupby("area")[[f"ca_{yr}" for yr in REFERENCE_YEARS]].sum()))
    if not np.allclose(zone_result[[f"ca_{yr}" for yr in REFERENCE_YEARS]].sum(),
                       complete[[f"ca_{yr}" for yr in REFERENCE_YEARS]].sum()):
        raise ValueError("Pilot zone predictions did not reconcile with tract predictions")

    # Match prediction and permit windows within the pilot, even in split tracts.
    part = zone_sites.merge(full[["tract", "year", "ca_same_year", "eligible_sites"]], on="tract")
    part["expected"] = part.ca_same_year * part.zone_sites / part.eligible_sites
    actual = project[project.year.between(2022, 2025) & project.tract.isin(full.tract)].merge(
        sites[["site_id", "area"]], on="site_id", validate="many_to_one")
    if len(actual) != full.permit_events.sum() or not np.isclose(part.expected.sum(), full.ca_same_year.sum()):
        raise ValueError("Same-year comparison failed to reconcile")
    by_rule = []
    for label, areas in [("Neither owner requirement nor block cap", ["North", "Northwest"]),
                         ("North only", ["North"]), ("Northwest only", ["Northwest"]),
                         ("Block cap areas", ["South", "Southeast", "West"])]:
        obs = actual.area.isin(areas).sum()
        expected = part.loc[part.area.isin(areas), "expected"].sum()
        by_rule.append((label, int(obs), f"{expected:.1f}", f"{expected/obs:.1f}×" if obs else "—"))

    OUT.mkdir(parents=True, exist_ok=True)
    complete.to_csv(OUT / "california_pilot_predictions.csv", index=False)
    zone_result.to_csv(OUT / "california_pilot_predictions_by_zone.csv")
    full.to_csv(OUT / "california_pilot_spatial_holdout.csv", index=False)
    predictions = []
    for yr in REFERENCE_YEARS:
        count = complete[f"ca_{yr}"].sum()
        predictions.append((yr, f"{count:.1f}", f"{1000 * count / exposure_cc:.3f}", f"{count / y_cc:.1f}×",
                            f"{complete[f'ca_{yr}_unclipped'].sum():.1f}", f"{complete[f'ca_{yr}_mean_county'].sum():.1f}"))
    tract = complete.drop_duplicates("tract")
    below = tract.loc[tract.log_value < model["clip_lo"]["log_value"], "eligible_sites"].sum() / tract.eligible_sites.sum()
    local_years = pilot[pilot.year.between(2022, 2025)].groupby("year")[["permit_events", "site_years"]].sum()
    local_rate = 1000 * local_years.permit_events.sum() / local_years.site_years.sum()
    ca_window = ca.loc[local_years.index]
    ca_rate = 1000 * ca_window.events.sum() / ca_window.sf_homes.sum()
    missing_tracts = pilot.tract.nunique() - complete.tract.nunique()
    lines = ["# California model applied to the five Chicago ADU pilot areas", "",
        f"Chicago observed **{y} permit-linked single-family ADUs** across **{n_sites:,} potentially eligible sites** from May 1, 2021 to March 31, 2026. "
        f"That is **{1000*y/exposure:.3f} per 1,000 eligible sites per year**. One unit per matched address means the event and unit counts coincide. "
        "The outcome uses the agreed construction-permit proxy, dates the unit by the permit, and excludes standalone preapprovals and post-pilot permits. None of these projects was flagged as legalization of an existing unit; the flag is incomplete.", "",
        "## Primary comparison for a law without owner occupancy or block caps", "",
        "Pool North and Northwest because both lacked these two pilot conditions. The same-year comparison uses 2022–25 and sites with complete Census data. North and Northwest separately show sensitivity to geography. Differences between areas also reflect local demand and housing stock.", "",
        table(["Pilot sample", "Observed", "CA model", "Predicted / observed"], by_rule), "",
        "See [the Chicago model](chicago_adu_model.md) for exact site-level conditions and separate expansion cohorts.", "",
        "## Observed rates and direct transfer for the same full calendar years", "",
        table(["Year", "Chicago ADUs", "Chicago per 1,000 eligible site-years", "California per 1,000 single-family home-years", "CA model on Chicago sites"],
              [(yr, int(local_years.loc[yr, 'permit_events']),
                f"{1000*local_years.loc[yr, 'permit_events']/local_years.loc[yr, 'site_years']:.3f}",
                f"{ca.loc[yr, 'rate']:.3f}", f"{x.ca_same_year.sum():.1f}") for yr, x in full.groupby("year")]), "",
        f"Over 2022–25 the observed rates were **{local_rate:.3f} in Chicago and {ca_rate:.3f} in California** per 1,000 per year ({ca_rate/local_rate:.1f}×). "
        f"Chicago observed **{full.permit_events.sum()}** versus **{full.ca_same_year.sum():.1f}** under the transferred California model ({full.ca_same_year.sum()/full.permit_events.sum():.1f}×). "
        "Raw California rates are for the model's 15 SCAG and Bay Area counties, not all California. The California outcome is single-family-tagged permit events, with ACS detached and attached homes in the denominator; Chicago uses permit-linked addresses and eligible detached tax sites. Neither rate is a verified completion rate.", "",
        "## Fixed California regimes applied to the full Chicago pilot window", "",
        "Use the existing California model's six Census predictors and the median California county effect (as in the Illinois scenarios). Apply the predicted rate only to the eligible share of each Chicago tract, prorate the two partial pilot years, and do not add a ramp. These are benchmarks for alternative California year effects held fixed over the pilot, rather than a replay of those laws.", "",
        table(["CA regime year", "Predicted total", "Per 1,000 eligible site-years", "Predicted / Chicago observed", "Total with no clipping", "Total with mean county effect"], predictions), "",
        f"The transfer uses **{int(tract.eligible_sites.sum()):,} of {n_sites:,} sites**. {missing_tracts} tracts are missing one or more Census covariates; {y_cc} of {y} observed events are in the modeled tracts. "
        f"Among sites in the transfer, **{below:.1%}** fall below California's home-value clipping floor of **${np.exp(model['clip_lo']['log_value']):,.0f}**. "
        "The main run clips all six predictors to the California fit's 1st–99th percentiles. The county term is a choice for transfer; there is no fitted California county effect for Chicago.", "",
        table(["Pilot zone", "Eligible sites", "Sites modeled", "Observed ADUs", "CA 2021 prediction", "CA 2025 prediction"],
              [(key, f"{r.all_eligible_sites:,.0f}", f"{r.sites_modeled:,.0f}", int(r.actual_units), f"{r.ca_2021:.1f}",
                f"{r.ca_2025:.1f}") for key, r in zone_result.iterrows()]), "",
        "## Can California predict the pattern within Chicago?", "",
        "Hold out five sets of Chicago community areas, with all rows of a tract held out together, for the four full pilot years. "
        "The transferred model keeps the California coefficients but learns a Chicago rate multiplier for each year using only the training areas. "
        "This removes the level difference and compares how well the models distribute expected counts across locations. Lower held-out Poisson deviance is better.", "",
        table(["Model", "Held-out deviance", "Change vs year only"], [(k, f"{v:.1f}",
              f"{100*(v/scores['Chicago year effects']-1):+.1f}%") for k, v in scores.items()]), "",
        "The local single-family fit has only 32 events in those four years. These comparisons do not isolate an effect of zoning restrictions or establish a conversion from California permits to Chicago construction.", "",
        "Rebuild from the cached Chicago and California tract panels with `.venv/bin/python -I prototypes/adu_uptake_chicago/compare_california.py`. "
        "See the companion CSV files for tract, zone, and held-out predictions.", ""]
    (OUT / "california_pilot_comparison.md").write_text("\n".join(lines))
    print("\n".join(lines))


if __name__ == "__main__":
    main()
