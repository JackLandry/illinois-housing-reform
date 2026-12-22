# ARCHIVED / EXPLORATORY: California prototype or optional feature analysis; not a current Illinois estimator and not called as a production stage by scripts/rebuild.sh.
"""Attach 2020 census tract (and, if a block-group file is present, block group) to HCD APR Table A2 ADU rows by lat/long.

Reads data/raw/hcd_apr/tablea2.csv (ADU rows with coordinates) and the Census cartographic tract file already in
data/raw/tiger. Writes data/cache/hcd_adu_rows_geo.csv (not committed). Rows with no coordinates or no polygon match get
blank GEOIDs; geocode match quality (SCORE) is kept so callers can filter.

Run:  .venv/bin/python prototypes/adu_uptake_ca/add_tracts.py [--bg path/to/bg_shapefile.zip]
"""
import argparse
from pathlib import Path

import geopandas as gpd
import pandas as pd

ROOT = Path(__file__).resolve().parents[2]
A2 = ROOT / "data/raw/hcd_apr/tablea2.csv"
TRACTS = ROOT / "data/raw/tiger/cb_2024_us_tract_500k.zip"
OUT = ROOT / "data/cache/hcd_adu_rows_geo.csv"
KEEP = ["JURIS_NAME", "CNTY_NAME", "YEAR", "APN", "STREET_ADDRESS", "JURS_TRACKING_ID", "TENURE", "NO_BUILDING_PERMITS",
        "BP_ISSUE_DT1", "CO_ISSUE_DT1", "NOTES", "LATITUDE", "LONGITUDE", "SCORE"]


def join(pts: gpd.GeoDataFrame, polys_path: Path, col: str) -> pd.Series:
    polys = gpd.read_file(polys_path, where="STATEFP='06'")[["GEOID", "geometry"]].to_crs(4326)  # columns= with where= returns 0 rows
    j = gpd.sjoin(pts, polys, how="left", predicate="within")
    j = j[~j.index.duplicated(keep="first")]  # a point on a shared edge can match two polygons
    return j["GEOID"].rename(col)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--bg", type=Path, help="Census block-group shapefile zip for California")
    args = ap.parse_args()
    d = pd.read_csv(A2, usecols=KEEP + ["UNIT_CAT"], low_memory=False)
    d = d[d.UNIT_CAT == "ADU"].drop(columns="UNIT_CAT").reset_index(drop=True)
    xy = d[["LATITUDE", "LONGITUDE"]].apply(pd.to_numeric, errors="coerce")
    has = xy.notna().all(axis=1) & xy.LATITUDE.between(32, 43) & xy.LONGITUDE.between(-125, -114)
    pts = gpd.GeoDataFrame(d[has].copy(), geometry=gpd.points_from_xy(xy.LONGITUDE[has], xy.LATITUDE[has]), crs=4326)
    d["tract_geoid"] = join(pts, TRACTS, "tract_geoid")
    if args.bg:
        d["bg_geoid"] = join(pts, args.bg, "bg_geoid")
    OUT.parent.mkdir(parents=True, exist_ok=True)
    d.to_csv(OUT, index=False)
    print(f"{len(d):,} ADU rows; with usable coordinates {has.sum():,}; tract matched {d.tract_geoid.notna().sum():,}"
          + (f"; block group matched {d.bg_geoid.notna().sum():,}" if args.bg else ""))
    print(f"wrote {OUT}")


if __name__ == "__main__":
    main()
