# ARCHIVED / ILLUSTRATIVE — not called by scripts/rebuild.sh; not a canonical model stage.
# Purpose: Compare city permit responses and zoning categories as candidate evidence.
# Inputs (observed/estimated/assumed): Public city permit/zoning feeds plus downloaded spatial layers; comparison windows and categories are analyst choices.
# Outputs: Comparison tables/intermediate CSVs; see README map.
# Pipeline position: none; retained as exploratory research/reproduction code.
# Documentation: counterfactual.md; see also prototypes/missing_middle/README.md for the script map.
# Run from repository root: python3 prototypes/missing_middle/comparison.py (check the map for required prior downloads).

"""Screen public residential demolition series. No applicant or address data retained."""
import json
from house_demo import house_demo
import subprocess
from pathlib import Path
from urllib.parse import urlencode
from concurrent.futures import ThreadPoolExecutor
import pandas as pd
import numpy as np

ROOT = Path("data/raw/portland_rip")
OUT = Path(__file__).parent
feeds = {
    "Seattle":("data.seattle.gov/76t5-zqzr","issueddate","permittypemapped='Demolition' and permitclass='Single Family/Duplex'","description"),
    "Austin":("data.austintexas.gov/3syk-w9eu","issue_date","work_class='Demolition' and permit_class in ('R- 645 Demolition One Family Homes','R- 646 Demolition Two Family Bldgs')","permit_class"),
    "Chicago":("data.cityofchicago.org/ydr8-5enu","issue_date","permit_type='PERMIT - WRECKING/DEMOLITION'","work_description"),
    "Cincinnati":("data.cincinnati-oh.gov/uhjb-xac9","issueddate","workclass='RDMO' and description='Wrecking'","proposeduse"),
    "San Francisco":("data.sfgov.org/i98e-djp9","issued_date","permit_type='6' and existing_use in ('1 family dwelling','2 family dwelling')","existing_use")
}


def get(city):
    source,date,where,field = feeds[city]
    dest = ROOT / (city+"_demolition.json")
    if not dest.exists():
        q = f"select {date} as dt,{field} as detail where {date}>='2010-01-01' and {where} order by {date} limit 50000"
        url = "https://"+source.replace("/","/resource/")+".json?"+urlencode({"$query":q})
        data = json.loads(subprocess.check_output(["curl","-fsSL","--retry","2",url]))
        assert 0 < len(data) < 50000
        dest.write_text(json.dumps(data))
    df = pd.read_json(dest)
    print(city,len(df),df.dt.min(),df.dt.max())
    return df


with ThreadPoolExecutor(5) as pool:
    raw = dict(zip(feeds,pool.map(get,feeds)))
def counts(date):
    t = pd.to_datetime(date)
    return (t.dt.year - (t.dt.month<8).astype(int)).value_counts()

m = pd.DataFrame(r['properties'] for r in json.loads((ROOT/"demos.geojson").read_text())['features'])
m["date"] = pd.to_datetime(m.ISSUED,unit="ms")
a = pd.DataFrame(index=pd.Index(range(2010,2026),name="august"))
a["Portland"] = counts(m.loc[house_demo(m.DESCRIPTION),"date"])
for city,b in raw.items():
    if city=="Chicago":
        b = b[b.detail.str.contains(r"(?i)\b(?:RES\b|RESID|SFR|SFH|DWELL|HOUSE|HOME\b|SINGLE FAM|TWO FLAT|2 FLAT)",na=False)]
    a[city] = counts(b.dt)
a["Seattle text"] = counts(raw["Seattle"].loc[house_demo(raw["Seattle"].detail),"dt"])
print(a.to_string())

import geopandas as gp
def geo_feed(city,kind):
    source,date,demo,detail = feeds[city]
    new = {
        "Cincinnati":"description='New Building' and workclass='RNEW'",
        "Seattle":"permittypemapped='Building' and permittypedesc='New' and permitclass in ('Single Family/Duplex','Multifamily')",
        "Austin":"permittype='BP' and work_class='New' and (permit_class like 'R- 101%' or permit_class like 'R- 103%' or permit_class like 'C- 104%' or permit_class like 'C- 105%')",
        "Chicago":"permit_type='PERMIT - NEW CONSTRUCTION'"
    }
    desc = 'work_description' if city=='Chicago' else 'description'
    dest = ROOT / f"{city}_{kind}_points.json"
    if not dest.exists():
        where = demo if kind=="demo" else new[city]
        q = f"select {date} as dt,latitude,longitude,{desc} as detail where {date}>='2013-01-01' and ({where}) order by {date} limit 100000"
        url = "https://"+source.replace("/","/resource/")+".json?"+urlencode({"$query":q})
        data = json.loads(subprocess.check_output(["curl","-fsSL","--retry","2",url]))
        assert 0 < len(data) < 100000
        dest.write_text(json.dumps(data))
    df = pd.read_json(dest)
    if city=="Seattle" and kind=="demo":
        df = df[house_demo(df.detail)]
    if city=="Chicago":
        if kind=="demo":
            df = df[df.detail.str.contains(r"(?i)\b(?:RES\b|RESID|SFR|SFH|DWELL|HOUSE|HOME\b|SINGLE FAM|TWO FLAT|2 FLAT)",na=False)]
        else:
            df = df[df.detail.str.contains(r"(?i)RESID|SFR|SFH|DWELL|HOUSE|HOME|FAMIL|UNIT|FLAT|APT|APARTMENT",na=False)]
    print(city,kind,len(df),df.latitude.isna().sum())
    df = df.dropna(subset=["latitude","longitude"])
    return gp.GeoDataFrame(dict(dt=pd.to_datetime(df.dt)), geometry=gp.points_from_xy(df.longitude,df.latitude),crs=4326)


