# Exploratory building-footprint predictors for ADU uptake

This is a research comparison, not a production forecast. The same available tract-years are used for each specification; permit events and eligible single-family home-years come from the existing benchmark panels. The main window is 2022–2025; a 2022–2024 sensitivity includes Bend before its two-ADU expansion. Chicago North and Northwest are held out of all training. For each other city, all of its years are held out together. Year effects and the six existing ACS predictors are fitted on the remaining cities; clipping bounds are learned from each training fold. No parcel data are used in these footprint measures.

The Microsoft building polygons are machine-estimated from aerial imagery; the capture dates are not available per footprint. The lot proxy is a Voronoi allocation around buildings, clipped at 30 m and by approximate road right-of-way, not a measured property boundary. The open-space share is the fraction of house-sized seeds with at least 300 square metres of estimated unbuilt cell area; this is not a feasibility or legal-eligibility test. Both predictors can reflect structures built after permits in the outcome period, including ADUs. Unlike the prior California study, these city features do not exclude permitted sites; leakage can inflate apparent fit. No causal effect of lot size is estimated.

## Matched-sample coverage

Homes are summed as home-years. Tracts need at least 20 house-sized footprints and complete model features. The observed comparison changes if the matched sample excludes tracts.

| city | tracts | included_tracts | homes | included_homes | permits | included_permits |
| --- | --- | --- | --- | --- | --- | --- |
| Raleigh | 108 | 108 | 408431.7 | 408431.7 | 117 | 117 |
| Durham | 60 | 60 | 198583.6 | 198583.6 | 155 | 155 |
| Portland | 155 | 155 | 567390.0 | 567390.0 | 362 | 362 |
| Minneapolis | 117 | 113 | 364462.7 | 363430.7 | 35 | 35 |
| Chicago | 126 | 121 | 60436.0 | 60408.0 | 28 | 28 |

## Leave-one-city-out comparison

Factor error is the geometric mean of the larger of predicted/observed and observed/predicted, equally weighting the four donor cities; 1 is perfect. Rate MAE is the mean absolute error in annual permits per 10,000 eligible homes. Deviance is summed across held-out tract-years; lower is better. Chicago is an independent local check, not included in the four-city score.

| specification | factor_error | rate_mae | deviance |
| --- | --- | --- | --- |
| ACS | 2.28 | 2.94 | 1735.69 |
| ACS + lot | 2.43 | 3.17 | 1840.56 |
| ACS + lot + open | 2.65 | 3.59 | 1959.47 |

Relative to ACS alone, factor error changes by +6.4% with lot size and +16.2% with lot size and open space. These are predictive comparisons, not changes in Illinois ADU production.

### City details

| city | specification | observed | predicted | exposure | deviance | ratio |
| --- | --- | --- | --- | --- | --- | --- |
| Raleigh | ACS | 117 | 183.74 | 408431.7 | 386.20 | 1.57 |
| Raleigh | ACS + lot | 117 | 190.31 | 408431.7 | 385.09 | 1.63 |
| Raleigh | ACS + lot + open | 117 | 190.43 | 408431.7 | 385.23 | 1.63 |
| Durham | ACS | 155 | 54.88 | 198583.6 | 368.09 | 0.35 |
| Durham | ACS + lot | 155 | 49.08 | 198583.6 | 399.41 | 0.32 |
| Durham | ACS + lot + open | 155 | 49.19 | 198583.6 | 398.72 | 0.32 |
| Portland | ACS | 362 | 410.85 | 567390.0 | 629.43 | 1.13 |
| Portland | ACS + lot | 362 | 282.69 | 567390.0 | 708.77 | 0.78 |
| Portland | ACS + lot + open | 362 | 223.96 | 567390.0 | 790.24 | 0.62 |
| Minneapolis | ACS | 35 | 188.93 | 363430.7 | 351.97 | 5.40 |
| Minneapolis | ACS + lot | 35 | 185.58 | 363430.7 | 347.29 | 5.30 |
| Minneapolis | ACS + lot + open | 35 | 209.21 | 363430.7 | 385.29 | 5.98 |
| Chicago | ACS | 28 | 13.85 | 60408.0 | 158.84 | 0.49 |
| Chicago | ACS + lot | 28 | 12.89 | 60408.0 | 162.57 | 0.46 |
| Chicago | ACS + lot + open | 28 | 13.37 | 60408.0 | 161.52 | 0.48 |

