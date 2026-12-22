# ARCHIVED / SUPERSEDED: historical Illinois projection; not called by scripts/rebuild.sh. The current estimate is in prototypes/adu_uptake_benchmarks/.
"""DEPRECATED. For current results run prototypes/adu_uptake_benchmarks/fit_challenge.R.

Illinois ADU uptake by law design, net of places where ADUs are already legal.

Scenarios (assumptions.toml): restrictive local-style (flat rate), mid (California's 2021 legal regime), full (California's 2025 regime).
Held-out city tests inform the full statewide rate. California year effects supply the mid/full
ratio and adoption paths. California tract slopes allocate a fixed statewide total across neighborhoods.
Net additional ADUs = gross effect in all tracts, minus the gross effect in already-legal places, plus those places'
increment over their observed baseline rate (Chicago pilot rate on its eligible sites; lit-review rate elsewhere).
Legal places are handled at place level (ACS place tables), so Chicago and the suburbs use their place median value.

Run (after prototypes/adu_uptake_ca/fit_tract_model.py):
    .venv/bin/python prototypes/adu_uptake_il/apply_il.py
"""
import argparse
import json
import sys
import tomllib
from pathlib import Path

import numpy as np
import pandas as pd

HERE = Path(__file__).parent
ROOT = HERE.parents[1]
MODEL = ROOT / "prototypes/adu_uptake_ca/output/ca_tract_model.json"
OUT = HERE / "output"
sys.path.insert(0, str(ROOT / "prototypes/adu_uptake_ca"))
import build_tract_panel as acs_cov  # noqa: E402  (ACS covariates for any state, tract or place)
SCEN = ("restrictive", "mid", "full")


def prepare_covariates(c: pd.DataFrame, m: dict, clip: bool = True) -> tuple[pd.DataFrame, int]:
    """Model features from ACS covariates. Missing values take the state median; values clip to California's 1-99 pct range."""
    c = c.copy()
    c["log_value"] = np.log(c.median_value)
    n_missing = int(c[m["features"]].isna().any(axis=1).sum())
    c[m["features"]] = c[m["features"]].fillna(c[m["features"]].median())
    if clip:
        for f in m["features"]:
            c[f] = c[f].clip(m["clip_lo"][f], m["clip_hi"][f])
    return c, n_missing


def propensity(c: pd.DataFrame, m: dict) -> np.ndarray:
    """Relative permit propensity, with no California county or year intercept."""
    return np.exp(sum(m["coef"][f] * (c[f].to_numpy() - m["mean"][f]) / m["sd"][f]
                      for f in m["features"]))


def rate_at(c: pd.DataFrame, m: dict, year: int, county_effect: str = "typical_county_effect") -> np.ndarray:
    """Unadjusted California prediction retained for the independent Chicago validation."""
    return propensity(c, m) * np.exp(m["coef"][f"year_{year}"] + m[county_effect])


def allocate(tracts, local, m, target):
    """Use the same statewide denominator for tract and legal-place predictions."""
    scores = propensity(tracts, m)
    scale = target / np.average(scores, weights=tracts.sf_homes)
    return scores * scale, propensity(local, m) * scale


def legal_place_adjustment(pl: pd.DataFrame, b: dict) -> pd.DataFrame:
    """Compute net and observed-baseline permits in places with existing ADU rules.

    Chicago splits into unrestricted expansion stock, restricted RS expansion stock,
    and ineligible stock; each tier caps its baseline deduction at modeled uptake.
    """
    out = pl.copy()
    out["gross"] = out.rate * out.sf_homes
    place_pct = b.get("place_pct", {})
    other_rates = out.index.map(lambda name: place_pct.get(name, b["others_pct"]) / 100)

    chi = out.index == "Chicago"
    s_unr = b["chicago_unrestricted_share"]
    s_res = b["chicago_restricted_share"]
    s_inelig = 1.0 - s_unr - s_res
    if s_inelig < 0:
        raise ValueError("Chicago eligible shares exceed 1.0")
    r_unr = b["chicago_unrestricted_pct"] / 100
    r_res = b["chicago_restricted_pct"] / 100

    chi_net = (
        s_unr * np.maximum(out.rate - r_unr, 0.0)
        + s_res * np.maximum(out.rate - r_res, 0.0)
        + s_inelig * out.rate
    ) * out.sf_homes
    chi_base = (s_unr * r_unr + s_res * r_res) * out.sf_homes

    sub_net = np.maximum(out.rate - other_rates, 0.0) * out.sf_homes
    sub_base = other_rates * out.sf_homes

    out["net"] = np.where(chi, chi_net, sub_net)
    out["baseline_observed"] = np.where(chi, chi_base, sub_base)
    return out


