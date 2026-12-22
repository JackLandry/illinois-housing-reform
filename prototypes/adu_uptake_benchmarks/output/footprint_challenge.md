# Footprint predictors in the current ADU challenge model

This comparison uses the [current five-city challenge experiment](challenge_multilevel.md), not the older calendar-year benchmark. It uses the same first-ADU and existing-home screens, adoption-phase indicators, six ACS predictors, exposure offset, and city-specific periods, including Durham's first period beginning in October 2019. A Gaussian city intercept is omitted when predicting a held-out city, as in the challenge model. The pooled alternative has no city intercept. Every specification is refitted with the same eligible tract-periods; clipping bounds are calculated within each training fold.

Microsoft building outlines are machine-estimated from aerial imagery. Approximate lot size comes from a 30 m-capped Voronoi allocation around buildings with buffered road centerlines removed. Open space is the share of house-sized seeds with at least 300 square metres of estimated unbuilt area. These are tract-level proxies, not parcel measurements or an ADU feasibility screen. Imagery may postdate the permits, and unlike the California experiment these features do not exclude permit-linked sites. This can leak outcome information; none of the coefficients or comparisons establish a causal lot-size effect.

## Training coverage

Home-years are summed across model periods. All specifications use the same tracts, requiring at least 20 house-sized footprints and complete features.

| city | tracts | included_tracts | home_years | included_home_years | permits | included_permits |
| --- | --- | --- | --- | --- | --- | --- |
| Raleigh | 108 | 108 | 510539.6 | 510539.6 | 119 | 119 |
| Durham | 60 | 60 | 297875.4 | 297875.4 | 205 | 205 |
| Portland | 155 | 155 | 851085.0 | 851085.0 | 571 | 571 |
| Minneapolis | 117 | 113 | 364462.7 | 363430.7 | 35 | 35 |
| Bend | 21 | 21 | 143505.4 | 143505.4 | 236 | 236 |

## Leave one city out

Factor error is the geometric mean of the larger of predicted/observed and observed/predicted, equally weighting the five cities; 1 is perfect. Lower is better. These five model-selection cities are not an independent replication.

| model | specification | factor_error |
| --- | --- | --- |
| Pooled | ACS | 2.15 |
| Multilevel | ACS | 2.46 |
| Pooled | ACS + lot | 2.18 |
| Multilevel | ACS + lot | 2.39 |
| Pooled | ACS + lot + open | 2.17 |
| Multilevel | ACS + lot + open | 2.33 |

| city | model | specification | observed | predicted | ratio |
| --- | --- | --- | --- | --- | --- |
| Bend | Pooled | ACS | 236 | 119.21 | 0.51 |
| Bend | Multilevel | ACS | 236 | 65.44 | 0.28 |
| Bend | Pooled | ACS + lot | 236 | 116.89 | 0.50 |
| Bend | Multilevel | ACS + lot | 236 | 71.98 | 0.30 |
| Bend | Pooled | ACS + lot + open | 236 | 113.86 | 0.48 |
| Bend | Multilevel | ACS + lot + open | 236 | 71.60 | 0.30 |
| Durham | Pooled | ACS | 205 | 80.47 | 0.39 |
| Durham | Multilevel | ACS | 205 | 93.54 | 0.46 |
| Durham | Pooled | ACS + lot | 205 | 70.55 | 0.34 |
| Durham | Multilevel | ACS + lot | 205 | 86.81 | 0.42 |
| Durham | Pooled | ACS + lot + open | 205 | 70.18 | 0.34 |
| Durham | Multilevel | ACS + lot + open | 205 | 85.56 | 0.42 |
| Minneapolis | Pooled | ACS | 35 | 114.63 | 3.28 |
| Minneapolis | Multilevel | ACS | 35 | 230.26 | 6.58 |
| Minneapolis | Pooled | ACS + lot | 35 | 113.79 | 3.25 |
| Minneapolis | Multilevel | ACS + lot | 35 | 233.17 | 6.66 |
| Minneapolis | Pooled | ACS + lot + open | 35 | 127.23 | 3.64 |
| Minneapolis | Multilevel | ACS + lot + open | 35 | 242.01 | 6.91 |
| Portland | Pooled | ACS | 571 | 819.07 | 1.43 |
| Portland | Multilevel | ACS | 571 | 793.50 | 1.39 |
| Portland | Pooled | ACS + lot | 571 | 722.94 | 1.27 |
| Portland | Multilevel | ACS + lot | 571 | 714.63 | 1.25 |
| Portland | Pooled | ACS + lot + open | 571 | 618.10 | 1.08 |
| Portland | Multilevel | ACS + lot + open | 571 | 549.38 | 0.96 |
| Raleigh | Pooled | ACS | 119 | 231.54 | 1.95 |
| Raleigh | Multilevel | ACS | 119 | 148.17 | 1.25 |
| Raleigh | Pooled | ACS + lot | 119 | 241.13 | 2.03 |
| Raleigh | Multilevel | ACS + lot | 119 | 144.62 | 1.22 |
| Raleigh | Pooled | ACS + lot + open | 119 | 240.69 | 2.02 |
| Raleigh | Multilevel | ACS + lot + open | 119 | 143.31 | 1.20 |

## Chicago North and Northwest

All five cities train each specification. The forecast uses the model's first-, second-, and mature-year rates over four full anniversary years, matching the existing challenge comparison. The matched footprint sample contains 15102 of 15109 eligible sites and 27 of 27 observed permits.

| model | specification | observed | predicted | ratio |
| --- | --- | --- | --- | --- |
| Pooled | ACS | 27 | 11.87 | 0.44 |
| Multilevel | ACS | 27 | 30.66 | 1.14 |
| Pooled | ACS + lot | 27 | 11.06 | 0.41 |
| Multilevel | ACS + lot | 27 | 32.31 | 1.20 |
| Pooled | ACS + lot + open | 27 | 10.28 | 0.38 |
| Multilevel | ACS + lot + open | 27 | 28.91 | 1.07 |

## Interpretation

This is an exploratory comparison, not a new statewide forecast. The footprint bundle improves the multilevel average error on these five cities but performs worse on Minneapolis. The partially observed current footprint vintage, small number of cities, differences in local rules and possible post-permit features limit interpretation. Statewide use requires a parcel-free Illinois-wide feature build and an approach for already-legal places; the present results do not calculate those inputs or change the existing model or app.

Source coverage: the existing cached challenge panels and footprint features were analyzed. The Microsoft README was read for dataset description, imagery dates, format and licensing. Permit-source documents were not re-read for this comparison; see the benchmark README for prior source-reading notes.

