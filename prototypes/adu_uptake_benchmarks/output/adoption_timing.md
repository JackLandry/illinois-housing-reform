# ADU permit timing after local reforms

Exploratory only. The estimates below do not replace the Illinois model. Each year runs from the local reform anniversary to the day before the next anniversary. The first two half-years show how much activity occurred in the first six months. A dash means unavailable, never zero. The pre-period is three consecutive years ending on the eve of the change.

| Market | Start | Three years before | First half | Second half | Y1 | Y2 | Y3 | Y4 | Y5 | Y6 |
|---|---|---|---:|---:|---:|---:|---:|---:|---:|---:|
| Raleigh | 2020-07-22 | — | 2 | 14 | 16 | 40 | 41 | 40 | 42 | — |
| Durham | 2019-10-01 | — | 7 | 9 | 16 | 32 | 37 | 52 | 38 | 35 |
| Seattle | 2019-08-08 | 252, 241, 187 | 187 | 212 | 399 | 594 | 831 | 853 | 764 | 900 |
| Minneapolis | 2021-03-06 | 22, 28, 15 | 3 | 5 | 8 | 10 | 7 | 11 | — | — |
| ChicagoNorth | 2021-05-01 | — | 1 | 7 | 8 | 9 | 5 | 5 | — | — |
| ChicagoOther | 2021-05-01 | — | 0 | 0 | 0 | 0 | 1 | 3 | — | — |

ChicagoNorth combines North and Northwest. ChicagoOther combines West, South and Southeast. The pilot ended a month short of five years. Minneapolis uses the ordinance’s March cutoff and four full years through March 2025. Its post-change pace fell below its earlier one. Neither city supplies a stable five-year growth curve.

## What fraction of later activity occurred in years one and two?

Divide each annual count by that city's average in years 3–5. This defines a comparison period without claiming that the market reached equilibrium. Ratios can exceed 100%. Seattle also has a version subtracting the average of the three pre-reform years from every post-reform year before normalizing. That assumes a flat counterfactual. The other markets lack a comparable pre-period in these extracts.

| Series | Later permits/year | Y1 | Y2 | Y3 | Y4 | Y5 | Five years at equivalent annual pace |
|---|---:|---:|---:|---:|---:|---:|---:|
| Raleigh | 41.0 | 39.0% | 97.6% | 100.0% | 97.6% | 102.4% | 4.366 |
| Durham | 42.3 | 37.8% | 75.6% | 87.4% | 122.8% | 89.8% | 4.134 |
| Seattle gross | 816.0 | 48.9% | 72.8% | 101.8% | 104.5% | 93.6% | 4.217 |
| Seattle above baseline | 589.3 | 29.2% | 62.3% | 102.5% | 106.3% | 91.2% | 3.916 |

## Deprecated Illinois timing sensitivities

Use the [five-city estimate](challenge_multilevel.md) for current Illinois totals. The observed city histories above remain useful for validation.

Hold annual net permits at 426.7 for mid and 614.8 for full, the rounded [pooled model outputs](../../adu_uptake_il/output/summary.md). Apply each row to both designs except the historical paths. Convert permits with the existing four-city completion distribution. Rounded inputs can move reported totals by one. The completion weights use calendar years, so applying them to reform anniversaries is approximate.

The two-city illustration gives Raleigh and Durham equal weight. The three-city sensitivity adds Seattle above baseline. Both smooth years 3–5 to 100% by construction, preserving total permits while shifting some completions. The simple illustration rounds the two-city first and second years to 40% and 85%. None is a fitted causal response.

| Design | Timing | Y1 | Y2 | Y3 | Y4 | Y5 | Five-year permits | Finished by year 5 |
|---|---|---:|---:|---:|---:|---:|---:|---:|
| mid | Current California | 5.0% | 73.9% | 73.9% | 73.9% | 100.0% | 1,394 | 889 |
| mid | Raleigh | 39.0% | 97.6% | 100.0% | 97.6% | 102.4% | 1,863 | 1,287 |
| mid | Durham | 37.8% | 75.6% | 87.4% | 122.8% | 89.8% | 1,764 | 1,214 |
| mid | Seattle gross | 48.9% | 72.8% | 101.8% | 104.5% | 93.6% | 1,799 | 1,250 |
| mid | Seattle above baseline | 29.2% | 62.3% | 102.5% | 106.3% | 91.2% | 1,671 | 1,135 |
| mid | Two cities | 38.4% | 86.6% | 100.0% | 100.0% | 100.0% | 1,813 | 1,247 |
| mid | Three cities | 35.4% | 78.5% | 100.0% | 100.0% | 100.0% | 1,766 | 1,203 |
| mid | Simple illustration | 40.0% | 85.0% | 100.0% | 100.0% | 100.0% | 1,813 | 1,247 |
| full | Current California | 5.0% | 52.2% | 52.2% | 52.2% | 70.7% | 1,428 | 914 |
| full | Raleigh | 39.0% | 97.6% | 100.0% | 97.6% | 102.4% | 2,684 | 1,855 |
| full | Durham | 37.8% | 75.6% | 87.4% | 122.8% | 89.8% | 2,541 | 1,749 |
| full | Seattle gross | 48.9% | 72.8% | 101.8% | 104.5% | 93.6% | 2,593 | 1,801 |
| full | Seattle above baseline | 29.2% | 62.3% | 102.5% | 106.3% | 91.2% | 2,407 | 1,636 |
| full | Two cities | 38.4% | 86.6% | 100.0% | 100.0% | 100.0% | 2,613 | 1,796 |
| full | Three cities | 35.4% | 78.5% | 100.0% | 100.0% | 100.0% | 2,544 | 1,733 |
| full | Simple illustration | 40.0% | 85.0% | 100.0% | 100.0% | 100.0% | 2,613 | 1,797 |

## Interpretation and sources

Raleigh is the closest broad new-permission example. Durham expanded existing rights. Seattle already had substantial activity and allowed multiple ADUs. Minneapolis relaxed selected conditions. Chicago’s small samples provide a local check. City totals include projects that might have happened anyway, and the existing calibration averages years that may themselves include startup. This exercise changes timing alone. It cannot identify the mature annual rate, the share caused by a new law or the effect of a specific restriction.

See [Raleigh TC-16-19](https://raleighnc.gov/planning/services/adopted-text-changes), [Durham’s effective date](https://www.durhamnc.gov/DocumentCenter/View/43727/JCCPC-EHC-Metrics-04062022), [Durham’s final report](https://www.durhamnc.gov/DocumentCenter/View/53660/Expanding-Housing-Choices-Final-Report-PDF), [Seattle’s announcement](https://dailyplanit.seattle.gov/mayor-durkan-signs-adu-legislation/), [Minneapolis ordinance](https://lims.minneapolismn.gov/Download/MetaData/20559/Council%20Acts%20-%20Ordinance%20No.%202021-009_Id_20559.pdf), [Chicago timeline](../../../chicago-adus/ordinance_timeline.md) and [screening definitions](../README.md). Raleigh and Seattle can include projects paired with new houses. Durham and Minneapolis screen those out. Seattle counts permit numbers separately for attached and detached projects. Early Durham records have changing classifications and incomplete lookback for paired houses. Chicago uses permit-linked single-family sites.

From the repo root, run `Rscript prototypes/adu_uptake_benchmarks/adoption_timing.R` with the cached benchmark panels and local raw snapshots to rebuild [counts](adoption_counts.json). Run `.venv/bin/python prototypes/adu_uptake_benchmarks/explore_adoption.py` to regenerate this report from saved counts.
