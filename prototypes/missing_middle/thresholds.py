# ARCHIVED / ILLUSTRATIVE — not called by scripts/rebuild.sh; not a canonical model stage.
# Purpose: Construct Portland parcel threshold samples for the zoning response test.
# Inputs (observed/estimated/assumed): Observed tax lots and zoning snapshots; lot-area bands, buffers and sample restrictions are assumptions.
# Outputs: Threshold-site intermediate CSVs; see README map.
# Pipeline position: none; retained as exploratory research/reproduction code.
# Documentation: threshold_results.md; see also prototypes/missing_middle/README.md for the script map.
# Run from repository root: python3 prototypes/missing_middle/thresholds.py (check the map for required prior downloads).

"""Count distinct historical sites, including multiple permits per original site only once."""
import json
import geopandas as gp
import pandas as pd
from portland_zoning import ROOT, DATES

s = gp.read_file(ROOT / "site_screen.gpkg", ignore_geometry=True).set_index("TLID")
lots = gp.read_file(ROOT / "taxlots_wfg.gpkg", columns=["TLID"])
rows = json.loads((ROOT / "permits.geojson").read_text())["features"]
for r in rows:
    if not (r.get("geometry") or {}).get("coordinates"):
        r["geometry"] = None
p = gp.GeoDataFrame.from_features(rows, crs=4326).to_crs(lots.crs)
for col in ["INDATE", "ISSUEDATE"]:
    p[col] = pd.to_datetime(p[col], unit="ms")
print(len(p), p.ISSUEDATE.max(), p.INDATE.isna().sum())
j = p.sjoin(lots[lots.is_valid], predicate="within")
p["TLID"] = j.loc[~j.index.duplicated(keep=False), "TLID"]
print("unique spatial matches", p.TLID.notna().sum(), "ambiguous", j.index[j.index.duplicated()].nunique())
def normalize(ids):
    return ids.str.replace(r"[\s-]", "", regex=True)


keys = normalize(lots.TLID)
lookup = pd.Series(lots.TLID.to_numpy(), index=keys)
p["id_match"] = normalize(p.PROPERTYRO).map(lookup[~lookup.index.duplicated(keep=False)])
print("ID concordance", (p.TLID == p.id_match).sum(), "of", p.id_match.notna().sum())
p["new"] = (p.WORKDESC.eq("New Construction") & p.IS_ADU.eq("False") &
            ~p.FOLDER_DES.str.contains(r"(?i)^\s*finals? only", na=False) &
            p.NEW_UNITS.gt(0) & p.STATUS.isin(["Final","Issued","Under Inspection"]))
p.drop(columns="geometry").to_csv(ROOT / "permit_links.csv", index=False)
cut = s["2021_07"].map({"R5":4500, "R7":5000, "R2.5":3200})
s["delta"] = s.sqft - cut
s["stable"] = s[list(DATES.values())].eq(s["2021_07"], axis=0).all(axis=1) & s.z2021_08.eq(False) & s.z2022_07.eq(False)
eligible = s[s.stable & s.LANDUSE.eq("SFR") & s.delta.between(-250,250,inclusive="left")]
window = p.INDATE.between("2021-08-01","2022-07-01",inclusive="left")
print("ID only window sites", p.loc[p.new & window & p.id_match.isin(eligible.index),"id_match"].nunique())
print("new window rows unmatched", (p.new & window & p.TLID.isna()).sum(), "of", (p.new & window).sum())
p = p.join(s[["delta","stable","2021_07","LANDUSE"]], on="TLID")
p = p[p.new].drop_duplicates(["TLID","FOLDERRSN"])
p.loc[p.delta.abs().le(500) & p.INDATE.between("2021-08-01","2022-07-01",inclusive="left"),
      ["TLID","LANDUSE","stable","delta","INDATE","ISSUEDATE","NEW_UNITS","FOLDER_DES"]].to_csv(ROOT/"window.csv",index=False)
for start,end,date in [("2021-08-01","2022-07-01","INDATE"), ("2021-08-01","2026-08-01","ISSUEDATE")]:
    cohort = p[p.stable.eq(True) & p.delta.notna() & p[date].between(start,end,inclusive="left")]
    print(date, cohort.groupby("LANDUSE").TLID.nunique())
    if date == "INDATE":
        print(cohort[cohort.LANDUSE.eq("SFR") & cohort.delta.between(0,500,inclusive="left")].groupby("TLID").agg({"delta":"first","NEW_UNITS":"sum"}))
periods = {"pre":("2020-09-01","2021-08-01"), "rip1":("2021-08-01","2022-07-01"),
           "rip2":("2022-07-01","2023-06-01"),"later":("2022-07-01","2026-08-01")}
records = []
for width, buffer, sample in [(250,0,"SFR"),(250,10,"SFR"),(500,0,"SFR"),(1000,0,"SFR"),
                              (250,0,"both"),(250,0,"July SFR")]:
    base = s.delta.between(-width,width,inclusive="left")
    if buffer:
        base &= s.delta.abs().gt(buffer)
    if sample != "both":
        base &= s.LANDUSE.eq("SFR")
    if sample != "July SFR":
        base &= s.stable
    for zone in ["R5","R7","R2.5","pooled"]:
        for side in ["below","above"]:
            use = base & (s.delta.ge(0) if side=="above" else s.delta.lt(0))
            if zone != "pooled":
                use &= s["2021_07"].eq(zone)
            d = dict(width=width, buffer=buffer,sample=sample,zone=zone,side=side,sites=int(use.sum()))
            a = p[p.TLID.isin(s.index[use])]
            for date in ["INDATE","ISSUEDATE"]:
                for name,(start,end) in periods.items():
                    b = a[a[date].between(start,end,inclusive="left")]
                    key = date[:2]+"_"+name
                    d[key] = b.TLID.nunique()
                    if name=="rip1":
                        d[key+"_rows"] = len(b)
                        d[key+"_units"] = b.NEW_UNITS.sum()
            records.append(d)
out = pd.DataFrame(records)
print(out[(out.zone=="pooled") | (out.index<6)].to_string(index=False))
out.to_csv("prototypes/missing_middle/threshold_counts.csv",index=False)
