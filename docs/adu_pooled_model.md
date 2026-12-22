# Illinois ADU model and scenarios

The refreshed analytical scenarios and combined outcomes use the pooled negative binomial model; the app was refreshed to match on December 21, 2026. The [replication guide](../prototypes/adu_uptake_benchmarks/README.md) distinguishes production inputs from optional research diagnostics.

## Statewide headline and scenarios

The updated analytical headline is **6,269 additional permits and 4,317 completions in five years**. It sets state effects to zero and averages across municipal variation. The app shows the same figures since its December 21, 2026 refresh.

| Illinois uptake | Additional permits | Completions by year five | Basis |
|---|---:|---:|---|
| Low | 2,642 | 1,819 | 10th percentile of state simulations |
| Headline | 6,269 | 4,317 | State effects set to zero; municipal variation averaged |
| High | 15,197 | 10,464 | California state intercept and value slope |

California is a concrete high-uptake benchmark near the 86th percentile. The low case is the 10th percentile close to Minnesota’s fitted scenario (2,399 permits). Minnesota contributes only Minneapolis, so using the percentile avoids relying on one city to define low uptake. These scenarios are illustrative. The symmetric 10th–90th percentile comparison would be 2,642–17,472 permits.

**Uncertainty.** In 50,000 simulations each state intercept and slope pair applies statewide for all five years. The median is 6,748 permits and the middle 90% spans 2,029–23,201 permits (1,397–15,975 completions). This measures sensitivity to statewide uptake conditional on the seven-state fit. The range omits estimation uncertainty, actual permit-count noise, and uncertainty in rollout and completion timing. It should not be interpreted as a calibrated forecast interval.

**Timing and aggregation.** Every case integrates city effects over the same fitted distribution, including inside the existing-law cap. This assumes residual municipal effects are independent of exposure and housing characteristics. Net permits follow the pooled ramp. Each annual cohort receives the live four-city completion shares by lag through year five, excluding later completions. Run `Rscript prototypes/adu_uptake_benchmarks/statewide_scenarios.R` for the [annual paths, state comparisons and percentiles](../prototypes/adu_uptake_benchmarks/output/statewide_scenarios.md).

## 1. Why a new model

The earlier model used Chicago, Minneapolis, Portland, Bend, Raleigh and Durham. The pooled model adds Tacoma, 296 California markets, Wake County and Boise. California gives the model experience with high uptake. The main specification uses six traits, a linear log home-value term and all seven donor states (CA, ID, IL, MN, NC, OR, WA).

## 2. Data (observed unless noted)

