# ARCHIVED / EXPLORATORY: California prototype or optional feature analysis; not a current Illinois estimator and not called as a production stage by scripts/rebuild.sh.
"""Does adding footprint lot features (lot_features.py) improve the California tract model?

Fits the current specification (fit_tract_model.FEATURES) and the same plus footprint features on the SAME sample
(tracts with footprint features), using fit_tract_model's own Poisson, design and deviance functions. Reports:
  - held-out deviance: leave-counties-out (5 folds) when there are >= 5 counties, else tracts held out within county
  - held-out calibration by home-value band
  - spread of county effects (if physical features explain part of them, it should shrink)
  - coefficients of the augmented model, with county-clustered SEs

Run: .venv/bin/python -I prototypes/adu_uptake_ca/compare_footprint_features.py
Out: output/ca_footprint_comparison.md
"""
import importlib.util
from pathlib import Path

import numpy as np
import pandas as pd

HERE = Path(__file__).parent
ROOT = HERE.parents[1]
FEAT_DIR = ROOT / "data/cache/footprint_features"
OUT = HERE / "output/ca_footprint_comparison.md"
FP = ["fp_share_acc_xp", "log_lot_med", "log_house_med", "fp_cov_mean", "fp_share_open300_xp"]

spec = importlib.util.spec_from_file_location("ftm", HERE / "fit_tract_model.py")
m = importlib.util.module_from_spec(spec)
spec.loader.exec_module(m)
BASE = list(m.FEATURES)


def load() -> pd.DataFrame:
    f = pd.concat([pd.read_csv(x, dtype={"tract": str}) for x in sorted(FEAT_DIR.glob("06*.csv"))])
    f["log_lot_med"] = np.log(f.fp_lot_med)
    f["log_house_med"] = np.log(f.fp_house_med)
    p = pd.read_csv(m.PANEL, dtype={"tract": str, "county_fips": str})
    p["adu_sf"] = np.where(p.in_scag_region, p.adu_scag_sf, np.where(p.in_bay_area, p.adu_obi_sf_zoned, np.nan))
    p = m.prepare(p[p.adu_sf.notna() & (p.sf_homes >= m.MIN_HOMES)])
    p = p.merge(f, on="tract", how="inner")
    p = p[p.fp_n_house_xp >= 20]
    return p.dropna(subset=BASE + FP).reset_index(drop=True)


def fit(p: pd.DataFrame, feats: list[str]) -> dict:
    m.FEATURES = feats
    y, off = p.adu_sf.to_numpy(float), np.log(p.sf_homes.to_numpy(float))
    counties = m.county_order(p.county_fips.unique())
    X, mu, sd = m.design(p, counties=counties)
    b = m.poisson(X, y, off)
    se = m.cluster_se(X, y, off, b, p.county_fips.to_numpy()) if len(counties) > 2 else np.full(len(b), np.nan)
    k = len(m.YEARS) + len(feats)
    cty_eff = np.concatenate([[0.0], b[k:]])

    pred = np.zeros(len(p))
    cty = np.array(sorted(p.county_fips.unique()))
    if len(cty) >= 5:  # leave counties out; held-out county gets the training median effect
        np.random.default_rng(0).shuffle(cty)
        for f in np.array_split(cty, 5):
            te = p.county_fips.isin(f).to_numpy()
            ctr = m.county_order(p[~te].county_fips.unique())
            Xtr, a, s = m.design(p[~te], counties=ctr)
            bt = m.poisson(Xtr, y[~te], off[~te])
            Xte, _, _ = m.design(p[te], a, s)
            pred[te] = np.exp(Xte @ bt[:Xte.shape[1]] + m.typical_effect(bt, ctr) + off[te])
        cv = "leave-counties-out"
    else:  # hold out tracts (all their years), keep county effects
        tr = np.asarray(p.tract.unique(), dtype=object)
        np.random.default_rng(0).shuffle(tr)
        for f in np.array_split(tr, 5):
            te = p.tract.isin(f).to_numpy()
            Xtr, a, s = m.design(p[~te], counties=counties)
            bt = m.poisson(Xtr, y[~te], off[~te])
            Xte, _, _ = m.design(p[te], a, s, counties=counties)
            pred[te] = np.exp(Xte @ bt + off[te])
        cv = "tracts held out within county"
    m.FEATURES = BASE
    return {"b": b, "se": se, "k": k, "cty_eff": cty_eff, "pred": pred, "cv": cv, "counties": counties,
            "dev": m.deviance(y, pred), "names": [f"year_{x}" for x in m.YEARS] + feats}


def main():
    p = load()
    y = p.adu_sf.to_numpy(float)
    r0, r1 = fit(p, BASE), fit(p, BASE + FP)
    bands = pd.cut(p.median_value, [0, 400e3, 600e3, 800e3, 1e6, 1.4e6, 1e9],
                   labels=["<400k", "400-600k", "600-800k", "800k-1M", "1-1.4M", ">1.4M"])
    cal = pd.DataFrame({"actual": y, "base": r0["pred"], "fp": r1["pred"]}).groupby(bands, observed=True).sum()

    L = ["# Footprint lot features in the California tract model\n",
         f"Sample: {len(p):,} tract-years, {p.tract.nunique():,} tracts, {p.county_fips.nunique()} counties "
         f"({', '.join(sorted(p.county_fips.unique()))}); {int(y.sum()):,} single-family ADU permits. "
         "Same sample for both specifications.\n",
         f"Footprint features added: {', '.join(FP)}. The _xp features exclude lots holding an ADU permit, because the "
         "2026 footprints include ADUs built in the sample period.\n",
         f"## Held-out fit ({r0['cv']})\n",
         "| Specification | Held-out deviance | County-effect SD |", "|---|---|---|",
         f"| Current (ACS only) | {r0['dev']:,.0f} | {np.std(r0['cty_eff']):.2f} |",
         f"| + footprint features | {r1['dev']:,.0f} | {np.std(r1['cty_eff']):.2f} |", "",
         f"Deviance change: {r1['dev'] / r0['dev'] - 1:+.1%}.\n",
         "## Held-out calibration by median home value (predicted / actual)\n",
         "| Band | Actual | Current | + footprint |", "|---|---|---|---|",
         *[f"| {k} | {r.actual:,.0f} | {r.base / r.actual:.2f} | {r.fp / r.actual:.2f} |" for k, r in cal.iterrows()], "",
         "## Coefficients, augmented model (standardised; log change in rate per 1 SD)\n",
         "| Term | Current | + footprint | SE (+fp) |", "|---|---|---|---|"]
    c0 = dict(zip(r0["names"], r0["b"]))
    for i, n in enumerate(r1["names"][len(m.YEARS):]):
        j = len(m.YEARS) + i
        L.append(f"| {n} | {c0.get(n, float('nan')):.3f} | {r1['b'][j]:.3f} | {r1['se'][j]:.3f} |")
    L += ["", "County effects (log multiple of the reference county):\n", "| County | Current | + footprint |", "|---|---|---|",
          *[f"| {c} | {a:.2f} | {b:.2f} |" for c, a, b in zip(r1["counties"], r0["cty_eff"], r1["cty_eff"])], ""]
    OUT.write_text("\n".join(L) + "\n")
    print("\n".join(L))


if __name__ == "__main__":
    main()
