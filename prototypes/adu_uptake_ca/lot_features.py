# ARCHIVED / EXPLORATORY: California prototype or optional feature analysis; not a current Illinois estimator and not called as a production stage by scripts/rebuild.sh.
"""Tract-level lot features from building footprints, without parcels (Phase 1 of the satellite plan).

No parcel geometry exists for every sample county or for Illinois, so lots are approximated: each house-sized building
(and each large building, so apartments and shops keep their own land) seeds a Voronoi cell inside its tract, clipped to
30 m around the building, with street right-of-way removed (TIGER 2024 road centrelines buffered by a half-width per
road class, ROW_HALF_M). fp_share_alley is the share of house lots touching an alley right-of-way. Small buildings near a larger one are treated as accessory (garage, shed, or an existing
ADU) and are assigned to the cell they sit in. The same code runs in California and Illinois, so the features are
measured the same way in both states.

Footprints: Microsoft Global ML Building Footprints, 2026-02-03 release (data/raw/msfootprints). They have NO capture
date, so they include ADUs built after 2018. The *_xp columns repeat the leakage-prone features after dropping every
lot that holds a geocoded ADU permit (any year); use those in the model. Dropping permitted lots removes lots that were
more likely to have a garage, so the _xp accessory share is biased down in high-ADU tracts (a conservative direction).

Classification (square metres, projected CRS):
  noise      < 8
  small      8-50: always accessory if within 15 m of a larger building, else ignored (sheds, kiosks)
  mid        50-80: accessory if within 15 m of a building >= 1.5x its area and >= 80 m2 (two-car garage, existing ADU)
  house      50-450 and not accessory: seeds a lot
  large      > 450: seeds a lot that is excluded from the single-family features

Output: data/cache/footprint_features/<state><county>.csv, one row per tract (resumable by county).

Run: .venv/bin/python -I prototypes/adu_uptake_ca/lot_features.py --counties 06001 06037
"""
import argparse
import gzip
import importlib.util
import math
import re
import time
from pathlib import Path

import geopandas as gpd
import numpy as np
import pandas as pd
import shapely

HERE = Path(__file__).parent
ROOT = HERE.parents[1]
FOOT = ROOT / "data/raw/msfootprints/UnitedStates"
TRACTS = ROOT / "data/raw/tiger/cb_2024_us_tract_500k.zip"
OUT = ROOT / "data/cache/footprint_features"
ROADS = ROOT / "data/raw/tiger/roads_2024"  # scripts/download_data.py tiger_roads
# Half-width of the right-of-way from the TIGER centreline (m), by MTFCC. Others (walkways, parking-lot roads, trails)
# are left in the lot. Local streets: 50-60 ft right-of-way; alleys about 20 ft.
ROW_HALF_M = {"S1100": 25, "S1200": 15, "S1400": 8, "S1630": 8, "S1640": 8, "S1740": 4, "S1730": 3}
ALLEY_TOUCH_M = 1.0  # a lot within this distance of an alley right-of-way has alley access
CRS = {"06": 3310, "17": 26916, "27": 26915, "37": 26917, "41": 26910, "53": 26910}
ZOOM = 9
NOISE, SMALL_MAX, MID_MAX, HOUSE_MAX = 8, 50, 80, 450
NEAR_M, LOT_RADIUS_M = 15, 30
OPEN_THRESHOLDS = (150, 300)  # m2 of open lot area: room for a ~75 m2 detached unit with setbacks, and a generous one
HEIGHT_RE = re.compile(r'"height": ([-\d.eE]+)')


# ---------- footprint loading ----------

def tile(lon: float, lat: float, z: int = ZOOM) -> tuple[int, int]:
    n = 2 ** z
    x = int((lon + 180) / 360 * n)
    y = int((1 - math.asinh(math.tan(math.radians(lat))) / math.pi) / 2 * n)
    return x, y


