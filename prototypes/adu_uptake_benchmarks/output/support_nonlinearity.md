# Illinois ADU extrapolation: covariate support and nonlinearity

This is a diagnostic of the live multilevel estimate in [challenge_multilevel.md](challenge_multilevel.md). It changes neither that estimate nor the app. Rebuild with `Rscript prototypes/adu_uptake_benchmarks/support_nonlinearity.R` after `challenge_multilevel.R`.

## Why this matters

The model learns how ADU permit rates vary with six tract traits from six donor places (Raleigh, Durham, Portland, Bend, Minneapolis, Chicago), then scores all 3,249 Illinois tracts. A tract far from every donor tract is an extrapolation. The main fit limits each trait to the donor 1st-99th percentile (clipping). That prevents wild linear extrapolation, but it also treats a tract at the clip bound as if it were as expensive as the donor tract at that bound. The model is also log-linear in every trait, so a one-unit change moves the rate by the same percentage everywhere.

*Observed vs assumed.* Tract traits and donor permit counts are observed (ACS 2024, city permit portals). Everything in the Illinois column below is a modeled extrapolation; none of it is validated by Illinois outcomes except Chicago's 28 pilot permits.

## 1. Does Illinois sit inside donor support?

Median home value is the problem trait. **34% of Illinois single-family homes are in tracts below the donor 1st percentile** (about $185,000) and 15% are below the donor minimum. The Illinois home-weighted median tract value is about $244,000, against a donor median of about $468,000. Other traits are mostly covered: owner share is above the donor 99th percentile for 6% of homes, share with a BA is below the donor 1st percentile for 13%, and share detached is above for 4%. Housing age is almost fully covered (donor range runs 1938 to 2014).

| covariate | donor_p1 | donor_p99 | donor_min | donor_max | donor_median | il_p5 | il_median | il_p95 | il_below_p1 | il_above_p99 | il_outside_range |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| log_value | 12.126 | 13.911 | 11.717 | 13.965 | 13.057 | 11.385 | 12.406 | 13.283 | 0.343 | 0.003 | 0.153 |
| owner_share | 0.079 | 0.960 | 0.018 | 0.989 | 0.632 | 0.425 | 0.787 | 0.963 | 0.002 | 0.059 | 0.014 |
| share_sf_detached | 0.010 | 0.969 | 0.000 | 1.000 | 0.656 | 0.250 | 0.767 | 0.961 | 0.001 | 0.040 | 0.000 |
| share_ba_plus | 0.152 | 0.896 | 0.072 | 0.938 | 0.584 | 0.111 | 0.311 | 0.738 | 0.130 | 0.004 | 0.016 |
| median_yr_built | 1938.000 | 2012.000 | 1938.000 | 2014.000 | 1968.000 | 1938.000 | 1971.000 | 2002.000 | 0.000 | 0.000 | 0.000 |
| share_no_vehicle | 0.000 | 0.519 | 0.000 | 0.611 | 0.062 | 0.004 | 0.046 | 0.216 | 0.000 | 0.002 | 0.000 |

Treating all six traits together, 13% of Illinois homes (5% in Cook County, 17% elsewhere) are farther from the donor cloud than the 99th percentile of the donors' own distances (Mahalanobis distance). 46% of homes have at least one trait clipped.

| region | tracts | homes | any_clipped | joint_outside | median_value | median_year_built |
| --- | --- | --- | --- | --- | --- | --- |
| Rest of Illinois | 1928 | 2484643 | 0.53 | 0.17 | 209400 | 1975 |
| Cook County | 1321 | 1024905 | 0.28 | 0.05 | 312100 | 1959 |

Cook County is better covered because Chicago is itself a donor. The rest of the state, which holds most of Illinois's homes, has lower values and a higher share of tracts needing clipping.

