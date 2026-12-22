# ARCHIVED / EXPLORATORY: California prototype or optional feature analysis; not a current Illinois estimator and not called as a production stage by scripts/rebuild.sh.
"""Tract-level ADU uptake model fit on California's single-family-tagged ADU permits.

Replaces the county home-value-quartile calibration (uptake_ca.py) as the basis for other states.

Data     data/cache/ca_tract_adu_panel.csv (build_tract_panel.py), tracts 2018-2025.
Outcome  adu_sf = ADU permits on single-family parcels: SCAG 2024 land use (six Southern California counties) and
         OBI 2020 single-family zoning (nine Bay Area counties). Sample = those 15 counties. Tracts with < 20 homes dropped.
Exposure sf_homes (ACS B25024 detached + attached), so the fitted rate is permits per single-family home per year.
Model    Poisson (log link, offset log sf_homes):  year effect + beta . x + county effect
         x = log median home value, owner share, share of units that are single-family detached, share 25+ with BA,
         median year built, share of households with no vehicle (standardised). No race variables: they would be
         carried into policy projections. Density was tested and dropped (no gain in cross-validation).
Year effects absorb California's changing legal regime (the "law design" in the Illinois scenarios).
Standard errors cluster by county. Cross-validation holds out whole counties (5 folds).

Run: .venv/bin/python -I prototypes/adu_uptake_ca/fit_tract_model.py
Out: output/ca_tract_model.json (coefficients, scaling, clipping bounds), output/ca_tract_model.md
"""
import json
from pathlib import Path

import numpy as np
import pandas as pd

HERE = Path(__file__).parent
ROOT = HERE.parents[1]
PANEL = ROOT / "data/cache/ca_tract_adu_panel.csv"
OUT = HERE / "output"
FEATURES = ["log_value", "owner_share", "share_sf_detached", "share_ba_plus", "median_yr_built", "share_no_vehicle"]
YEARS = list(range(2018, 2026))
MIN_HOMES = 20


def prepare(p: pd.DataFrame) -> pd.DataFrame:
    p = p.copy()
    p["log_value"] = np.log(p.median_value)
    return p


def design(d: pd.DataFrame, mu=None, sd=None, counties=()):
    """Year dummies, standardised covariates, then dummies for counties[1:] (counties[0] is the reference, effect 0)."""
    X = d[FEATURES].to_numpy(float)
    if mu is None:
        mu, sd = X.mean(0), X.std(0)
    year = (d.year.to_numpy()[:, None] == np.array(YEARS)[None, :]).astype(float)
    cty = (d.county_fips.to_numpy()[:, None] == np.array(counties[1:])[None, :]).astype(float)
    return np.hstack([year, (X - mu) / sd, cty]), mu, sd


def county_order(counties):
    """Los Angeles first (reference) when present, then the rest."""
    c = sorted(counties)
    return ["06037"] + [x for x in c if x != "06037"] if "06037" in c else c


def typical_effect(b, counties):
    """Median county effect relative to the reference county (effect 0). The tag-method difference between SCAG and
    Bay Area counties is part of the county effects; the median county is the stand-in for a state with no ADU history."""
    return float(np.median(np.concatenate([[0.0], b[len(YEARS) + len(FEATURES):]]))) if len(counties) > 1 else 0.0


def poisson(X, y, off, it=100):
    b = np.zeros(X.shape[1])
    b[:len(YEARS)] = np.log(y.sum() / np.exp(off).sum())
    for _ in range(it):
        eta = X @ b + off
        mu = np.exp(np.clip(eta, -30, 20))
        z = eta - off + (y - mu) / mu
        A = X.T @ (X * mu[:, None]) + 1e-6 * np.eye(X.shape[1])
        bn = np.linalg.solve(A, X.T @ (mu * z))
        done = np.abs(bn - b).max() < 1e-9
        b = bn
        if done:
            break
    return b


def cluster_se(X, y, off, b, groups):
    mu = np.exp(X @ b + off)
    A = np.linalg.inv(X.T @ (X * mu[:, None]) + 1e-6 * np.eye(X.shape[1]))
    s = pd.DataFrame(X * (y - mu)[:, None]).groupby(groups).sum().to_numpy()
    g = len(s)
    return np.sqrt(np.diag(A @ (s.T @ s) @ A) * g / (g - 1))


def deviance(y, mu):
    t = np.where(y > 0, y * np.log(np.where(y > 0, y, 1) / mu), 0)
    return 2 * np.sum(t - (y - mu))


