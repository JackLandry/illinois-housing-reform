# Chicago ADU uptake: tract model

Permit snapshot through **2026-10-27**; site and zoning inputs from the October 18 analysis. The question is how uptake varies across eligible Chicago sites under the pilot and early expansion, with the California tract Poisson model as the template.

## Single-family permits by restrictions and eligibility history

Use North and Northwest together for a Chicago benchmark without the pilot owner-occupancy condition or annual block cap. Both areas still had zoning and building requirements. North alone tests how much the second area matters. Each rate is permits divided by eligible site-years over the full pilot, including the partial years.

| Pilot sample | Sites | Permits | Annual permits per 1,000 |
| --- | --- | --- | --- |
| North + Northwest | 15,109 | 33 | 0.444 |
| North | 9,045 | 22 | 0.495 |
| Northwest | 6,064 | 11 | 0.369 |
| South | 28,778 | 0 | 0.000 |
| Southeast | 8,158 | 1 | 0.025 |
| West | 3,152 | 3 | 0.194 |
| Cap | 488 | 0 | 0.000 |
| Neither owner nor cap | 15,109 | 33 | 0.444 |
| Owner + Cap | 39,600 | 4 | 0.021 |
| All pilot sites | 55,197 | 37 | 0.136 |

Area and rule rows overlap. Owner indicates a condition on the property, not verified residency. The cap-only group is small. Geography, demand and rules vary together, so the differences cannot identify the effect of removing a specific rule.

### April 2026 expansion through the permit cutoff

| Eligibility history | Current conditions | Sites | Pilot applications | New applications permitted | Expected at matched pilot pace |
| --- | --- | --- | --- | --- | --- |
| New to eligible stock | Neither owner nor cap | 34,791 | 1 | 1 | 8.89 |
| New to eligible stock | Owner + Adjustment | 1,959 | 0 | 0 | No match |
| New to eligible stock | Owner + Cap | 16,083 | 0 | 0 | 0.19 |
| New to eligible stock | Owner + Cap + Adjustment | 3,650 | 0 | 0 | No match |
| Pilot site | Neither owner nor cap | 17,295 | 2 | 3 | 4.42 |
| Pilot site | Owner + Adjustment | 1,779 | 0 | 0 | No match |
| Pilot site | Owner + Cap | 35,736 | 0 | 0 | 0.42 |

Counts use permit dates. Pilot applications received permits during expansion. The remaining permits come from expansion applications with little time to reach issuance. Site IDs link the two stock snapshots. New stock can include changed parcels or buildings. Expected permits apply the matching pilot rate to observed site-years, without a startup adjustment. Caps differ in detail across stages. Administrative adjustment has no pilot counterpart.

## Observed delivery

A permit-linked address contributes the ADU quantity from its selected application in the year of its first qualifying permit. The event-count sensitivity counts each selected address once. No completion milestone is required. Counts include flagged legalizations; the sensitivity drops those flags, which are incomplete and do not identify a true new-build total.

| Stage | Housing type | Eligible site-years | Permit-linked addresses | ADUs | ADUs / 1,000 site-years | Without legalization flags / 1,000 | Pilot carryover ADUs |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Pilot | Single-family | 271,448 | 37 | 37 | 0.136 | 0.136 | 0 |
| Pilot | Multifamily | 194,509 | 279 | 340 | 1.748 | 1.671 | 0 |
| Expansion | Single-family | 64,032 | 7 | 7 | 0.109 | 0.109 | 3 |
| Expansion | Multifamily | 61,145 | 44 | 51 | 0.834 | 0.752 | 23 |

| Year | Stage | Single-family rate / 1,000 | Multifamily rate / 1,000 |
| --- | --- | --- | --- |
| 2021 | Pilot | 0.054 | 0.979 |
| 2022 | Pilot | 0.254 | 2.579 |
| 2023 | Pilot | 0.109 | 1.492 |
| 2024 | Pilot | 0.109 | 1.593 |
| 2025 | Pilot | 0.109 | 1.997 |
| 2026 | Pilot | 0.220 | 1.128 |
| 2026 | Expansion | 0.109 | 0.834 |