def benchmarks(a, m, design):
    """Annual gross rates per home. Preserve the previous relative regime effect."""
    cfg = a["uptake"]
    calibration = json.loads((HERE / cfg["calibration"]).read_text())
    projected = calibration["rates"]
    rates = {"lower": projected["Pooled"] / calibration["factor_error"] / 10000,
             "pooled": projected["Pooled"] / 10000,
             "mixed": projected["Multilevel"] / 10000,
             "local": projected["LocalMixed"] / 10000,
             "chicago": cfg["chicago_events"] / cfg["chicago_site_years"],
             "median": float(np.median(list(cfg["cities"].values()))) / 10000,
             "california": cfg["california_per_10000"] / 10000}
    if not all(np.isfinite(v) and v > 0 for v in rates.values()):
        raise ValueError("Expected positive finite ADU benchmarks")
    sc = a["scenarios"][design]
    if "flat_rate_pct" in sc:
        return {k: sc["flat_rate_pct"] / 100 for k in rates}
    full = a["scenarios"]["full"]["ca_year"]
    ratio = np.exp(m["coef"][f"year_{sc['ca_year']}"] - m["coef"][f"year_{full}"])
    return {k: v * ratio for k, v in rates.items()}


def ramp(m: dict, kind: str, ca_year: int | None, a: dict) -> np.ndarray:
    """Share of the mature rate by model year."""
    n = a["ramp"]["horizon_years"]
    if kind == "flat":
        return np.concatenate([[a["ramp"]["flat_year1"]], np.ones(n - 1)])
    ys = range(2018, ca_year + 1)  # California year effects up to the regime year, relative to it
    r = np.array([np.exp(m["coef"][f"year_{y}"] - m["coef"][f"year_{ca_year}"]) for y in ys])
    r = np.maximum.accumulate(r)  # California's permits plateaued 2018-20 before the 2020 laws bit; keep the path non-decreasing
    path = np.concatenate([[a["ramp"]["year1"]], r])  # CA 2018 is the second year after the 2017 law
    return np.concatenate([path, np.ones(max(0, n - len(path)))])[:n]


def completion_schedule(cohorts: list[dict], pooled: bool = False) -> np.ndarray:
    """Unconditional shares of issued permits finalized at each calendar-year lag."""
    counts = np.asarray([row["finals_by_lag"] for row in cohorts], dtype=float)
    permits = np.asarray([row["permits"] for row in cohorts], dtype=float)
    if (not cohorts or counts.shape != (len(cohorts), 5)
            or not np.isfinite(counts).all() or not np.isfinite(permits).all()
            or (permits <= 0).any() or (counts < 0).any() or (counts.sum(axis=1) > permits).any()
            or len({row["city"] for row in cohorts}) != len(cohorts)):
        raise ValueError("Expected one valid five-year permit cohort per city")
    return np.average(counts / permits[:, None], axis=0, weights=permits if pooled else None)


def completion_path(permits: np.ndarray, schedule: np.ndarray) -> np.ndarray:
    """Combine permit cohorts, leaving completions after the reporting horizon for later years."""
    return np.convolve(permits, schedule)[:len(permits)]


