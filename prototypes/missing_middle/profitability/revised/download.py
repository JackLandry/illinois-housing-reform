# ARCHIVED / ILLUSTRATIVE — not called by scripts/rebuild.sh; not a canonical model stage.
# Purpose: Acquire the source inputs for the revised Chicago profitability analysis.
# Inputs (observed/estimated/assumed): Public sale/permit/assessor sources enumerated in the revised README.
# Outputs: Local raw/cache inputs in the profitability/revised data locations.
# Pipeline position: none; retained as exploratory research/reproduction code.
# Documentation: profitability/revised/README.md; see also prototypes/missing_middle/README.md for the script map.
# Run from repository root: python3 prototypes/missing_middle/profitability/revised/download.py (check the map for required prior downloads).

"""Cook County Assessor condo transfers. No buyer or seller names requested."""
from pathlib import Path
import subprocess, urllib.parse, csv
dest=Path('data/cache/middle_profit')
dest.mkdir(parents=True,exist_ok=True)
for year in range(2021,2024):
    target=dest/f'cook_condos_{year}.csv'
    if target.exists():
        continue
    params={'$select':'pin,sale_date,sale_price,doc_no,is_multisale,num_parcels_sale',
            '$where':f"class='299' and township_code in ('70','71','72','73','74','75','76','77') and sale_date >= '{year}-01-01' and sale_date < '{year+1}-01-01' and sale_price >= 40000 and sale_filter_deed_type=false and sale_filter_same_sale_within_365=false",
            '$order':'sale_date,row_id','$limit':100000}
    url='https://datacatalog.cookcountyil.gov/resource/wvhk-k5uv.csv?'+urllib.parse.urlencode(params)
    tmp=target.with_suffix('.part')
    subprocess.run(['curl','-fsSL','--retry','3',url,'-o',str(tmp)],check=True)
    with tmp.open() as f:
        n=sum(1 for row in csv.DictReader(f))
    assert 0<n<100000
    print(year,n,flush=True)
    tmp.replace(target)