def main():
    p = pd.read_csv(PANEL, dtype={"tract": str, "county_fips": str})
    p["adu_sf"] = np.where(p.in_scag_region, p.adu_scag_sf, np.where(p.in_bay_area, p.adu_obi_sf_zoned, np.nan))
    p = prepare(p[p.adu_sf.notna() & (p.sf_homes >= MIN_HOMES)])
    n0 = len(p)
    p = p.dropna(subset=FEATURES).reset_index(drop=True)
    y, off = p.adu_sf.to_numpy(float), np.log(p.sf_homes.to_numpy(float))
    counties = county_order(p.county_fips.unique())
    X, mu, sd = design(p, counties=counties)
    b = poisson(X, y, off)
    se = cluster_se(X, y, off, b, p.county_fips.to_numpy())
    fitted = np.exp(X @ b + off)

    # leave-counties-out cross-validation, and the null of year effects only
    cty = np.array(sorted(p.county_fips.unique()))
    np.random.default_rng(0).shuffle(cty)
    cv_dev = cv_null = 0.0
    pred_cv = np.zeros(len(p))
    for f in np.array_split(cty, 5):
        te = p.county_fips.isin(f).to_numpy()
        ctr = county_order(p[~te].county_fips.unique())
        Xtr, m, s = design(p[~te], counties=ctr)
        bt = poisson(Xtr, y[~te], off[~te])
        Xte, _, _ = design(p[te], m, s)  # held-out counties have no effect of their own: use the training median
        pred_cv[te] = np.exp(Xte @ bt[:Xte.shape[1]] + typical_effect(bt, ctr) + off[te])
        cv_dev += deviance(y[te], pred_cv[te])
        yr = (p[~te].year.to_numpy()[:, None] == np.array(YEARS)).astype(float)
        bn = poisson(yr, y[~te], off[~te])
        yr_te = (p[te].year.to_numpy()[:, None] == np.array(YEARS)).astype(float)
        cv_null += deviance(y[te], np.exp(yr_te @ bn + off[te]))

    # calibration by home-value band, held-out counties
    p["pred_cv"], p["fitted"] = pred_cv, fitted
    bands = pd.cut(p.median_value, [0, 400e3, 600e3, 800e3, 1e6, 1.4e6, 1e9], labels=["<400k", "400-600k", "600-800k", "800k-1M", "1-1.4M", ">1.4M"])
    cal = p.groupby(bands, observed=True).agg(tract_years=("year", "size"), homes=("sf_homes", "sum"),
                                               actual=("adu_sf", "sum"), predicted_cv=("pred_cv", "sum"))
    cal["pred/actual"] = cal.predicted_cv / cal.actual

    names = [f"year_{y}" for y in YEARS] + FEATURES + [f"county_{c}" for c in counties[1:]]
    typ = typical_effect(b, counties)
    model_mean = float(np.log(np.mean(np.exp(np.concatenate([[0.0], b[len(YEARS) + len(FEATURES):]])))))
    coef = pd.DataFrame({"coef": b, "se": se, "z": b / se}, index=names)
    lo, hi = p[FEATURES].quantile(0.01), p[FEATURES].quantile(0.99)
    model = {"features": FEATURES, "years": YEARS, "coef": dict(zip(names, b)), "mean": dict(zip(FEATURES, mu)),
             "sd": dict(zip(FEATURES, sd)), "clip_lo": lo.to_dict(), "clip_hi": hi.to_dict(),
             "reference_county": counties[0], "typical_county_effect": typ,
             "mean_county_effect": model_mean,
             "county_effects": {counties[0]: 0.0, **dict(zip(counties[1:], b[len(YEARS) + len(FEATURES):]))},
             "n_tract_years": int(len(p)),
             "n_tracts": int(p.tract.nunique())}
    (OUT / "ca_tract_model.json").write_text(json.dumps(model, indent=1))

    L = ["# California tract-level ADU uptake model (single-family-tagged permits)\n",
         f"Sample: {len(p):,} tract-years ({p.tract.nunique():,} tracts, {p.county_fips.nunique()} counties in SCAG and the Bay Area; "
         f"{n0 - len(p):,} dropped for missing covariates). Outcome {int(y.sum()):,} single-family ADU permits, 2018-2025. "
         "Poisson with offset log(single-family homes); SEs clustered by county.\n",
         "## Coefficients (continuous variables standardised; coefficient = log change in the rate per 1 SD)\n",
         "| Term | Coef | SE | z |", "|---|---|---|---|"]
    for k, r in coef.iterrows():
        L.append(f"| {k} | {r.coef:.3f} | {r.se:.3f} | {r.z:.1f} |")
    L += ["", f"Year effects are log permits per home for a tract at the sample means in Los Angeles County (reference). County terms are log multiples of LA. "
          f"The median county effect is {typ:.2f} (x{np.exp(typ):.2f} of LA): this is added when predicting a state with no county effect of its own; "
          f"the mean multiplier across counties is x{np.exp(model_mean):.2f}. "
          "County effects absorb real differences and the SCAG-land-use versus Bay-Area-zoning tagging difference; the two cannot be separated. 15 clusters, so SEs are rough.\n",
          "## Fit\n",
          f"Leave-counties-out deviance {cv_dev:,.0f} against {cv_null:,.0f} for year effects only "
          f"({1 - cv_dev / cv_null:.0%} lower).\n",
          "## Held-out calibration by median home value (predicted / actual single-family ADU permits)\n",
          "| Band | Tract-years | Homes | Actual | Predicted (held-out) | Pred/actual |", "|---|---|---|---|---|---|",
          *[f"| {k} | {r.tract_years:,.0f} | {r.homes:,.0f} | {r.actual:,.0f} | {r.predicted_cv:,.0f} | {r['pred/actual']:.2f} |" for k, r in cal.iterrows()], "",
          f"Home-value 1st and 99th percentiles used to clip predictions outside California's range: "
          f"${np.exp(lo.log_value):,.0f} and ${np.exp(hi.log_value):,.0f}.\n"]
    (OUT / "ca_tract_model.md").write_text("\n".join(L) + "\n")
    print("\n".join(L))


if __name__ == "__main__":
    main()
