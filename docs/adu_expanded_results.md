# Do California data improve the Illinois ADU forecast?

This is a separate all-market experiment, not the updated pooled timing model. It retains its calendar-year Tacoma screen; the corrected five-anniversary-year Tacoma panel is used in `statewide_scenarios.R` only. Its year-one evidence statement below refers only to this separate experiment.

**Earlier analysis.** The [screened model](adu_screened_results.md) now excludes Bellevue, Cary and Montgomery County. The original results below document the decision.

The expanded non-California model is the strongest candidate for further review. It comes close to the existing forecast and has the smallest average prediction errors outside California. Its lead over the original model is small. Keep the published forecast pending a denominator and permit audit. Among models using California, the policy-period specification had the lowest non-California errors, but its statewide forecast depends heavily on assuming the same home-value relationship everywhere.

## Five-year Illinois additions and validation

Every row uses the same Illinois inventory, local baseline deductions capped at predicted production, and completion lag distribution. The two error columns are mean absolute errors in permits per 1,000 homes per year across the same ten non-California markets. Lower is better. The Chicago column gives predicted permits for the pilot area when Illinois is withheld. **28 were observed.**

| Training and specification | Permits | Completions | Hold out state | Hold out city | Chicago |
|---|---:|---:|---:|---:|---:|
| Original six markets | 2,771 | 1,916 | .400 | .399 | 37.0 |
| Expanded ten outside CA | 2,637 | 1,799 | .399 | .393 | 31.8 |
| All 306, city effects | 14,927 | 10,175 | .640 | .636 | 73.1 |
| Add state and year effects | 8,116 | 5,766 | .409 | .474 | 35.6 |
| Add CA policy periods | 7,063 | 4,928 | .400 | .462 | 34.3 |
| Add state home-value slopes | 4,304 | 3,004 | .427 | .602 | 33.2 |
| Slopes with equal total row weight per state | 3,245 | 2,247 | .444 | .666 | 38.9 |
| Slopes with negative binomial, ordinary weights | 4,252 | 2,961 | .430 | .625 | 36.4 |

The difference between 14,927 and 8,116 combines state and year controls. It cannot be attributed to state effects alone. California contributes 34,602 of 39,247 tract-years and 76,768 of 78,699 permits. The policy model estimates a shared home-value elasticity of 0.246. Allowing it to vary by state gives a typical-state elasticity of 0.955. Holding other predictors fixed, doubling home value then multiplies predicted uptake by 1.94 instead of 1.19. That matters when transferring results to lower-value Illinois tracts. About 40% of Illinois exposure is below the full panel's first-percentile value of $206,638 and receives that floor in prediction. The forecasts are specification sensitivities, not probability bounds.

The weighted fit gives each state the same sum of observation weights. Larger counts still carry more information. Seven states provide limited information for estimating between-state variation, especially with only one market in three states. The negative binomial dispersion parameter was 1.95. Changing count distributions moved the varying-slope estimate by only 52 permits.

## What validation covers

For each held-out state, remove all its markets and predict with random effects set to zero. For each held-out city, retain the state's estimated effects if another training city remains there. The six-city model never trains on the four new donors. For each market divide absolute total count error by total home-years and multiply by 1,000. Average markets equally. Giving each non-California state equal weight instead gives .357 for the expanded model, .378 for the original and .405 for the policy model in state holdouts.

Score only observations coded as established uptake. With North Carolina withheld there is no first-year rollout to estimate. The scores therefore cannot validate the full adoption path or statewide totals. The expanded model predicts 41% and 74% of mature activity in years one and two, versus 42% and 89% originally. A five-year projection uses those two factors followed by three mature years. The expanded fit gives about 636 net mature permits annually, or about 2,637 over five years using unrounded inputs.

Errors vary sharply. With their states excluded, the expanded model predicts 83 permits in Cary against 10 and 100 in Tacoma against 305 over the scored periods. For California the comparison uses ten groups of whole markets, plus a separate full-state exclusion. The policy model predicts 51,329 of 76,768 permits across the grouped tests and 19,910 when the entire state is absent. The latter prediction has no California-specific adjustment. California's higher uptake is difficult to infer from other states.

## Panel and assumptions

The outcome is a screened permit count per tract-year with log eligible single-family homes as offset. All models include the original six tract predictors, first- and second-year indicators and random city intercepts. The hierarchical fits add random state intercepts and fixed calendar years, holding the Illinois projection at 2024 conditions and setting all random effects to zero, including Illinois's. The slope is centered at $400,000. Predictor clipping uses training percentiles 1 and 99. California indicators distinguish 2020–22, 2023–24 and 2025. With no earlier common window, no separate 2020 reform effect is estimated. These are associations.

- California uses the [regional screens](ca_adu_regional_permit_screen.md) and [policy timeline](ca_adu_law_timeline.md). Keep the first screened event per county, jurisdiction and normalized parcel key using 2018–19 as lookback. Count 2020–25 as established years. SCAG supplies 60,767 and OBI 16,001. Current land use and zoning are imperfect host proxies. Late 2025 pairing coverage and legalizations remain concerns.
- The [Washington](../prototypes/adu_uptake_benchmarks/output/wa_suburb_adu_screen.md) and [suburban](../prototypes/adu_uptake_benchmarks/output/suburb_donor_adu_screen.md) screens supply Tacoma (351, 2020–24), Bellevue (76, 2021–25), Montgomery County (300, 2020–25) and Cary (10, 2020–25). Bellevue is included for this all-market experiment. Require issue dates and matching geography. Montgomery started with 421 screened records in-window, 98 without issue dates. Cary started with 13. Tacoma 2020 approximates year two after the 2019 expansion. The other three enter as level observations even though permissions changed. Raleigh and Durham still supply all year-one evidence.
- New markets use 2020–24 ACS attached and detached single-family homes in complete-case tracts, including zero counts. Assign each whole tract by a point on its surface using 2024 Census place boundaries. Group California areas outside incorporated places by county. These 296 geographic markets can differ from reporting jurisdictions. Montgomery excludes Rockville, Gaithersburg and Takoma Park. Boundary tracts and missing locations can lose suburban permits. The broad denominators lack the original donors' zoning adjustments. Check split tracts, host eligibility, prior rights, missing issue dates and true zero years before adoption.
- Source review covered the project screens, relevant sections of the timeline and scripts, and programmatic processing of local extracts and Census boundaries. Municipal laws and individual records were not independently audited.

## Reproduce from the repository root

Use the existing ADU rebuild inputs and the two suburban screens and California no-SFD-match extracts described above. The latter depend on local tag caches. The comparison is exploratory and does not run in the production rebuild. The panel script downloads missing TIGER place files and Bellevue point geometries. The Maryland ACS cache uses the existing covariate builder.

```sh
.venv/bin/python -c 'import sys; sys.path.insert(0,"prototypes/adu_uptake_benchmarks"); from prepare_inputs import covariates,CACHE; covariates("24").to_csv(CACHE/"acs_md_tracts_2024.csv")'
Rscript prototypes/adu_uptake_benchmarks/expanded_panel.R
Rscript prototypes/adu_uptake_benchmarks/compare_expanded.R
```

The original run wrote expanded_estimates.csv and expanded_holdouts.csv in the benchmark output directory. These are generated local files. The current script instead writes screened_estimates.csv and screened_holdouts.csv. The figures above summarize the run with 3,712 market-level validation rows.
