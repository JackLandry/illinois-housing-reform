# ARCHIVED / ILLUSTRATIVE — not called by scripts/rebuild.sh; not a canonical model stage.
# Purpose: Calculate exploratory Illinois missing-middle site response estimates.
# Inputs (observed/estimated/assumed): Observed local site/permit inputs plus assumed treatment radius, cap, weighting, transfer and retention settings.
# Outputs: Estimated scenario/intermediate tables; see README map.
# Pipeline position: none; retained as exploratory research/reproduction code.
# Documentation: illinois.md; see also prototypes/missing_middle/README.md for the script map.
# Run from repository root: python3 prototypes/missing_middle/illinois/estimates.py (check the map for required prior downloads).

"""Illinois one-unit geography and site history scenarios. Run from repository root."""
import pandas as pd
import numpy as np
from pathlib import Path
out=Path(__file__).parent
def read(name):
    return pd.read_csv(name,dtype={'place_key':str,'GEOID20':str,'geoid':str})
p=read('prototypes/parking_il/output/permits_by_place.csv').set_index('place_key').query('one>0').copy()
assert p.index.is_unique and p.one.sum()==51404
p['region']=np.select([p.index=='14000',p.county==17031,p.county==17043,p.county.isin([17089,17093,17097,17111,17197]),p.county.isin([17119,17163])],
    ['Chicago','Suburban Cook','DuPage','Kane, Kendall, Lake, McHenry, Will','Madison and St. Clair'],'Other Illinois')
b=read('data/cache/il_middle_blocks.csv')
c=read('data/cache/il_middle_matches.csv').dropna(subset=['place_key']).copy()
c['prior']=c.old.fillna(c.parent)
c['residential']=c.prior.between(202,212)|c.prior.isin([234,278,295,297,299,315])
c['open_land']=c.prior.isin([100,190,241,239,200])
c['house']=c.prior.between(202,209)|c.prior.isin([234,278])
c['other']=~(c.residential|c.open_land)
c['area']=np.where(c.place_key.eq('14000'),'Chicago','Suburban Cook')
c['growth']=pd.cut(c.gain,[-1,0,2,9,np.inf],labels=['0','1-2','3-9','10+'])
c['n']=1
acs=read('prototypes/parking_il/output/tract_homes_by_size.csv').set_index('geoid')
recent=acs.since2020_one/(acs.since2020_one+acs.since2020_small+acs.since2020_large)
fallback=acs.all_one/(acs.all_one+acs.all_small+acs.all_large)
b['weight']=b.GEOID20.str[:11].map(recent.fillna(fallback)).fillna(.5)
def edge(df,d,near):
    return (df.density<d)&(df.nearby<near)
def classify(d=1,near=300,cap=40,weighted=True,transfer=1,retain_other=True,pool=True):
    # Share of positive address growth in low-density surroundings, by reporting place.
    w=b.gain.clip(upper=cap)*(b.weight if weighted else 1)
    key=b.place_key
    ratio=(w*edge(b,d,near)).groupby(key).sum()/w.groupby(key).sum()
    # Fall back to unweighted gains if ACS allocation has zero mass.
    ratio=ratio.fillna((b.gain*edge(b,d,near)).groupby(key).sum()/b.gain.groupby(key).sum())
    z=p.copy()
    z['low_density_growth']=ratio
    c['greenfield']=c.open_land & (edge(c,d,near)|c.prior.eq(239))
    c['infill']=c.open_land & ~c.greenfield
    c['ratio']=c.place_key.map(ratio)
    c['band']=pd.cut(c.ratio,[-1,.1,.3,.6,1],labels=['0-10','10-30','30-60','60-100'])
    z['band']=pd.cut(z.low_density_growth,[-1,.1,.3,.6,1],labels=c.band.cat.categories)
    fields=['residential','greenfield','infill','other']
    local=c.groupby('place_key')[fields].mean()
    sub=c[c.area!='Chicago']
    # Preserve a residual for nonresidential and ambiguous sites.
    rates=sub.groupby('band',observed=True).residential.mean()
    r=z.band.map(rates).astype(float)*transfer
    z['residential']=r
    rates_other=sub.groupby('band',observed=True).other.mean()
    z['other']=(sub.other.mean() if pool else z.band.map(rates_other).astype(float)) if retain_other else 0.
    z['greenfield']=(1-r-z.other)*z.low_density_growth
    z['infill']=(1-r-z.other)*(1-z.low_density_growth)
    direct=(z.county==17031)&z.index.isin(local.index)
    z.loc[direct,fields]=local.reindex(z.index[direct])
    z['method']=np.where(direct,'Cook parcel mix','scenario')
    z.loc[z.residential.isna(),'method']='unknown'
    z.loc[z.method=='unknown',fields]=[0,0,0,1]
    assert np.allclose(z[fields].sum(axis=1),1)
    z[fields]=z[fields].mul(z.one,axis=0)
    return z
