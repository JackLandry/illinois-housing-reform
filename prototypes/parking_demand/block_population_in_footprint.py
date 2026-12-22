"""ARCHIVED / NOT LIVE: not called by scripts/rebuild.sh and no model script reads its output (output/block_population_in_footprint.csv). It was a one-off
descriptive check kept for reference and documented in prototypes/parking_demand/README.md. It is Python only because it was written
before the R-by-default convention; it was not converted because nothing depends on it.

2020 Census block population and housing units inside the People Over Parking Act footprint.

Each 2020 block (PL 94-171 geographic header, POP100 and HU100) is assigned to the footprint by its Census-supplied
internal point, so no area-share assumption is needed. Run after pop_act_coverage.R:
  .venv/bin/python prototypes/parking_demand/block_population_in_footprint.py
"""
import csv
import subprocess
from collections import defaultdict
from pathlib import Path

import geopandas as gpd

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "prototypes/parking_demand/output"
ZIP = ROOT / "data/raw/decennial_pl/il2020.pl.zip"
RTA = {"17031", "17043", "17089", "17097", "17111", "17197"}  # Cook, DuPage, Kane, Lake, McHenry, Will
COUNTIES = {  # same downstate counties as transit_commute_share.py
    "17019": "Champaign", "17113": "McLean", "17167": "Sangamon", "17143": "Peoria", "17115": "Macon",
    "17161": "Rock Island (Quad Cities)", "17201": "Winnebago (Rockford)", "17119": "Madison", "17163": "St. Clair",
    "17091": "Kankakee", "17001": "Adams (Quincy)", "17183": "Vermilion (Danville)", "17109": "McDonough (Macomb)",
    "17081": "Jefferson (Mount Vernon)", "17093": "Kendall", "17099": "LaSalle",
}


def load_blocks():
    p = subprocess.Popen(["unzip", "-p", str(ZIP), "ilgeo2020.pl"], stdout=subprocess.PIPE, text=True, encoding="latin-1")
    rows = []
    for line in p.stdout:
        f = line.rstrip("\n").split("|")
        if f[2] != "750":
            continue
        # trailing fields: POP100, HU100, INTPTLAT, INTPTLON, ...
        pop, hu, lat, lon = int(f[-7]), int(f[-6]), float(f[-5]), float(f[-4])
        rows.append((f[8].split("US")[1], pop, hu, lat, lon))
    return rows


def main():
    blocks = load_blocks()
    pts = gpd.GeoDataFrame({"geoid": [b[0] for b in blocks], "pop": [b[1] for b in blocks], "hu": [b[2] for b in blocks]},
                           geometry=gpd.points_from_xy([b[4] for b in blocks], [b[3] for b in blocks]), crs=4326)
    print(f"{len(pts):,} blocks, population {pts['pop'].sum():,}")
    inside = {}
    for v in ("strict", "loose"):
        fp = gpd.read_file(OUT / f"act_coverage_{v}.geojson")
        inside[v] = pts.geometry.within(fp.union_all())
    agg = defaultdict(lambda: defaultdict(float))
    for i, r in enumerate(pts.itertuples()):
        county = r.geoid[:5]
        for v in ("strict", "loose"):
            for area in {"Illinois", "RTA six counties" if county in RTA else "Downstate", county}:
                a = agg[(area, v)]
                a["pop"] += r.pop; a["hu"] += r.hu
                if inside[v].iat[i]:
                    a["pop_in"] += r.pop; a["hu_in"] += r.hu
    rows = []
    for (area, v), a in sorted(agg.items(), key=lambda kv: (kv[0][1], kv[0][0])):
        if area in COUNTIES or area in ("Illinois", "RTA six counties", "Downstate"):
            rows.append({"area": COUNTIES.get(area, area), "variant": v, "population": int(a["pop"]),
                         "population_in_footprint": int(a["pop_in"]),
                         "population_share_in_footprint": round(a["pop_in"] / a["pop"], 4) if a["pop"] else "",
                         "housing_units": int(a["hu"]), "housing_units_in_footprint": int(a["hu_in"]),
                         "housing_unit_share_in_footprint": round(a["hu_in"] / a["hu"], 4) if a["hu"] else ""})
    with open(OUT / "block_population_in_footprint.csv", "w", newline="") as f:
        wr = csv.DictWriter(f, fieldnames=list(rows[0]))
        wr.writeheader(); wr.writerows(rows)
    for r in rows:
        print(r)


if __name__ == "__main__":
    main()
