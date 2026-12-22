# ARCHIVED / ILLUSTRATIVE — not called by scripts/rebuild.sh; not a canonical model stage.
# Purpose: Query local Cook County data used by the exploratory Illinois site analysis.
# Inputs (observed/estimated/assumed): Observed Cook County public data service; query is specified in the script.
# Outputs: Cook County local intermediate data; see README map.
# Pipeline position: none; retained as exploratory research/reproduction code.
# Documentation: illinois/README.md; see also prototypes/missing_middle/README.md for the script map.
# Run from repository root: python3 prototypes/missing_middle/illinois/cook.py (check the map for required prior downloads).

"""Link recent Cook houses to prior assessment and current location. Keep parcel rows local."""
import sqlite3
from pathlib import Path
import pandas as pd
import shapely as sh
root = Path('data/raw/cook_assessor')
db = sqlite3.connect(f'file:{root}/ptaxsim.db?mode=ro',uri=True)
homes = pd.concat([c.loc[c.char_yrblt.between(2021,2025) & c.char_use.eq('Single-Family')]
    for c in pd.read_csv(next(root.glob('cook_residential*.csv')),dtype={'pin':str,'class':str,'char_apts':str},chunksize=100000)])
homes = homes.drop_duplicates('pin').copy()
homes['key']=homes.pin.str[:10]
db.execute('create temp table new(key text primary key)')
db.executemany('insert into new values (?)',[(p,) for p in homes.key.unique()])
def query(sql):
    return pd.read_sql_query(sql,db)
coords=query('select key,longitude x,latitude y from new join pin_geometry_raw on pin10=key where 2025 between start_year and end_year')
prev=query('select substr(pin,1,10) key, max(class) old from pin where year=2020 group by 1')
d=homes.merge(coords,how='left').merge(prev,how='left')
print(len(d),d.x.isna().sum(),d.old.value_counts(dropna=False).head(25),flush=True)
# Locate replatted properties in their parent parcels using the 2025 center point.
idx=d.index[d.old.isna() & d.x.notna()]
pts=sh.points(d.loc[idx,'x'],d.loc[idx,'y'])
tree=sh.STRtree(pts)
lookup=dict(zip(prev.key,prev.old))
for batch in pd.read_sql_query('select pin10,geometry from pin_geometry_raw where 2020 between start_year and end_year',db,chunksize=40000):
    i,j=tree.query(sh.from_wkt(batch.geometry.to_numpy(),on_invalid='ignore'),predicate='contains')
    if len(i):
        d.loc[idx[j],'parent']=batch.pin10.map(lookup).to_numpy()[i]
print(d.parent.value_counts(dropna=False).head(25))
d[['x','y','char_yrblt','old','parent','key']].to_csv('data/cache/il_middle_cook.csv',index=False)
