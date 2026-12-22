# ARCHIVED / ILLUSTRATIVE — not called by scripts/rebuild.sh; not a canonical model stage.
# Purpose: Public-feed diagnostic counts for Portland and Minneapolis.
# Inputs (observed/estimated/assumed): Live public permit feeds; query filters are code assumptions.
# Outputs: Aggregate counts to stdout; no raw records are saved.
# Pipeline position: none; retained as exploratory research/reproduction code.
# Documentation: local_evidence.md; see also prototypes/missing_middle/README.md for the script map.
# Run from repository root: python3 prototypes/missing_middle/check_feeds.py (check the map for required prior downloads).

"""Public feed diagnostics only. Run with Python 3. No raw records saved."""
import json
import re
from urllib.parse import urlencode
from urllib.request import urlopen

PDX = "https://www.portlandmaps.com/od/rest/services/COP_OpenData_PlanningDevelopment/MapServer/89"
MSP = "https://services.arcgis.com/afSMGVsC7QlRK1kZ/arcgis/rest/services/CCS_Permits/FeatureServer/0"


def query(layer, **params):
    args = urlencode(dict(f="json", returnGeometry="false", **params))
    with urlopen(layer + "/query?" + args, timeout=60) as response:
        result = json.load(response)
    if "error" in result:
        raise RuntimeError(result["error"])
    return result


def portland():
    where = "YEAR_=2024"
    n = query(PDX, where=where, returnCountOnly="true")["count"]
    rows = {}
    while len(rows) < n:
        page = query(PDX, where=where, outFields="OBJECTID,NEWTYPE,NEW_UNITS,FOLDER_DES",
                     orderByFields="OBJECTID", resultOffset=len(rows), resultRecordCount=200)
        previous = len(rows)
        for feature in page["features"]:
            row = feature["attributes"]
            rows[row["OBJECTID"]] = row
        if len(rows) <= previous:
            raise RuntimeError("Check pagination or refresh during download")
    print("Portland 2024 raw rows", len(rows))
    for label, pattern in [(None, "."), ("Townhouse", "of 4|of four"),
                           ("Single Family Dwelling", "MHLD|cottage cluster")]:
        subset = [r for r in rows.values() if r["NEWTYPE"] == label]
        matches = sum(bool(re.search(pattern, r["FOLDER_DES"] or "", re.I)) for r in subset)
        print(label, len(subset), "rows,", sum(r["NEW_UNITS"] or 0 for r in subset),
              "reported units,", matches, "description matches for", pattern)


def minneapolis():
    result = query(MSP, where="workType='New' AND dwellingUnitsNew BETWEEN 2 AND 4 "
                   "AND issueDate >= DATE '2020-01-01' AND issueDate < DATE '2026-01-01'",
                   groupByFieldsForStatistics="dwellingUnitsNew,status",
                   outStatistics=json.dumps([dict(statisticType="count", onStatisticField="OBJECTID",
                                                  outStatisticFieldName="n")]))
    if result.get("exceededTransferLimit"):
        raise RuntimeError("Incomplete groups")
    rows = [f["attributes"] for f in result["features"]]
    print("Minneapolis 2020–25 raw new permits including all statuses")
    for k in (2, 3, 4):
        print(k, "units", sum(r["n"] for r in rows if r["dwellingUnitsNew"] == k), "rows")
    print("total units", sum(r["n"] * r["dwellingUnitsNew"] for r in rows))


if __name__ == "__main__":
    portland()
    minneapolis()