with ThreadPoolExecutor(4) as pool:
    pairs = [(city,k) for city in ["Seattle","Austin","Chicago","Cincinnati"] for k in ["new","demo"]]
    layers = dict(zip(pairs,pool.map(lambda pair: geo_feed(*pair),pairs)))

for kind,file,date in [("demo","demos","ISSUED"),("new","permits","ISSUEDATE")]:
    rows = json.loads((ROOT/f"{file}.geojson").read_text())["features"]
    b = gp.GeoDataFrame.from_features([r for r in rows if (r.get("geometry") or {}).get("coordinates")],crs=4326)
    if kind=="new":
        b = b[b.WORKDESC.eq("New Construction") & b.NEW_UNITS.gt(0)]
    else:
        b = b[house_demo(b.DESCRIPTION)]
    b["dt"] = pd.to_datetime(b[date],unit="ms")
    layers["Portland",kind] = b.loc[b.dt.notna(),["dt","geometry"]]

def series(city, radius):
    crs = {"Portland":32610,"Seattle":32610,"Austin":32614,"Chicago":32616,"Cincinnati":32616}[city]
    demo = layers[city,"demo"].to_crs(crs).reset_index(drop=True)
    new = layers[city,"new"].to_crs(crs).reset_index(drop=True)
    hits = demo.sjoin(new, predicate="dwithin",distance=radius)
    gap = (hits.dt_right-hits.dt_left).dt.total_seconds()/86400
    matched = hits[gap.between(-90,730)].groupby(level=0).dt_right.min()
    return counts(matched)

a.to_csv(OUT/"comparison_demolition.csv")
linked = pd.DataFrame(index=a.index[a.index>=2015])
for r in [10,20,30]:
    for city in ["Portland","Seattle","Austin","Chicago","Cincinnati"]:
        linked[f"{city}_{r}"] = series(city,r)
print(linked.to_string())
linked.to_csv(OUT/"comparison_linked.csv")

# Portland internal diagnostics. Freeze zone at July 2021 across all years.
z = gp.read_file(ROOT/"zoning_2021_07.gpkg",columns=["ZONE"])
z.geometry = z.make_valid()
def zone_groups(points):
    hits = points.to_crs(z.crs).sjoin(z,predicate="within")
    hits = hits[~hits.index.duplicated(keep=False)]
    return hits.assign(group=np.select([hits.ZONE.isin(["R5","R7","R2.5"]),
        hits.ZONE.str.startswith("RM",na=False),hits.ZONE.isin(["R10","R20"])],
        ["RIP1","RM","RIP2"],default="other"))
internal = pd.DataFrame(index=linked.index)
for group, frame in zone_groups(layers["Portland","demo"]).groupby("group"):
    internal[group] = counts(frame.dt)
print(internal)
internal.to_csv(OUT/"comparison_internal.csv")

def score(frame,measure):
    result = []
    for name,col in frame.items():
        ref = frame.Portland
        # Predict two pre-reform years using relative changes since the preceding four.
        baseline = col.loc[2015:2018].mean()
        pred = col / baseline * ref.loc[2015:2018].mean()
        actual = ref.loc[2019:2020].mean()
        pre = col.loc[2019:2020].mean()
        row = dict(series=measure,city=name,pre=pre,holdout_prediction=pred.loc[2019:2020].mean(),
            holdout_error_pct=100*(pred.loc[2019:2020].mean()/actual-1),
            rmspe_pre=100*np.sqrt((((pred-ref)/ref).loc[2015:2020]**2).mean()))
        for years in [2,3,5]:
            row[f"post{years}_pct"] = 100*(col.loc[2021:2020+years].mean()/pre-1)
        result.append(row)
    return pd.DataFrame(result)

scores = [score(a,"demo"),score(internal.rename(columns={"RIP1":"Portland"}),"zone")]
for radius in [10,20,30]:
    subset = linked.filter(regex=f"_{radius}$").rename(columns=lambda x:x.split("_")[0])
    scores.append(score(subset,f"linked_{radius}"))
table = pd.concat(scores)
table.to_csv(OUT/"comparison_scores.csv",index=False,float_format="%.3f")
print(table.round(1).to_string(index=False))
