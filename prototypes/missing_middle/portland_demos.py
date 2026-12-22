# ARCHIVED / ILLUSTRATIVE — not called by scripts/rebuild.sh; not a canonical model stage.
# Purpose: Acquire Portland demolition records for exploratory replacement-site analysis.
# Inputs (observed/estimated/assumed): Observed public PortlandMaps demolition service records.
# Outputs: Local raw/cache data as configured in the script; see README map.
# Pipeline position: none; retained as exploratory research/reproduction code.
# Documentation: longitudinal.md; see also prototypes/missing_middle/README.md for the script map.
# Run from repository root: python3 prototypes/missing_middle/portland_demos.py (check the map for required prior downloads).

"""Download residential demolition records."""
from concurrent.futures import ThreadPoolExecutor
import json
from pathlib import Path
from portland_zoning import fetch, ROOT

URL = "https://www.portlandmaps.com/od/rest/services/COP_OpenData_PlanningDevelopment/MapServer/126/query"
WHERE = "1=1"
CACHE = Path("data/cache/portland_demos")


def page(i):
    path = CACHE / f"{i}.json"
    if not path.exists():
        data = fetch(URL, where=WHERE, outFields="OBJECTID,FOLDERKEY,STATUS,ISSUED,DESCRIPTION,STATEIDKEY", orderByFields="OBJECTID",
                     resultOffset=i, resultRecordCount=200, outSR=4326, f="geojson")
        if not data.get("features"):
            raise ValueError(data.get("error", "empty page"))
        path.write_text(json.dumps(data["features"]))
    return json.loads(path.read_text())


if __name__ == "__main__":
    CACHE.mkdir(parents=True, exist_ok=True)
    n = fetch(URL, where=WHERE, returnCountOnly="true", f="json")["count"]
    with ThreadPoolExecutor(5) as pool:
        rows = [r for group in pool.map(page, range(0, n, 200)) for r in group]
    assert len(rows) == len({r["properties"]["OBJECTID"] for r in rows}) == n
    ROOT.mkdir(parents=True, exist_ok=True)
    (ROOT / "demos.geojson").write_text(json.dumps(dict(type="FeatureCollection", features=rows)))
