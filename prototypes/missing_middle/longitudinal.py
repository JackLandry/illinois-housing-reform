# ARCHIVED / ILLUSTRATIVE — not called by scripts/rebuild.sh; not a canonical model stage.
# Purpose: Build Portland annual site-year observations for the before/after comparison.
# Inputs (observed/estimated/assumed): Observed Portland permit/demolition/site records from downloaded caches; cohort and linkage choices are assumptions.
# Outputs: Longitudinal site-year CSV used by the illustrative report; see README map.
# Pipeline position: none; retained as exploratory research/reproduction code.
# Documentation: longitudinal.md; see also prototypes/missing_middle/README.md for the script map.
# Run from repository root: python3 prototypes/missing_middle/longitudinal.py (check the map for required prior downloads).

"""Portland new primary housing on fixed historical tax lots. Issue dates, August years."""
import json
from house_demo import house_demo
from pathlib import Path
import geopandas as gp
import pandas as pd
from portland_zoning import ROOT

OUT = Path(__file__).parent
s = gp.read_file(ROOT/"site_screen.gpkg", ignore_geometry=True).set_index("TLID")
s = s[s["2021_07"].isin(["R2.5","R5","R7"]) & s.z2021_08.eq(False)]
p = pd.read_csv(ROOT/"permit_links.csv", low_memory=False, parse_dates=["INDATE","ISSUEDATE"])
p = p.join(s[["LANDUSE","2019","2021_07","2021_08","2022_07","z2022_07"]], on="TLID", how="inner")
p["year"] = p.ISSUEDATE.dt.year - (p.ISSUEDATE.dt.month < 8).astype(int)
p = p[p.year.between(2016,2025) & p.WORKDESC.eq("New Construction") &
      p.STATUS.isin(["Final","Under Inspection","Issued"]) & p.NEW_UNITS.gt(0)].copy()
desc = p.FOLDER_DES.fillna("").str.upper()
# Retain main homes bundled with an ADU. Never count separately permitted ADUs.
mixed = p.IS_ADU & p.NEW_UNITS.gt(1) & (p.NEWTYPE.isin(["Townhouse","Single Family Dwelling"]) |
        (p.NEWTYPE.isna() & desc.str.contains(r"NEW SINGLE[ -]FAMILY")))
p = p[p.new | mixed].copy()
assert p.groupby("FOLDERRSN").TLID.nunique().max() == 1
print("duplicate rows",p.FOLDERRSN.duplicated().sum())
p = p.drop_duplicates("FOLDERRSN")
p["units"] = p.NEW_UNITS
# K of N component records describe one primary home, even when coded as N.
individual = desc.loc[p.index].str.contains(r"\b\d+\s+OF\s+\d+\b") & ~desc.loc[p.index].str.contains("DUPLEX|TWO[ -]FAMILY")
single = p.NEWTYPE.isin(["Single Family Dwelling","Townhouse"]) & ~desc.loc[p.index].str.contains("DUPLEX|TWO[ -]FAMILY")
p.loc[individual | single | p.IS_ADU, "units"] = 1
p.loc[p.NEWTYPE.eq("Duplex") & desc.loc[p.index].str.contains("NEW DUPLEX"),"units"] = 2
p["cottage"] = desc.loc[p.index].str.contains("COTTAGE")
print("mixed",p.IS_ADU.sum(),"adjusted",p.units.ne(p.NEW_UNITS).sum())
p[["TLID","FOLDERRSN","year","INDATE","ISSUEDATE","NEWTYPE","NEW_UNITS","units","IS_ADU","FOLDER_DES"]].to_csv(ROOT/"primary_audit.csv",index=False)

# Demolitions on the same frozen parcel. One date can match several component permits.
rows = json.loads((ROOT/"demos.geojson").read_text())["features"]
for r in rows:
    if not (r.get("geometry") or {}).get("coordinates"):
        r["geometry"] = None
