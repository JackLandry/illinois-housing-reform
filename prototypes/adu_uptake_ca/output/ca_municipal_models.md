# California ADU model: county vs municipality fixed vs random effects

Sample: 44,288 tract-years, 5,536 tracts, 304 jurisdictions (1,632 tract-years dropped because the tract has no permit to assign a jurisdiction; 8 jurisdictions have zero single-family permits and are dropped from the FE model only). Poisson, offset log single-family homes, standardised covariates.

## Covariate coefficients (log change per 1 SD)

| | county FE | municipality FE | municipality RE |
|---|---|---|---|
| log_value | 0.33 | 0.10 | 0.11 |
| owner_share | -0.06 | -0.08 | -0.08 |
| share_sf_detached | -0.04 | 0.07 | 0.07 |
| share_ba_plus | -0.21 | -0.16 | -0.16 |
| median_yr_built | -0.39 | -0.20 | -0.21 |
| share_no_vehicle | -0.04 | -0.12 | -0.12 |

## Year effects (log rate for a tract at the covariate means in the reference group)

Not comparable across models: the reference group differs (LA for county FE, the largest jurisdiction for municipality FE, the median jurisdiction for RE).

| | county FE | municipality FE | municipality RE |
|---|---|---|---|
| 2018 | -6.10 | -5.44 | -7.01 |
| 2019 | -6.11 | -5.44 | -7.02 |
| 2020 | -6.18 | -5.51 | -7.09 |
| 2021 | -5.80 | -5.14 | -6.71 |
| 2022 | -5.57 | -4.91 | -6.48 |
| 2023 | -5.55 | -4.89 | -6.46 |
| 2024 | -5.53 | -4.87 | -6.44 |
| 2025 | -5.45 | -4.79 | -6.36 |

## Spread of group effects

| | groups | SD of effects | 10th pct multiplier | 90th pct multiplier |
|---|---|---|---|---|
| county FE | 15.00 | 0.64 | 0.26 | 0.83 |
| municipality FE | 296.00 | 0.94 | 0.06 | 0.63 |
| municipality RE | 304.00 | 0.89 | 0.32 | 2.96 |

Random-effects sigma = 0.90 (a jurisdiction one SD up is x2.5); mean multiplier exp(sigma^2/2) = 1.50 against the median jurisdiction.

## Held-out counties (5 folds): predicting counties with no effect of their own

| | typical effect | held-out deviance | predicted / actual total |
|---|---|---|---|
| county FE | median | 182,667 | 0.73 |
| county FE | mean | 190,437 | 0.78 |
| municipality FE | median | 198,236 | 0.67 |
| municipality FE | mean | 183,378 | 0.86 |
| municipality RE | median | 203,755 | 0.60 |
| municipality RE | mean | 182,251 | 0.91 |

## Illinois: gross mature permits per year, all tracts, before the legal-places adjustment

| | typical effect | multiplier vs. reference | mid (CA 2021) | full (CA 2025) |
|---|---|---|---|---|
| county FE | median | 0.48 | 2,519 | 3,564 |
| county FE | mean | 0.56 | 2,971 | 4,205 |
| municipality FE | median | 0.24 | 3,959 | 5,602 |
| municipality FE | mean | 0.30 | 5,094 | 7,207 |
| municipality RE | median | 1.00 | 3,444 | 4,873 |
| municipality RE | mean | 1.50 | 5,164 | 7,307 |

