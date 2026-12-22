# Deprecated four-city ADU validation

Use the [five-city model](challenge_multilevel.md) for Illinois. In this earlier comparison the pooled model had the lowest average multiplicative error in both windows. It underpredicted Chicago and overpredicted Minneapolis. The multilevel fit came closer to Chicago, but its estimated variation depends strongly on Minneapolis. See the [Illinois scenarios](../../adu_uptake_il/output/summary.md) for the resulting permit and completion paths.

All rates are annual permit events per 10,000 eligible single-family homes. The [source panels](../README.md) include zero-event tract-years. Each fold drops every year of the test city before estimating coefficients and clipping bounds. Exposure is the sum of eligible home-years. These tests measure geographic transfer in the same years, not future adoption or the effect of legislation.

## Reading the comparisons

The primary score gives cities equal weight. Factor error is exp(mean(abs(log(predicted / observed)))). A perfect score is 1. MAE is mean absolute error in rates. Bias is the geometric mean ratio, above one for overprediction. Worst is the largest error factor in either direction. Single-city sources skip their own test, so compare their scores with care.

Median uses the middle donor rate. Aggregate divides all donor events by all donor exposure. Pooled fits a common Poisson regression with year effects, an exposure offset and six tract characteristics. Multilevel adds a Gaussian city intercept estimated by REML using mgcv. A new city gets zero on the log scale, the median market multiplier. Intercepts drops the six predictors. Compact and CompactMixed keep home value and housing age only. Target characteristics are clipped at the training 1st and 99th percentiles.

LocalPooled and LocalMixed multiply each prediction by the Chicago pilot observed/predicted ratio from that fold. They use Chicago outcomes, so Chicago cannot validate them. Other methods exclude Chicago from training. Named cities use standalone Poisson models refit for each window. Seattle is a multiple-ADU comparison only. California uses the existing 15-county model and matching calendar years. Its Illinois average differs from the app’s frozen 2025 rate.

Illinois projections average the same years on a fixed statewide housing stock. Interpreting this as a mature rate is an assumption. Model comparisons are exploratory and the best score was selected on these folds. The two windows overlap. Few markets, differing permit definitions and geographic mismatch limit inference.

## 2022–2025

| method | n | factor_error | mae | bias | worst |
| --- | --- | --- | --- | --- | --- |
| Pooled | 4 | 1.920 | 2.490 | 1.406 | 5.786 |
| LocalMixed | 4 | 2.081 | 2.759 | 1.189 | 5.090 |
| Aggregate | 4 | 2.281 | 3.367 | 1.301 | 6.899 |
| Multilevel | 4 | 2.340 | 3.173 | 1.143 | 6.283 |
| Compact | 4 | 2.476 | 4.022 | 1.432 | 9.947 |
| Portland | 3 | 2.497 | 3.792 | 2.497 | 9.502 |
| Median | 4 | 2.511 | 4.043 | 1.447 | 7.825 |
| Intercepts | 4 | 2.574 | 3.762 | 1.006 | 6.709 |
| California | 4 | 2.676 | 6.254 | 2.546 | 15.445 |
| LocalPooled | 4 | 2.727 | 6.398 | 2.727 | 6.411 |
| CompactMixed | 4 | 2.953 | 4.504 | 1.133 | 11.184 |
| Raleigh | 3 | 3.129 | 7.385 | 3.077 | 11.687 |
| Durham | 3 | 3.992 | 9.713 | 3.992 | 12.988 |
| Minneapolis | 3 | 10.125 | 5.982 | 0.099 | 13.720 |
| Seattle | 4 | 17.060 | 63.081 | 17.060 | 68.678 |

### Observed and predicted rates

NA indicates an unavailable or in-sample comparison. Illinois has no observed statewide reform rate.

| held_out | observed | Pooled | Multilevel | LocalMixed | Median | California |
| --- | --- | --- | --- | --- | --- | --- |
| Chicago | 4.633 | 2.045 | 3.651 | NA | 5.985 | 18.753 |
| Durham | 7.956 | 4.266 | 3.169 | 6.019 | 4.456 | 7.198 |
| Illinois | NA | 1.848 | 2.005 | 2.544 | 5.985 | 8.718 |
| Minneapolis | 0.960 | 5.556 | 6.033 | 4.888 | 7.515 | 14.832 |
| Portland | 7.515 | 8.908 | 8.562 | 3.242 | 4.456 | 16.108 |
| Raleigh | 4.456 | 4.735 | 2.672 | 5.356 | 7.515 | 6.247 |

#### Other transfer rules

