# ARCHIVED / EXPLORATORY: standalone Chicago model comparison; not called by scripts/rebuild.sh and not used for final statewide numbers.
"""Fit and compare Chicago tract-level ADU uptake models with a site-year offset."""

import json
import sys
from pathlib import Path

import numpy as np
import pandas as pd

sys.path.insert(0, str(Path(__file__).resolve().parent))
from build_panel import ACS, RULES, LOTS, CACHE, HERE, HOUSING, STOCK

OUT = HERE / "output"
SPECS = {"Time + housing type": [], "+ ACS": ACS, "+ ACS + zone rules": ACS + RULES,
         "+ ACS + assessor lots/buildings": ACS + LOTS, "+ ACS + rules + assessor": ACS + RULES + LOTS}


def design(d, model, clip=False):
    period = np.column_stack([(d.period == p).to_numpy(float) for p in model["periods"]])
    if (period.sum(axis=1) != 1).any():
        raise ValueError("Prediction period not in training sample")
    columns = model["features"]
    raw = d[columns].to_numpy(float)
    if clip:
        raw = np.clip(raw, model["low"], model["high"])
    return np.column_stack((period, (d.housing_group == "Multifamily").to_numpy(float),
                            (raw - model["mean"]) / model["sd"]))


def fit(d, features, outcome):
    # Keep fold-specific scaling; a policy absent in the pilot is not estimated.
    features = [f for f in features if d[f].std(ddof=0) > 1e-10]
    raw = d[features].to_numpy(float)
    periods = sorted(d.period.unique())
    model = dict(features=features, periods=periods, mean=raw.mean(0).tolist(), sd=raw.std(0).tolist(),
                 low=np.quantile(raw, .01, axis=0).tolist(), high=np.quantile(raw, .99, axis=0).tolist())
    X, y, off = design(d, model), d[outcome].to_numpy(float), np.log(d.site_years.to_numpy(float))
    b = np.zeros(X.shape[1])
    b[:len(periods)] = np.log(y.sum() / d.site_years.sum())
    # Light regularization guards against sparse cells and collinear rules.
    pen = np.array([1e-6] * len(periods) + [.05] + [1.] * len(features))

    def loss(beta):
        eta = X @ beta + off
        return np.sum(np.exp(eta) - y * eta) + .5 * np.dot(pen, beta**2)

    for _ in range(100):
        mu = np.exp(X @ b + off)
        info = X.T @ (X * mu[:, None]) + np.diag(pen)
        step = np.linalg.solve(info, X.T @ (y - mu) - pen * b)
        if np.max(np.abs(step)) < 1e-8:
            break
        base_loss = loss(b)
        while loss(b + step) > base_loss + 1e-10:
            step *= .5
            if np.max(np.abs(step)) < 1e-12:
                raise ValueError("Poisson optimization stalled")
        b += step
    else:
        raise ValueError("Poisson optimization did not converge")
    mu = np.exp(X @ b + off)
    bread = np.linalg.inv(X.T @ (X * mu[:, None]) + np.diag(pen))
    # Community-area grouped sandwich, descriptive rather than causal inference.
    score = pd.DataFrame(X * (y - mu)[:, None]).groupby(d.community.to_numpy()).sum().to_numpy()
    g = len(score)
    se = np.sqrt(np.maximum(0, np.diag(bread @ (score.T @ score) @ bread) * g / (g - 1)))
    terms = [f"period:{p}" for p in periods] + ["Multifamily vs single-family"] + features
    model.update(terms=terms, coef=b.tolist(), clustered_se=se.tolist())
    return model


def predict(d, model, clip=False):
    return np.exp(design(d, model, clip) @ model["coef"]) * d.site_years.to_numpy()


def deviance(y, fitted):
    y = np.asarray(y)
    return float(2 * np.sum(np.where(y > 0, y * np.log(np.where(y > 0, y, 1) / fitted), 0) - y + fitted))


