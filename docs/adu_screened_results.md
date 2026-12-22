# ADU forecast after excluding less comparable regimes

The expanded model now excludes Bellevue, Cary and Montgomery County, Maryland from both estimation and validation targets. Their records remain available for sensitivity tests. The [policy comparison](adu_regime_comparison.md) documents the detached-unit restrictions in Bellevue, late reform in Cary and lot, footprint and parking limits in Montgomery County.

The selected California-inclusive model projects **12,118 additional permits and 8,348 completions** over five years in Illinois. The prior all-market fit gave 7,063 and 4,928. Removing an entire state and changing the composition of two others changes the estimated state and city effects. The increase does not measure the causal effect of dropping specific legal restrictions.

## What the model estimates

There are 37,764 tract-years, 78,313 screened permits, 303 markets and six states. The seven non-California markets are Chicago, Minneapolis, Durham, Raleigh, Bend, Portland and Tacoma. California accounts for 296 markets and 98% of events. The Poisson model uses eligible homes as exposure, six shared tract coefficients including log home value, random city and state intercepts, year effects and California policy periods. Illinois scoring holds calendar conditions at 2024 and random effects at zero. The model estimates 2,884 gross annual permits at maturity, less 42 for existing permissions before rounding. Uptake reaches 47% and 79% in the first two years. The existing completion lag distribution converts permit cohorts to finished homes.

| Year | Additional permits | Additional completions |
|---|---:|---:|
| 1 | 1,344 | 281 |
| 2 | 2,246 | 1,128 |
| 3 | 2,843 | 1,908 |
| 4 | 2,843 | 2,421 |
| 5 | 2,843 | 2,610 |

Totals use unrounded predictions. The [original comparison](adu_expanded_results.md) details geographic proxies, permit screening and limitations, including broader eligibility denominators for new donors.

## Does California improve transfer?

Hold out each state or city and score the same seven retained non-California markets, equally weighted. Errors are mean absolute differences in permits per 1,000 home-years for established uptake. This test cannot validate early adoption. Each row retains the same common-slope hierarchy and calendar terms. California period indicators apply only when California is present.

| Training sample | State error | City error |
|---|---:|---:|
| Before exclusions | 0.492 | 0.554 |
| Screened with California | 0.497 | 0.586 |
| Screened without California | 0.432 | 0.496 |

Including California increases error by about 15% for states and 18% for cities in the screened comparison. With just seven markets the ranking is uncertain. The California-inclusive fit predicts 46 Chicago permits against 28 observed when Illinois is held out, and 441 against 35 in Minneapolis. It underpredicts Bend at 57 against 236.

Removing California lowers the five-year projection to 2,606 permits and 1,760 completions. Removing Illinois instead gives 9,240 and 6,377. The earlier finding of minimal Chicago influence does not carry over. The Illinois sample still has no direct random effect in scoring. Re-estimating the model changes the pooled level substantially even as the common home-value coefficient barely changes. The direction of the difference cannot be inferred from Chicago's observed rate alone.

Keep the California-inclusive projection as a sensitivity when choosing a headline. The standard six-market rebuild and app remain unchanged. This analysis uses the existing local research and extracts without a new ordinance audit.

## Reproduction

After the [expanded panel prerequisites](adu_expanded_results.md#reproduce-from-the-repository-root), run the following from the repository root.

```sh
Rscript prototypes/adu_uptake_benchmarks/fit_screened.R
Rscript prototypes/adu_uptake_benchmarks/validate_screened.R
Rscript prototypes/adu_uptake_benchmarks/compare_expanded.R
```

The benchmark output directory contains screened_policy.csv (selected fit and state omissions), screened_annual.csv, screened_validation.csv (matched tests), screened_estimates.csv and screened_holdouts.csv (eight specifications). The North Carolina omission alone reuses the selected first-year multiplier because no other market supplies year one. Generated CSVs are local. The historical exclusion sensitivities remain available via chicago_influence.R.