| Source | Role | Size |
|---|---|---|
| Six-city panel + Tacoma | tract-year ADU permit counts; original markets 2020–25, Tacoma's five May-to-May policy years beginning May 1, 2019 | NC 324 permits, OR 807, WA 341 (Tacoma), MN 35, IL (Chicago) 28 |
| California (SCAG about 191 cities; Bay Area about 105 cities) | tract-year ADU permits, limited to the mature years 2020–22 in the main fit | 33,535 of 35,446 events (94.6%) before weighting |
| Wake County NC (narrow rule: explicit ADU wording only) | added donor, 87 ADUs in 2021-25 | main data |
| Boise ID (city permits flagged ADU in the portal's New Residential layer; audited: 291 records 2021-25, all geocoded, 289 after the new-house pairing screen) | donor, now **in the main data**; raises Illinois about 8% | 289 ADUs |
| ACS 2024 5-year tract traits | covariates, **2024 values applied to every year** (a timing error for places that ramped up) | all tracts |
| NLCD 2024 | open-land share (variant only) | all tracts |
| ACS B09021 | multigenerational proxy (variant only) | all tracts in 7 states |

Exposure is eligible single-family homes in the tract (`sf_homes_elig`), used as a log offset. Home-value units: median owner value in the tract.

## 3. Model

Negative binomial count model (mgcv `bam`, `family = nb()`, `method = "fREML"`):

```
events ~ offset(log homes)
        + log(home value) + owner share + share single-family detached
        + median year built [+ share BA+ + share no-vehicle in the six-trait version]
        + first-year and second-year phase dummies (where the panel has ramp years)
        + city random intercept
        + state random intercept
        + state-varying slope on log(home value)
```

- **City random intercept:** how strongly a city's own rules and culture raise or lower uptake. Spread (sd) 0.790 on the log scale, so a typical city is a factor of about 2.2 above or below average.
- **State differences.** The state intercept has a fitted standard deviation of 0.694 at $400,000 (approximate 95% interval 0.235–2.046). The slope on log home value varies across states with a standard deviation of 0.638 (0.340–1.199). Seven states inform both estimates.
- **California weighting.** The fit treats 2020–22 as mature and includes no regime indicators. California gets 50% of total tract-year weight after normalization and accounts for 80.7% of weighted events. The cap applies to rows. It does not fix California’s influence on individual coefficients.
- **Dispersion:** negative binomial theta about 1.84 (counts are more variable than Poisson).
- **Diagnostic scoring for sections 4 and 5.** Set both state terms and the city intercept to zero, including for Chicago. The Chicago pilot contributes training data. Leave home value unclipped and clip the other five traits to donor percentiles 1–99. Subtract the capped existing-law baseline before applying the ramp.
- **Rollout.** The updated pooled model estimates first- and second-year shares of 44.6% and 81.4%, then assumes 100% in years three through five. Raleigh (effective July 22, 2020), Durham (October 1, 2019 within city limits) and Tacoma (May 1, 2019) contribute phase observations; other markets contribute mature-period observations only. Tacoma is assigned five complete policy-anniversary periods, `[2019-05-01, 2020-05-01)` through `[2023-05-01, 2024-05-01)`, yielding 40 first-year, 62 second-year and 239 mature-phase screened events across the same 51-tract sample. The midpoint calendar labels in the panel are labels, not calendar-year totals. Effective dates were checked in official-source search excerpts.
- **State-effect sensitivity.** Each specification uses the same 2,000 seeded draws. Section 5 explains the interpretation.

To reproduce the optional fit comparisons from the repository root with expanded research caches, run the following commands. Both reports source `hierarchical_common.R`. The check compares the main fit and spec A with a fresh fit and prints the rollout, support diagnostics and California scenario.

The fit-comparison results in §5 were generated before the Tacoma anniversary-period refresh and remain historical diagnostics; they have not been recomputed against the updated donor snapshot.

```sh
Rscript prototypes/adu_uptake_benchmarks/hierarchical_model.R
Rscript prototypes/adu_uptake_benchmarks/hierarchical_covariates.R
Rscript prototypes/adu_uptake_benchmarks/check_hierarchical.R
```

The auxiliary panels come from `wake_boise_donors.R`, `land_features.R`, `open_land_expanded.R` and `multigen_features.R` in the same directory.

## 4. Results

### 4.1 Which donor data (value unclipped, six traits)

| Training data | IL 5-yr permits | 5th-95th percentile |
|---|---|---|
| Non-California only | 2,835 | 1,323-6,894 |
| + California, all years | 4,244 | 988-21,372 |
| + California 2020-22 | 4,175 | 1,205-16,946 |
| + Wake | 3,982 | 1,191-15,650 |
| **+ Wake + Boise (main)** | **4,323** | **1,406-15,264** |
| Earlier six-city model | 2,771 | not reported |

California raises the central estimate about 45% and widens the range a lot. The home-value slope stays near 1.05-1.11 in every variant, so California does not flatten it once states have their own slopes.

### 4.2 Covariate changes (main data: California 2020-22 + Wake + Boise)

| Spec | IL permits | 5th-95th pct | Leave-state-out error | Leave-city-out error |
|---|---|---|---|---|
| A. Six traits | 4,323 | 1,406-15,264 | 0.48 | 0.63 |
| B. Drop college and no-vehicle share | 4,509 | 1,247-19,375 | 0.50 | 0.68 |
| C. B + spline for home value | 4,659 | 1,449-18,530 | 0.51 | 0.68 |
| D. B + multigenerational proxy | 4,423 | 1,302-18,136 | 0.50 | 0.67 |
| E. C + multigenerational proxy | 4,622 | 1,404-17,199 | 0.50 | 0.68 |

Holdout error = mean absolute error in permits per 1,000 homes on held-out non-California places (observed, not modeled), lower is better.

- Spec A retains all six traits. Its coefficients are 1.052 for log value, −0.806 for owner share, 0.461 for detached share, −0.391 for college share, −0.021 per year built and −0.516 for no-vehicle share. B–E test sensitivity to removing the two shares whose signs changed from the live fit.
- **Value spline** (5-knot cubic regression spline, about 3.7 effective df): about the line between $200k and $900k; flatter below $200k ($100k tract = 0.43 of a $400k tract vs 0.29 for the line). Below the donor range mgcv extrapolates linearly. Result: +3-4% in Illinois (4,509 to 4,659).
- **Multigenerational proxy** (share of adults living as a householder's child or other relative; the household-level table is not published for tracts): coefficient +0.305 (se 0.125); 0.1 more share = about 3% more uptake. Illinois (24%) lies inside the donor range (NC 21%, OR 17%, MN 17%, WA 23%, CA 31%).
- **Renter share** is the complement of owner share: no new information.
- **Open land** (earlier test, Wake-only data): pooled slope -0.54, but with state-varying slopes -0.32 (se 0.29). On the main data it lowers Illinois 4,323 to 4,075 (fixed slope) or 4,144 (state slopes), about 4-6%, and does not improve the six-city-set holdouts.

### 4.3 Out-of-sample check

| Model | Leave-state-out | Leave-city-out |
|---|---|---|
| Earlier six-city | 0.43 | 0.44 |
| Pooled + California | 0.55 | 0.77 |
| Pooled + Wake + Boise (main) | 0.55 | 0.74 |

Section 4.3 compares the same seven markets (the original six plus Tacoma). Section 4.2 also scores Wake and Boise. The pooled model retains California to represent high uptake and broader variation across places.

## 5. What the model can and cannot say

- **Observed:** permit counts and tract traits in donors. **Estimated:** coefficients and the random-effect spreads. **Assumed:** that Illinois tracts behave like the average state, that 2024 ACS traits describe all years, that California 2020-22 is mature.
- **Low-value tracts.** The pooled minimum is $44,400. Only 0.35% of Illinois eligible homes fall below that minimum. The roughly $200,000 cutoff is near the first percentile of donor tract-years. Below $200,000 are 37.6% of Illinois eligible homes but just 44 of 35,456 donor permits, including 42 in California. Those tracts generate 23.5% of projected gross Illinois permits before the existing-law deduction. The slope there depends heavily on patterns estimated at higher values. Earlier matching tests measured similarity across several traits in smaller samples.

  As an independent financing check (not applied to the model, since some owners pay cash, use grants or borrow against after-renovation value), `Rscript prototypes/adu_uptake_benchmarks/explore_heloc_equity.R` checks ACS 2024 owner-occupied single-family homes (3,188 Illinois tracts, 2,890,967 homes; 33.7% in `<$200k` median-value tracts) against standard HELOC lending rules (20% cash down, 7.49% 20-year rate from FRED `BRMHELOC01`, 85% max CLTV, 50% assumed existing LTV for mortgaged owners; lending rules are assumed benchmarks adapted from Data Dwellers):

  | ADU build cost (600 sq ft) | Borrowed (80%) | Median `V_min` | Pass equity: all IL | Pass equity: `<$200k` tracts | `<$200k` share of equity-eligible homes |
  |---:|---:|---:|---:|---:|---:|
  | $150,000 ($250/sf) | $120,000 | $219,979 | 58.5% | 20.2% | 11.7% |
  | $200,000 ($333/sf) | $160,000 | $293,305 | 39.6% | 6.5% | 5.5% |
  | $250,000 ($417/sf) | $200,000 | $366,632 | 25.2% | 1.6% | 2.2% |
  | $300,000 (full-house proxy) | $240,000 | $439,958 | 15.5% | 0.35% | 0.77% |
- **California scenario.** Applying California’s fitted state intercept and value slope to Illinois tracts and existing-law deductions gives **10,670 net permits** over five years. This keeps Illinois exposure, the pooled ramp and zero city effects. The fitted California value slope is about 0.33 versus 1.05 pooled. That flatter slope raises the share of gross permits below $200,000 to 39.1%. This is a high-uptake scenario with substantial sensitivity to sparse data, without an assigned probability.
- **Interpreting the range.** A typical state and city give 4,323 permits. Drawing one independent intercept and slope pair per simulation and sharing it across all Illinois tracts gives a median of 4,593 and a 5th–95th percentile span of 1,406–15,264. Exponentiating the log rate and aggregating across home values makes the zero-effect total differ from the median and mean. The draws hold coefficients, ramp, dispersion and fitted spreads fixed and omit random permit-count fluctuations. The approximate 95% intervals for the fitted standard deviations are 0.23–2.03 (intercept) and 0.34–1.20 (slope). The simulation does not propagate that estimation uncertainty.
- **City variation.** The secondary range applies one common city draw to the entire state. It illustrates perfectly correlated city effects. A statewide predictive simulation would draw shared state terms, separate effects for municipalities held fixed across years, and aggregate net production. It would also propagate parameter uncertainty and distinguish uncertainty about expected production from variation in actual counts.
- **Rules are not in the model.** The city effect absorbs legalization date and rule details. Chicago is the only observed Illinois city, so rule differences between Illinois and donors are unmodeled uncertainty.

### 5.1 Does municipal variation differ in California?

[Results and sensitivity tables](../prototypes/adu_uptake_benchmarks/output/municipal_variation.md) are generated by running `Rscript prototypes/adu_uptake_benchmarks/municipal_variation.R` from the repository root. The live model retains a common municipal spread. The comparison replaces the shared market intercept distribution with separate zero-mean Gaussian distributions for California and other markets. It keeps the same rows, weights, six traits, state terms and rollout specification.

The estimated log-rate standard deviation is **0.787 in California** (approximate 95% interval 0.707–0.876) and **0.974 elsewhere** (0.481–1.971), versus 0.791 shared. At one standard deviation above typical, the corresponding rate multipliers are 2.20 and 2.65. The nine other markets provide little precision. Four of the six other states have just one market each, making state and city differences difficult to separate. Geography is an imperfect proxy for legalization regime. Market effects can also reflect demand, administrative practice, reporting and unmeasured housing characteristics.

| Five-year net Illinois permits | Shared spread | Separate spreads, using California for Illinois |
|---|---:|---:|
| Typical state, city effect zero | 4,323 | 4,821 |
| Typical state, averaged over cities | 5,998 | 6,653 |
| California state terms, city effect zero | 10,670 | 10,646 |
| California state terms, averaged over cities | 14,654 | 14,579 |

The first row isolates refitting because the city term is zero in both columns. The fitted state intercept spread falls from 0.685 to 0.536. The city averages assume effects independent of housing stock and exposure. They integrate the lognormal rate and capped existing-law deduction separately. They describe mean production conditional on a state scenario. They do not provide statewide prediction intervals or model the actual distribution of Illinois municipalities.

Holding the original fit fixed and changing only the city spread to California’s moves 5,998 to 5,980. Holding the original ramp fixed in the split fit gives 4,822. The 11.5% increase in the zero-city estimate is sensitive to which markets inform the refit. Dropping one non-California market from both fits changes the difference to between −1.4% (omit Bend) and +24.9% (omit Raleigh). Keep the split as a sensitivity.

### 5.2 California over time

California-only negative binomial fits use the same tracts and exposures each year. The 296 markets consist of 282 named places and 14 unincorporated areas assigned by tract geography. Each fit re-estimates the six trait coefficients. Three-year windows include year indicators. These unweighted, California-only estimates can differ from the weighted pooled estimates above.

| Period | All California markets | Bay Area sample | Southern California sample |
|---|---:|---:|---:|
| 2020–22 | 0.890 | 0.611 | 0.992 |
| 2023–25 | 0.811 | 0.607 | 0.886 |

Annual log-rate standard deviations were 0.886, 0.894, 0.855, 0.873, 0.786 and 0.784 from 2020 through 2025. The decline is concentrated in Southern California and is smaller excluding Los Angeles city (0.835 to 0.797 statewide). Excluding unincorporated areas gives 0.953 to 0.845. Markets with zero screened events fell from 46 in 2020 to 18 in 2025. The panel fills absent permit records with zeros, so a balanced tract panel cannot establish complete annual reporting. These descriptive comparisons do not identify a regulatory effect or establish a statistically significant trend.

## 6. Year-since-legalization and local rules (research, not yet in the model)

A search-snippet-only research pass (no page read; several cells came from aggregator sites) found:

| Place | Finding (all unverified against ordinances) |
|---|---|
| Chicago | Pilot 2021 (vote 2020); citywide ordinance passed Sept 2025, effective Apr 2026; owner-occupancy still required in some RS areas |
| Minneapolis | Attached and detached ADUs legal Dec 2014; owner-occupancy dropped 2021 (single secondary source) |
| Portland | ADUs allowed since 1981 (conversions); owner-occupancy and parking history conflicting |
| Bend | Parking removed 2019 (weak source); 2025 ordinance allows two ADUs |
| Raleigh | ADU text change effective July 2020; first legal year not found |
| Durham | Parking removed 2017; owner-occupancy 2012 (secondary) |
| Tacoma | Detached ADUs legal March 2019, owner-occupancy dropped 2019 |
| Greensboro | Owner-occupancy and parking removed April 16, 2024 (official page, snippet) |
| Boise | 2023 code (effective Dec 2023) dropped owner-occupancy; parking claim conflicts |
| Wake, Medford, Albuquerque, Thurston, Jackson | mostly not found; Thurston Dec 2025 rewrite; Albuquerque IDO May 2018 |
| States | California 2017 and 2020; Oregon SB 1051 (2017), HB 2001 (2020); Washington HB 1337 (2023); North Carolina 2023 (unverified); **Illinois: no statewide ADU law** |

**Assessment.** First-legal years are missing for most places and the dated cells rely on secondary sources, so a year-since-legalization covariate would be mostly guessed today. If California rules differ little across markets, identification would rely heavily on the nine non-California markets, with Illinois scored at an unspecified value. Recommended use: a sensitivity (e.g. Illinois scored as 'legalized in 2026' versus 'mature') only after the dates are confirmed from ordinances. Not built.

## 7. Model decisions and remaining work

1. ~~Wake only or Wake + Boise~~: decided, Boise is in the main data. Caveats: Idaho has only Boise, so the Idaho state effect and Boise city effect cannot be separated; Boise's lowest tract is about $325k (no help below $200k); 2024 ACS values are applied to 2021-25 although Boise prices rose; the portal has no description text, so ADU type (attached/detached/internal) is unchecked.
2. Lot-size satellite proxy for all places (not built).
3. The app uses the four-city completion schedule across all three scenarios.
4. Confirm legalization dates from ordinances before adding a rules variable.


## 8. Source gaps

Greensboro's official ADU page (403), Medford's code, Jackson's newspaper summary, all municipal codes, the Idaho 2027 state-law claim, and every legalization date in section 6 (search snippets only). The ACS and NLCD data were read programmatically in full; none of the ADU rule sources were read beyond the pages named in `docs/adu_support_nonlinearity.md`.
