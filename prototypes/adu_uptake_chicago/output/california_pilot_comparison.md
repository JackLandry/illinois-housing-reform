# California model applied to the five Chicago ADU pilot areas

Chicago observed **37 permit-linked single-family ADUs** across **55,197 potentially eligible sites** from May 1, 2021 to March 31, 2026. That is **0.136 per 1,000 eligible sites per year**. One unit per matched address means the event and unit counts coincide. The outcome uses the agreed construction-permit proxy, dates the unit by the permit, and excludes standalone preapprovals and post-pilot permits. None of these projects was flagged as legalization of an existing unit; the flag is incomplete.

## Primary comparison for a law without owner occupancy or block caps

Pool North and Northwest because both lacked these two pilot conditions. The same-year comparison uses 2022–25 and sites with complete Census data. North and Northwest separately show sensitivity to geography. Differences between areas also reflect local demand and housing stock.

| Pilot sample | Observed | CA model | Predicted / observed |
| --- | --- | --- | --- |
| Neither owner requirement nor block cap | 28 | 113.3 | 4.0× |
| North only | 19 | 63.4 | 3.3× |
| Northwest only | 9 | 49.9 | 5.5× |
| Block cap areas | 4 | 207.1 | 51.8× |

See [the Chicago model](chicago_adu_model.md) for exact site-level conditions and separate expansion cohorts.

## Observed rates and direct transfer for the same full calendar years

| Year | Chicago ADUs | Chicago per 1,000 eligible site-years | California per 1,000 single-family home-years | CA model on Chicago sites |
| --- | --- | --- | --- | --- |
| 2022 | 14 | 0.254 | 2.698 | 76.5 |
| 2023 | 6 | 0.109 | 2.757 | 78.2 |
| 2024 | 6 | 0.109 | 2.814 | 79.8 |
| 2025 | 6 | 0.109 | 3.034 | 86.0 |

Over 2022–25 the observed rates were **0.145 in Chicago and 2.826 in California** per 1,000 per year (19.5×). Chicago observed **32** versus **320.5** under the transferred California model (10.0×). Raw California rates are for the model's 15 SCAG and Bay Area counties, not all California. The California outcome is single-family-tagged permit events, with ACS detached and attached homes in the denominator; Chicago uses permit-linked addresses and eligible detached tax sites. Neither rate is a verified completion rate.

## Fixed California regimes applied to the full Chicago pilot window

Use the existing California model's six Census predictors and the median California county effect (as in the Illinois scenarios). Apply the predicted rate only to the eligible share of each Chicago tract, prorate the two partial pilot years, and do not add a ramp. These are benchmarks for alternative California year effects held fixed over the pilot, rather than a replay of those laws.

| CA regime year | Predicted total | Per 1,000 eligible site-years | Predicted / Chicago observed | Total with no clipping | Total with mean county effect |
| --- | --- | --- | --- | --- | --- |
| 2018 | 220.9 | 0.819 | 6.0× | 210.0 | 260.3 |
| 2021 | 299.0 | 1.108 | 8.1× | 284.3 | 352.3 |
| 2025 | 423.1 | 1.568 | 11.4× | 402.2 | 498.6 |

The transfer uses **54,881 of 55,197 sites**. 4 tracts are missing one or more Census covariates; 37 of 37 observed events are in the modeled tracts. Among sites in the transfer, **35.4%** fall below California's home-value clipping floor of **$208,200**. The main run clips all six predictors to the California fit's 1st–99th percentiles. The county term is a choice for transfer; there is no fitted California county effect for Chicago.

| Pilot zone | Eligible sites | Sites modeled | Observed ADUs | CA 2021 prediction | CA 2025 prediction |
| --- | --- | --- | --- | --- | --- |
| North | 9,045 | 9,045 | 22 | 59.2 | 83.7 |
| Northwest | 6,064 | 6,064 | 11 | 46.6 | 65.9 |
| South | 28,778 | 28,524 | 0 | 130.4 | 184.5 |
| Southeast | 8,158 | 8,158 | 1 | 40.9 | 57.9 |
| West | 3,152 | 3,090 | 3 | 22.0 | 31.1 |

## Can California predict the pattern within Chicago?

Hold out five sets of Chicago community areas, with all rows of a tract held out together, for the four full pilot years. The transferred model keeps the California coefficients but learns a Chicago rate multiplier for each year using only the training areas. This removes the level difference and compares how well the models distribute expected counts across locations. Lower held-out Poisson deviance is better.

| Model | Held-out deviance | Change vs year only |
| --- | --- | --- |
| Chicago year effects | 252.8 | +0.0% |
| Chicago year effects + ACS | 194.2 | -23.2% |
| California ACS coefficients + Chicago year levels | 245.4 | -2.9% |

The local single-family fit has only 32 events in those four years. These comparisons do not isolate an effect of zoning restrictions or establish a conversion from California permits to Chicago construction.

Rebuild from the cached Chicago and California tract panels with `.venv/bin/python -I prototypes/adu_uptake_chicago/compare_california.py`. See the companion CSV files for tract, zone, and held-out predictions.
