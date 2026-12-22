# ARCHIVED / ILLUSTRATIVE — not called by scripts/rebuild.sh; not a canonical model stage.
# Purpose: Estimate suburban missing-middle response using the local project evidence.
# Inputs (observed/estimated/assumed): Observed Evanston/suburban sale, assessor and permit inputs; model specification and transfer assumptions are estimated/assumed.
# Outputs: Suburban scenario tables; see README map.
# Pipeline position: none; retained as exploratory research/reproduction code.
# Documentation: suburban.md; see also prototypes/missing_middle/README.md for the script map.
# Run from repository root: python3 prototypes/missing_middle/suburban.py (check the map for required prior downloads).

"""Calibrate a duplex substitution scenario against the fixed-site Chicago response."""
import pandas as pd
import numpy as np
from suburban_sites import root,src,cook_sites,match

cook=cook_sites().reset_index(drop=True)
# Keep collar counties' comparison pool unchanged. Cook prices come from
# Cook alone, including the city. City standard lots are too rare to anchor a ratio.
econ=pd.read_csv(src/'collar_economics.csv')
mapped=pd.read_csv(src/'collar_county.csv').set_index('county').n.to_dict()
sub=cook[cook.county=='Suburban Cook']
mapped['Suburban Cook']=len(sub)
rows=[]
for radius in econ.radius.unique():
    z=match(cook,radius).query("county=='Suburban Cook'")
    for cost in econ.additional_nonfee_cost.unique():
        for discount in econ.discount.unique():
            budget=.782*(2*z.q*(1-discount)-z.real)-50000
            rows.append(dict(county='Suburban Cook',radius=radius,additional_nonfee_cost=cost,
                         discount=discount,available=sub.sqft.between(6000,20000).sum(),
                         matched=len(z),above=(budget>=cost).sum()))
econ=pd.concat([econ,pd.DataFrame(rows)],ignore_index=True)
econ['mapped']=econ.county.map(mapped)
assert (econ.above<=econ.matched).all() and (econ.matched<=econ.available).all()
assert (econ.available<=econ.mapped).all() and (econ.matched>0).all()
places=pd.read_csv(src/'places.csv',dtype={'place_key':str})
places['market']=places.county.map({17031:'Suburban Cook',17043:'DuPage',17089:'Kane',
                                     17197:'Will',17097:'Lake',17111:'McHenry',17093:'Kendall'})
places.loc[places.place_key=='14000','market']='Chicago'
places['market']=places.market.fillna('Outside area')
base=places.groupby('market')[['one','residential']].sum()
assert base.one.sum()==51404 and base.loc[list(mapped),'one'].sum()==22039
rev=pd.read_csv(src/'collar_update.csv').query("case=='reference' and county!='Illinois'").set_index('county')
assert (base.loc[rev.index,'one']==rev.one).all()
base.loc[rev.index,'residential']=rev.residential
sizes=pd.read_csv(root/'anchor_sizes.csv').set_index('use').extra
# All sites is the prior fixed-site counterfactual with updated prior use.
base['chicago_gain']=base.residential*sizes['single-family']+(base.one-base.residential)*sizes['vacant']
anchor=pd.read_csv(root/'anchor_summary.csv').query("region=='Illinois' and scenario=='All sites'").iloc[0]
permit=anchor.permits/anchor.net
finish=anchor.finished/anchor.net
assert 0<finish<permit<1
econ=econ.join(base,on='county')
econ['matched_share']=econ.above/econ.matched
# Strict screen credits observed matches only. Extension assumes equal feasibility
# on unmatched standard lots. Compact and out-of-range parcels get no uplift.
econ['matched_only']=econ.above/econ.mapped
econ['extended']=econ.matched_share*econ.available/econ.mapped
assert econ.matched_only.le(econ.extended+1e-10).all()
fields=['county','radius','additional_nonfee_cost','discount','mapped','available','matched','above',
        'one','chicago_gain','matched_share','matched_only','extended']
econ[fields].to_csv(root/'suburban_inputs.csv',index=False,float_format='%.6f')
results=[]
for (radius,cost,discount),v in econ.groupby(['radius','additional_nonfee_cost','discount']):
    assert set(v.county)==set(mapped) and len(v)==4
    v=v.set_index('county')
    for screen in ['matched_only','extended']:
        for uptake in [.25,.5,1.]:
            adj=v[screen]*v.one*uptake
            # For three unobserved counties, borrow the pooled outer-county gain per permit.
            proxy=adj[['Kane','Will']].sum()/v.one[['Kane','Will']].sum()
            gains=adj.to_dict()
            for market in ['Lake','McHenry','Kendall']:
                gains[market]=base.loc[market,'one']*proxy
            for name,keys in [(k,[k]) for k in gains]+[('Measured',list(mapped)),('Suburbs',list(gains))]:
                n=base.loc[keys,'one'].sum()
                gain=sum(gains[k] for k in keys)
                reference=base.loc[keys,'chicago_gain'].sum()
                assert 0<=gain<=n
                results.append([name,radius,cost,discount,screen,uptake,n,reference,gain,gain/reference,
                                gain*permit,gain*finish])
r=pd.DataFrame(results,columns=['market','radius','cost','discount','screen','uptake','one','chicago_gain',
                               'gain','transfer','permits','finished'])
r.to_csv(root/'suburban_results.csv',index=False,float_format='%.6f')
s=r.query("radius==5000 and cost==104000 and uptake==.5")
print(s.query("market in ['Measured','Suburbs']").round(4).to_string(index=False))
print(s.query("discount==0 and screen=='matched_only'").round(4).to_string(index=False))