## Geographic holdout, like California

Pilot ACS sample: 2,646 tract/year/housing rows, 222 tracts, 33 community groups and 374 ADUs. Missing ACS drops 48 rows and 3 ADUs. Five folds hold out whole Chicago community groups, with all years of each tract together. Lower deviance is better. Scaling is learned inside each fold.

| Specification | Held-out Poisson deviance | Change vs baseline |
| --- | --- | --- |
| Time + housing type | 1,440.0 | +0.0% |
| + ACS | 1,227.8 | -14.7% |
| + ACS + zone rules | 1,187.7 | -17.5% |

The lowest held-out deviance in this comparison is **+ ACS + zone rules**. Year and housing-type terms are included in every specification. The California inputs are the same six ACS measures; Chicago policy variables are shares of eligible sites subject to owner occupancy, annual caps, or administrative adjustment. A constant rule is dropped. The pilot combines its restrictions geographically, so associations cannot isolate the effect of any particular rule.

| Pooled model specification | Single-family held-out deviance | Multifamily held-out deviance |
| --- | --- | --- |
| Time + housing type | 326.6 | 1113.4 |
| + ACS | 225.8 | 1002.0 |
| + ACS + zone rules | 235.2 | 952.5 |

### Single-family only, closest to the California outcome

A separate fit counts permit-linked addresses on single-family sites over the four full pilot years (2022–25). It contains 32 events across 219 tracts. The baseline in this subset has only year effects because housing type is constant. Such a small event sample limits what Chicago can tell us about single-family predictors.

| Specification | Held-out Poisson deviance | Change vs baseline |
| --- | --- | --- |
| Time + housing type | 252.8 | +0.0% |
| + ACS | 194.2 | -23.2% |
| + ACS + zone rules | 197.9 | -21.7% |

### Assessor lot and building comparison

Same rows for all five specifications: 2,292 pilot rows in 191 tracts, 356 ADUs. Require at least 20 single-family assessor lots in a tract. Use median land and living area, garage share, and full/partial basement share from one unambiguous 2026 assessor building card per site, excluding known permit-linked sites. These tract characteristics apply to both outcome housing types. Living area is not building footprint or open yard. No satellite or footprint data are used.

| Specification | Held-out Poisson deviance | Change vs baseline |
| --- | --- | --- |
| Time + housing type | 1,321.7 | +0.0% |
| + ACS | 1,103.2 | -16.5% |
| + ACS + zone rules | 1,053.1 | -20.3% |
| + ACS + assessor lots/buildings | 1,092.3 | -17.4% |
| + ACS + rules + assessor | 1,075.0 | -18.7% |

### Sensitivity and calibration

| Specification | Pilot address events | Pilot units without legalization flags | All observed periods, units |
| --- | --- | --- | --- |
| Time + housing type | 1156.6 | 1424.4 | 1729.2 |
| + ACS | 945.5 | 1207.7 | 1515.8 |
| + ACS + zone rules | 921.6 | 1171.6 | 1461.3 |

Deviance comparisons are within a column only; outcomes and samples differ across columns. The all-period comparison holds out geographies and sees other geographies in the same expansion window; it is not a future-year forecast.

| Tract median home value | Site-years | Observed units | Held-out units: + ACS + zone rules |
| --- | --- | --- | --- |
| Under $175k | 51,848 | 10 | 7.7 |
| $175k–300k | 222,300 | 43 | 37.1 |
| $300k–450k | 52,852 | 86 | 98.7 |
| $450k and up | 132,771 | 235 | 234.0 |

### Pilot coefficients, ACS plus zone rules

Multipliers are per one standard deviation of each input, apart from the multifamily indicator. Intervals use community-grouped errors and are descriptive; sparse events and spatial overlap warrant caution.

