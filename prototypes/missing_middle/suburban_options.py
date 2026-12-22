# ARCHIVED / ILLUSTRATIVE — not called by scripts/rebuild.sh; not a canonical model stage.
# Purpose: Compare assumed reform options for suburban missing-middle development.
# Inputs (observed/estimated/assumed): Observed local housing/market inputs where noted; option shares and reform designs are assumptions.
# Outputs: Scenario option CSVs; see README map.
# Pipeline position: none; retained as exploratory research/reproduction code.
# Documentation: options.md; see also prototypes/missing_middle/README.md for the script map.
# Run from repository root: python3 prototypes/missing_middle/suburban_options.py (check the map for required prior downloads).

"""Compare one through six homes at each matched site. Publish aggregates only."""
import numpy as np
import pandas as pd
from suburban_sites import root,src,cook_sites,match

cook=cook_sites().reset_index(drop=True)
outer=pd.read_csv('data/cache/il_collar/sites.csv',low_memory=False).dropna(subset=['LANDUSE']).reset_index(drop=True)
counts=pd.concat([outer,cook]).groupby('county').size()
z=pd.concat([match(d,5000) for d in [outer,cook]],ignore_index=True)
z=z.loc[z.county!='Chicago'].copy()
prior=pd.read_csv(root/'suburban_inputs.csv').query('radius==5000 and additional_nonfee_cost==104000 and discount==0').set_index('county')
assert (counts[prior.index]==prior.mapped).all()
assert (z.groupby('county').size().sort_index()==prior.matched.sort_index()).all()
# One 2,000 sf house versus n 1,500 sf units. At n=2 this reproduces
# the prior $104k incremental cost, then adds $156k per further home.
mix=pd.read_csv(root/"frequency_mix.csv").set_index("units_byright").weight
rows=[]
for form in ['separate lots','stacked']:
    for cost in [79,104,154]:
        for discount in [0,.1,.2]:
            margin=[np.zeros(len(z))]
            for n in range(2,7):
                fits=z.sqft>=n*z.lot if form=='separate lots' else n*1500<=3*z.sqft
                gain=.782*(n*z.q*(1-discount)-z.real)-50000*(n-1)-cost*(1500*n-2000)
                margin.append(np.where(fits,gain,-np.inf))
            for cap in range(2,7):
                choice=np.argmax(margin[:cap],axis=0)+1
                t=pd.crosstab(z.county,choice).reindex(columns=range(1,7),fill_value=0)
                if cap==2 and cost==104 and discount==0:
                    assert (t[2]==prior.above.reindex(t.index)).all()
                # Alternative: a single product type is considered, with
                # probabilities from Chicago RT permits conditional on 2..cap.
                weights=mix.loc[2:cap]/mix.loc[2:cap].sum()
                feasible=pd.DataFrame({i:((margin[i-1]>0)*weights[i] if i<=cap else 0.)
                                       for i in range(2,7)},index=z.index)
                feasible[1]=1-feasible.sum(axis=1)
                observed=feasible.groupby(z.county).sum()[list(range(1,7))]
                for mode,table in [('best margin',t),('Chicago mix',observed)]:
                    for county,row in table.iterrows():
                        assert np.isclose(row.sum(),prior.loc[county,'matched'])
                        rows.append([mode,form,cost,discount,cap,county,*row.values])
options=pd.DataFrame(rows,columns=['mode','form','cost','discount','cap','county']+[f'n{i}' for i in range(1,7)])
options.to_csv(root/'suburban_choices.csv',index=False)

# Same county baselines and substitution coverage as the duplex analysis.
p=pd.read_csv(src/'places.csv',dtype={'place_key':str})
p=p[p.place_key!='14000'].copy()
p['county']=p.county.map({17031:'Suburban Cook',17043:'DuPage',17089:'Kane',17197:'Will',
                          17097:'Lake',17111:'McHenry',17093:'Kendall'})
base=p.groupby('county')[['one','residential','infill']].sum()
rev=pd.read_csv(src/'collar_update.csv').query("case=='reference' and county!='Illinois'").set_index('county')
base.update(rev[['residential','infill']])
assert base.one.sum()==32337
freq=pd.read_csv(root/'frequency_estimates.csv').query("pathway=='units_byright'").set_index('use').ratio-1
anchor=pd.read_csv(root/'anchor_summary.csv').query("region=='Illinois' and scenario=='All sites'").iloc[0]
permit,finish=anchor.permits/anchor.net,anchor.finished/anchor.net
old=pd.read_csv(root/'suburban_results.csv').query("market=='Suburbs' and radius==5000 and uptake==.5")
results=[]
for keys,d in options.groupby(['mode','form','cost','discount','cap']):
    d=d.set_index('county')
    switches=d[['n2','n3','n4','n5','n6']].sum(axis=1)
    added=sum((i-1)*d[f'n{i}'] for i in range(2,7))
    for screen in ['matched_only','extended']:
        factor=prior.one*.5/prior.mapped
        if screen=='extended':
            factor*=prior.available/prior.matched
        gains=(added*factor).to_frame('extra')
        gains['switches']=switches*factor
        proxy=gains.loc[['Will','Kane']].sum()/base.loc[['Will','Kane'],'one'].sum()
        for market in base.index.difference(gains.index):
            gains.loc[market]=proxy*base.loc[market,'one']
        # Additional projects need not look like profitable substitutions.
        # Show two size assumptions and keep incidence independent of uptake.
        avg=1+gains.extra.div(gains.switches.replace(0,np.nan)).fillna(1)
        assert avg.between(2,keys[4]+1e-8).all()
        planned=gains.extra.sum()
        for share in [0,.05,.1,.25,.5,1]:
            houses=share*base.residential*freq['single-family']
            empty=share*base.infill*freq['vacant']
            for size,units in [('two',2),('same mix',avg)]:
                activity=((houses+empty)*units-houses).sum()
                total=planned+activity
                results.append([*keys,screen,share,size,planned*permit,houses.sum()*permit,
                                empty.sum()*permit,activity*permit,total*permit,total*finish])
r=pd.DataFrame(results,columns=['mode','form','cost','discount','cap','screen','frequency_share','new_site_size',
    'planned_gain','new_replacement_sites','new_infill_sites','activity_gain','permits','finished'])
check=r.query("cap==2 and frequency_share==0").merge(old,on=['screen','discount'],suffixes=('','_old'))
check=check[check.cost*1000==check.cost_old]
assert len(check)==144 and np.allclose(check.permits,check.permits_old,atol=.00001)
assert np.allclose(r.planned_gain+r.activity_gain,r.permits) and (r.finished<=r.permits).all()
r.to_csv(root/'suburban_options.csv',index=False,float_format='%.6f')
print(r.query("cap==6 and frequency_share==.1 and cost==104 and new_site_size=='same mix'").round(1).to_string(index=False))
