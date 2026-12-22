# ARCHIVED / EXPLORATORY: California prototype or optional feature analysis; not a current Illinois estimator and not called as a production stage by scripts/rebuild.sh.
"""Municipality fixed- and random-effects versions of the California tract ADU model, compared with the county-effects model.

Same sample, outcome, exposure and covariates as fit_tract_model.py, restricted to tracts that can be assigned a
jurisdiction. A tract's jurisdiction is the HCD JURIS_NAME on most of its ADU permits (the modal one covers 96% of
permits). Tracts with no permit in any year (about 200 tracts in the sample, roughly 4% of homes) cannot be assigned and are dropped from all three
models here, so the comparison is like for like (and rates are slightly high versus fit_tract_model.py).

Models (Poisson, offset log single-family homes, year effects, standardised covariates):
  county FE   county effects (the model in fit_tract_model.py), refit on this sample
  muni FE     one dummy per jurisdiction; jurisdictions with zero single-family permits in all years are dropped
  muni RE     jurisdiction effects u_j ~ N(0, sigma^2), sigma chosen by maximising the Laplace-approximate marginal likelihood

Applying to a state with no California jurisdiction: add a "typical" effect to every tract. Two choices are shown:
  median   the median jurisdiction (FE: median effect; RE: u = 0)
  mean     the expected multiplier E[exp(u)] (FE: mean of exp(effect); RE: exp(sigma^2 / 2)); this is the right one for a
           statewide TOTAL when places differ, and is larger than the median.

Run: .venv/bin/python -I prototypes/adu_uptake_ca/fit_municipal_models.py   (after apply_il.py has written il_tract_covariates.csv)
Out: output/ca_municipal_models.md
"""
from pathlib import Path

import numpy as np
import pandas as pd

import fit_tract_model as F

HERE = Path(__file__).parent
ROOT = HERE.parents[1]
ROWS = ROOT / "data/cache/hcd_adu_rows_geo.csv"
IL_COV = ROOT / "prototypes/adu_uptake_il/output/il_tract_covariates.csv"
NY, NF = len(F.YEARS), len(F.FEATURES)


def tract_jurisdiction() -> pd.Series:
    h = pd.read_csv(ROWS, usecols=["JURIS_NAME", "tract_geoid", "bg_geoid"], dtype=str)
    h["tract"] = h.bg_geoid.str[:11].fillna(h.tract_geoid)
    h = h.dropna(subset=["tract", "JURIS_NAME"])
    return h.groupby(["tract", "JURIS_NAME"]).size().reset_index(name="n").sort_values("n", ascending=False) \
        .drop_duplicates("tract").set_index("tract").JURIS_NAME


def base_matrix(d, mu=None, sd=None):
    X, mu, sd = F.design(d, mu, sd, counties=("x",))  # no county columns
    return X, mu, sd


def pirls(X, y, off, pen, b=None, it=100):
    """Poisson penalised IRLS. pen = per-coefficient ridge (0 for unpenalised)."""
    if b is None:
        b = np.zeros(X.shape[1])
        b[:NY] = np.log(y.sum() / np.exp(off).sum())
    for _ in range(it):
        eta = X @ b + off
        mu = np.exp(np.clip(eta, -30, 20))
        z = eta - off + (y - mu) / mu
        A = X.T @ (X * mu[:, None]) + np.diag(pen + 1e-8)
        bn = np.linalg.solve(A, X.T @ (mu * z))
        done = np.abs(bn - b).max() < 1e-8
        b = bn
        if done:
            break
    eta = X @ b + off
    mu = np.exp(np.clip(eta, -30, 20))
    return b, mu, X.T @ (X * mu[:, None]) + np.diag(pen + 1e-8)


def group_dummies(g, levels):
    return (g[:, None] == np.array(levels)[None, :]).astype(float)


def fit_fe(d, group, ref_level):
    """Fixed effects for every group in `group` except ref_level (dropped groups with no permits first)."""
    y, off = d.adu_sf.to_numpy(float), np.log(d.sf_homes.to_numpy(float))
    X0, mu, sd = base_matrix(d)
    lv = [ref_level] + [l for l in sorted(d[group].unique()) if l != ref_level]
    G = group_dummies(d[group].to_numpy(), lv[1:])
    b, _, _ = pirls(np.hstack([X0, G]), y, off, np.zeros(X0.shape[1] + G.shape[1]))
    return b, lv, mu, sd


