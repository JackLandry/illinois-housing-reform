# Footprint lot features in the California tract model

Sample: 45,392 tract-years, 5,674 tracts, 15 counties (06001, 06013, 06025, 06037, 06041, 06055, 06059, 06065, 06071, 06075, 06081, 06085, 06095, 06097, 06111); 106,613 single-family ADU permits. Same sample for both specifications.

Footprint features added: fp_share_acc_xp, log_lot_med, log_house_med, fp_cov_mean, fp_share_open300_xp. The _xp features exclude lots holding an ADU permit, because the 2026 footprints include ADUs built in the sample period.

## Held-out fit (leave-counties-out)

| Specification | Held-out deviance | County-effect SD |
|---|---|---|
| Current (ACS only) | 183,381 | 0.66 |
| + footprint features | 170,908 | 0.51 |

Deviance change: -6.8%.

## Held-out calibration by median home value (predicted / actual)

| Band | Actual | Current | + footprint |
|---|---|---|---|
| <400k | 2,667 | 0.78 | 0.96 |
| 400-600k | 10,060 | 0.95 | 1.04 |
| 600-800k | 28,727 | 0.73 | 0.72 |
| 800k-1M | 25,136 | 0.61 | 0.61 |
| 1-1.4M | 18,347 | 0.84 | 0.72 |
| >1.4M | 21,676 | 0.79 | 0.65 |

## Coefficients, augmented model (standardised; log change in rate per 1 SD)

| Term | Current | + footprint | SE (+fp) |
|---|---|---|---|
| log_value | 0.388 | 0.345 | 0.086 |
| owner_share | -0.067 | -0.117 | 0.068 |
| share_sf_detached | -0.018 | -0.057 | 0.106 |
| share_ba_plus | -0.250 | -0.261 | 0.087 |
| median_yr_built | -0.407 | -0.312 | 0.085 |
| share_no_vehicle | -0.039 | -0.008 | 0.023 |
| fp_share_acc_xp | nan | 0.265 | 0.020 |
| log_lot_med | nan | -0.368 | 0.194 |
| log_house_med | nan | 0.221 | 0.068 |
| fp_cov_mean | nan | -0.175 | 0.164 |
| fp_share_open300_xp | nan | 0.356 | 0.156 |

County effects (log multiple of the reference county):

| County | Current | + footprint |
|---|---|---|
| 06037 | 0.00 | 0.00 |
| 06001 | -1.16 | -0.64 |
| 06013 | -0.84 | -0.65 |
| 06025 | 0.59 | 0.41 |
| 06041 | -0.80 | -0.58 |
| 06055 | -0.73 | -0.57 |
| 06059 | -0.51 | -0.39 |
| 06065 | -0.76 | -0.85 |
| 06071 | -0.65 | -0.81 |
| 06075 | -2.51 | -1.78 |
| 06081 | -0.56 | -0.09 |
| 06085 | -0.53 | -0.38 |
| 06095 | -1.47 | -1.35 |
| 06097 | -0.89 | -0.68 |
| 06111 | -0.40 | -0.37 |

