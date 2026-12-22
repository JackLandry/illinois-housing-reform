# ARCHIVED / ILLUSTRATIVE — not called by scripts/rebuild.sh; not a canonical model stage.
# Purpose: Acquire Portland permit records for the longitudinal redevelopment comparison.
# Inputs (observed/estimated/assumed): Observed public PortlandMaps permit service records.
# Outputs: Local raw/cache permit records; see README map.
# Pipeline position: none; retained as exploratory research/reproduction code.
# Documentation: longitudinal.md; see also prototypes/missing_middle/README.md for the script map.
# Run from repository root: python3 prototypes/missing_middle/portland_permits.py (check the map for required prior downloads).

"""Download issued housing feed, retaining application dates for timing."""
from concurrent.futures import ThreadPoolExecutor
import json
from pathlib import Path
from portland_zoning import fetch, ROOT

URL = "https://www.portlandmaps.com/od/rest/services/COP_OpenData_PlanningDevelopment/MapServer/89/query"
WHERE = "YEAR_ >= 2015"
CACHE = Path("data/cache/portland_permits")


def page(i):
    path = CACHE / f"{i}.json"
    if not path.exists():
        data = fetch(URL, where=WHERE, outFields="*", orderByFields="OBJECTID",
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
    (ROOT / "permits.geojson").write_text(json.dumps(dict(type="FeatureCollection", features=rows)))
