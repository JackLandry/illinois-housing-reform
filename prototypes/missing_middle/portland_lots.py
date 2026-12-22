# ARCHIVED / ILLUSTRATIVE — not called by scripts/rebuild.sh; not a canonical model stage.
# Purpose: Acquire/filter Portland tax-lot polygons for site-level zoning analyses.
# Inputs (observed/estimated/assumed): Observed Metro/RLIS public tax-lot layer; city filter is an explicit assumption.
# Outputs: Local GeoPackage/cache layer; see README map.
# Pipeline position: none; retained as exploratory research/reproduction code.
# Documentation: README.md; see also prototypes/missing_middle/README.md for the script map.
# Run from repository root: python3 prototypes/missing_middle/portland_lots.py (check the map for required prior downloads).

"""Fetch public RLIS copy for Portland, excluding ownership and address fields."""
from concurrent.futures import ThreadPoolExecutor
import json
from pathlib import Path

import geopandas as gp
import pandas as pd
from portland_zoning import ROOT, fetch

URL = "https://services8.arcgis.com/FlKEUjdJWqEzc2F6/arcgis/rest/services/RLIS_Taxlots/FeatureServer/0"
ITEM = "https://www.arcgis.com/sharing/rest/content/items/98f29d0316a341269bf0156f5ff0edc2"
WHERE = "JURIS_CITY='PORTLAND'"
CACHE = Path("data/cache/portland_rip")
FIELDS = "OBJECTID,TLID,ORTAXLOT,LANDVAL,BLDGVAL,BLDGSQFT,YEARBUILT,LANDUSE,SALEDATE,COUNTY,STATECLASS,Shape__Area"


def page(offset):
    path = CACHE / f"lots_{offset}.json"
    if not path.exists():
        data = fetch(URL + "/query", where=WHERE, outFields=FIELDS, resultOffset=offset,
                     orderByFields="OBJECTID", resultRecordCount=1000, outSR=4326, f="geojson")
        if not data.get("features"):
            raise ValueError(data.get("error", "empty page"))
        path.write_text(json.dumps(data["features"]))
    return gp.GeoDataFrame.from_features(json.loads(path.read_text()), crs=4326)


if __name__ == "__main__":
    ROOT.mkdir(parents=True, exist_ok=True)
    CACHE.mkdir(parents=True, exist_ok=True)
    meta = fetch(URL, f="json")
    item = fetch(ITEM, f="json")
    count = fetch(URL + "/query", where=WHERE, returnCountOnly="true", f="json")["count"]
    with ThreadPoolExecutor(5) as pool:
        df = pd.concat(pool.map(page, range(0, count, 1000)), ignore_index=True).to_crs(2913)
    assert len(df) == df.OBJECTID.nunique() == count
    print(count, df.geometry.isna().sum(), (~df.is_valid).sum(), flush=True)
    dest = ROOT / "taxlots_wfg.gpkg"
    dest.with_suffix(".json").write_text(json.dumps(dict(source=URL, metadata=meta, item=item), indent=2))
    df.to_file(dest, layer="lots", driver="GPKG")
