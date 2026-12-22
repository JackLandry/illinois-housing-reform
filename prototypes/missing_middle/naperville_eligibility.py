"""Live Naperville city GIS check. Run with Python 3 from repo root."""
import collections, datetime, json, urllib.parse, urllib.request

base = "https://services1.arcgis.com/rXJ6QApc2sOtl1Pd/arcgis/rest/services/"
def query(layer, fields, where):
    params = urllib.parse.urlencode(dict(f="json", outFields=fields, where=where, returnGeometry="false"))
    with urllib.request.urlopen(base + layer + "/query?" + params, timeout=60) as response:
        data = json.load(response)
    if data.get("exceededTransferLimit") or "error" in data:
        raise ValueError(data.get("error", "Truncated query"))
    return [r["attributes"] for r in data["features"]]

def lookup(layer, fields, key, values):
    values = sorted(set(values))
    for i in range(0, len(values), 50):
        yield from query("YourPlace_Parcels/FeatureServer/" + layer, fields,
                         key + " IN (" + ",".join(values[i:i+50]) + ")")

rows = query("Building_Permits_View/FeatureServer/0", "PARCELNUMBER,ISSUEDATE,PERMITSTATUS",
             "PERMITWORKCLASS='SINGLE FAMILY HOME' AND ISSUEDATE >= DATE '2021-01-01' AND ISSUEDATE < DATE '2026-01-01'")
print(collections.Counter(r["PERMITSTATUS"] for r in rows))
print(collections.Counter(datetime.datetime.fromtimestamp(r["ISSUEDATE"]/1000, datetime.timezone.utc).year for r in rows))
pins = {r["PARCELNUMBER"] for r in rows if r["PARCELNUMBER"]}
print(len(pins), collections.Counter(map(len,pins)))
ids = collections.defaultdict(set)
for r in lookup("7", "PIN,PROP_ID", "PIN", ["'%s %s'" % (p[:10], p[10:]) for p in pins]):
    ids[r["PIN"].replace(" ", "")].add(r["PROP_ID"])
zones = {r["PROP_ID"]: (r["ZONING_CODE"],r["PUD"],r["SUBD_NAME"],r["SQUARE_FOOTAGE"]) for r in lookup(
    "0", "PROP_ID,ZONING_CODE,PUD,SUBD_NAME,SQUARE_FOOTAGE", "PROP_ID", [str(v) for s in ids.values() for v in s if v])}
matches = [zones.get(next(iter(ids[p]))) if len(ids[p])==1 else None for p in pins]
print(collections.Counter(z[0] if z else None for z in matches))
print(collections.Counter(z[2] for z in matches if z and z[0]=="R2 PUD"))
print(collections.Counter("missing" if not z[3] else "below 6000" if z[3]<6000 else "6000+" for z in matches if z and z[0].startswith("R2")))

matched = [z for z in matches if z]
flagged = sum(code in {"R1", "R1A", "R1B", "R1A PUD"} or
              (code in {"R2", "R2 PUD"} and area is not None and area < 6000)
              for code, _, _, area in matched)
print(f"One-home proxy: {flagged} of {len(matched)} matched parcels ({flagged/len(matched):.1%})")
