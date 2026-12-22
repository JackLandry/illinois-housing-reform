"""Build a California tract-year panel of ADU building permits with ACS covariates, for tract-level modeling.

Inputs:  data/cache/hcd_adu_rows_geo.csv (from add_tracts.py --bg), ACS 2020-24 5-year tables, cb_2024 tract file.
Output:  data/cache/ca_tract_adu_panel.csv (one row per tract and permit year 2018-2025; not committed)
         prototypes/adu_uptake_ca/output/ca_tract_panel_dictionary.md

Counting rules
  event       one ADU building permit: unique (jurisdiction, APN, address, permit date, units), the rule in clean_apr_adu.R.
              Rows repeat across APR reporting years. The earlier rule used tracking ID, which is blank for 5% of rows (those
              were never deduplicated) and can change between years.
  adu_all     events per tract-year.
  adu_sf_proxy  events on parcels with at most 2 ADU events in the whole file (one ADU plus a junior ADU). This is a
              WEAK single-family filter: Table A2 has no parcel land use, and a multifamily parcel adding one ADU passes.
              Pre-2020 years are the cleaner single-family subset, because multifamily ADUs were not broadly allowed
              until the 2020 laws.
Exposure: sf_homes (ACS B25024 detached + attached), a single 2020-24 snapshot applied to every year.

Run: .venv/bin/python -I prototypes/adu_uptake_ca/build_tract_panel.py
"""
import zipfile
from pathlib import Path

import geopandas as gpd
import numpy as np
import pandas as pd

ROOT = Path(__file__).resolve().parents[2]
ROWS = ROOT / "data/cache/hcd_adu_rows_geo.csv"
ACS_ZIP = ROOT / "data/raw/acs/acs5_2024_table_based/5YRData.zip"
TRACTS = ROOT / "data/raw/tiger/cb_2024_us_tract_500k.zip"
OUT = ROOT / "data/cache/ca_tract_adu_panel.csv"
TAGS = ROOT / "data/cache/ca_adu_events_scag_tag.csv"  # from tag_sf_scag.py (optional)
OBI_TAGS = ROOT / "data/cache/ca_adu_events_obi_tag.csv"  # from tag_sf_obi.py (optional)
BAY_COUNTIES = ["06001", "06013", "06041", "06055", "06075", "06081", "06085", "06095", "06097"]
SCAG_COUNTIES = ["06037", "06059", "06065", "06071", "06111", "06025"]  # LA, Orange, Riverside, San Bernardino, Ventura, Imperial
DOC = Path(__file__).parent / "output/ca_tract_panel_dictionary.md"
YEARS = range(2018, 2026)
PLACEHOLDER_APN = r"PEND|^N/?A$|NONE|NULL|UNKNOWN|TBD|VARIOUS|MULTIPLE|AVAILABLE|^\*+$"


def events() -> pd.DataFrame:
    d = pd.read_csv(ROWS, dtype={"tract_geoid": str, "bg_geoid": str}, low_memory=False)
    d["bp"] = pd.to_datetime(d.BP_ISSUE_DT1, errors="coerce")
    d = d[d.bp.notna()].copy()
    d["tract"] = d.bg_geoid.str[:11].fillna(d.tract_geoid)  # block-group parent is the exact 2020 tract
    # Same permit rule as clean_apr_adu.R: jurisdiction, normalised APN, normalised address, issue date, units. Rows repeat
    # across APR reporting years; the latest year's copy is kept. Placeholder APNs ("N/A", "Pending", "0") are treated as
    # missing so they cannot merge unrelated permits; a row with neither APN nor address falls back to the tracking ID.
    d["tid"] = d.JURS_TRACKING_ID.fillna(pd.Series("row" + d.index.astype(str), index=d.index))  # kept for the tag scripts
    d["units"] = pd.to_numeric(d.NO_BUILDING_PERMITS, errors="coerce").fillna(1).clip(lower=1)
    d["juris_k"] = d.JURIS_NAME.str.upper().str.split().str.join(" ")
    apn = d.APN.str.upper().str.replace(r"[^A-Z0-9]", "", regex=True)
    bad = apn.isna() | (apn.str.count(r"[0-9]") < 5) | apn.str.contains(PLACEHOLDER_APN, regex=True, na=False)
    d["apn_k"] = apn.mask(bad)
    addr = d.STREET_ADDRESS.str.upper().str.replace(r"[.,#]", "", regex=True).str.split().str.join(" ")
    d["addr_k"] = addr.mask(addr.isin(["", "NA", "N/A", "NONE", "UNKNOWN"]))
    d["perm_k"] = d.JURS_TRACKING_ID.str.upper().str.strip().where(d.apn_k.isna() & d.addr_k.isna())
    e = d.sort_values("YEAR", ascending=False).drop_duplicates(
        ["juris_k", "apn_k", "addr_k", "perm_k", "bp", "units"], keep="first").copy()
    e["year"] = e.bp.dt.year
    e["parcel_events"] = e.groupby(["JURIS_NAME", "APN"]).APN.transform("size")
    e["sf_proxy"] = e.parcel_events <= 2
    return e[e.year.isin(YEARS) & e.tract.notna()]