| group | homes_share | permits_share | unclipped_vs_clipped |
| --- | --- | --- | --- |
| All inside donor 1-99% on every covariate | 0.543 | 0.544 | 1.000 |
| At least one covariate clipped | 0.457 | 0.456 | 0.729 |
| Outside joint (Mahalanobis) support | 0.132 | 0.147 | 0.442 |

Tracts that need clipping carry 46% of predicted permits. For those tracts, dropping the clip would lower predictions by 27%. Tracts inside support are unaffected.

## 2. How much does extrapolation behavior change the answer?

Each row changes one thing relative to the main fit. Totals are five-year permits and completions. LOCO error is the geometric-mean factor by which leave-one-city-out predictions miss each city's observed permits (lower is better; 2.07 for the main fit means typical misses of about 2x). These are sensitivity rows, not confidence intervals.

| label | gross | permits | finished | permits_vs_main | aic | loco_error | worst_city | worst_ratio | loco_converged |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Main (linear, clip 1-99%) | 673.80 | 2770.85 | 1916.08 | 1.00 | 3842.21 | 2.07 | Minneapolis | 5.68 | TRUE |
| No clipping (full linear extrapolation) | 590.58 | 2411.43 | 1667.54 | 0.87 | 3842.21 | 2.07 | Minneapolis | 5.67 | TRUE |
| Clip to donor 5-95% | 763.38 | 3157.79 | 2183.66 | 1.14 | 3842.21 | 2.08 | Minneapolis | 5.75 | TRUE |
| Clip to donor min-max | 610.46 | 2497.28 | 1726.91 | 0.90 | 3842.21 | 2.07 | Minneapolis | 5.67 | TRUE |
| Home value held at donor median | 1264.97 | 5287.93 | 3656.68 | 1.91 | 3842.21 | 2.35 | Minneapolis | 7.93 | TRUE |
| Home value held at donor median, no clipping elsewhere | 1264.42 | 5285.55 | 3655.03 | 1.91 | 3842.21 | 2.35 | Minneapolis | 7.94 | TRUE |
| Drop home value | 953.16 | 3938.69 | 2723.09 | 1.42 | 3881.58 | 2.42 | Minneapolis | 8.92 | TRUE |
| Drop housing age | 593.83 | 2471.79 | 1708.90 | 0.89 | 3893.71 | 1.80 | Minneapolis | 3.79 | TRUE |
| Drop home value and housing age | 869.79 | 3636.60 | 2513.60 | 1.31 | 3944.35 | 2.16 | Minneapolis | 5.99 | TRUE |
| Quadratic in home value and age | 574.29 | 2334.07 | 1613.98 | 0.84 | 3796.30 | 2.15 | Minneapolis | 4.88 | FALSE |
| Penalized splines (k=4), clip 1-99% | 599.86 | 2446.23 | 1691.55 | 0.88 | 3781.75 | 2.21 | Minneapolis | 5.05 | TRUE |
| Penalized splines (k=4), no clipping | 528.41 | 2137.62 | 1478.16 | 0.77 | 3781.75 | 2.21 | Minneapolis | 5.05 | TRUE |

**Reading it.** Home value has a positive slope: cheaper tracts permit fewer ADUs. The main fit's clip is therefore a *generous* assumption for the 34% of Illinois homes below the clip bound, since it gives them the rate of a $185,000 tract. Removing the clip lowers the estimate to 2411 permits (0.87 of main). Clipping at the donor minimum gives 2497. Moving the clip to 5-95% raises it to 3158; that tightens the bounds on every trait at once and the cause was not isolated by trait.

Dropping or freezing home value *raises* the estimate (3939 to 5288 permits) because Illinois is cheaper than the donors. It also worsens leave-one-city-out error (2.42 and 2.35 vs 2.07 for the main fit), so the data support a value effect. Do not read those rows as upside; they show what is lost if the value relationship is ignored.

Dropping housing age instead lowers the estimate to 2472 permits and has the best leave-one-city-out error (1.80), a sign that the age slope, fitted mostly on newer Sun Belt tracts, is the least transferable term.