| Term | Rate multiplier | Approx. 95% interval |
| --- | --- | --- |
| Multifamily vs single-family | 5.35 | 3.22–8.86 |
| log_value | 0.95 | 0.69–1.31 |
| owner_share | 1.12 | 0.81–1.55 |
| share_sf_detached | 0.55 | 0.36–0.82 |
| share_ba_plus | 1.13 | 0.77–1.66 |
| median_yr_built | 0.88 | 0.78–0.99 |
| share_no_vehicle | 0.98 | 0.77–1.24 |
| owner_rule_share | 0.39 | 0.17–0.89 |
| cap_share | 0.94 | 0.50–1.78 |

## What if the expansion sites had pilot-era uptake?

Apply the fitted pilot rates for 2022–25, averaged equally across those years, to the **same eligible expansion sites and observed days**, holding uptake behavior fixed. For the ACS model, clip predictors to the pilot's 1st–99th percentiles as in the California transfer. This benchmark changes the pool of sites and its neighborhood mix. It does not apply the pilot's rules to these properties, estimate the expansion's causal effect, or forecast a mature expansion.

| Housing type | Eligible site-years | Observed units incl. carryover | From expansion applications | Pilot pace: time only | Pilot pace: ACS |
| --- | --- | --- | --- | --- | --- |
| Single-family | 63,585 | 7 | 4 | 9.5 | 10.7 |
| Multifamily | 59,938 | 51 | 28 | 116.1 | 99.6 |
| Combined | 123,523 | 58 | 32 | 125.6 | 110.3 |

51.9% of the comparison's expansion site-years are in tracts with no pilot model rows. The benchmark omits ACS-missing tracts from both observed and modeled totals. Recent applicants have less time to get permits, and the expansion-period total contains pilot applications. The difference between observed and modeled units is not a policy effect.

## Coverage and interpretation

| Project coverage | Addresses | Application-reported units |
| --- | --- | --- |
| In panel | 367 | 435 |
| Included: other residential type | 6 | 6 |
| Linked site outside eligibility screen | 1 | 1 |
| No unique residential site link | 7 | 9 |

| Stage | Housing type | Potentially eligible sites | Assigned to a tract |
| --- | --- | --- | --- |
| Expansion | Multifamily | 106,275 | 106,275 |
| Expansion | Single-family | 111,293 | 111,293 |
| Pilot | Multifamily | 39,552 | 39,552 |
| Pilot | Single-family | 55,197 | 55,197 |

- Build the panel from positive eligible site-years, including zero-outcome cells. Split 2026 at April 1. Use fixed 2021 stock in the pilot and fixed 2026 stock in the expansion. Assign both numerator and denominator from the same tax site and census tract. Neither addresses nor unmatched units are reassigned to nearby properties.
- The eligible stock is a screen for potential eligibility. Actual owner occupancy, available block cap, project feasibility and approvals are not fully observed. ACS owner share is a neighborhood characteristic; the rule share is policy exposure. They are different from the occupancy flag on applicant records.
- The six covariates use the same ACS 2020–24 source as California. Lot features use 2026 assessor data; dropping outcome sites reduces direct leakage but cannot recreate pre-pilot neighborhood conditions. Use the ACS-only fit for the transfer benchmark.
- The model estimates uptake conditional on the eligible pool. No pre-law counterfactual, comparison city, or reliable causal before/after estimate is included. Do not use the observed decline in annualized rates to infer the expansion reduced uptake. Historical area selection and local demand are confounded with rules.
- Illinois scenario assumptions are untouched. The Chicago housing stock has a different multifamily mix and a much smaller outcome sample than the California study.

Rebuild from repo root with `.venv/bin/python -I prototypes/adu_uptake_chicago/build_panel.py` and `.venv/bin/python -I prototypes/adu_uptake_chicago/fit_model.py`. Panel and project audit are in `data/cache/`; model coefficients, held-out predictions, and tract benchmark are beside this report.