def acs(table: str, cols: list[str], state: str = "06", level: str = "140") -> pd.DataFrame:
    with zipfile.ZipFile(ACS_ZIP) as z, z.open(
            f"data/prt01/prod/sumfile_new/output/2024/5YRData/acsdt5y2024-{table}.dat") as f:
        r = pd.read_csv(f, sep="|", dtype={"GEO_ID": str}, usecols=["GEO_ID"] + cols)
    r = r[r.GEO_ID.str.startswith(f"{level}0000US{state}")]
    r.index = r.pop("GEO_ID").str[-11:] if level == "140" else r.pop("GEO_ID").str[-7:]  # tract GEOID or state+place FIPS
    return r.mask(r < 0)


def covariates(state: str = "06", level: str = "140") -> pd.DataFrame:
    """ACS 2020-24 covariates for any state (2-digit FIPS), for tracts (level "140") or places ("160", no density).
    Used for California and for Illinois ("17")."""
    def a(table, cols):
        return acs(table, cols, state, level)
    b24 = a("b25024", [f"B25024_E{i:03d}" for i in range(1, 11)])
    tot = b24.B25024_E001
    c = pd.DataFrame({"sf_homes": b24.B25024_E002 + b24.B25024_E003, "housing_units": tot,
                      "share_sf_detached": b24.B25024_E002 / tot,
                      "share_5plus": b24[[f"B25024_E{i:03d}" for i in (6, 7, 8, 9)]].sum(axis=1) / tot})
    c["median_value"] = a("b25077", ["B25077_E001"]).B25077_E001
    c["median_income"] = a("b19013", ["B19013_E001"]).B19013_E001
    c["median_rent"] = a("b25064", ["B25064_E001"]).B25064_E001
    c["median_yr_built"] = a("b25035", ["B25035_E001"]).B25035_E001
    o = a("b25003", ["B25003_E001", "B25003_E002"])
    c["owner_share"] = o.B25003_E002 / o.B25003_E001
    v = a("b25044", ["B25044_E001", "B25044_E003", "B25044_E010"])
    c["share_no_vehicle"] = (v.B25044_E003 + v.B25044_E010) / v.B25044_E001
    r = a("b03002", [f"B03002_E{i:03d}" for i in (1, 3, 4, 6, 12)])
    for name, col in [("share_white_nh", 3), ("share_black_nh", 4), ("share_asian_nh", 6), ("share_hispanic", 12)]:
        c[name] = r[f"B03002_E{col:03d}"] / r.B03002_E001
    ed = a("b15003", [f"B15003_E{i:03d}" for i in (1, 22, 23, 24, 25)])
    c["share_ba_plus"] = ed[[f"B15003_E{i:03d}" for i in (22, 23, 24, 25)]].sum(axis=1) / ed.B15003_E001
    c["population"] = a("b01003", ["B01003_E001"]).B01003_E001
    if level != "140":
        return c
    t = gpd.read_file(TRACTS, where=f"STATEFP='{state}'")[["GEOID", "ALAND"]].set_index("GEOID")
    c["pop_per_sq_km"] = c.population / (t.ALAND.reindex(c.index) / 1e6)
    c["county_fips"] = c.index.str[:5]
    return c


