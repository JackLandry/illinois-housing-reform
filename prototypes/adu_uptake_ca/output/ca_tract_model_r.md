# California tract regressions in R: Poisson vs OLS, with and without tract density

Sample: 45,920 tract-years, 5,740 tracts, 106,495 single-family ADU permits. SEs clustered by county. Continuous covariates are standardised (per 1 SD).
Poisson: log(permits) with offset log(single-family homes); coefficients are log changes in the rate.
OLS: permits per 1,000 single-family homes, weighted by single-family homes; coefficients are changes in permits per 1,000 homes.

## Coefficients and z-statistics

| term | Poisson coef | Poisson z | Poisson + density coef | Poisson + density z | OLS coef | OLS z | OLS + density coef | OLS + density z |
|---|---|---|---|---|---|---|---|---|
| yr2018 | -6.15 | -21.98 | -6.17 | -22.56 | 3.01 | 20.74 | 3.00 | 21.19 |
| yr2019 | -6.16 | -36.52 | -6.18 | -37.91 | 3.01 | 22.59 | 2.99 | 21.57 |
| yr2020 | -6.23 | -118.99 | -6.25 | -125.72 | 2.90 | 9.12 | 2.88 | 8.87 |
| yr2021 | -5.85 | -115.27 | -5.87 | -120.90 | 3.57 | 23.92 | 3.56 | 22.81 |
| yr2022 | -5.62 | -105.90 | -5.64 | -116.73 | 4.13 | 66.29 | 4.11 | 70.64 |
| yr2023 | -5.60 | -218.45 | -5.62 | -221.96 | 4.19 | 71.41 | 4.17 | 64.10 |
| yr2024 | -5.58 | -308.56 | -5.60 | -345.54 | 4.24 | 98.29 | 4.23 | 89.19 |
| yr2025 | -5.50 | -258.04 | -5.52 | -242.33 | 4.46 | 84.25 | 4.45 | 83.54 |
| z_log_value | 0.38 | 8.03 | 0.39 | 7.98 | 0.90 | 3.44 | 0.87 | 3.29 |
| z_owner_share | -0.07 | -1.41 | -0.04 | -0.67 | -0.21 | -3.59 | -0.17 | -2.31 |
| z_share_sf_detached | -0.02 | -0.26 | 0.00 | -0.01 | -0.03 | -0.19 | -0.01 | -0.07 |
| z_share_ba_plus | -0.24 | -2.74 | -0.22 | -2.56 | -0.51 | -2.54 | -0.48 | -2.34 |
| z_median_yr_built | -0.41 | -7.12 | -0.38 | -5.76 | -0.81 | -5.25 | -0.78 | -5.53 |
| z_share_no_vehicle | -0.05 | -1.60 | -0.04 | -1.53 | -0.01 | -0.17 | -0.01 | -0.12 |
| z_log_density | NA | NA | 0.14 | 3.51 | NA | NA | 0.16 | 2.37 |

## Held-out counties (5 folds)

Year-effects-only Poisson deviance in sample: 199,987. Predicted/actual total is the sum of held-out predictions over actual permits.

| model | deviance | rmse | mae | total_ratio |
|---|---|---|---|---|
| Poisson | 182596.5 | 3.73 | 2.02 | 0.76 |
| Poisson + density | 179175.9 | 3.73 | 2.05 | 0.82 |
| OLS | 254245.9 | 3.77 | 1.99 | 0.69 |
| OLS + density | 250250.6 | 3.76 | 2.00 | 0.72 |

## Illinois: gross mature permits per year, all tracts (before the legal-places adjustment)

| model | typical_county | mid | full | ols_tracts_floored_at_0 |
|---|---|---|---|---|
| Poisson | median | 2322 | 3285 | NA |
| Poisson | mean | 2736 | 3871 | NA |
| Poisson + density | median | 2348 | 3323 | NA |
| Poisson + density | mean | 2569 | 3635 | NA |
| OLS | median | 845 | 2400 | 0.25 |
| OLS | mean | 935 | 2574 | 0.23 |
| OLS + density | median | 849 | 2267 | 0.30 |
| OLS + density | mean | 971 | 2503 | 0.26 |