| held_out | observed | Aggregate | Intercepts | Compact | CompactMixed | LocalPooled |
| --- | --- | --- | --- | --- | --- | --- |
| Chicago | 4.633 | 5.389 | 4.034 | 6.384 | 6.601 | NA |
| Durham | 7.956 | 5.042 | 3.208 | 3.613 | 2.321 | 10.031 |
| Illinois | NA | 5.389 | 4.034 | 3.260 | 3.287 | 4.187 |
| Minneapolis | 0.960 | 6.625 | 6.442 | 9.552 | 10.740 | 6.157 |
| Portland | 7.515 | 3.860 | 3.265 | 5.534 | 6.934 | 14.503 |
| Raleigh | 4.456 | 5.691 | 3.887 | 5.629 | 2.435 | 15.787 |

#### Standalone city fits

| held_out | observed | Raleigh | Durham | Portland | Minneapolis | Seattle |
| --- | --- | --- | --- | --- | --- | --- |
| Chicago | 4.633 | 39.907 | 25.669 | 3.555 | 1.224 | 43.526 |
| Durham | 7.956 | 7.760 | NA | 9.521 | 0.580 | 73.600 |
| Illinois | NA | 2.986 | 5.969 | 6.741 | 0.295 | 71.484 |
| Minneapolis | 0.960 | 11.223 | 12.473 | 9.125 | NA | 65.953 |
| Portland | 7.515 | 19.212 | 22.209 | NA | 0.918 | 65.775 |
| Raleigh | 4.456 | NA | 7.387 | 6.103 | 0.482 | 67.883 |

### Illinois sensitivity when each donor is removed

| omitted | il_pooled | il_mixed | sigma |
| --- | --- | --- | --- |
| Raleigh | 2.162 | 2.232 | 1.105 |
| Durham | 1.573 | 1.659 | 0.977 |
| Portland | 1.286 | 1.569 | 1.485 |
| Minneapolis | 3.221 | 3.268 | 0.318 |

### Estimated market variation

The log-rate SD with neighborhood controls is 0.941 (one SD multiplies the rate by 2.56). Without controls it is 0.976. These describe model variation across cities, not an Illinois confidence interval.

| city | conditional_multiplier |
| --- | --- |
| Durham | 2.160 |
| Minneapolis | 0.263 |
| Portland | 1.129 |
| Raleigh | 1.557 |

### Slopes and Illinois support

Log-rate coefficients use raw units. Outside is the share of Illinois homes beyond either training clipping bound before clipping. Training SD uses tract-years.

| variable | pooled | mixed | outside | training_sd |
| --- | --- | --- | --- | --- |
| log_value | 1.280 | 0.937 | 0.352 | 0.390 |
| owner_share | -6.289 | -4.360 | 0.043 | 0.238 |
| share_sf_detached | 4.725 | 3.112 | 0.016 | 0.281 |
| share_ba_plus | -0.190 | -0.081 | 0.139 | 0.192 |
| median_yr_built | 0.000 | -0.013 | 0.000 | 24.074 |
| share_no_vehicle | -0.707 | 0.410 | 0.006 | 0.099 |

## 2022–2024

| method | n | factor_error | mae | bias | worst |
| --- | --- | --- | --- | --- | --- |
| Pooled | 5 | 1.745 | 2.889 | 1.159 | 4.058 |
| LocalMixed | 5 | 1.991 | 3.854 | 0.990 | 4.936 |
| Multilevel | 5 | 2.245 | 4.692 | 1.077 | 6.995 |
| Compact | 5 | 2.273 | 4.554 | 1.167 | 7.268 |
| Median | 5 | 2.383 | 5.072 | 1.270 | 8.146 |
| Aggregate | 5 | 2.403 | 5.029 | 1.142 | 7.583 |
| LocalPooled | 5 | 2.429 | 6.879 | 2.429 | 6.664 |
| Portland | 4 | 2.472 | 5.154 | 1.527 | 8.866 |
| California | 5 | 2.536 | 6.591 | 1.790 | 14.646 |
| Intercepts | 5 | 2.635 | 5.492 | 1.007 | 8.226 |
| CompactMixed | 5 | 2.937 | 6.534 | 1.061 | 13.650 |
| Durham | 4 | 3.066 | 8.511 | 2.779 | 12.724 |
| Raleigh | 4 | 3.329 | 8.549 | 1.552 | 11.379 |
| Bend | 4 | 4.224 | 11.951 | 4.224 | 14.313 |
| Seattle | 5 | 12.438 | 58.855 | 12.438 | 63.487 |
| Minneapolis | 4 | 17.233 | 8.654 | 0.058 | 53.269 |

### Observed and predicted rates

NA indicates an unavailable or in-sample comparison. Illinois has no observed statewide reform rate.