def folds(d, n=5):
    exposure = d.groupby("community").site_years.sum().sort_index().sort_values(ascending=False, kind="stable")
    totals = np.zeros(n)
    assigned = {}
    for area, weight in exposure.items():
        index = int(np.argmin(totals))
        assigned[area] = index
        totals[index] += weight
    return d.community.map(assigned)


def compare(d, specs, outcome="units"):
    split = folds(d)
    scores, models, predictions = {}, {}, {}
    for name, features in specs.items():
        held = np.empty(len(d))
        for fold in range(5):
            hold = (split == fold).to_numpy()
            held[hold] = predict(d[hold], fit(d[~hold], features, outcome))
        scores[name] = deviance(d[outcome], held)
        models[name] = fit(d, features, outcome)
        predictions[name] = held
    return scores, models, predictions


def table(headers, rows):
    return "\n".join(["| " + " | ".join(headers) + " |", "| " + " | ".join(["---"] * len(headers)) + " |",
                      *["| " + " | ".join(map(str, row)) + " |" for row in rows]])


def comparison_table(scores):
    base = scores["Time + housing type"]
    return table(["Specification", "Held-out Poisson deviance", "Change vs baseline"],
                 [(key, f"{value:,.1f}", f"{100 * (value / base - 1):+.1f}%") for key, value in scores.items()])


def rate_rows(d):
    group = d.groupby(["stage", "housing_group"], sort=False)[["units", "units_without_legalization_flag", "site_years",
                                                              "carryover_units", "permit_events"]].sum()
    return [(stage, housing, f"{r.site_years:,.0f}", int(r.permit_events), int(r.units),
             f"{1000 * r.units / r.site_years:.3f}", f"{1000 * r.units_without_legalization_flag / r.site_years:.3f}",
             int(r.carryover_units)) for stage in ("Pilot", "Expansion") for housing in HOUSING
            for r in (group.loc[(stage, housing)],)]


def rule_benchmarks(panel, audit):
    """Fit separate constant permit rates by pilot rule bundle using exact site exposure."""
    flags = ["owner_condition_applies", "annual_cap_applies", "admin_adjustment_applies"]
    keys = ["stage", "site_id"]
    stock = pd.read_csv(STOCK / "property_eligibility_by_stage.csv", dtype={"site_id": str},
                        usecols=keys + flags + ["area", "eligible_in_principle", "housing_group"])
    sites = stock[stock.eligible_in_principle & stock.housing_group.eq(HOUSING[0])].copy()
    events = audit[audit.coverage.eq("In panel") & audit.housing_group.eq(HOUSING[0])]
    counts = events.groupby(keys).agg(events=("units", "size"), prior=("carryover", "sum"))
    sites = sites.join(counts, on=keys, validate="one_to_one").fillna({"events": 0, "prior": 0})
    windows = panel.drop_duplicates(["stage", "year"]).groupby("stage").observed_years.sum()
    sites["years"] = sites.stage.map(windows)
    ref = panel[panel.housing_group.eq(HOUSING[0])].groupby("stage")
    for col, target in [("events", "permit_events"), ("prior", "carryover_units"), ("years", "site_years")]:
        if not np.allclose(sites.groupby("stage")[col].sum(), ref[target].sum()):
            raise ValueError(f"Single-family {col} does not reconcile to panel")
    if sites[flags].isna().any().any():
        raise ValueError("Missing rule assignment")
    sites["bundle"] = sites[flags].apply(lambda row: " + ".join(
        label for label, active in zip(["Owner", "Cap", "Adjustment"], row) if active) or "Neither owner nor cap", axis=1)
    pilot = sites[sites.stage.eq("Pilot")]
    expansion = sites[sites.stage.eq("Expansion")].copy()
    expansion["cohort"] = np.where(expansion.site_id.isin(pilot.site_id), "Pilot site", "New to eligible stock")
    def rate(group):
        return dict(sites=len(group), permits=int(group.events.sum()), site_years=float(group.years.sum()),
                    per_1000=float(1000 * group.events.sum() / group.years.sum()))
    light = pilot[~pilot[flags].any(axis=1)]
    if set(light.area) != {"North", "Northwest"}:
        raise ValueError("Check geography of lower-restriction sites")
    groups = {"North + Northwest": light, **dict(list(pilot.groupby("area"))),
              **dict(list(pilot.groupby("bundle"))), "All pilot sites": pilot}
    rates = {label: rate(group) for label, group in groups.items()}
    rows = []
    for (cohort, bundle), group in expansion.groupby(["cohort", "bundle"]):
        fitted = rates.get(bundle)
        expected = fitted["per_1000"] * group.years.sum() / 1000 if fitted else None
        rows.append(dict(cohort=cohort, rules=bundle, sites=len(group), carryover=int(group.prior.sum()),
                         new_permits=int((group.events - group.prior).sum()), pilot_expected=expected))
    return dict(pilot=rates, expansion=rows)