def quadkey(x: int, y: int, z: int = ZOOM) -> str:
    return "".join(str((((y >> i) & 1) << 1) | ((x >> i) & 1)) for i in range(z - 1, -1, -1))


def tiles_for_bounds(minx, miny, maxx, maxy) -> list[str]:
    x0, y0 = tile(minx, maxy)
    x1, y1 = tile(maxx, miny)
    return [quadkey(x, y) for x in range(x0, x1 + 1) for y in range(y0, y1 + 1)]


def read_tile(path: Path, bounds) -> tuple[np.ndarray, np.ndarray]:
    with gzip.open(path, "rt") as f:
        lines = f.read().splitlines()
    geoms = shapely.from_geojson([ln[ln.index('"geometry"') + 11:-1] for ln in lines])
    height = np.array([float(HEIGHT_RE.search(ln).group(1)) for ln in lines])
    b = shapely.bounds(geoms)
    keep = (b[:, 2] >= bounds[0]) & (b[:, 0] <= bounds[2]) & (b[:, 3] >= bounds[1]) & (b[:, 1] <= bounds[3])
    return geoms[keep], height[keep]


def load_buildings(tracts_ll: gpd.GeoDataFrame, crs: int) -> gpd.GeoDataFrame:
    bounds = tracts_ll.total_bounds
    parts, hts = [], []
    manifest = pd.read_csv(FOOT.parent / "dataset-links.csv", dtype={"QuadKey": str})
    available = set(manifest.loc[manifest.Location == "UnitedStates", "QuadKey"])
    for qk in tiles_for_bounds(*bounds):
        p = FOOT / f"{qk}.csv.gz"
        if qk in available and not p.exists():
            raise FileNotFoundError(f"Missing footprint tile listed in the manifest: {p}")
        if p.exists():
            g, h = read_tile(p, bounds)
            parts.append(g)
            hts.append(h)
    if not parts:
        raise ValueError(f"No footprint tiles found for bounds {bounds}")
    b = gpd.GeoDataFrame({"height": np.concatenate(hts)}, geometry=np.concatenate(parts), crs=4326).to_crs(crs)
    b["geometry"] = shapely.make_valid(b.geometry.values)
    b["area"] = b.area
    b = b[b.area >= NOISE].reset_index(drop=True)
    pts = gpd.GeoDataFrame(geometry=b.geometry.representative_point(), crs=crs)
    j = gpd.sjoin(pts, tracts_ll.to_crs(crs)[["tract", "geometry"]], predicate="within", how="inner")
    j = j[~j.index.duplicated()]
    b = b.loc[j.index].assign(tract=j.tract)
    return b.reset_index(drop=True)


# ---------- classification and lots ----------

def classify(b: gpd.GeoDataFrame) -> np.ndarray:
    """Return 'acc', 'house', 'large' or 'other' for each building."""
    area = b.area.to_numpy()
    geoms = b.geometry.values
    cls = np.full(len(b), "other", dtype=object)
    cls[(area >= SMALL_MAX) & (area <= HOUSE_MAX)] = "house"
    cls[area > HOUSE_MAX] = "large"
    cand = np.flatnonzero(area < MID_MAX)
    tree = shapely.STRtree(geoms)
    src, nb = tree.query(geoms[cand], predicate="dwithin", distance=NEAR_M)
    src = cand[src]
    a_s, a_n = area[src], area[nb]
    small = a_s < SMALL_MAX
    hit = (nb != src) & np.where(small, a_n > a_s, (a_n >= 1.5 * a_s) & (a_n >= MID_MAX))
    cls[np.unique(src[hit])] = "acc"
    return cls


def load_roads(state: str, cty: str, crs: int):
    """Right-of-way polygons (all roads) and alley polygons for a county, with an STRtree over each."""
    r = gpd.read_file(ROADS / f"tl_2024_{state}{cty}_roads.zip", columns=["MTFCC"]).to_crs(crs)
    r = r[r.MTFCC.isin(ROW_HALF_M)]
    row = shapely.buffer(r.geometry.values, r.MTFCC.map(ROW_HALF_M).to_numpy(float), cap_style="flat")
    alley = row[(r.MTFCC == "S1730").to_numpy()]
    return row, shapely.STRtree(row), alley, shapely.STRtree(alley)


