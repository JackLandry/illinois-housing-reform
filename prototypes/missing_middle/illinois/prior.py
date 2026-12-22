# ARCHIVED / ILLUSTRATIVE — not called by scripts/rebuild.sh; not a canonical model stage.
# Purpose: Prepare comparison-prior inputs for the Illinois response analysis.
# Inputs (observed/estimated/assumed): Observed input batches; geographic matching choices are assumptions.
# Outputs: Prior-match intermediate tables; see README map.
# Pipeline position: none; retained as exploratory research/reproduction code.
# Documentation: illinois/README.md; see also prototypes/missing_middle/README.md for the script map.
# Run from repository root: python3 prototypes/missing_middle/illinois/prior.py (check the map for required prior downloads).

"""Spatial join to CMAP 2020 with batched multipoint requests."""
from collar import cache,cmap,query,sh,pd,np,g,json
from concurrent.futures import ThreadPoolExecutor
import hashlib

def match(batch):
    xy=batch[['x','y']].round(7).values
    geom=json.dumps(dict(points=xy.tolist()),separators=(',',':'))
    key=hashlib.sha256(geom.encode()).hexdigest()[:20]
    args=dict(geometryType='esriGeometryMultipoint',geometry=geom,
        spatialRel='esriSpatialRelIntersects',inSR=4326,outSR=4326,outFields='OBJECTID,LANDUSE,PLATTED',f='geojson')
    try:
        records=query(cache/f'lui_{key}.json',cmap,**args)
    except json.JSONDecodeError:
        # Large polygon responses can be truncated at 8 MB.
        records=query(cache/f'lui_{key}_simplified.json',cmap,maxAllowableOffset=.000005,**args)
    shapes=sh.make_valid([sh.from_geojson(json.dumps(r['geometry'])) for r in records if r['geometry']])
    attrs=[r['properties'] for r in records if r['geometry']]
    pos,idx=sh.STRtree(shapes).query(sh.points(xy),predicate='within')
    return pd.DataFrame([dict(row=batch.index[i],**attrs[j]) for i,j in zip(pos,idx)],columns=['row','OBJECTID','LANDUSE','PLATTED'])
if __name__=='__main__':
    d=pd.read_csv(cache/'sales.csv',dtype={'PIN':str})
    pts=d.dropna(subset=['x']).sort_values(['county','x','y'])
    with ThreadPoolExecutor(5) as pool:
        land=pd.concat(pool.map(match,[pts.iloc[i:i+45] for i in range(0,len(pts),45)]))
    land=land.drop_duplicates('row',keep=False)
    d=d.join(land.set_index('row'))
    print(pd.crosstab(d.LANDUSE.fillna('missing'),d.county))
    d.to_csv(cache/'sites.csv',index=False)
