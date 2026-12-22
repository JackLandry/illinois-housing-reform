# ARCHIVED / EXPLORATORY: California prototype or optional feature analysis; not a current Illinois estimator and not called as a production stage by scripts/rebuild.sh.
"""California ADU uptake from HCD APR Table A2, as a calibration source for the Illinois ADU model.

Uptake = ADU building permits issued in a year / single-family homes (ACS 2020-24 B25024, 1-unit detached + attached),
by county, grouped into quartiles of median home value (B25077). Reporting starts with the 2018 APR year, so the
pre-2018 ramp is not visible here.

Run:  .venv/bin/python prototypes/adu_uptake_ca/uptake_ca.py
Needs: data/raw/hcd_apr/tablea2.csv (HCD APR Table A2), data/raw/acs/acs5_2024_table_based/5YRData.zip
"""
import zipfile
from pathlib import Path

import numpy as np
import pandas as pd

ROOT = Path(__file__).resolve().parents[2]
CLEAN = Path(__file__).parent / "output/apr_adu_clean.csv"  # from clean_apr_adu.R
ACS_ZIP = ROOT / "data/raw/acs/acs5_2024_table_based/5YRData.zip"
OUT = Path(__file__).parent / "output"
YEARS = range(2018, 2026)

CA_COUNTIES = ("Alameda|Alpine|Amador|Butte|Calaveras|Colusa|Contra Costa|Del Norte|El Dorado|Fresno|Glenn|Humboldt|"
               "Imperial|Inyo|Kern|Kings|Lake|Lassen|Los Angeles|Madera|Marin|Mariposa|Mendocino|Merced|Modoc|Mono|"
               "Monterey|Napa|Nevada|Orange|Placer|Plumas|Riverside|Sacramento|San Benito|San Bernardino|San Diego|"
               "San Francisco|San Joaquin|San Luis Obispo|San Mateo|Santa Barbara|Santa Clara|Santa Cruz|Shasta|Sierra|"
               "Siskiyou|Solano|Sonoma|Stanislaus|Sutter|Tehama|Trinity|Tulare|Tuolumne|Ventura|Yolo|Yuba").split("|")
FIPS_TO_COUNTY = {f"{2 * i + 1:03d}": n for i, n in enumerate(CA_COUNTIES)}  # CA county FIPS are odd, alphabetical


def adu_permits() -> pd.DataFrame:
    """One row per ADU permit event, with units permitted and calendar year of permit issue."""
    # Cleaned and deduplicated by clean_apr_adu.R (a project repeats across APR reporting years; placeholder APNs
    # are handled there). Run: Rscript prototypes/adu_uptake_ca/clean_apr_adu.R
    d = pd.read_csv(CLEAN, low_memory=False)
    d["units"] = d.bp_units.clip(lower=1)
    d["year"] = d.bp_year
    d["county"] = d.county.str.title().str.replace("Saint", "St")
    return d[d.year.isin(YEARS)]


def acs_county() -> pd.DataFrame:
    def read(table, cols):
        with zipfile.ZipFile(ACS_ZIP) as z, z.open(
                f"data/prt01/prod/sumfile_new/output/2024/5YRData/acsdt5y2024-{table}.dat") as f:
            r = pd.read_csv(f, sep="|", dtype={"GEO_ID": str}, usecols=["GEO_ID"] + cols)
        r = r[r.GEO_ID.str.startswith("1400000US06")]
        r.index = r.pop("GEO_ID").str[-11:]
        return r.mask(r < 0)

    t = pd.DataFrame({"sf": read("b25024", ["B25024_E002", "B25024_E003"]).sum(axis=1),
                      "val": read("b25077", ["B25077_E001"]).B25077_E001})
    t["county"] = t.index.str[2:5].map(FIPS_TO_COUNTY)
    w = t.sf.clip(lower=1)
    return t.groupby("county").apply(lambda x: pd.Series({
        "sf_homes": x.sf.sum(), "median_value": np.average(x.val.fillna(x.val.median()), weights=w[x.index])}))


def main():
    a = adu_permits()
    c = acs_county().join(a.groupby(["county", "year"]).units.sum().unstack().fillna(0), how="inner")
    assert len(c) == 58, len(c)
    c["value_quartile"] = pd.qcut(c.median_value, 4, labels=["Q1 low", "Q2", "Q3", "Q4 high"])

    def rates(x):
        return pd.Series({"counties": len(x), "sf_homes": x.sf_homes.sum(), "median_value": x.median_value.median(),
                          **{str(y): 100 * x[y].sum() / x.sf_homes.sum() for y in YEARS}})

    by_q = c.groupby("value_quartile", observed=True).apply(rates)
    state = rates(c).rename("All CA").to_frame().T
    out = pd.concat([by_q, state])
    out.round(3).to_csv(OUT / "ca_adu_uptake_pct_of_sf_homes.csv")
    c.drop(columns="value_quartile").round(1).to_csv(OUT / "ca_county_adu_permits.csv")
    print("ADU permits per 100 single-family homes (percent) by county home-value quartile\n")
    print(out.round(3).to_string())
    ramp = out[[str(y) for y in YEARS]].div(out["2025"], axis=0)
    print("\nRamp: share of 2025 rate\n"); print(ramp.round(2).to_string())


if __name__ == "__main__":
    main()
