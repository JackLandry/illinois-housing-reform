"""ARCHIVED / NOT LIVE: not called by scripts/rebuild.sh and no model script reads its output (output/il_bg_transit_commute.csv, transit_commute_summary.csv). It was a one-off
descriptive check kept for reference and documented in prototypes/parking_demand/README.md. It is Python only because it was written
before the R-by-default convention; it was not converted because nothing depends on it.

Transit commute share (ACS 2024 5-year, B08301) for the People Over Parking Act footprint.

Joins block-group workers and public-transportation commuters to the footprint shares from pop_act_coverage.R
(il_bg_act_coverage.csv). Workers are assigned to the footprint by area share, as households are. Run after
pop_act_coverage.R:  .venv/bin/python prototypes/parking_demand/transit_commute_share.py
"""
import csv
import subprocess
from collections import defaultdict
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "prototypes/parking_demand/output"
ZIP = ROOT / "data/raw/acs/acs5_2024_table_based/5YRData.zip"
DAT = "data/prt01/prod/sumfile_new/output/2024/5YRData/acsdt5y2024-b08301.dat"
VARIANTS = ["strict_with_bus_hubs", "loose_with_bus_hubs"]
COUNTIES = {  # downstate counties with the transit systems discussed in docs/DEFERRED.md
    "17019": "Champaign", "17113": "McLean", "17167": "Sangamon", "17143": "Peoria", "17115": "Macon",
    "17161": "Rock Island (Quad Cities)", "17201": "Winnebago (Rockford)", "17119": "Madison", "17163": "St. Clair",
    "17091": "Kankakee", "17001": "Adams (Quincy)", "17183": "Vermilion (Danville)", "17109": "McDonough (Macomb)",
    "17081": "Jefferson (Mount Vernon)", "17093": "Kendall", "17099": "LaSalle",
}


def load_workers():
    p = subprocess.Popen(["unzip", "-p", str(ZIP), DAT], stdout=subprocess.PIPE, text=True)
    rows = csv.DictReader(p.stdout, delimiter="|")
    out = {}
    for r in rows:
        if r["GEO_ID"].startswith("1500000US17"):
            geoid = r["GEO_ID"].split("US")[1]
            try:
                out[geoid] = (float(r["B08301_E001"] or 0), float(r["B08301_E010"] or 0))
            except ValueError:
                out[geoid] = (0.0, 0.0)
    return out


def main():
    workers = load_workers()
    cov = list(csv.DictReader(open(OUT / "il_bg_act_coverage.csv")))
    bg_rows, agg = [], defaultdict(lambda: defaultdict(float))
    for r in cov:
        w, t = workers.get(r["GEOID"], (0.0, 0.0))
        region = r["region"]
        row = {"GEOID": r["GEOID"], "county": r["county"], "region": region, "workers": w, "transit_commuters": t,
               "transit_share": t / w if w else ""}
        for v in VARIANTS:
            s = float(r[v])
            row[v] = s
            for key in ((region, v), (r["county"], v), ("Illinois", v)):
                a = agg[key]
                a["workers"] += w; a["transit"] += t; a["w_in"] += w * s; a["t_in"] += t * s
        bg_rows.append(row)
    with open(OUT / "il_bg_transit_commute.csv", "w", newline="") as f:
        wr = csv.DictWriter(f, fieldnames=list(bg_rows[0]))
        wr.writeheader(); wr.writerows(bg_rows)

    summary = []
    for (area, v), a in sorted(agg.items(), key=lambda kv: (kv[0][1], kv[0][0])):
        if area in COUNTIES or area in ("Illinois", "RTA six counties", "Downstate"):
            w_out, t_out = a["workers"] - a["w_in"], a["transit"] - a["t_in"]
            summary.append({
                "area": COUNTIES.get(area, area), "variant": v, "workers": round(a["workers"]),
                "transit_share_all": round(a["transit"] / a["workers"], 4) if a["workers"] else "",
                "workers_in_footprint_share": round(a["w_in"] / a["workers"], 4) if a["workers"] else "",
                "transit_share_in_footprint": round(a["t_in"] / a["w_in"], 4) if a["w_in"] else "",
                "transit_share_outside": round(t_out / w_out, 4) if w_out > 0 else "",
                "transit_commuters_in_footprint_share": round(a["t_in"] / a["transit"], 4) if a["transit"] else "",
            })
    with open(OUT / "transit_commute_summary.csv", "w", newline="") as f:
        wr = csv.DictWriter(f, fieldnames=list(summary[0]))
        wr.writeheader(); wr.writerows(summary)
    for r in summary:
        if r["variant"] == "strict_with_bus_hubs":
            print(r)


if __name__ == "__main__":
    main()
