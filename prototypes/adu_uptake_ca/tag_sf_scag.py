# ARCHIVED / EXPLORATORY: California prototype or optional feature analysis; not a current Illinois estimator and not called as a production stage by scripts/rebuild.sh.
"""Tag California ADU permit events as single-family / multifamily / other using SCAG 2024 existing land use.

Needs data/cache/scag_adu_parcel_land_use.csv (scag_land_use.py). Covers LA, Orange, Riverside, San Bernardino, Ventura
and Imperial counties only. Codes follow SCAG's 2016 legend (spm-dm-documentation-update.readthedocs.io, Table C1).
Writes data/cache/ca_adu_events_scag_tag.csv and prints a validation of the cheap in-table cues against the tag.

Run: .venv/bin/python -I prototypes/adu_uptake_ca/tag_sf_scag.py
"""
import importlib.util
from pathlib import Path

import pandas as pd

HERE = Path(__file__).parent
ROOT = HERE.parents[1]
SCAG = ROOT / "data/cache/scag_adu_parcel_land_use.csv"
OUT = ROOT / "data/cache/ca_adu_events_scag_tag.csv"

SF = {"1110", "1111", "1112", "1113", "1150"}                      # single-family, incl. rural residential
MF = {"1120", "1121", "1122", "1123", "1124", "1125"}              # duplex through high-rise
OTHER_RES = {"1100", "1130", "1131", "1132", "1140", "1610", "1620"}  # generic, mobile home, mixed: ambiguous


def lu_class(code: str) -> str:
    if code in SF:
        return "single_family"
    if code in MF:
        return "multifamily"
    if code in OTHER_RES:
        return "ambiguous_residential"
    return "non_residential_or_other"


def load_events() -> pd.DataFrame:
    spec = importlib.util.spec_from_file_location("panel", HERE / "build_tract_panel.py")
    m = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(m)
    e = m.events()
    e["apn_norm"] = e.APN.fillna("").str.replace(r"\D", "", regex=True)
    return e


def main():
    e = load_events()
    s = pd.read_csv(SCAG, dtype=str)
    s["class"] = s.LU24.map(lu_class)
    # APNs with several polygons: prefer a residential class, then the first
    rank = {"single_family": 0, "multifamily": 1, "ambiguous_residential": 2, "non_residential_or_other": 3}
    s["r"] = s["class"].map(rank)
    s = s.sort_values("r").drop_duplicates(["county", "apn"])[["county", "apn", "LU24", "class"]]
    e = e.merge(s, left_on=["CNTY_NAME", "apn_norm"], right_on=["county", "apn"], how="left")
    scag_cty = {"Los Angeles", "Orange", "Riverside", "San Bernardino", "Ventura", "Imperial"}
    e["in_scag_region"] = e.CNTY_NAME.isin(scag_cty)
    e["land_use_class"] = e["class"].where(e["class"].notna(), None)
    e.loc[e.in_scag_region & e["class"].isna(), "land_use_class"] = "no_match"
    e.drop(columns=["county", "apn", "class"]).to_csv(OUT, index=False)

    r = e[e.in_scag_region]
    print(f"events in SCAG counties: {len(r):,} ({len(r) / len(e):.1%} of all)")
    print(r.land_use_class.value_counts(normalize=True).round(3).to_dict())
    print("by year, share single_family / multifamily / ambiguous / no_match:")
    print(r.groupby("year").land_use_class.value_counts(normalize=True).unstack().round(3)[
              ["single_family", "multifamily", "ambiguous_residential", "non_residential_or_other", "no_match"]].to_string())
    m = r[r.land_use_class.isin(["single_family", "multifamily"])].copy()
    print("\nValidation of cues on events with a clear SF/MF tag (n=%s)" % f"{len(m):,}")
    m["is_sf"] = m.land_use_class == "single_family"
    for name, cond in [("parcel has <=2 ADU events (old proxy)", m.sf_proxy), ("permit units <= 2", m.units <= 2),
                       ("permit year 2018-19", m.year <= 2019), ("permit year 2021+", m.year >= 2021)]:
        print(f"  {name}: share SF when true {m.is_sf[cond].mean():.3f}, when false {m.is_sf[~cond].mean():.3f} "
              f"(true for {cond.mean():.1%} of events)")
    print("  overall SF share:", round(m.is_sf.mean(), 3))


if __name__ == "__main__":
    main()