Nonlinear fits are statistically preferred (AIC 3842 linear vs 3796 quadratic and 3782 spline) and give lower totals: 2334 (quadratic) and 2446 (spline, clipped) permits, 0.84 to 0.88 of main. Splines with no clipping give 2138. Their leave-one-city-out error is not better (2.15 and 2.21 vs 2.07), so the improvement is in-sample fit rather than demonstrated out-of-city prediction.

![Linear vs spline partial effects](fig_support_nonlinearity.png)

The figure shows the spline curve for home value bending upward: below about $450k (log 13) the spline falls faster than the straight line, so extrapolating to cheap tracts with the linear term overstates their rate. Age and owner share are close to linear inside the donor range. BA share and (in the spline) no-vehicle share are flat.

## 3. Where the gap sits: Illinois tracts by home value

Rates are gross annual permits per 10,000 eligible homes at the later pace. The spline column applies no clipping, so it is the harshest nonlinear reading.

| band | tracts | homes | share_of_homes | main_rate_per_10k | spline_unclipped_rate_per_10k | spline_unclipped_vs_main |
| --- | --- | --- | --- | --- | --- | --- |
| <$100k |  300 |  293959 | 0.084 | 2.491 | 0.258 | 0.104 |
| $100-150k |  422 |  484471 | 0.138 | 1.675 | 0.517 | 0.308 |
| $150-200k |  478 |  542730 | 0.155 | 1.401 | 0.805 | 0.574 |
| $200-300k |  836 |  927488 | 0.264 | 1.490 | 1.213 | 0.814 |
| >$300k | 1163 | 1245738 | 0.355 | 2.400 | 2.683 | 1.118 |
| missing value (imputed) |   50 |   15162 | 0.004 | 4.068 | 3.538 | 0.870 |

The main fit gives the cheapest tracts a rate about as high as the $200-300k tracts, because the clip freezes their value term, while other traits (plausibly lower owner share and older housing, not isolated here) push the rate up. An unclipped spline says tracts under $150k, which hold about a fifth of Illinois homes, have 10-30% of that rate. This is the main place where the headline could be too high.

## 4. What we conclude

- **The statewide total is sensitive to home-value extrapolation more than to anything else tested.** Reasonable alternatives range from about 2138 to 3158 permits (0.77-1.14 of main) when value is retained, and the main fit sits toward the upper-middle of that range.
- **Clipping is not a safe default.** It avoids extreme extrapolation but assumes that a tract below the donor 1st percentile in value behaves like one at it. The data suggest the true rate is lower.
- **Nonlinearity is real but small relative to the donor-city spread.** The city random effect (SD 0.875, factor 2.4 per SD) and the choice of donor city swing the estimate by far more than the functional form does (see the city-as-Illinois rows in the main report).
- **Midwestern support is thin.** Minneapolis is the only mid-priced Midwestern donor and has 35 permits; Chicago contributes 28. No donor resembles low-value downstate tracts, so these results cannot say how ADU uptake works in small cities and rural counties.
- **Suggested change for the headline (not applied).** Report the 2,100-2,800 band as a support-aware sensitivity range, or add a spline-with-clipping row to the main report. Changing the main estimate or app requires an explicit refresh decision.

## Limits

- Home value, age and owner share are correlated across tracts and cities; the separate slopes are associations, not causal effects.
- Splines use k=4 with shrinkage and six donor places, so curve shape below the donor range is unidentified, not just uncertain. Some refits (the quadratic row) reported `gam.fit3` non-convergence; the `loco_converged` column flags them, and those rows should be read as indicative.
- The Mahalanobis test assumes roughly elliptical donor data; shares bounded at 0 and 1 violate that, so use it as a screen.
- Tract median value is the ACS median of owner-occupied homes and does not describe lot size, ADU construction cost or financing, which are what plausibly limit cheap-tract uptake.