def clip_roads(geom, polys, tree):
    hit = tree.query(geom, predicate="intersects")
    return geom if len(hit) == 0 else shapely.difference(geom, shapely.union_all(polys[hit]))


def lots_for_tract(seeds: np.ndarray, tract_geom, land_geom) -> np.ndarray:
    """Voronoi cell of each seed building, clipped to the tract's land net of street right-of-way and to LOT_RADIUS_M
    around the building. The building's own footprint is added back so a misplaced centreline cannot cut a house."""
    if len(seeds) == 1:
        cells = np.array([tract_geom])
    else:
        pts = shapely.multipoints(shapely.centroid(seeds))
        cells = shapely.get_parts(shapely.voronoi_polygons(pts, extend_to=tract_geom, ordered=True))
        if len(cells) != len(seeds):  # duplicate centroids collapse cells; fall back to a nearest-seed match
            tree = shapely.STRtree(shapely.centroid(seeds))
            idx = tree.query_nearest(shapely.point_on_surface(cells), return_distance=False)[1]
            out = np.empty(len(seeds), dtype=object)
            out[:] = shapely.Polygon()
            out[idx] = cells
            cells = out
    lots = shapely.intersection(shapely.intersection(cells, land_geom), shapely.buffer(seeds, LOT_RADIUS_M))
    return shapely.union(lots, seeds)


def tract_features(cells: pd.DataFrame) -> dict:
    h = cells[cells.cls == "house"]
    f = {"fp_n_house": len(h), "fp_n_large": int((cells.cls == "large").sum())}
    if len(h) == 0:
        return f
    f.update(fp_lot_med=h.lot.median(), fp_house_med=h.bldg.median(), fp_open_med=h.open.median(),
             fp_cov_mean=(h.built / h.lot.where(h.lot > 0)).clip(upper=1).mean(),
             fp_height_med=h.height.where(h.height > 0).median(), fp_share_alley=h.alley.mean(),
             fp_share_house_in_row=h.in_row.mean())
    for sfx, s in (("", h), ("_xp", h[~h.permit])):
        f[f"fp_n_house{sfx}"] = len(s)
        if len(s):
            f[f"fp_share_acc{sfx}"] = (s.n_acc > 0).mean()
            for t in OPEN_THRESHOLDS:
                f[f"fp_share_open{t}{sfx}"] = (s.open >= t).mean()
    return f


