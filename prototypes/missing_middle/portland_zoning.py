# ARCHIVED / ILLUSTRATIVE — not called by scripts/rebuild.sh; not a canonical model stage.
# Purpose: Acquire archived Portland zoning snapshots used to classify candidate sites.
# Inputs (observed/estimated/assumed): Observed public zoning archive snapshots; validity repair and point assignment are processing choices.
# Outputs: Local raw/cache zoning layers with source metadata; see README map.
# Pipeline position: none; retained as exploratory research/reproduction code.
# Documentation: README.md; see also prototypes/missing_middle/README.md for the script map.
# Run from repository root: python3 prototypes/missing_middle/portland_zoning.py (check the map for required prior downloads).

"""Download Portland BPS zoning snapshots to ignored local storage. Run from repo root."""
import json
import subprocess
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
from urllib.parse import urlencode

import geopandas as gp

ROOT = Path("data/raw/portland_rip")
BASE = "https://www.portlandmaps.com/arcgis/rest/services/Public/PPD_Zoning_Archive/MapServer"
DATES = {194: "2019", 182: "2021_07", 183: "2021_08", 184: "2022_07"}


def fetch(url, **params):
    return json.loads(subprocess.check_output(
        ["curl", "-fsSL", "--retry", "3", "--max-time", "120", url + "?" + urlencode(params)]))


def save(layer):
    dest = ROOT / f"zoning_{DATES[layer]}.gpkg"
    if dest.exists():
        return
    url = f"{BASE}/{layer}"
    meta = fetch(url, f="json")
    count = fetch(url + "/query", where="1=1", returnCountOnly="true", f="json")["count"]
    rows = []
    while len(rows) < count:
        page = fetch(url + "/query", where="1=1", outFields="*", orderByFields="OBJECTID",
                     resultOffset=len(rows), resultRecordCount=500, outSR=4326, f="geojson")
        if not page.get("features"):
            raise ValueError(page.get("error", "empty page"))
        rows.extend(page["features"])
    df = gp.GeoDataFrame.from_features(rows, crs=4326).to_crs(2913)
    assert len(df) == df.OBJECTID.nunique() == count
    assert df.geometry.notna().all()
    dest.with_suffix(".json").write_text(json.dumps(dict(source=url, metadata=meta), indent=2))
    temp = dest.with_suffix(".part.gpkg")
    df.to_file(temp, layer="zoning", driver="GPKG")
    temp.replace(dest)
    print(meta["name"], count, "invalid", (~df.is_valid).sum(), flush=True)


if __name__ == "__main__":
    ROOT.mkdir(parents=True, exist_ok=True)
    with ThreadPoolExecutor(3) as pool:
        list(pool.map(save, DATES))
