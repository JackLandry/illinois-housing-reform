"""Run from repo root with PTAXSIM 2025.0.0 installed. Prints only aggregates."""
import csv
import io
import re
import sqlite3
import subprocess
from urllib.parse import urlencode

query = urlencode({
    "$select": "year,keypin,pins,class_es,tot_units,egi,noi,yearbuilt,finalmarketvalue,sap",
    "$where": "sheet like '%Multifamily%' and yearbuilt>=2015",
    "$limit": 50000,
})
url = "https://datacatalog.cookcountyil.gov/resource/csik-bsws.csv?" + query
raw = subprocess.check_output(["curl", "-fsSL", url], text=True)
records = list(csv.DictReader(io.StringIO(raw)))
assert 0 < len(records) < 50000
db = sqlite3.connect("file:data/raw/cook_assessor/ptaxsim.db?mode=ro", uri=True)
rows = []
seen = set()
for r in records:
    if (r["year"] != "2024" or not r["class_es"].startswith("3-")
            or float(r["tot_units"] or 0) < 7 or r["sap"]):
        continue
    pins = set(re.findall(r"\d{14}", r["pins"].replace("-", "")))
    if not pins or r["keypin"].replace("-", "") not in pins:
        continue
    data = [db.execute("SELECT tax_bill_total,av_clerk,class FROM pin WHERE year=2024 AND pin=?",
                       (pin,)).fetchone() for pin in pins]
    if not all(x and x[2].startswith("3") for x in data):
        continue
    tax = sum(x[0] for x in data)
    # Clerk assessment converted to a full-value equivalent at 10%.
    clerk = 10 * sum(x[1] for x in data)
    value, egi, noi = [float(r[k] or 0) for k in ("finalmarketvalue", "egi", "noi")]
    if min(tax, clerk, value, egi, noi) <= 0:
        continue
    assert not seen.intersection(pins), "Check repeated parcels before pooling"
    seen.update(pins)
    rows.append((float(r["tot_units"]), value, egi, egi-noi, tax, clerk, float(r["yearbuilt"])))

print("Vintage, properties, units, tax/valuation, tax/clerk equivalent, total expenses/EGI,"
      " residual using bills, residual using uniform tax load")
for end in (2021, 2024):
    sample = [x for x in rows if x[-1] <= end]
    units, value, income, expenses, bills, clerk, _ = map(sum, zip(*sample))
    print(f"2015-{end}, {len(sample)}, {units:.0f}, {bills/value:.3%}, {bills/clerk:.3%},"
          f" {expenses/income:.3%}, {(expenses-bills)/income:.3%},"
          f" {(expenses-value*bills/clerk)/income:.3%}")

# Broader comparison, all vintages. Location inferred from township prefix.
print("Chicago flag, parcels, tax/clerk equivalent (all 3-15, 3-18, 3-91 and 3-97)")
for row in db.execute("""
    SELECT substr(tax_code_num,1,2) BETWEEN '70' AND '77', count(*),
           sum(tax_bill_total)/(10.0*sum(av_clerk))
    FROM pin WHERE year=2024 AND class IN ('315','318','391','397')
         AND av_clerk>0 AND tax_bill_total>0 GROUP BY 1"""):
    print(row)
