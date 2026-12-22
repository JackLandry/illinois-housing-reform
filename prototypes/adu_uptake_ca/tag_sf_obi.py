# ARCHIVED / EXPLORATORY: California prototype or optional feature analysis; not a current Illinois estimator and not called as a production stage by scripts/rebuild.sh.
"""Tag Bay Area ADU permit events by residential zoning using the Othering & Belonging Institute (OBI) 2020 data.

Joins event lat/long to OBI's parcel-level zoning polygons (nine Bay Area counties). OBI classes: 1 single-family
residential (detached, including two-family detached), 2 multi-family residential, 0 non-residential, 3 non-developable.
This is ZONING as of summer 2020, not existing use, so a single-family-zoned parcel can hold a duplex and a
multi-family-zoned parcel can hold a single house.

Needs data/raw/obi_bay_area_zoning/shapefile (scripts/download_obi_zoning.py) and data/cache/hcd_adu_rows_geo.csv.
Writes data/cache/ca_adu_events_obi_tag.csv. Attribution: The Othering & Belonging Institute.

Run: .venv/bin/python -I prototypes/adu_uptake_ca/tag_sf_obi.py
"""
import importlib.util
from pathlib import Path

import geopandas as gpd
import pandas as pd

HERE = Path(__file__).parent
ROOT = HERE.parents[1]
SHP = ROOT / "data/raw/obi_bay_area_zoning/shapefile"
OUT = ROOT / "data/cache/ca_adu_events_obi_tag.csv"
BAY = ["Alameda", "Contra Costa", "Marin", "Napa", "San Francisco", "San Mateo", "Santa Clara", "Solano", "Sonoma"]
MAX_DIST = 40  # metres
CLASS = {1: "sf_zoned", 2: "mf_zoned", 0: "nonres_zoned", 3: "nondevelopable"}
RANK = {"sf_zoned": 0, "mf_zoned": 1, "nonres_zoned": 2, "nondevelopable": 3}


def load_events() -> pd.DataFrame:
    spec = importlib.util.spec_from_file_location("panel", HERE / "build_tract_panel.py")
    m = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(m)
    return m.events()


def load_zoning() -> gpd.GeoDataFrame:
    parts = []
    for f in sorted(SHP.glob("*.zip")):
        g = gpd.read_file(f)
        col = next(c for c in g.columns if c.lower() == "zoning")
        g = g[[col, "geometry"]].rename(columns={col: "z"}).to_crs(4326)
        g["source"] = f.stem.removesuffix("_zoning")
        parts.append(g)
    z = pd.concat(parts, ignore_index=True)
    z["zoning_class"] = pd.to_numeric(z.z, errors="coerce").map(CLASS)
    return gpd.GeoDataFrame(z[z.zoning_class.notna()], crs=4326)


def main():
    e = load_events()
    b = e[e.CNTY_NAME.isin(BAY)].copy()
    xy = b[["LATITUDE", "LONGITUDE"]].apply(pd.to_numeric, errors="coerce")
    ok = xy.notna().all(axis=1)
    pts = gpd.GeoDataFrame(b[ok], geometry=gpd.points_from_xy(xy.LONGITUDE[ok], xy.LATITUDE[ok]), crs=4326)
    z = load_zoning().to_crs(3310)
    pts = pts.to_crs(3310)
    # HCD geocodes usually fall on the street, a few metres outside the parcel polygon: take the polygon containing
    # the point if any, otherwise the nearest one within MAX_DIST metres.
    zz = z[["zoning_class", "source", "geometry"]]
    j = gpd.sjoin_nearest(pts, zz, how="left", max_distance=MAX_DIST, distance_col="dist_m")
    j["rank"] = j.zoning_class.map(RANK)
    j = j.sort_values(["dist_m", "rank"])
    j = j.loc[~j.index.duplicated(keep="first")]
    for col in ("zoning_class", "source", "dist_m"):
        b[col] = j[col].reindex(b.index)
    b = b.rename(columns={"source": "zoning_source"})
    b["zoning_class"] = b.zoning_class.fillna("no_match")
    b.loc[~ok.reindex(b.index, fill_value=False), "zoning_class"] = "no_coordinates"
    keep = ["JURIS_NAME", "CNTY_NAME", "APN", "tid", "bp", "tract", "year", "units", "LATITUDE", "LONGITUDE",
            "zoning_class", "zoning_source", "dist_m"]
    b[keep].to_csv(OUT, index=False)
    print(f"Bay Area ADU events: {len(b):,} ({len(b) / len(e):.1%} of all); polygons {len(z):,}")
    print(b.zoning_class.value_counts(normalize=True).round(3).to_dict())
    print(b.groupby("year").zoning_class.value_counts(normalize=True).unstack().round(3).to_string())
    print("distance to matched polygon (m):", b.dist_m.describe().round(1).to_dict())
    print("no-match by county:", b.groupby("CNTY_NAME").zoning_class.apply(lambda s: round((s == "no_match").mean(), 3)).to_dict())


if __name__ == "__main__":
    main()