def main():
    a = tomllib.loads((HERE / "assumptions.toml").read_text())
    m = json.loads(MODEL.read_text())
    clip = a["model"]["clip_to_california_range"]
    raw_t = acs_cov.covariates("17")
    raw_t = raw_t[raw_t.sf_homes > 0]
    t, n_missing = prepare_covariates(raw_t, m, clip)
    lp = a["legal_places"]
    raw_p = acs_cov.covariates("17", "160")
    idx = {"Chicago": "17" + lp["chicago"], **{k: "17" + v for k, v in lp["others"].items()}}
    places, _ = prepare_covariates(raw_p.reindex(list(idx.values())), m, clip)
    places.index = list(idx)
    assert places.sf_homes.notna().all(), places.sf_homes
    # how far Illinois sits outside California's range, for the report
    lv = np.log(raw_t.median_value)
    below = float(raw_t.sf_homes[lv < m["clip_lo"]["log_value"]].sum() / raw_t.sf_homes.sum())
    b = a["baseline"]
    n = a["ramp"]["horizon_years"]
    cohorts = json.loads((HERE / a["completion"]["cohorts"]).read_text())
    schedule = completion_schedule(cohorts)
    pooled = completion_schedule(cohorts, pooled=True)

    OUT.mkdir(exist_ok=True)
    def evaluate(s, target):
        sc = a["scenarios"][s]
        pl = places.copy()
        if "flat_rate_pct" in sc:
            rates = np.full(len(t), target)
            pl["rate"] = target
        else:
            rates, pl["rate"] = allocate(t, pl, m, target)
        gross = (rates * t.sf_homes).sum()
        if not np.isclose(gross, target * t.sf_homes.sum(), rtol=1e-12):
            raise ValueError("Tract allocation changed the statewide total")
        pl = legal_place_adjustment(pl, b)
        mature = gross - pl.gross.sum() + pl.net.sum()
        p = mature * ramp(m, sc["ramp"], sc.get("ca_year"), a)
        c = completion_path(p, schedule)
        return rates, gross, pl, mature, p, c

    rows, comp_rows = [], []
    app = {"homes": int(t.sf_homes.sum()), "completionSharesByLag": schedule.tolist(), "cases": {}}
    for s in SCEN:
        cases = app["cases"][s] = {}
        for key, target in benchmarks(a, m, s).items():
            run = evaluate(s, target)
            _, total, _, net, permits, completions = run
            cases[key] = dict(per10000=target * 10000, gross=total, mature=net,
                              permits=permits.tolist(), completions=completions.tolist())
            if key == "pooled":
                t[f"rate_{s}"], gross, pl, mature, p, c = run
        rows += [{"scenario": s, "year": y + 1, "permits": p[y], "completions": c[y]} for y in range(n)]
        comp_rows.append({"scenario": s, "gross_all_tracts": gross, "gross_chicago": cases["chicago"]["gross"], "gross_california": cases["california"]["gross"], "legal_places_gross": pl.gross.sum(),
                          "legal_places_net": pl.net.sum(), "mature_net_permits": mature,
                          "observed_baseline_in_legal_places": pl.baseline_observed.sum()})
        if s == "full":
            pl.round(1).to_csv(OUT / "il_legal_places_adjustment_full.csv")
    path = pd.DataFrame(rows)
    bridge = pd.DataFrame(comp_rows).set_index("scenario")
    path.round(1).to_csv(OUT / "il_adu_statewide_path.csv", index=False)
    bridge.round(1).to_csv(OUT / "il_adu_gross_to_net.csv")

    t[["sf_homes", "median_value"] + m["features"]].join(raw_t[["pop_per_sq_km", "share_black_nh", "share_asian_nh", "share_hispanic"]]).to_csv(OUT / "il_tract_covariates.csv")  # clipped features, for regress_tract_model.R
    t[["sf_homes", "median_value"] + [f"rate_{x}" for x in SCEN]].round(12).to_csv(OUT / "il_tract_adu_rates.csv")
    sf_total = t.sf_homes.sum()
    L = ["# Deprecated Illinois ADU projections\n\n> Historical three-design model. All defaults and results below are superseded by the [five-city estimate](../../adu_uptake_benchmarks/output/challenge_multilevel.md).\n",
         f"Single-family homes in tracts (ACS 2020-24, detached + attached): {sf_total:,.0f}. "
         f"Legal places handled at place level: {places.sf_homes.sum():,.0f} homes "
         f"({places.loc['Chicago', 'sf_homes']:,.0f} in Chicago). Tract covariates missing for {n_missing} tracts "
         f"(state median used). {below:.0%} of single-family homes are in tracts with median value below California's "
         f"1st percentile (${np.exp(m['clip_lo']['log_value']):,.0f}); clipping is {'on' if clip else 'off'}. "
         f"Chicago's April 2026 rules cover "
         f"{b['chicago_unrestricted_share']:.1%} of its single-family sites without owner-occupancy or block caps "
         f"(baseline {b['chicago_unrestricted_pct']:.4f}%/yr) and {b['chicago_restricted_share']:.1%} in restricted RS "
         f"expansion zones (baseline {b['chicago_restricted_pct']:.4f}%/yr); the remaining "
         f"{1 - b['chicago_unrestricted_share'] - b['chicago_restricted_share']:.1%} is treated as not yet legal. "
         f"Among the 11 CMAP suburbs, Evanston ({b['place_pct']['Evanston']:.4f}%/yr) and Oak Park "
         f"({b['place_pct']['Oak Park']:.3f}%/yr) use local counts, while the other nine restricted suburbs use "
         f"{b['others_pct']:.4f}%/yr.\n",
         "## Mature annual permits: gross to net\n",
         "| Scenario | All tracts, gross | Minus legal places, gross | Plus legal places, increment over baseline | Net mature permits/yr | Observed baseline in legal places/yr |",
         "|---|---|---|---|---|---|"]
    for s, r in bridge.iterrows():
        L.append(f"| {s} | {r.gross_all_tracts:,.0f} | {r.legal_places_gross:,.0f} | {r.legal_places_net:,.0f} | "
                 f"{r.mature_net_permits:,.0f} | {r.observed_baseline_in_legal_places:,.0f} |")
    L += ["", "## Statewide uptake and neighborhood allocation", "",
          "The default is the pooled Poisson model from the [held-out market tests](../../adu_uptake_benchmarks/output/market_validation.md). "
          "It had the smallest average multiplicative error across omitted cities in both windows. "
          "The 2022–25 fit averages predicted rates over the same four years on Illinois tracts. "
          "Lower divides this rate by the held-out error factor as a stress test. Mixed uses a typical city in "
          "the multilevel model. Local scales that estimate by observed over predicted permits in Chicago’s North "
          "and Northwest pilot areas. Chicago uses the raw pilot rate. Median and California retain the previous "
          "four-city median and 2025 California alternatives.", "",
          "**The strict scenario has an independent fixed rate and faster adoption. It can exceed the other forecasts. "
          "This disagreement between assumptions is not evidence that restrictions increase construction.**", "",
          "Treating benchmark rates as mature full-reform rates is a modeling choice. Rules, market maturity and "
          "screening of new houses differ. These scenarios are not confidence limits. Mid scales each rate by the "
          "California 2021/2025 year-effect ratio, which also reflects market changes. Strict rules use a flat rate. "
          "California tract scores are divided by their Illinois home-weighted mean before multiplying by the target. "
          "Legal places use that same denominator. Existing-law adjustments follow allocation.", "",
          "| Design | Benchmark | Mature gross per 10,000 | Net permits in five years | Completed by year five |",
          "|---|---|---:|---:|---:|"]
    for design, cases in app["cases"].items():
        for name, case in cases.items():
            L.append(f"| {design} | {name} | {case['per10000']:.3f} | {sum(case['permits'][:5]):,.0f} | {sum(case['completions'][:5]):,.0f} |")
    L += ["", "## From permits to completions\n",
          f"Each city gets equal weight across {sum(row['permits'] for row in cohorts):,} permits issued in 2018–2021 "
          "in Austin, Minneapolis, Portland and Seattle. The [calibration](../calibrate_completions.R) counts "
          "permit closeouts as a proxy for finished homes. Calendar years run from issuance through the fourth following year.\n",
          "| Calendar year | Share finishing that year | Cumulative share |", "|---|---:|---:|"]
    for lag, share in enumerate(schedule):
        label = f"+{lag}" if lag else "Issue year"
        L.append(f"| {label} | {share:.2%} | {schedule[:lag+1].sum():.2%} |")
    L += ["", f"The remaining {1 - schedule.sum():.2%} had no qualifying final within this window. "
          "Some may finish later. The five-year totals exclude completions after model year 5. "
          "The sensitivity gives each permit equal weight instead of each city.\n",
          "| Scenario | Permits, years 1–5 | Completions, years 1–5 | Completions with equal permit weights |",
          "|---|---:|---:|---:|"]
    for s in SCEN:
        five = path[(path.scenario == s) & (path.year <= 5)]
        alternative = completion_path(five.permits.to_numpy(), pooled).sum()
        L.append(f"| {s} | {five.permits.sum():,.0f} | {five.completions.sum():,.0f} | {alternative:,.0f} |")
    L += ["", "## Net additional ADU permits per year (completions in brackets)\n",
          "| Model year | " + " | ".join(SCEN) + " |", "|---|---|---|---|"]
    for y in range(1, n + 1):
        cells = []
        for s in SCEN:
            r = path[(path.scenario == s) & (path.year == y)].iloc[0]
            cells.append(f"{r.permits:,.0f} ({r.completions:,.0f})")
        L.append(f"| {y} | " + " | ".join(cells) + " |")
    (OUT / "summary.md").write_text("\n".join(L) + "\n")
    print("\n".join(L))


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.parse_args()
    main()
