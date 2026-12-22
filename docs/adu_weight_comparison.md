# ADU model weighting and the home-value coefficient

Keep the common home-value coefficient as the main comparison. With only six states, estimating how slopes vary across states is uncertain. Chicago contributes just 28 permits and is the only Illinois training market. Both specifications use population-average coefficients for a statewide projection. In the varying-slope model the fitted Illinois slope deviation is set to zero, though Chicago still affects estimation.

## Same seven test markets, same exclusions

Bellevue, Cary and Montgomery County remain excluded. The [screened model](adu_screened_results.md) includes 296 California markets plus seven elsewhere. State and city intercepts, calendar years, California periods, the six predictors, uptake terms, exposure and completion calculation are unchanged. Each row below uses a common coefficient for log home value. The coefficient estimates the percentage difference in uptake associated with a 1% difference in home value, holding other predictors fixed.

| Weights | CA row weight | CA weighted permits | Coefficient | Five-year permits | Completions | State error | City error |
|---|---:|---:|---:|---:|---:|---:|---:|
| Equal per tract-year | 91.6% | 98.0% | .243 | 12,118 | 8,348 | .497 | .586 |
| Equal total per market | 97.7% | 99.2% | .533 | 9,265 | 6,396 | .543 | .541 |
| Equal total per state | 16.7% | 45.6% | .477 | 4,996 | 3,423 | .535 | .722 |
| California capped at 50% | 50% | 82.0% | .337 | 6,979 | 4,795 | .524 | .661 |
| California capped at 25% | 25% | 60.2% | .485 | 5,404 | 3,695 | .521 | .689 |
| Without California, same hierarchy | 0% | 0% | 1.046 | 2,606 | 1,760 | .432 | .496 |

Weights multiply each tract-year's likelihood contribution. Recompute them in each training fold, normalizing to mean one. Equal-market and equal-state weights divide each group's total evenly among its rows. Caps preserve equal row weights within California and within the rest of the sample. The weighted permit share is a descriptive check on concentration. It cannot measure the exact influence of a state on any coefficient. Equal-state weighting puts one sixth of the total row weight on Chicago alone. Percentile clipping continues to use unweighted training rows, as in the original fit.

The state test removes each entire state in turn. The city test removes one city and uses remaining same-state evidence if available. Both score established adoption in the same seven non-California markets, averaging absolute rate errors per 1,000 home-years equally across markets. No weighting rule beats the no-California comparison on either metric. The differences in errors are much smaller than the differences in forecasts. These tests have limited power and do not validate the rollout or statewide forecast.

## Do varying slopes help?

| Weights | Shared state-test error | Varying state-test error | Shared city-test error | Varying city-test error |
|---|---:|---:|---:|---:|
| Equal per tract-year | .497 | .497 | .586 | .717 |
| Equal total per market | .543 | .627 | .541 | .696 |
| Equal total per state | .535 | .508 | .722 | .758 |
| California capped at 50% | .524 | .502 | .661 | .687 |
| California capped at 25% | .521 | .510 | .689 | .725 |

Shared slopes outperform varying slopes in all five city tests. State tests are mixed. This supports a simpler default while leaving the varying slope as a sensitivity. The tests compare market totals and cannot establish identical within-market relationships. The shared coefficient itself moves from .243 to .533 across the five fits. Doubling home value corresponds to about 18% to 45% higher predicted uptake. The forecast also moves because the intercepts, adoption terms and other coefficients are refitted.

Run `Rscript prototypes/adu_uptake_benchmarks/compare_weights.R` from the repository root after building the expanded panel. It writes weight_comparison.csv and weight_holdouts.csv under the benchmark output directory. The no-California reference comes from fit_screened.R and validate_screened.R. No changes to the app or production estimate.