m = gp.GeoDataFrame.from_features(rows,crs=4326).to_crs(2913)
m = m[house_demo(m.DESCRIPTION) & m.STATUS.isin(["Final","Under Inspection","Issued"]) & m.ISSUED.notna()].copy()
m["demo"] = pd.to_datetime(m.ISSUED,unit="ms")
geo = gp.read_file(ROOT/"site_screen.gpkg",columns=["TLID"])
j = m.sjoin(geo, predicate="within")
j = j[~j.index.duplicated(keep=False)]
print("demolitions",len(m),"matched SFR/VAC",len(j))
links = p.merge(j[["TLID","demo"]],on="TLID")
gap = links.ISSUEDATE-links.demo
p["replacement"] = p.FOLDERRSN.isin(links.loc[gap.between(pd.Timedelta(-90,"D"),pd.Timedelta(730,"D")),"FOLDERRSN"])
p["stable"] = p[["2019","2021_08","2022_07"]].eq(p["2021_07"],axis=0).all(axis=1) & p.z2022_07.eq(False)

def aggregate(v):
    return v.groupby(["year","TLID"],as_index=False).agg(units=("units","sum"),rows=("FOLDERRSN","size"),
        replacement=("replacement","max"),cottage=("cottage","max"),use=("LANDUSE","first"),zone=("2021_07","first"))

a = aggregate(p)
a.to_csv(ROOT/"site_year.csv",index=False)
samples = {"all":a,"SFR":a[a.use=="SFR"],"vacant":a[a.use=="VAC"],"demo":a[a.replacement],
           "without_demo":a[~a.replacement],"stable":aggregate(p[p.stable]),
           "no_mixed":aggregate(p[p.new]),"exclude_7plus":a[a.units<=6],"exclude_cottage":a[~a.cottage],
           "raw_units":aggregate(p.assign(units=p.NEW_UNITS))}
houses = a[a.use=="SFR"]
samples.update({
    "SFR_1to6":houses[houses.units.le(6)],
    "SFR_no_cottage":houses[~houses.cottage],
    "SFR_1to6_no_cottage":houses[houses.units.le(6) & ~houses.cottage],
    "SFR_cap6":houses.assign(units=houses.units.clip(upper=6)),
    "SFR_stable":aggregate(p[p.stable & p.LANDUSE.eq("SFR")]),
    "SFR_demo":houses[houses.replacement],
    "SFR_no_mixed":aggregate(p[p.new & p.LANDUSE.eq("SFR")]),
    "SFR_4k6k":houses[houses.TLID.isin(s.index[s.sqft.between(4000,6000)])],
    "SFR_first_year":houses.sort_values("year").drop_duplicates("TLID")
})
for z in ["R2.5","R5","R7"]:
    samples[z] = a[a.zone==z]
annual = []
results = []
for label, v in samples.items():
    for y in range(2016,2026):
        d = v[v.year==y]
        u = d.units
        annual.append(dict(sample=label,august=y,sites=len(d),units=u.sum(),mean=u.mean(),
            one=u.eq(1).sum(),two=u.eq(2).sum(),three_four=u.between(3,4).sum(),
            five_six=u.between(5,6).sum(),seven_plus=u.gt(6).sum(),units_7plus=u[u.gt(6)].sum()))
    for begin,end,after in [(2016,2021,2021),(2019,2021,2021),(2019,2021,2022),(2019,2021,2024)]:
        b = v[v.year.between(begin,end-1)]
        f = v[v.year>=after]
        n0,n1 = len(b)/(end-begin),len(f)/(2026-after)
        m0,m1 = b.units.mean(),f.units.mean()
        change = n1*m1-n0*m0
        freq = (n1-n0)*(m0+m1)/2
        size = (m1-m0)*(n0+n1)/2
        assert abs(change-freq-size)<1e-8
        results.append(dict(sample=label,before=begin,after=after,sites0=n0,sites1=n1,mean0=m0,mean1=m1,
            units0=n0*m0,units1=n1*m1,change=change,site_effect=freq,size_effect=size,
            site_at_old_size=(n1-n0)*m0,size_at_new_sites=(m1-m0)*n1))
annual = pd.DataFrame(annual)
results = pd.DataFrame(results)
annual.to_csv(OUT/"portland_annual.csv",index=False,float_format="%.5f")
results.to_csv(OUT/"portland_components.csv",index=False,float_format="%.5f")
print(annual.head(10).round(2).to_string(index=False))
print(results[(results["sample"]=="all")|((results.before==2019)&(results.after==2021))].iloc[:,:12].round(2).to_string(index=False))
print("repeat lot-years",len(a)-a.TLID.nunique(),"max",a.units.max())