def fit_re(d, group, sigmas):
    """Random intercepts by group; returns fit at the sigma that maximises the Laplace marginal likelihood."""
    y, off = d.adu_sf.to_numpy(float), np.log(d.sf_homes.to_numpy(float))
    X0, mu, sd = base_matrix(d)
    lv = sorted(d[group].unique())
    G = group_dummies(d[group].to_numpy(), lv)
    X = np.hstack([X0, G])
    best, rows = None, []
    b = None
    for s in sigmas:
        pen = np.concatenate([np.zeros(X0.shape[1]), np.full(len(lv), 1 / s**2)])
        b, m, H = pirls(X, y, off, pen, b)
        u = b[X0.shape[1]:]
        ll = np.sum(y * (X @ b + off) - m)  # dropping the constant -sum(log y!)
        marg = ll - 0.5 * np.sum(u**2) / s**2 - len(lv) * np.log(s) - 0.5 * np.linalg.slogdet(H)[1]
        rows.append((s, marg))
        if best is None or marg > best[0]:
            best = (marg, s, b.copy())
    return best[2], lv, mu, sd, best[1], pd.DataFrame(rows, columns=["sigma", "laplace_loglik"])


def predict_rate(d_or_cov, b, mu, sd, year, log_mult):
    Z = (d_or_cov[F.FEATURES].to_numpy(float) - mu) / sd
    return np.exp(b[F.YEARS.index(year)] + Z @ b[NY:NY + NF] + log_mult)


