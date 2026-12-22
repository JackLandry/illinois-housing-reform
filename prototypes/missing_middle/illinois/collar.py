# ARCHIVED / ILLUSTRATIVE — not called by scripts/rebuild.sh; not a canonical model stage.
# Purpose: Acquire/prepare collar-county sales evidence for Illinois transfer checks.
# Inputs (observed/estimated/assumed): Observed public sales/assessor records; geography and filters are explicit.
# Outputs: Collar-area intermediate data; see README map.
# Pipeline position: none; retained as exploratory research/reproduction code.
# Documentation: illinois/README.md; see also prototypes/missing_middle/README.md for the script map.
# Run from repository root: python3 prototypes/missing_middle/illinois/collar.py (check the map for required prior downloads).

"""County parcel locations for new single-family transfer declarations. Run at repo root."""
import json,subprocess,urllib.parse
from pathlib import Path
import pandas as pd
import geopandas as g
import shapely as sh
import numpy as np

out=Path(__file__).parent
cache=Path('data/cache/il_collar')
cache.mkdir(exist_ok=True)
urls=dict(zip(['Will','DuPage','Kane'],["https://gis.willcountyillinois.com/server/rest/services/HistoricParcels/Historic_Parcels/MapServer/0","https://gis.dupageco.org/arcgis/rest/services/DuPage_County_IL/ParcelsWithRealEstateCC/MapServer/0","https://gistech.countyofkane.org/arcgis/rest/services/KanePINList/MapServer/0"]))
cmap='https://services5.arcgis.com/LcMXE3TFhi1BSaCY/arcgis/rest/services/LUI20_geodatabase_v1_CMAP/FeatureServer/0'

def query(path,url,**params):
    if not path.exists():
        request=url+'/query?'+urllib.parse.urlencode(params)
        raw=subprocess.check_output(['curl','-fsSL','--max-time','90','--retry','3',request])
        doc=json.loads(raw)
        if 'error' in doc: raise ValueError(doc['error'])
        assert not doc.get('exceededTransferLimit')
        path.write_bytes(raw)
    return json.loads(path.read_bytes())['features']

def sales():
    d=pd.concat([pd.read_csv(f,dtype={'line_1_primary_pin':str}) for f in sorted(Path('data/raw/new_construction_values_il').glob('sales20*.csv'))])
    d=d.rename(columns={'line_1_county':'county','line_1_city':'city','line_13_net_consideration':'price'})
    d=d.loc[d.county.isin(urls)&d.line_9_new_construction&~d.line_9_major_remodeling&
            ~d.filter(regex='^line_10').any(axis=1)&d.price.gt(0)&d.line_2_total_parcels.eq(1)&
            d.line_8_current_use.eq('B')&d['_203_a_line_8_fair_reflection'].ne(False)].copy()
    d['PIN']=d.line_1_primary_pin.str.replace(r'\D','',regex=True)
    d['year']=d.date_recorded.str[:4].astype(int)
    d['real']=d.price*315.605/d.year.map(dict(enumerate([278.802,296.797,306.746,315.605,324.054],2021)))
    print(d.groupby(['county',d.PIN.str.len()]).size(),flush=True)
    return d.sort_values(['date_recorded','declaration_id']).drop_duplicates(['county','PIN'])

def locate(d):
    rows=[]
    for name,url in urls.items():
        pins=sorted(d.loc[d.county==name,'PIN'].dropna().unique())
        for i in range(0,len(pins),100):
            clause='PIN IN ('+','.join("'"+p+"'" for p in pins[i:i+100])+')'
            records=query(cache/f'{name}{i}.json',url,where=clause,outFields='PIN',outSR=4326,f='geojson')
            rows.extend((name,r['properties']['PIN'],sh.from_geojson(json.dumps(r['geometry']))) for r in records if r['geometry'])
            if i%1000==0: print(name,i,len(rows),flush=True)
    parcels=g.GeoDataFrame(rows,columns=['county','PIN','geometry'],geometry='geometry',crs=4326).to_crs(26916)
    parcels['geometry']=parcels.make_valid()
    parcels['sqft']=parcels.area*10.76391
    parcels=parcels.sort_values('sqft',ascending=False).drop_duplicates(['county','PIN'])
    points=parcels.representative_point().to_crs(4326)
    parcels['x']=points.x
    parcels['y']=points.y
    linked=d.merge(pd.DataFrame(parcels.drop(columns='geometry')),how='left')
    print(linked.groupby('county').x.agg(['size','count']))
    linked.to_csv(cache/'sales.csv',index=False)
if __name__=='__main__': locate(sales())