def rule_report(results):
    return ["## Single-family permits by restrictions and eligibility history", "",
        "Use North and Northwest together for a Chicago benchmark without the pilot owner-occupancy condition or annual block cap. Both areas still had zoning and building requirements. North alone tests how much the second area matters. Each rate is permits divided by eligible site-years over the full pilot, including the partial years.", "",
        table(["Pilot sample", "Sites", "Permits", "Annual permits per 1,000"],
              [(k, f"{r['sites']:,}", r["permits"], f"{r['per_1000']:.3f}") for k, r in results["pilot"].items()]), "",
        "Area and rule rows overlap. Owner indicates a condition on the property, not verified residency. The cap-only group is small. Geography, demand and rules vary together, so the differences cannot identify the effect of removing a specific rule.", "",
        "### April 2026 expansion through the permit cutoff", "",
        table(["Eligibility history", "Current conditions", "Sites", "Pilot applications", "New applications permitted", "Expected at matched pilot pace"],
              [(r["cohort"], r["rules"], f"{r['sites']:,}", r["carryover"], r["new_permits"],
                "No match" if r["pilot_expected"] is None else f"{r['pilot_expected']:.2f}") for r in results["expansion"]]), "",
        "Counts use permit dates. Pilot applications received permits during expansion. The remaining permits come from expansion applications with little time to reach issuance. Site IDs link the two stock snapshots. New stock can include changed parcels or buildings. Expected permits apply the matching pilot rate to observed site-years, without a startup adjustment. Caps differ in detail across stages. Administrative adjustment has no pilot counterpart.", ""]


