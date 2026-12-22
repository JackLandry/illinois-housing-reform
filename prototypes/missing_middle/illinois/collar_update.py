# ARCHIVED / ILLUSTRATIVE — not called by scripts/rebuild.sh; not a canonical model stage.
# Purpose: Refresh collar-county inputs used in the exploratory Illinois extension.
# Inputs (observed/estimated/assumed): Observed public source records; selected source endpoints/vintage are explicit in code.
# Outputs: Updated collar input tables; see README map.
# Pipeline position: none; retained as exploratory research/reproduction code.
# Documentation: illinois/README.md; see also prototypes/missing_middle/README.md for the script map.
# Run from repository root: python3 prototypes/missing_middle/illinois/collar_update.py (check the map for required prior downloads).

"""Replace three county mixes for a sensitivity check. Preserve original estimates."""
from pathlib import Path
import pandas as pd

out=Path(__file__).parent
permits=pd.read_csv(out/'places.csv')
uses=pd.read_csv(out/'collar_county.csv').set_index('county')
density=pd.read_csv(out/'collar_density.csv')
cols=['residential','greenfield','infill','other']
counties={'Will':17197,'Kane':17089,'DuPage':17043}
rows=[]
for name,code in counties.items():
    p=permits.loc[permits.county.eq(code)]
    rows.append(dict(county=name,case='original',one=p.one.sum(),**p[cols].sum()))
    u=uses.loc[name]
    for r in density.loc[density.county.eq(name)].itertuples():
        assert r.n==u.n and r.farm_or_sparse_vacant+r.developed_vacant+r.vacant_unknown==u.farm+u.vacant
        case={.5:'strict',1:'reference',2:'broad'}[r.homes_per_acre]
        res=u.prior_house+u.other_housing
        values=[res,r.farm_or_sparse_vacant,r.developed_vacant,u.n-res-r.farm_or_sparse_vacant-r.developed_vacant]
        rows.append(dict(county=name,case=case,one=p.one.sum(),**{k:v*p.one.sum()/u.n for k,v in zip(cols,values)}))
t=pd.DataFrame(rows)
unchanged=permits.loc[~permits.county.isin(counties.values()),['one']+cols].sum()
state=t.groupby('case')[['one']+cols].sum()+unchanged
state['county']='Illinois'
result=pd.concat([t,state.reset_index()],ignore_index=True)
assert (result[cols].sum(axis=1).sub(result.one).abs()<.02).all()
result.to_csv(out/'collar_update.csv',index=False,float_format='%.2f')
print(result.round().to_string(index=False))
e=pd.read_csv(out/'collar_economics.csv')
print(e.query('additional_nonfee_cost==104000').groupby(['radius','discount'])[['matched','above']].sum())