def county(state: str, cty: str, tracts: gpd.GeoDataFrame, permits: gpd.GeoDataFrame) -> pd.DataFrame:
    crs = CRS[state]
    t0 = time.time()
    tr = tracts[tracts.tract.str[:5] == state + cty]
    b = load_buildings(tr, crs)
    b["cls"] = classify(b)
    print(f"  {state}{cty}: {len(b):,} buildings in {len(tr)} tracts "
          f"({(b.cls == 'house').sum():,} house, {(b.cls == 'acc').sum():,} accessory) {time.time() - t0:.0f}s", flush=True)
    trp = tr.to_crs(crs).set_index("tract").geometry
    pr = permits.to_crs(crs)
    row, row_tree, alley, alley_tree = load_roads(state, cty, crs)
    rows = []
    for tid, grp in b[b.cls.isin(["house", "large"])].groupby("tract"):
        seeds = grp.geometry.values
        cells = lots_for_tract(seeds, trp[tid], clip_roads(trp[tid], row, row_tree))
        c = pd.DataFrame({"cls": grp.cls.values, "bldg": grp.area.values, "height": grp.height.values,
                          "lot": shapely.area(cells)})
        c["alley"] = False
        if len(alley):
            c.loc[np.unique(alley_tree.query(cells, predicate="dwithin", distance=ALLEY_TOUCH_M)[0]), "alley"] = True
        c["in_row"] = False  # house footprint overlaps a right-of-way polygon (centreline error or misclassified)
        c.loc[np.unique(row_tree.query(seeds, predicate="intersects")[0]), "in_row"] = True
        cg = gpd.GeoDataFrame(c, geometry=cells, crs=crs)
        acc = b[(b.tract == tid) & (b.cls == "acc")]
        if len(acc):
            j = gpd.sjoin(gpd.GeoDataFrame(acc[["area"]], geometry=acc.geometry.representative_point(), crs=crs),
                          cg[["geometry"]], predicate="within")
            agg = j.groupby("index_right").area.agg(["size", "sum"])
            c["n_acc"] = agg["size"].reindex(c.index).fillna(0).to_numpy()
            c["acc_area"] = agg["sum"].reindex(c.index).fillna(0).to_numpy()
        else:
            c["n_acc"], c["acc_area"] = 0, 0.0
        pp = pr[pr.tract == tid]
        c["permit"] = False
        if len(pp):
            j = gpd.sjoin(pp[["geometry"]], cg[["geometry"]], predicate="within")
            c.loc[j.index_right.unique(), "permit"] = True
        c["built"] = c.bldg + c.acc_area
        c["open"] = (c.lot - c.built).clip(lower=0)
        rows.append({"tract": tid, **tract_features(c)})
    out = pd.DataFrame(rows)
    out["fp_n_acc"] = out.tract.map(b[b.cls == "acc"].groupby("tract").size()).fillna(0).astype(int)
    print(f"  {state}{cty}: done {time.time() - t0:.0f}s", flush=True)
    return out


def load_permits() -> gpd.GeoDataFrame:
    spec = importlib.util.spec_from_file_location("panel", HERE / "build_tract_panel.py")
    m = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(m)
    e = m.events().dropna(subset=["LATITUDE", "LONGITUDE"])
    return gpd.GeoDataFrame(e[["tract"]], geometry=gpd.points_from_xy(e.LONGITUDE, e.LATITUDE), crs=4326)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--state", default="06")
    ap.add_argument("--counties", nargs="+", required=True, help="3-digit county FIPS")
    ap.add_argument("--tracts-file", help="Text file of 11-digit tract GEOIDs, one per line")
    ap.add_argument("--output-dir", type=Path, default=OUT)
    ap.add_argument("--force", action="store_true")
    a = ap.parse_args()
    if a.tracts_file and a.output_dir.resolve() == OUT.resolve():
        ap.error("--tracts-file requires a separate --output-dir for partial county results")
    a.output_dir.mkdir(parents=True, exist_ok=True)
    tracts = gpd.read_file(TRACTS)
    tracts = tracts[tracts.STATEFP == a.state].rename(columns={"GEOID": "tract"})[["tract", "geometry"]]
    if a.tracts_file:
        ids = {x.strip() for x in Path(a.tracts_file).read_text().splitlines() if x.strip()}
        invalid = [x for x in ids if not re.fullmatch(r"\d{11}", x)]
        if invalid:
            raise ValueError(f"Invalid tract IDs: {invalid[:5]}")
        tracts = tracts[tracts.tract.isin(ids)]
    permits = load_permits() if a.state == "06" else gpd.GeoDataFrame({"tract": []}, geometry=[], crs=4326)
    for cty in a.counties:
        cty = cty[-3:]
        path = a.output_dir / f"{a.state}{cty}.csv"
        if path.exists() and not a.force:
            print(f"  {a.state}{cty}: cached")
            continue
        if not (tracts.tract.str[:5] == a.state + cty).any():
            raise ValueError(f"No selected tracts for {a.state}{cty}")
        county(a.state, cty, tracts, permits).to_csv(path, index=False, float_format="%.4f")


if __name__ == "__main__":
    main()