fields=['residential','greenfield','infill','other']
def summary(z):
    return z[['one']+fields].sum()
variants={'other by band':dict(pool=False),'force all outside sites into three groups':dict(retain_other=False),'strict':dict(d=.5,near=150),'broad':dict(d=2,near=500),'no ACS':dict(weighted=False),
          'no cap':dict(cap=None),'cap 10':dict(cap=10),'no outside replacements':dict(transfer=0),
          'half outside rate':dict(transfer=.5),'reference':{}}
checks=pd.DataFrame({k:summary(classify(**v)) for k,v in variants.items()}).T
checks.to_csv(out/'sensitivity.csv',float_format='%.2f')
print(checks.round().to_string())
z=classify()
z.sort_values('one',ascending=False).to_csv(out/'places.csv',float_format='%.4f')
regions=z.groupby('region')[['one','small','large']+fields].sum()
regions.to_csv(out/'regions.csv',float_format='%.2f')
print(regions.round().to_string())
cols=['n','house','residential','greenfield','infill','other']
for k in ['area','growth','band','place_key']:
    a=c if k!='band' else c[c.area!='Chicago']
    t=a.groupby(k,observed=True)[cols].sum()
    assert (t[fields].sum(axis=1)==t.n).all()
    if k=='place_key':
        t=t.join(p.place).sort_values('n',ascending=False)
    else: print(t.to_string())
    t.to_csv(out/f'cook_{k}.csv')
print(z.groupby('method').one.sum())
# Hold out each suburban municipality, including all of its properties.
sub=c[(c.area=='Suburban Cook')&c.band.notna()].copy()
totals=sub.groupby('band',observed=True)[['n','residential','other']].sum()
hold=sub.groupby(['place_key','band'],observed=True)[cols].sum().reset_index().set_index('place_key')
pool=totals.reindex(hold.band)
pool.index=hold.index
hold['pred_res']=(pool.residential-hold.residential)/(pool.n-hold.n)
hold['pred_other']=(sub.other.sum()-hold.other)/(len(sub)-hold.n)
hold['pred_green']=(1-hold.pred_res-hold.pred_other)*hold.index.map(c.groupby('place_key').ratio.first())
hold['pred_infill']=1-hold.pred_res-hold.pred_green-hold.pred_other
hold=hold.dropna().join(z.place)
hold.to_csv(out/'validation.csv',float_format='%.4f')
for actual,pred in zip(fields[:3],['pred_res','pred_green','pred_infill']):
    err=hold[pred]*hold.n-hold[actual]
    print(actual,'observed, predicted, weighted absolute error',hold[actual].sum()/hold.n.sum(),
          (hold[pred]*hold.n).sum()/hold.n.sum(),err.abs().sum()/hold.n.sum())
print('holdout',hold.n.sum(),len(hold))
print('outside cook groups',z[z.method=='scenario'].groupby('band',observed=True).one.sum())
