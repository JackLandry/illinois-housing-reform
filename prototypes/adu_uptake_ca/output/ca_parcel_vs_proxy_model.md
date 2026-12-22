# Parcel lots vs Voronoi lots in the SCAG tract model

Sample: 31,032 tract-years, 3,879 tracts in the six SCAG counties, 84,492 single-family ADU permits (2018-2025). Same rows for all three specifications; tracts need >= 20 single-family lots with a building in both sources (permitted lots excluded).

## Held-out fit (leave one county out, median county effect for the held-out county)

| Specification | Held-out deviance | vs ACS only | County-effect SD |
|---|---|---|---|
| acs | 162,089 | +0.0% | 0.51 |
| voronoi | 147,233 | -9.2% | 0.50 |
| parcel | 143,602 | -11.4% | 0.48 |

## Coefficients (standardised; log change in the rate per 1 SD; county-clustered SE in brackets)

| Term | ACS only | + Voronoi lots | + parcel lots |
|---|---|---|---|
| log_value | 0.426 (0.039) | 0.438 (0.027) | 0.381 (0.021) |
| owner_share | -0.022 (0.030) | -0.064 (0.047) | -0.047 (0.024) |
| share_sf_detached | -0.110 (0.032) | -0.169 (0.038) | -0.123 (0.012) |
| share_ba_plus | -0.317 (0.109) | -0.362 (0.072) | -0.276 (0.078) |
| median_yr_built | -0.391 (0.070) | -0.261 (0.079) | -0.322 (0.048) |
| share_no_vehicle | -0.034 (0.016) | -0.004 (0.025) | 0.020 (0.021) |
| share_acc_xp | | 0.257 (0.023) | 0.215 (0.028) |
| log_lot_med | | -0.315 (0.353) | -0.490 (0.192) |
| log_house_med | | 0.118 (0.105) | 0.225 (0.075) |
| cov_mean | | 0.027 (0.261) | -0.142 (0.049) |
| share_open300_xp | | 0.550 (0.050) | 0.441 (0.038) |

## Proxy against parcel, feature by feature (tract level)

| Feature | Correlation | Slope (proxy on parcel) | Mean, Voronoi | Mean, parcel |
|---|---|---|---|---|
| share_acc_xp | 0.83 | 0.44 | 0.143 | 0.232 |
| log_lot_med | 0.85 | 0.68 | 6.597 | 6.543 |
| log_house_med | 0.91 | 0.78 | 5.282 | 5.318 |
| cov_mean | 0.82 | 0.72 | 0.304 | 0.339 |
| share_open300_xp | 0.79 | 0.66 | 0.795 | 0.800 |

