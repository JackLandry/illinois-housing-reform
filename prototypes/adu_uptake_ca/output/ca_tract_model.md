# California tract-level ADU uptake model (single-family-tagged permits)

Sample: 45,920 tract-years (5,740 tracts, 15 counties in SCAG and the Bay Area; 1,688 dropped for missing covariates). Outcome 106,495 single-family ADU permits, 2018-2025. Poisson with offset log(single-family homes); SEs clustered by county.

## Coefficients (continuous variables standardised; coefficient = log change in the rate per 1 SD)

| Term | Coef | SE | z |
|---|---|---|---|
| year_2018 | -6.151 | 0.280 | -22.0 |
| year_2019 | -6.155 | 0.168 | -36.5 |
| year_2020 | -6.225 | 0.052 | -119.0 |
| year_2021 | -5.848 | 0.051 | -115.3 |
| year_2022 | -5.618 | 0.053 | -105.9 |
| year_2023 | -5.597 | 0.026 | -218.5 |
| year_2024 | -5.576 | 0.018 | -308.7 |
| year_2025 | -5.501 | 0.021 | -258.1 |
| log_value | 0.379 | 0.047 | 8.0 |
| owner_share | -0.072 | 0.051 | -1.4 |
| share_sf_detached | -0.021 | 0.079 | -0.3 |
| share_ba_plus | -0.242 | 0.088 | -2.7 |
| median_yr_built | -0.410 | 0.058 | -7.1 |
| share_no_vehicle | -0.046 | 0.029 | -1.6 |
| county_06001 | -1.173 | 0.048 | -24.5 |
| county_06013 | -0.879 | 0.080 | -10.9 |
| county_06025 | 0.564 | 0.091 | 6.2 |
| county_06041 | -0.792 | 0.091 | -8.7 |
| county_06055 | -0.734 | 0.056 | -13.1 |
| county_06059 | -0.513 | 0.083 | -6.2 |
| county_06065 | -0.779 | 0.092 | -8.4 |
| county_06071 | -0.667 | 0.055 | -12.0 |
| county_06075 | -2.525 | 0.051 | -49.9 |
| county_06081 | -0.582 | 0.050 | -11.6 |
| county_06085 | -0.544 | 0.087 | -6.3 |
| county_06095 | -1.478 | 0.049 | -30.2 |
| county_06097 | -0.875 | 0.071 | -12.3 |
| county_06111 | -0.453 | 0.070 | -6.5 |

Year effects are log permits per home for a tract at the sample means in Los Angeles County (reference). County terms are log multiples of LA. The median county effect is -0.73 (x0.48 of LA): this is added when predicting a state with no county effect of its own; the mean multiplier across counties is x0.57. County effects absorb real differences and the SCAG-land-use versus Bay-Area-zoning tagging difference; the two cannot be separated. 15 clusters, so SEs are rough.

## Fit

Leave-counties-out deviance 184,361 against 259,550 for year effects only (29% lower).

## Held-out calibration by median home value (predicted / actual single-family ADU permits)

| Band | Tract-years | Homes | Actual | Predicted (held-out) | Pred/actual |
|---|---|---|---|---|---|
| <400k | 2,800 | 2,555,016 | 2,702 | 2,076 | 0.77 |
| 400-600k | 7,512 | 7,337,184 | 9,992 | 9,551 | 0.96 |
| 600-800k | 11,888 | 11,669,216 | 28,666 | 20,855 | 0.73 |
| 800k-1M | 8,488 | 8,634,144 | 25,186 | 15,344 | 0.61 |
| 1-1.4M | 8,024 | 8,649,576 | 18,446 | 15,348 | 0.83 |
| >1.4M | 7,208 | 8,278,320 | 21,503 | 16,816 | 0.78 |

Home-value 1st and 99th percentiles used to clip predictions outside California's range: $208,200 and $2,000,001.

