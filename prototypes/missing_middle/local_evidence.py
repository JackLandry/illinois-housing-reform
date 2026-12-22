# ARCHIVED / ILLUSTRATIVE — not called by scripts/rebuild.sh; not a canonical model stage.
# Purpose: Summarize local project counts and observed unit mixes for transfer checks.
# Inputs (observed/estimated/assumed): Local permit/site evidence in CSVs; period and inclusion rules are assumptions.
# Outputs: Aggregated local evidence tables; see README map.
# Pipeline position: none; retained as exploratory research/reproduction code.
# Documentation: local_evidence.md; see also prototypes/missing_middle/README.md for the script map.
# Run from repository root: python3 prototypes/missing_middle/local_evidence.py (check the map for required prior downloads).

"""Compare regional predictions against held-out Illinois permit counts."""
from pathlib import Path
import pandas as pd
import numpy as np
import subprocess
root=Path(__file__).parent
# Build from the same annual place records as parking_il/build_places.R.
cache=Path('data/cache/middle_annual.csv')
archive=Path('data/raw/bps/master_data_set/BPS_Compiled_File_202608.zip')
if not cache.exists() or cache.stat().st_mtime<archive.stat().st_mtime:
    cmd=f"unzip -p {archive} | LC_ALL=C grep -E '^FILE_NAME|,Illinois,' | LC_ALL=C grep -E '^FILE_NAME|,Annual,'"
    with cache.with_suffix('.part').open('wb') as f:
        subprocess.run(['bash','-o','pipefail','-c',cmd],stdout=f,check=True)
    cache.with_suffix('.part').replace(cache)
d=pd.read_csv(cache,encoding='latin1',low_memory=False,dtype={'COUNTY_CODE':str,'FIPS_PLACE_CODE':str})
d=d.query('STATE_NAME=="Illinois" and LOCATION_TYPE=="Place" and 2016<=YEAR<=2025').copy()
d['region']=np.select([d.FIPS_PLACE_CODE=='14000',d.COUNTY_CODE=='031',d.COUNTY_CODE=='043',
    d.COUNTY_CODE.isin(['089','197']),d.COUNTY_CODE.isin(['097','111','093']),
    d.COUNTY_CODE.isin(['119','163'])],['Chicago','Suburban Cook','DuPage','Kane and Will',
    'Lake McHenry Kendall','Madison and St Clair'],'Rest of Illinois')
d['two']=d.BLDGS_2_UNITS
d['four']=d.UNITS_3_4_UNITS-3*d.BLDGS_3_4_UNITS
d['three']=d.BLDGS_3_4_UNITS-d.four
d['one']=d.UNITS_1_UNIT
cols=['two','three','four']
print(d.groupby('region')[['one']+cols].sum())
assert (d[cols]>=0).all().all()
def counts(a,b):
    return d[d.YEAR.between(a,b)].groupby('region')[['one']+cols].sum()
def mix(t):
    return t[cols].div(t[cols].sum(axis=1),axis=0)
pre=counts(2016,2020)
now=counts(2021,2025)
assert now.one.sum()==51404 and now.loc['Chicago','one']==1812
# Total variation is the fraction of buildings that would have to change size
# to match the observed distribution. No later permits enter the predictions.
test=now.copy()
for label,guess in [('regional',mix(pre)),('chicago',mix(pre).loc['Chicago']),
                    ('pooled',mix(pre.drop('Chicago').sum().to_frame().T).iloc[0])]:
    test[label+'_error']=(mix(now)-guess).abs().sum(axis=1)/2
test['buildings']=now[cols].sum(axis=1)
print(test.to_string())
for col in test.filter(like='error'):
    print(col,np.average(test.drop('Chicago')[col],weights=test.drop('Chicago').buildings))
test.join(pre.add_prefix('prior_')).to_csv(root/'local_validation.csv',float_format='%.6f')

