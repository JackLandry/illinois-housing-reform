# ARCHIVED / EXPLORATORY: standalone adoption-timing exploration; not called by scripts/rebuild.sh or used by the final estimate.
"""Exploratory timing only. Run after adoption_timing.R, or use its saved counts."""
import json
import sys
import tomllib
from pathlib import Path
import numpy as np

here = Path(__file__).resolve().parent
out = here / "output"
sys.path.insert(0, str(here.parent / "adu_uptake_il"))
import apply_il as il

data = json.loads((out / "adoption_counts.json").read_text())
settings = tomllib.loads((il.HERE / "assumptions.toml").read_text())
ca = json.loads(il.MODEL.read_text())
schedule = il.completion_schedule(json.loads((il.HERE / settings["completion"]["cohorts"]).read_text()))
# Freeze rounded mature rates from il_adu_gross_to_net.csv to isolate timing.
annual = {"mid": 426.7, "full": 614.8}
starts = {"Raleigh":"2020-07-22", "Durham":"2019-10-01", "Seattle":"2019-08-08",
          "Minneapolis":"2021-03-06", "ChicagoNorth":"2021-05-01", "ChicagoOther":"2021-05-01"}
lines = ["""# ADU permit timing after local reforms

Exploratory only. The estimates below do not replace the Illinois model. Each year runs from the local reform anniversary to the day before the next anniversary. The first two half-years show how much activity occurred in the first six months. A dash means unavailable, never zero. The pre-period is three consecutive years ending on the eve of the change.

| Market | Start | Three years before | First half | Second half | Y1 | Y2 | Y3 | Y4 | Y5 | Y6 |
|---|---|---|---:|---:|---:|---:|---:|---:|---:|---:|"""]
for city, item in data.items():
    post = item["after"]
    assert sum(item["half_years"]) == post[0]
    fields = [city,starts[city],", ".join(map(str,item["before"])) or "—",
              *item["half_years"],*post,*(["—"]*(6-len(post)))]
    lines.append("| " + " | ".join(map(str, fields))+" |")
lines.append("""
ChicagoNorth combines North and Northwest. ChicagoOther combines West, South and Southeast. The pilot ended a month short of five years. Minneapolis uses the ordinance’s March cutoff and four full years through March 2025. Its post-change pace fell below its earlier one. Neither city supplies a stable five-year growth curve.

## What fraction of later activity occurred in years one and two?

Divide each annual count by that city's average in years 3–5. This defines a comparison period without claiming that the market reached equilibrium. Ratios can exceed 100%. Seattle also has a version subtracting the average of the three pre-reform years from every post-reform year before normalizing. That assumes a flat counterfactual. The other markets lack a comparable pre-period in these extracts.

| Series | Later permits/year | Y1 | Y2 | Y3 | Y4 | Y5 | Five years at equivalent annual pace |
|---|---:|---:|---:|---:|---:|---:|---:|""")
def profile(name, net=False):
    d = data[name]
    post = np.array(d["after"][:5],float)
    if net:
        post -= np.mean(d["before"])
    later = post[2:].mean()
    assert len(post)==5 and later>0
    return post/later, later

paths = {}
for label, city, net in [("Raleigh","Raleigh",False),("Durham","Durham",False),
                         ("Seattle gross","Seattle",False),("Seattle above baseline","Seattle",True)]:
    path, level = profile(city,net)
    paths[label] = path
    lines.append(f"| {label} | {level:.1f} | " + " | ".join(f"{x:.1%}" for x in path) + f" | {path.sum():.3f} |")

pair = np.mean([paths["Raleigh"], paths["Durham"]],axis=0)
trio = np.mean([paths["Raleigh"], paths["Durham"],paths["Seattle above baseline"]],axis=0)
# Smooth only years 3-5 to avoid imposing idiosyncratic market fluctuations on Illinois.
pair[2:] = 1
trio[2:] = 1
assert np.isclose(pair.sum(),(paths["Raleigh"].sum()+paths["Durham"].sum())/2)
lines.append("""
## Illinois timing sensitivities

Hold annual net permits at 426.7 for mid and 614.8 for full, the rounded [pooled model outputs](../../adu_uptake_il/output/summary.md). Apply each row to both designs except the historical paths. Convert permits with the existing four-city completion distribution. Rounded inputs can move reported totals by one. The completion weights use calendar years, so applying them to reform anniversaries is approximate.

The two-city illustration gives Raleigh and Durham equal weight. The three-city sensitivity adds Seattle above baseline. Both smooth years 3–5 to 100% by construction, preserving total permits while shifting some completions. The simple illustration rounds the two-city first and second years to 40% and 85%. None is a fitted causal response.

| Design | Timing | Y1 | Y2 | Y3 | Y4 | Y5 | Five-year permits | Finished by year 5 |
|---|---|---:|---:|---:|---:|---:|---:|---:|""")
for design, level in annual.items():
    current = il.ramp(ca,"ca_path",settings["scenarios"][design]["ca_year"],settings)[:5]
    for label,path in {"Current California":current, **paths, "Two cities":pair,
                       "Three cities":trio,"Simple illustration":np.array([.4,.85,1,1,1])}.items():
        p = path*level
        c = il.completion_path(p,schedule)
        assert 0 < c.sum() < p.sum()
        lines.append(f"| {design} | {label} | "+" | ".join(f"{r:.1%}" for r in path)
                     + f" | {p.sum():,.0f} | {c.sum():,.0f} |")
lines.append("""
## Interpretation and sources

Raleigh is the closest broad new-permission example. Durham expanded existing rights. Seattle already had substantial activity and allowed multiple ADUs. Minneapolis relaxed selected conditions. Chicago’s small samples provide a local check. City totals include projects that might have happened anyway, and the existing calibration averages years that may themselves include startup. This exercise changes timing alone. It cannot identify the mature annual rate, the share caused by a new law or the effect of a specific restriction.

See [Raleigh TC-16-19](https://raleighnc.gov/planning/services/adopted-text-changes), [Durham’s effective date](https://www.durhamnc.gov/DocumentCenter/View/43727/JCCPC-EHC-Metrics-04062022), [Durham’s final report](https://www.durhamnc.gov/DocumentCenter/View/53660/Expanding-Housing-Choices-Final-Report-PDF), [Seattle’s announcement](https://dailyplanit.seattle.gov/mayor-durkan-signs-adu-legislation/), [Minneapolis ordinance](https://lims.minneapolismn.gov/Download/MetaData/20559/Council%20Acts%20-%20Ordinance%20No.%202021-009_Id_20559.pdf), [Chicago timeline](../../../chicago-adus/ordinance_timeline.md) and [screening definitions](../README.md). Raleigh and Seattle can include projects paired with new houses. Durham and Minneapolis screen those out. Seattle counts permit numbers separately for attached and detached projects. Early Durham records have changing classifications and incomplete lookback for paired houses. Chicago uses permit-linked single-family sites.

From the repo root, run `Rscript prototypes/adu_uptake_benchmarks/adoption_timing.R` with the cached benchmark panels and local raw snapshots to rebuild [counts](adoption_counts.json). Run `.venv/bin/python prototypes/adu_uptake_benchmarks/explore_adoption.py` to regenerate this report from saved counts.""")
(out/"adoption_timing.md").write_text("\n".join(lines)+"\n")