| held_out | observed | Pooled | Multilevel | LocalMixed | Median | California |
| --- | --- | --- | --- | --- | --- | --- |
| Bend | 16.376 | 11.477 | 5.485 | 7.384 | 5.940 | 8.128 |
| Chicago | 5.074 | 2.189 | 4.970 | NA | 7.767 | 18.291 |
| Durham | 8.326 | 4.268 | 4.463 | 5.879 | 5.940 | 7.021 |
| Illinois | NA | 1.618 | 2.280 | 2.327 | 7.767 | 8.503 |
| Minneapolis | 0.988 | 4.008 | 6.909 | 4.876 | 8.047 | 14.467 |
| Portland | 7.767 | 9.554 | 10.089 | 4.251 | 6.219 | 15.711 |
| Raleigh | 4.113 | 4.793 | 3.650 | 4.539 | 8.047 | 6.093 |

#### Other transfer rules

| held_out | observed | Aggregate | Intercepts | Compact | CompactMixed | LocalPooled |
| --- | --- | --- | --- | --- | --- | --- |
| Bend | 16.376 | 5.461 | 4.071 | 7.165 | 3.239 | 26.687 |
| Chicago | 5.074 | 6.163 | 5.378 | 7.009 | 9.579 | NA |
| Durham | 8.326 | 5.892 | 4.808 | 3.848 | 3.550 | 10.248 |
| Illinois | NA | 6.163 | 5.378 | 3.094 | 4.229 | 3.751 |
| Minneapolis | 0.988 | 7.490 | 8.126 | 7.179 | 13.483 | 6.583 |
| Portland | 7.767 | 5.131 | 4.890 | 7.260 | 9.740 | 14.546 |
| Raleigh | 4.113 | 6.771 | 5.737 | 6.494 | 3.824 | 13.899 |

#### Standalone city fits

| held_out | observed | Raleigh | Durham | Portland | Minneapolis | Bend | Seattle |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Bend | 16.376 | 4.261 | 13.446 | 6.246 | 0.307 | NA | 67.372 |
| Chicago | 5.074 | 51.571 | 23.496 | 3.725 | 1.303 | 25.781 | 42.689 |
| Durham | 8.326 | 6.952 | NA | 9.121 | 0.512 | 19.965 | 71.576 |
| Illinois | NA | 2.645 | 5.937 | 5.958 | 0.308 | 5.347 | 68.777 |
| Minneapolis | 0.988 | 11.240 | 12.568 | 8.757 | NA | 14.138 | 62.710 |
| Portland | 7.767 | 18.224 | 23.738 | NA | 0.690 | 20.295 | 63.550 |
| Raleigh | 4.113 | NA | 7.679 | 6.033 | 0.455 | 14.599 | 66.636 |

### Illinois sensitivity when each donor is removed

| omitted | il_pooled | il_mixed | sigma |
| --- | --- | --- | --- |
| Raleigh | 1.874 | 2.718 | 1.116 |
| Durham | 1.335 | 2.027 | 1.037 |
| Portland | 1.232 | 1.971 | 1.234 |
| Minneapolis | 2.266 | 3.375 | 0.423 |
| Bend | 1.739 | 1.892 | 0.936 |

### Estimated market variation

The log-rate SD with neighborhood controls is 0.937 (one SD multiplies the rate by 2.55). Without controls it is 1.049. These describe model variation across cities, not an Illinois confidence interval.

| city | conditional_multiplier |
| --- | --- |
| Bend | 2.360 |
| Durham | 1.818 |
| Minneapolis | 0.220 |
| Portland | 0.949 |
| Raleigh | 1.116 |

### Slopes and Illinois support

Log-rate coefficients use raw units. Outside is the share of Illinois homes beyond either training clipping bound before clipping. Training SD uses tract-years.

| variable | pooled | mixed | outside | training_sd |
| --- | --- | --- | --- | --- |
| log_value | 1.503 | 0.914 | 0.353 | 0.397 |
| owner_share | -6.563 | -4.342 | 0.044 | 0.236 |
| share_sf_detached | 4.706 | 2.886 | 0.016 | 0.280 |
| share_ba_plus | -0.114 | 0.360 | 0.139 | 0.190 |
| median_yr_built | -0.000 | -0.013 | 0.000 | 24.194 |
| share_no_vehicle | -1.247 | 0.102 | 0.006 | 0.098 |

## Regional sensitivity, 2022–2025

For Raleigh and Durham tests, omit both cities from the donor pool to reduce dependence on a nearby market. Other folds are unchanged. Each city still gets one vote.

| end | method | n | factor_error | mae | bias | worst |
| --- | --- | --- | --- | --- | --- | --- |
| 2025 | Pooled | 4 | 2.034 | 2.713 | 1.287 | 5.786 |
| 2025 | Aggregate | 4 | 2.213 | 3.205 | 1.290 | 6.899 |
| 2025 | Median | 4 | 2.259 | 3.388 | 1.238 | 7.825 |
| 2025 | LocalMixed | 4 | 2.392 | 4.007 | 1.571 | 5.090 |
| 2025 | Multilevel | 4 | 2.482 | 3.314 | 1.078 | 6.283 |
| 2025 | LocalPooled | 4 | 2.813 | 6.649 | 2.813 | 6.411 |