## Sensitivity: 2022–2024, including Bend

The five donor cities each get equal weight. This overlapping window is a sensitivity, not an independent replication.

| city | tracts | included_tracts | homes | included_homes | permits | included_permits |
| --- | --- | --- | --- | --- | --- | --- |
| Raleigh | 108 | 108 | 306323.75 | 306323.75 | 78 | 78 |
| Durham | 60 | 60 | 148937.71 | 148937.71 | 123 | 123 |
| Portland | 155 | 155 | 425542.50 | 425542.50 | 286 | 286 |
| Minneapolis | 117 | 113 | 273347.04 | 272573.04 | 27 | 27 |
| Bend | 21 | 21 | 86103.22 | 86103.22 | 139 | 139 |
| Chicago | 126 | 121 | 45327.00 | 45306.00 | 23 | 23 |

| specification | factor_error | rate_mae | deviance |
| --- | --- | --- | --- |
| ACS | 2.09 | 3.85 | 1412.87 |
| ACS + lot | 2.16 | 3.92 | 1462.22 |
| ACS + lot + open | 2.17 | 3.81 | 1497.52 |

| city | specification | observed | predicted | exposure | deviance | ratio |
| --- | --- | --- | --- | --- | --- | --- |
| Raleigh | ACS | 78 | 146.80 | 306323.75 | 297.69 | 1.88 |
| Raleigh | ACS + lot | 78 | 162.69 | 306323.75 | 312.09 | 2.09 |
| Raleigh | ACS + lot + open | 78 | 161.27 | 306323.75 | 310.03 | 2.07 |
| Durham | ACS | 123 | 45.67 | 148937.71 | 295.15 | 0.37 |
| Durham | ACS + lot | 123 | 40.51 | 148937.71 | 320.95 | 0.33 |
| Durham | ACS + lot + open | 123 | 40.22 | 148937.71 | 323.13 | 0.33 |
| Portland | ACS | 286 | 370.45 | 425542.50 | 490.57 | 1.30 |
| Portland | ACS + lot | 286 | 332.30 | 425542.50 | 497.55 | 1.16 |
| Portland | ACS + lot + open | 286 | 285.76 | 425542.50 | 509.90 | 1.00 |
| Minneapolis | ACS | 27 | 87.06 | 272573.04 | 181.49 | 3.22 |
| Minneapolis | ACS + lot | 27 | 85.66 | 272573.04 | 179.88 | 3.17 |
| Minneapolis | ACS + lot + open | 27 | 102.46 | 272573.04 | 203.07 | 3.79 |
| Bend | ACS | 139 | 73.35 | 86103.22 | 147.97 | 0.53 |
| Bend | ACS + lot | 139 | 69.78 | 86103.22 | 151.76 | 0.50 |
| Bend | ACS + lot + open | 139 | 69.94 | 86103.22 | 151.38 | 0.50 |
| Chicago | ACS | 23 | 9.92 | 45306.00 | 125.29 | 0.43 |
| Chicago | ACS + lot | 23 | 9.25 | 45306.00 | 128.08 | 0.40 |
| Chicago | ACS + lot + open | 23 | 7.91 | 45306.00 | 132.54 | 0.34 |

## Interpretation

These comparisons are exploratory, use only four donor markets and reuse the model-selection cities. Differences may reflect market rules, permit definitions, imagery coverage, host-building classification and post-permit imagery, not the physical effect of lot size. This tests footprint predictors in the pooled benchmark regression, not the California allocation model or the separate challenge multilevel experiment. The cached benchmark panel may be newer than the saved market-validation report; compare the specifications here on their matched sample rather than comparing absolute scores across reports. The current model and app are unchanged. Statewide use would require Illinois-wide features, coverage checks, a consistent legal-place adjustment, and validation independent of these selection folds.

Source coverage: the existing cached benchmark panels and Microsoft footprint files were analyzed; the Microsoft dataset README was read (description, imagery dates, format and license). The permit source documents were not re-read for this experiment; see the benchmark README for their coverage and prior reading notes.