def main():
    meta = json.loads((CACHE / "chicago_adu_panel_metadata.json").read_text())
    p = pd.read_csv(CACHE / "chicago_adu_tract_panel.csv", dtype={"tract": str})
    audit = pd.read_csv(CACHE / "chicago_adu_project_audit.csv", dtype={"tract": str, "site_id": str})
    rules = rule_benchmarks(p, audit)
    pilot = p[p.stage == "Pilot"].copy()
    acs_sample = pilot.dropna(subset=ACS).copy()
    common = acs_sample[acs_sample.lot_n >= 20].dropna(subset=LOTS).copy()
    base_specs = {k: SPECS[k] for k in ("Time + housing type", "+ ACS", "+ ACS + zone rules")}
    scores, models, held = compare(acs_sample, base_specs)
    lot_scores, lot_models, lot_held = compare(common, SPECS)
    event_scores, _, _ = compare(acs_sample, base_specs, "permit_events")
    no_legal_scores, _, _ = compare(acs_sample, base_specs, "units_without_legalization_flag")
    sf_sample = acs_sample[(acs_sample.housing_group == HOUSING[0]) & acs_sample.year.between(2022, 2025)]
    sf_scores, sf_models, _ = compare(sf_sample, base_specs, "permit_events")
    per_type = {name: {h: deviance(acs_sample.loc[acs_sample.housing_group == h, "units"],
                                 v[(acs_sample.housing_group == h).to_numpy()]) for h in HOUSING}
                for name, v in held.items()}
    all_sample = p.dropna(subset=ACS).copy()
    all_scores, all_models, _ = compare(all_sample, base_specs)

    # Pilot rate transported to the expansion stock under unchanged uptake.
    # Use only the time baseline and ACS models: the 2026 rule combinations have
    # no precedent in the pilot. Exclude ACS-missing cells from both predictions.
    expansion = all_sample[all_sample.stage == "Expansion"].copy()
    expansion["observed_same_stage_units"] = expansion.units - expansion.carryover_units
    for name, output in [("Time + housing type", "benchmark_time"), ("+ ACS", "benchmark_acs")]:
        estimates = [predict(expansion.assign(period=f"{year}_Pilot"), models[name], clip=True) for year in range(2022, 2026)]
        expansion[output] = np.mean(estimates, axis=0)
    bench_cols = ["site_years", "units", "observed_same_stage_units", "benchmark_time", "benchmark_acs"]
    bench = expansion.groupby("housing_group")[bench_cols].sum().reindex(HOUSING)
    bench.loc["Combined"] = bench.sum()
    coverage = audit.groupby("coverage").units.agg(["size", "sum"])
    export = acs_sample[["stage", "year", "tract", "community", "housing_group", "eligible_sites", "site_years", "units"]].copy()
    export["fold"] = folds(acs_sample)
    export = export.assign(**{f"pred_{i}": v for i, v in enumerate(held.values())})
    common_export = common[["stage", "year", "tract", "community", "housing_group", "site_years", "units"]].copy()
    common_export["fold"] = folds(common)
    common_export = common_export.assign(**{f"pred_{i}": v for i, v in enumerate(lot_held.values())})
    OUT.mkdir(parents=True, exist_ok=True)
    export.to_csv(OUT / "pilot_heldout_predictions.csv", index=False)
    common_export.to_csv(OUT / "pilot_lot_comparison_heldout_predictions.csv", index=False)
    expansion[["tract", "housing_group", *bench_cols]].to_csv(OUT / "expansion_pilot_benchmark.csv", index=False)
    saved = dict(data=meta, single_family_rules=rules, outcome="Permit-linked reported ADU units", prediction_offset="log eligible site-years",
                 pilot_models=models, lot_comparison_models=lot_models, all_period_models=all_models,
                 pilot_validation=scores, lot_validation=lot_scores, all_period_validation=all_scores,
                 permit_event_validation=event_scores, no_legalization_flag_validation=no_legal_scores,
                 pilot_validation_by_housing_type=per_type, single_family_event_models=sf_models,
                 single_family_event_validation=sf_scores)
    (OUT / "chicago_adu_model.json").write_text(json.dumps(saved, indent=2) + "\n")

    best = min(scores, key=scores.get)
    b = models["+ ACS + zone rules"]
    ci = [(term, f"{np.exp(beta):.2f}", f"{np.exp(beta - 1.96 * se):.2f}–{np.exp(beta + 1.96 * se):.2f}")
          for term, beta, se in zip(b["terms"], b["coef"], b["clustered_se"]) if not term.startswith("period:")]
    annual = p.groupby(["year", "stage", "housing_group"])[["units", "site_years"]].sum().reset_index()
    annual["rate"] = 1000 * annual.units / annual.site_years
    annual = annual.pivot(index=["year", "stage"], columns="housing_group", values="rate").reset_index()
    annual = annual.sort_values(["year", "stage"], ascending=[True, False])
    band = pd.cut(np.exp(acs_sample.log_value), [0, 175_000, 300_000, 450_000, np.inf],
                  labels=["Under $175k", "$175k–300k", "$300k–450k", "$450k and up"])
    cal = acs_sample.assign(band=band, held=held[best]).groupby("band", observed=True)[["units", "held", "site_years"]].sum()
    unsupported = expansion.loc[~expansion.tract.isin(acs_sample.tract), "site_years"].sum() / expansion.site_years.sum()
    lines = ["# Chicago ADU uptake: tract model", "",
        f"Permit snapshot through **{meta['permit_cutoff']}**; site and zoning inputs from the October 18 analysis. "
        "The question is how uptake varies across eligible Chicago sites under the pilot and early expansion, with the California tract Poisson model as the template.", "",
        *rule_report(rules),
        "## Observed delivery", "",
        "A permit-linked address contributes the ADU quantity from its selected application in the year of its first qualifying permit. The event-count sensitivity counts each selected address once. No completion milestone is required. Counts include flagged legalizations; the sensitivity drops those flags, which are incomplete and do not identify a true new-build total.", "",
        table(["Stage", "Housing type", "Eligible site-years", "Permit-linked addresses", "ADUs", "ADUs / 1,000 site-years", "Without legalization flags / 1,000", "Pilot carryover ADUs"], rate_rows(p)), "",
        table(["Year", "Stage", "Single-family rate / 1,000", "Multifamily rate / 1,000"],
              [(r["year"], r["stage"], f"{r[HOUSING[0]]:.3f}", f"{r[HOUSING[1]]:.3f}") for r in annual.to_dict("records")]), "",
        "## Geographic holdout, like California", "",
        f"Pilot ACS sample: {len(acs_sample):,} tract/year/housing rows, {acs_sample.tract.nunique():,} tracts, "
        f"{acs_sample.community.nunique()} community groups and {acs_sample.units.sum():,} ADUs. "
        f"Missing ACS drops {len(pilot)-len(acs_sample):,} rows and {pilot.units.sum()-acs_sample.units.sum()} ADUs. "
        "Five folds hold out whole Chicago community groups, with all years of each tract together. Lower deviance is better. Scaling is learned inside each fold.", "",
        comparison_table(scores), "",
        f"The lowest held-out deviance in this comparison is **{best}**. "
        "Year and housing-type terms are included in every specification. The California inputs are the same six ACS measures; Chicago policy variables are shares of eligible sites subject to owner occupancy, annual caps, or administrative adjustment. A constant rule is dropped. The pilot combines its restrictions geographically, so associations cannot isolate the effect of any particular rule.", "",
        table(["Pooled model specification", "Single-family held-out deviance", "Multifamily held-out deviance"],
              [(name, f"{per_type[name][HOUSING[0]]:.1f}", f"{per_type[name][HOUSING[1]]:.1f}") for name in scores]), "",
        "### Single-family only, closest to the California outcome", "",
        f"A separate fit counts permit-linked addresses on single-family sites over the four full pilot years (2022–25). "
        f"It contains {sf_sample.permit_events.sum()} events across {sf_sample.tract.nunique()} tracts. "
        "The baseline in this subset has only year effects because housing type is constant. Such a small event sample limits what Chicago can tell us about single-family predictors.", "",
        comparison_table(sf_scores), "",
        "### Assessor lot and building comparison", "",
        f"Same rows for all five specifications: {len(common):,} pilot rows in {common.tract.nunique()} tracts, {common.units.sum()} ADUs. "
        "Require at least 20 single-family assessor lots in a tract. Use median land and living area, garage share, and full/partial basement share from one unambiguous 2026 assessor building card per site, excluding known permit-linked sites. These tract characteristics apply to both outcome housing types. Living area is not building footprint or open yard. No satellite or footprint data are used.", "",
        comparison_table(lot_scores), "",
        "### Sensitivity and calibration", "",
        table(["Specification", "Pilot address events", "Pilot units without legalization flags", "All observed periods, units"],
              [(k, f"{event_scores[k]:.1f}", f"{no_legal_scores[k]:.1f}", f"{all_scores[k]:.1f}") for k in scores]), "",
        "Deviance comparisons are within a column only; outcomes and samples differ across columns. The all-period comparison holds out geographies and sees other geographies in the same expansion window; it is not a future-year forecast.", "",
        table(["Tract median home value", "Site-years", "Observed units", f"Held-out units: {best}"],
              [(k, f"{r.site_years:,.0f}", int(r.units), f"{r.held:.1f}") for k, r in cal.iterrows()]), "",
        "### Pilot coefficients, ACS plus zone rules", "",
        "Multipliers are per one standard deviation of each input, apart from the multifamily indicator. Intervals use community-grouped errors and are descriptive; sparse events and spatial overlap warrant caution.", "",
        table(["Term", "Rate multiplier", "Approx. 95% interval"], ci), "",
        "## What if the expansion sites had pilot-era uptake?", "",
        "Apply the fitted pilot rates for 2022–25, averaged equally across those years, to the **same eligible expansion sites and observed days**, holding uptake behavior fixed. For the ACS model, clip predictors to the pilot's 1st–99th percentiles as in the California transfer. This benchmark changes the pool of sites and its neighborhood mix. It does not apply the pilot's rules to these properties, estimate the expansion's causal effect, or forecast a mature expansion.", "",
        table(["Housing type", "Eligible site-years", "Observed units incl. carryover", "From expansion applications", "Pilot pace: time only", "Pilot pace: ACS"],
              [(k, f"{r.site_years:,.0f}", int(r.units), int(r.observed_same_stage_units),
                f"{r.benchmark_time:.1f}", f"{r.benchmark_acs:.1f}") for k, r in bench.iterrows()]), "",
        f"{unsupported:.1%} of the comparison's expansion site-years are in tracts with no pilot model rows. "
        "The benchmark omits ACS-missing tracts from both observed and modeled totals. Recent applicants have less time to get permits, and the expansion-period total contains pilot applications. The difference between observed and modeled units is not a policy effect.", "",
        "## Coverage and interpretation", "",
        table(["Project coverage", "Addresses", "Application-reported units"], [(k, int(r["size"]), int(r["sum"])) for k, r in coverage.iterrows()]), "",
        table(["Stage", "Housing type", "Potentially eligible sites", "Assigned to a tract"],
              [(r["stage"], r["housing_group"], f"{r['eligible_sites']:,}", f"{r['sites_with_tract']:,}") for r in meta["stock_coverage"]]), "",
        "- Build the panel from positive eligible site-years, including zero-outcome cells. Split 2026 at April 1. Use fixed 2021 stock in the pilot and fixed 2026 stock in the expansion. Assign both numerator and denominator from the same tax site and census tract. Neither addresses nor unmatched units are reassigned to nearby properties.",
        "- The eligible stock is a screen for potential eligibility. Actual owner occupancy, available block cap, project feasibility and approvals are not fully observed. ACS owner share is a neighborhood characteristic; the rule share is policy exposure. They are different from the occupancy flag on applicant records.",
        "- The six covariates use the same ACS 2020–24 source as California. Lot features use 2026 assessor data; dropping outcome sites reduces direct leakage but cannot recreate pre-pilot neighborhood conditions. Use the ACS-only fit for the transfer benchmark.",
        "- The model estimates uptake conditional on the eligible pool. No pre-law counterfactual, comparison city, or reliable causal before/after estimate is included. Do not use the observed decline in annualized rates to infer the expansion reduced uptake. Historical area selection and local demand are confounded with rules.",
        "- Illinois scenario assumptions are untouched. The Chicago housing stock has a different multifamily mix and a much smaller outcome sample than the California study.", "",
        "Rebuild from repo root with `.venv/bin/python -I prototypes/adu_uptake_chicago/build_panel.py` and `.venv/bin/python -I prototypes/adu_uptake_chicago/fit_model.py`. "
        "Panel and project audit are in `data/cache/`; model coefficients, held-out predictions, and tract benchmark are beside this report.", ""]
    (OUT / "chicago_adu_model.md").write_text("\n".join(lines))
    print("Pilot held-out deviance:", scores)
    print("Single-family event-only held-out deviance:", sf_scores)
    print("Lot comparison:", lot_scores)
    print(bench.to_string())


if __name__ == "__main__":
    main()