def main():
    e = events()
    cov = covariates()
    g = e.groupby(["tract", "year"])
    cnt = pd.DataFrame({"adu_all": g.size(), "adu_all_units": g.units.sum(),
                        "adu_sf_proxy": e[e.sf_proxy].groupby(["tract", "year"]).size()}).fillna(0)
    idx = pd.MultiIndex.from_product([cov.index, YEARS], names=["tract", "year"])
    panel = cnt.reindex(idx, fill_value=0).reset_index().merge(cov, left_on="tract", right_index=True, how="left")
    panel = panel[panel.sf_homes > 0]
    if TAGS.exists():  # SCAG land-use tags: counts by class, set only for tracts in SCAG's six counties
        t = pd.read_csv(TAGS, usecols=["tract", "year", "land_use_class"], dtype={"tract": str})
        t = t[t.land_use_class.notna()]
        c = t.groupby(["tract", "year", "land_use_class"]).size().unstack(fill_value=0)
        c = c.rename(columns={"single_family": "adu_scag_sf", "multifamily": "adu_scag_mf",
                              "ambiguous_residential": "adu_scag_ambiguous",
                              "non_residential_or_other": "adu_scag_nonres", "no_match": "adu_scag_nomatch"})
        panel = panel.merge(c.reset_index(), on=["tract", "year"], how="left")
        cols = [x for x in panel.columns if x.startswith("adu_scag_")]
        inside = panel.county_fips.isin(SCAG_COUNTIES)
        panel.loc[inside, cols] = panel.loc[inside, cols].fillna(0)
        panel.loc[~inside, cols] = np.nan
        panel["in_scag_region"] = inside
    if OBI_TAGS.exists():  # OBI 2020 zoning classes for the nine Bay Area counties
        t = pd.read_csv(OBI_TAGS, usecols=["tract", "year", "zoning_class"], dtype={"tract": str})
        c = t.groupby(["tract", "year", "zoning_class"]).size().unstack(fill_value=0)
        c = c.rename(columns={k: f"adu_obi_{k}" for k in c.columns})
        panel = panel.merge(c.reset_index(), on=["tract", "year"], how="left")
        cols = [x for x in panel.columns if x.startswith("adu_obi_")]
        inside = panel.county_fips.isin(BAY_COUNTIES)
        panel.loc[inside, cols] = panel.loc[inside, cols].fillna(0)
        panel.loc[~inside, cols] = np.nan
        panel["in_bay_area"] = inside
    OUT.parent.mkdir(parents=True, exist_ok=True)
    panel.to_csv(OUT, index=False)
    unmatched = len(e[~e.tract.isin(cov.index)])
    print(f"events {len(e):,} (tract not in ACS file: {unmatched}); panel rows {len(panel):,}, tracts {panel.tract.nunique():,}")
    by_y = panel.groupby("year")[["adu_all", "adu_sf_proxy"]].sum().astype(int)
    print(by_y.T.to_string())
    print("tracts with zero ADUs in all years:", int((panel.groupby("tract").adu_all.sum() == 0).sum()))
    DOC.write_text("# CA tract-year ADU panel: variables\n\n`data/cache/ca_tract_adu_panel.csv` (rebuild with build_tract_panel.py)\n\n"
                   "| Variable | Meaning |\n|---|---|\n"
                   "| tract, year | 2020 census tract GEOID; ADU building-permit year |\n"
                   "| adu_all | ADU permit events (see counting rules in the script header) |\n"
                   "| adu_all_units | units on those events |\n"
                   "| adu_sf_proxy | events on parcels with at most 2 ADU events in the file (weak single-family proxy) |\n"
                   "| sf_homes | single-family homes, detached + attached (ACS B25024); use as the exposure |\n"
                   "| housing_units, share_sf_detached, share_5plus | stock mix (B25024) |\n"
                   "| median_value, median_income, median_rent, median_yr_built | ACS B25077, B19013, B25064, B25035 |\n"
                   "| owner_share, share_no_vehicle | B25003, B25044 |\n"
                   "| share_white_nh, share_black_nh, share_asian_nh, share_hispanic | B03002 |\n"
                   "| share_ba_plus | adults 25+ with a bachelor's degree or more (B15003) |\n"
                   "| population, pop_per_sq_km | B01003 and TIGER land area |\n"
                   "| county_fips | for county fixed effects or clustered errors |\n"
                   "| in_scag_region | tract is in LA, Orange, Riverside, San Bernardino, Ventura or Imperial county |\n"
                   "| adu_scag_sf, adu_scag_mf | ADU events on parcels SCAG 2024 classes single-family (1110-1113, 1150) or multifamily (1120-1125); blank outside the region |\n"
                   "| in_bay_area | tract is in one of the nine Bay Area counties |\n"
                   "| adu_obi_sf_zoned, adu_obi_mf_zoned | ADU events whose parcel Othering & Belonging Institute (2020) zones single-family (including two-family detached) or multi-family; ZONING, not use; blank outside the Bay Area |\n"
                   "| adu_obi_nonres_zoned, adu_obi_nondevelopable, adu_obi_no_match | non-residential, non-developable, and no polygon within 40 m (the rest sum to adu_all in the region) |\n"
                   "| adu_scag_ambiguous, adu_scag_nonres, adu_scag_nomatch | residential-ambiguous, non-residential, and unmatched parcels; the five adu_scag_ columns sum to adu_all inside the region |\n")


if __name__ == "__main__":
    main()
