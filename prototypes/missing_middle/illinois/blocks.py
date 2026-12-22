# ARCHIVED / ILLUSTRATIVE — not called by scripts/rebuild.sh; not a canonical model stage.
# Purpose: Prepare block/address geography inputs for the Illinois site model.
# Inputs (observed/estimated/assumed): Observed Census block and address-count sources; spatial joins are processing choices.
# Outputs: Illinois block-level intermediate files; see README map.
# Pipeline position: none; retained as exploratory research/reproduction code.
# Documentation: illinois/README.md; see also prototypes/missing_middle/README.md for the script map.
# Run from repository root: python3 prototypes/missing_middle/illinois/blocks.py (check the map for required prior downloads).

"""Build local analysis cache from Census blocks, address lists and place identifiers."""
from pathlib import Path
import subprocess
import pandas as pd
import geopandas as g
import shapely as sh
import numpy as np
raw=Path('data/raw')
pl=subprocess.Popen(['unzip','-p',raw/'decennial_pl/il2020.pl.zip','ilgeo2020.pl'],stdout=subprocess.PIPE)
places=pd.read_csv(pl.stdout,sep='|',header=None,usecols=[2,9,29,30],dtype=str,encoding='latin1')
assert pl.wait()==0
places=places.loc[places[2]=='750'].set_index(9)
places['place_key']=places[29].where(places[30].str.startswith('C',na=False),'county'+places.index.str[:5])
def addresses(name):
    a=pd.read_csv(next((raw/'addcount'/name).glob('17*')),sep='|',dtype={'BLOCK_GEOID':str})
    a.columns=a.columns.str.strip().str.replace('_',' ')
    return a.groupby(a['BLOCK GEOID'].str[:15])['TOTAL HOUSING UNITS'].sum()
b=g.read_file(raw/'tiger/tl_2020_17_tabblock20.zip',columns=['GEOID20','ALAND20','HOUSING20','INTPTLON20','INTPTLAT20','UR20']).set_index('GEOID20')
b['place_key']=places.place_key
b['gain']=addresses('2026').subtract(addresses('2020'),fill_value=0).clip(lower=0)
b['gain']=b.gain.fillna(0)
b['acres']=b.ALAND20/4046.856
b['density']=b.HOUSING20/b.acres.clip(lower=.1)
# Count nearby pre-period homes by internal point, for neighborhood context.
pts=g.GeoSeries(g.points_from_xy(b.INTPTLON20.astype(float),b.INTPTLAT20.astype(float)),crs=4326).to_crs(5070).values
i,j=sh.STRtree(pts).query(pts,predicate='dwithin',distance=500)
b['nearby']=np.bincount(i,weights=b.HOUSING20.to_numpy()[j],minlength=len(b))
print(b[['gain','HOUSING20']].sum(),b.place_key.isna().sum(),flush=True)
c=pd.read_csv('data/cache/il_middle_cook.csv',dtype={'key':str}).dropna(subset=['x','y'])
c=g.GeoDataFrame(c,geometry=g.points_from_xy(c.x,c.y),crs=4326).to_crs(b.crs)
m=c.sjoin(b[b.index.str.startswith('17031')],how='left',predicate='within')
assert len(m)==len(c)
m.drop(columns='geometry').to_csv('data/cache/il_middle_matches.csv',index=False)
b.drop(columns='geometry').to_csv('data/cache/il_middle_blocks.csv')