# Is the development frequency sample comparable to local markets?
# Scale log features using only Chicago comparison tracts. Measure how close
# each tract is to a Chicago analogue, using Chicago-to-Chicago distances as a yardstick.
training=pd.read_csv('data/cache/middle_training.csv',dtype=str)
b=pd.read_csv('data/cache/il_middle_blocks.csv',dtype={'GEOID20':str,'place_key':str})
b['tract']=b.GEOID20.str[:11]
s=pd.read_csv('prototypes/tod_il/output/il_tract_tod_screen.csv',dtype={'geoid':str}).set_index('geoid')
s['density']=s.hu_2020/b.groupby('tract').acres.sum()
features=['median_value_acs','median_gross_rent','density']
x=np.log(s[features].where(s[features]>0)).replace([np.inf,-np.inf],np.nan).dropna()
places=pd.read_csv(root/'illinois/places.csv',dtype={'place_key':str,'county':str})
geo=d[d.YEAR>=2021].copy()
geo['county']='17'+geo.COUNTY_CODE
geo['place_key']=geo.FIPS_PLACE_CODE.where(~geo.FIPS_PLACE_CODE.isin(['00000','99990']),'county'+geo.county)
places=places.merge(geo[['county','place_key','region']].drop_duplicates(),on=['county','place_key'],validate='one_to_one',suffixes=('_old',''))
assert places.one.sum()==51404
b['homes']=b.HOUSING20
b['growth']=b.gain.clip(upper=40)
loc=b.groupby(['place_key','tract'])[['homes','growth']].sum().reset_index()
for use,w in [('single-family','homes'),('vacant','growth')]:
    ref=x.loc[x.index.isin(training.query('use==@use').tract)]
    print(use,len(ref))
    z=((x-ref.mean())/ref.std()).to_numpy()
    idx=x.index.get_indexer(ref.index)
    dist=np.linalg.norm(z[:,None,:]-z[idx][None,:,:],axis=2)
    dist[idx,np.arange(len(idx))]=np.inf
    near=dist.min(axis=1)
    for quantile in [.5,.9,.95]:
        column=use+str(int(quantile*100))
        supported=x.index[near<=np.quantile(near[idx],quantile)]
        by=loc[w].where(loc.tract.isin(supported),0).groupby(loc.place_key).sum()
        places[column]=places.place_key.map(by/loc.groupby('place_key')[w].sum()).fillna(0)*places.one
support=places.groupby('region')[['one']+list(places.columns[-6:])].sum()
support.iloc[:,1:]=support.iloc[:,1:].div(support.one,axis=0)
print(support.round(3).to_string())
support.to_csv(root/'local_support.csv',float_format='%.6f')

# Reweight each project size's feasible share. In the original run expected
# counts were size probability times number passing the economics/land test.
sizes=pd.read_csv(root/'frequency_mix.csv').set_index('units_byright').weight.to_numpy()
t=pd.read_csv(root/'suburban_choices.csv').query("mode=='Chicago mix' and form=='separate lots' and cost==104 and cap==6")
prior=pd.read_csv(root/'suburban_inputs.csv').query("additional_nonfee_cost==104000 and radius==5000 and discount==0").set_index('county')
freq=pd.read_csv(root/'frequency_estimates.csv').query("pathway=='units_byright'").set_index('use').ratio-1
anchor=pd.read_csv(root/'anchor_summary.csv').query("region=='Illinois' and scenario=='All sites'").iloc[0]
permit,finish=anchor.permits/anchor.net,anchor.finished/anchor.net
rev=pd.read_csv(root/'illinois/collar_update.csv').query("case=='reference'").set_index('county')
for code,name in [('17043','DuPage'),('17089','Kane'),('17197','Will')]:
    ix=places.county==code
    for field in ['residential','infill']:
        places.loc[ix,field]=places.loc[ix,'one']*rev.loc[name,field]/rev.loc[name,'one']
rows=[]
for discount,table in t.groupby('discount'):
    passes=table.set_index('county')[[f'n{i}' for i in range(2,7)]]/sizes
    assert (passes.sub(prior.matched,axis=0)<=1e-5).all().all()
    for region,p in places.groupby('region'):
        if region=='Chicago': continue
        sources={'Suburban Cook':['Suburban Cook'],'DuPage':['DuPage'],
                 'Kane and Will':['Kane','Will'],'Lake McHenry Kendall':['Kane','Will']}.get(region)
        for tail in [0,sizes[3:].sum()]:
            weights=np.r_[mix(now).loc[region].values*(1-tail),sizes[3:]*(tail/sizes[3:].sum())]
            gain=weights@np.arange(1,6)
            for screen in ['matches','extended']:
                planned=avg=np.nan
                if sources:
                    factor=prior.one/prior.mapped
                    if screen=='extended': factor*=prior.available/prior.matched
                    switches=passes.mul(factor,axis=0).loc[sources].sum().values*weights
                    planned=.5*switches@np.arange(1,6)*p.one.sum()/prior.loc[sources,'one'].sum()
                    avg=1+switches@np.arange(1,6)/switches.sum()
                for q in [0,50,90,95]:
                    def extra(field,use):
                        if not q:return 0
                        return (p[field]*p[use+str(q)]/p.one).sum()*freq[use]
                    houses=extra('residential','single-family')
                    vacant=extra('infill','vacant')
                    activity=houses*(avg-1)+vacant*avg
                    rows.append([region,discount,tail,screen,q,p.one.sum(),gain*.01*p.one.sum()*permit,
                                 planned*permit,houses*permit,vacant*permit,activity*permit,
                                 (planned+activity)*permit,(planned+activity)*finish])
result=pd.DataFrame(rows,columns=['region','discount','share_5_6','screen','percentile','one',
    'permits_per_percent_switching','planned_permits','new_replacement_sites','new_infill_sites',
    'activity_permits','permits','finished'])
result.to_csv(root/'local_scenarios.csv',index=False,float_format='%.6f')
sub=result.dropna()
assert len(sub)==192 and (sub.finished<=sub.permits).all()
print(sub.query("discount==0").groupby(['share_5_6','screen','percentile'])[['one','planned_permits','activity_permits','permits','finished']].sum().round().to_string())