def main():
    p = pd.read_csv(F.PANEL, dtype={"tract": str, "county_fips": str})
    p["adu_sf"] = np.where(p.in_scag_region, p.adu_scag_sf, np.where(p.in_bay_area, p.adu_obi_sf_zoned, np.nan))
    p = F.prepare(p[p.adu_sf.notna() & (p.sf_homes >= F.MIN_HOMES)]).dropna(subset=F.FEATURES)
    p["juris"] = p.tract.map(tract_jurisdiction())
    n_all = len(p)
    p = p.dropna(subset=["juris"]).reset_index(drop=True)
    tot = p.groupby("juris").adu_sf.sum()
    zero = tot[tot == 0].index
    n_juris = p.juris.nunique()
    print(f"sample {len(p):,} tract-years (dropped {n_all - len(p):,} unassignable), {n_juris} jurisdictions, {len(zero)} with zero SF permits")
    il = pd.read_csv(IL_COV, dtype={"GEO_ID": str})
    sigmas = np.round(np.arange(0.2, 2.01, 0.1), 2)

    def run(d):
        """Fit all three models on d; return dict of (predictor-fn inputs, effects, typical multipliers)."""
        out = {}
        # county FE
        counties = F.county_order(d.county_fips.unique())
        d = d.copy()
        yv, off = d.adu_sf.to_numpy(float), np.log(d.sf_homes.to_numpy(float))
        X, mu, sd = F.design(d, counties=counties)
        b = F.poisson(X, yv, off)
        ce = np.concatenate([[0.0], b[NY + NF:]])
        out["county FE"] = dict(b=b, mu=mu, sd=sd, med=float(np.median(ce)), mean=float(np.log(np.mean(np.exp(ce)))),
                                effects=ce, n_groups=len(counties))
        # muni FE
        dd = d[~d.juris.isin(d.groupby("juris").adu_sf.sum().loc[lambda s: s == 0].index)]
        big = dd.groupby("juris").sf_homes.sum().idxmax()
        bf, lv, muf, sdf = fit_fe(dd, "juris", big)
        fe = np.concatenate([[0.0], bf[NY + NF:]])
        out["municipality FE"] = dict(b=bf, mu=muf, sd=sdf, med=float(np.median(fe)), mean=float(np.log(np.mean(np.exp(fe)))),
                                      effects=fe, n_groups=len(lv))
        # muni RE (all jurisdictions, including those with zero permits: shrunk toward the mean)
        br, lvr, mur, sdr, s_hat, grid = fit_re(d, "juris", sigmas)
        u = br[NY + NF:]
        out["municipality RE"] = dict(b=br, mu=mur, sd=sdr, med=0.0, mean=float(s_hat**2 / 2), effects=u,
                                      n_groups=len(lvr), sigma=s_hat, grid=grid)
        return out

    full = run(p)

    # leave-counties-out cross-validation with the median and the mean multiplier
    cty = np.array(sorted(p.county_fips.unique()))
    np.random.default_rng(0).shuffle(cty)
    names = list(full)
    cv = {n: {"med": np.zeros(len(p)), "mean": np.zeros(len(p))} for n in names}
    for f in np.array_split(cty, 5):
        te = p.county_fips.isin(f).to_numpy()
        res = run(p[~te].reset_index(drop=True))
        for n in names:
            r = res[n]
            Z = (p[te][F.FEATURES].to_numpy(float) - r["mu"]) / r["sd"]
            yr = (p[te].year.to_numpy()[:, None] == np.array(F.YEARS)[None, :]).astype(float)
            base = yr @ r["b"][:NY] + Z @ r["b"][NY:NY + NF] + np.log(p[te].sf_homes.to_numpy(float))
            cv[n]["med"][te] = np.exp(base + r["med"])
            cv[n]["mean"][te] = np.exp(base + r["mean"])
    y = p.adu_sf.to_numpy(float)
    rows = []
    for n in names:
        for k, lab in (("med", "median"), ("mean", "mean")):
            rows.append({"model": n, "typical effect": lab, "held-out deviance": F.deviance(y, cv[n][k]),
                         "predicted / actual total": cv[n][k].sum() / y.sum()})
    cvt = pd.DataFrame(rows)

    # Illinois (covariates already clipped to California's range by apply_il.py)
    il_rows = []
    for n, r in full.items():
        for lab, key in (("median", "med"), ("mean", "mean")):
            g = {yr: float((predict_rate(il, r["b"], r["mu"], r["sd"], yr, r[key]) * il.sf_homes).sum()) for yr in (2021, 2025)}
            il_rows.append({"model": n, "typical effect": lab, "multiplier vs. reference": float(np.exp(r[key])),
                            "mid (CA 2021)": g[2021], "full (CA 2025)": g[2025]})
    ilt = pd.DataFrame(il_rows)

    coef = pd.DataFrame({n: pd.Series(full[n]["b"][NY:NY + NF], index=F.FEATURES) for n in names})
    yrs = pd.DataFrame({n: pd.Series(full[n]["b"][:NY], index=F.YEARS) for n in names})
    spread = pd.DataFrame({n: {"groups": full[n]["n_groups"], "SD of effects": float(np.std(full[n]["effects"])),
                               "10th pct multiplier": float(np.exp(np.percentile(full[n]["effects"], 10))),
                               "90th pct multiplier": float(np.exp(np.percentile(full[n]["effects"], 90)))} for n in names}).T
    re = full["municipality RE"]

    def table(df, fmt):
        cols = list(df.columns)
        L = ["| | " + " | ".join(cols) + " |", "|---|" + "---|" * len(cols)]
        for i, r in df.iterrows():
            L.append(f"| {i} | " + " | ".join(fmt(c, r[c]) for c in cols) + " |")
        return L

    f2 = lambda c, v: f"{v:.2f}" if isinstance(v, (float, np.floating)) else str(v)
    L = ["# California ADU model: county vs municipality fixed vs random effects\n",
         f"Sample: {len(p):,} tract-years, {p.tract.nunique():,} tracts, {n_juris} jurisdictions "
         f"({n_all - len(p):,} tract-years dropped because the tract has no permit to assign a jurisdiction; "
         f"{len(zero)} jurisdictions have zero single-family permits and are dropped from the FE model only). "
         "Poisson, offset log single-family homes, standardised covariates.\n",
         "## Covariate coefficients (log change per 1 SD)\n"] + table(coef, f2) + \
        ["", "## Year effects (log rate for a tract at the covariate means in the reference group)\n",
         "Not comparable across models: the reference group differs (LA for county FE, the largest jurisdiction for municipality FE, the median jurisdiction for RE).\n"] + \
        table(yrs, f2) + ["", "## Spread of group effects\n"] + table(spread, f2) + \
        ["", f"Random-effects sigma = {re['sigma']:.2f} (a jurisdiction one SD up is x{np.exp(re['sigma']):.1f}); "
             f"mean multiplier exp(sigma^2/2) = {np.exp(re['sigma'] ** 2 / 2):.2f} against the median jurisdiction.\n",
         "## Held-out counties (5 folds): predicting counties with no effect of their own\n"] + \
        table(cvt.set_index("model"), lambda c, v: f"{v:,.0f}" if c == "held-out deviance" else f"{v:.2f}" if isinstance(v, float) else str(v)) + \
        ["", "## Illinois: gross mature permits per year, all tracts, before the legal-places adjustment\n"] + \
        table(ilt.set_index("model"), lambda c, v: f"{v:,.0f}" if c in ("mid (CA 2021)", "full (CA 2025)") else f"{v:.2f}" if isinstance(v, float) else str(v)) + [""]
    (HERE / "output/ca_municipal_models.md").write_text("\n".join(L) + "\n")
    print("\n".join(L))


if __name__ == "__main__":
    main()
