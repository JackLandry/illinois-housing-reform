# ARCHIVED / ILLUSTRATIVE — not called by scripts/rebuild.sh; not a canonical model stage.
# Purpose: Prepare Cook County/Evanston site counts and local comparisons.
# Inputs (observed/estimated/assumed): Observed assessor/tax-lot and permit data; radius/site-match rules are assumptions.
# Outputs: Site comparison tables/CSVs; see README map.
# Pipeline position: none; retained as exploratory research/reproduction code.
# Documentation: evanston_comparison.md; see also prototypes/missing_middle/README.md for the script map.
# Run from repository root: python3 prototypes/missing_middle/suburban_sites.py (check the map for required prior downloads).

"""Shared parcel and price matching for suburban missing-middle scenarios."""
from pathlib import Path
import sqlite3
import pandas as pd
import numpy as np
import geopandas as g
import shapely as sh
from illinois import collar

root=Path(__file__).parent
src=root/'illinois'
def cook_sites():
    # Reuse the identical declaration filter, changing only the county list.
    old=collar.urls
    try:
        collar.urls={'Cook':None}
        sales=collar.sales().copy()
    finally:
        collar.urls=old
    sales['pin10']=sales.PIN.str[:10]
    sales=sales.sort_values(['date_recorded','declaration_id']).drop_duplicates('pin10')
    with sqlite3.connect('file:data/raw/cook_assessor/ptaxsim.db?mode=ro',uri=True) as con:
        con.execute('create temp table sample(pin10 text primary key)')
        con.executemany('insert into sample values (?)',[(p,) for p in sales.pin10])
        geo=pd.read_sql_query('select pin10, geometry from sample join pin_geometry_raw using(pin10) where 2025 between start_year and end_year',con)
    parcels=g.GeoDataFrame(geo,geometry=sh.from_wkt(geo.geometry.to_numpy(),on_invalid='ignore'),crs=4326).to_crs(26916)
    parcels.geometry=parcels.make_valid()
    parcels['sqft']=parcels.area*10.76391
    parcels=parcels.loc[parcels.sqft>0].sort_values('sqft',ascending=False).drop_duplicates('pin10')
    pts=parcels.representative_point().to_crs(4326)
    parcels['x'],parcels['y']=pts.x,pts.y
    blocks=g.read_file('data/raw/tiger/tl_2020_17_tabblock20.zip',columns=['GEOID20','COUNTYFP20'],where="COUNTYFP20 = '031'")
    places=pd.read_csv('data/cache/il_middle_blocks.csv',dtype=str,usecols=['GEOID20','place_key'])
    b=blocks.merge(places,on='GEOID20')
    keys=g.GeoDataFrame(geometry=pts).to_crs(b.crs).sjoin(b,predicate='within')
    parcels['place_key']=keys.place_key
    parcels=parcels.dropna(subset=['place_key'])
    d=sales.merge(parcels.drop(columns='geometry'),on='pin10',validate='one_to_one')
    d['county']=np.where(d.place_key=='14000','Chicago','Suburban Cook')
    print('Cook lot keys and mapped',len(sales),len(d))
    return d

def match(d,radius):
    a=d[d.sqft.between(6000,20000)]
    s=d[d.sqft.between(800,3000)]
    def points(x):
        return g.GeoSeries(g.points_from_xy(x.x,x.y),crs=4326).to_crs(26916).values
    i,j=sh.STRtree(points(s)).query(points(a),predicate='dwithin',distance=radius)
    pairs=pd.DataFrame({'site':a.index[i],'comp':s.index[j]})
    pairs=pairs[abs(d.year.values[pairs.site]-d.year.values[pairs.comp])<=1]
    med=pairs.join(s[['real','sqft']],on='comp').groupby('site').agg(n=('real','size'),q=('real','median'),lot=('sqft','median'))
    return a.join(med).query('n>=10 and sqft>=2*lot')
