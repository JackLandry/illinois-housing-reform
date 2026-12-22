# Fee elasticity geography: comparison of Models 1, 2 and 3

Research sensitivity only. Production assumptions, published fee results and app exports are unchanged. Plan: `docs/fee_elasticity_geography_plan.md`.

## What differs

All three models cut fees by 50% of $50,000 per unit and use the same baseline (95,947 permits over 2027-2031), values, demolition rates, timing and demand (0.8). They differ only in the supply elasticity applied to the price change:

- **Model 1** uses the frozen Cook / collar / Other Illinois coefficients (the published estimate).
- **Model 2** uses a county coefficient where the Baum-Snow and Han (2024) tract estimates support one (26 counties), otherwise the Model 1 coefficient. The county coefficient is the occupied-unit-weighted mean of tract coefficients times the county's initial stock over its 2001-2010 permits. Aggregated by region with historical permit weights, it reproduces the Model 1 coefficients exactly (checked in `01_calibrate.R`).
- **Model 3** applies a tract coefficient partially pooled toward the county coefficient, `(S*g + k*E)/(B + k)`, where S is tract stock, g the tract coefficient, B its 2001-2010 permits, E the county coefficient and k the median positive tract permit count (k = 67). Negative pooled rates are floored at zero, then rescaled so the historical-permit-weighted county mean equals E. Today's permits are placed in tracts with the locations in `location_weights.csv` (observed Chicago projects; municipality-based imputation elsewhere).

## Central result (linear coefficients, statewide price feedback)

Net additional permits over 2027-2031: Model 1 10,639, Model 2 12,613 (+18.6%), Model 3 15,232 (+43.2% vs Model 1; +20.8% vs Model 2). Both exceed the 5% (about 532 permits) screening threshold, so the plan's rule says the geography of the elasticity matters and should be investigated further.

### All scenarios

| Scenario | Model 1 | Model 2 | Model 3 | M2 vs M1 | M3 vs M2 | M3 vs M1 | >= 5% |
|---|---|---|---|---|---|---|---|
| Central (linear) | 10,639 | 12,613 |  15,232 | +18.6% | +20.8% | +43.2% | yes |
| Quadratic coefficients |  9,274 | 13,564 |  20,543 | +46.3% | +51.5% | +121.5% | yes |
| Pooling strength half | 10,639 | 12,613 |  22,582 | +18.6% | +79.0% | +112.3% | yes |
| Pooling strength double | 10,639 | 12,613 |  13,406 | +18.6% | +6.3% | +26.0% | yes |
| Historical locations within each county | 10,639 | 12,613 |  13,937 | +18.6% | +10.5% | +31.0% | yes |
| Observed locations only (Chicago projects) | 10,639 | 12,613 |  11,768 | +18.6% | -6.7% | +10.6% | yes |
| Counties covering at least 80% of stock | 10,639 | 12,246 |  14,878 | +15.1% | +21.5% | +39.8% | yes |
| Counties without extreme elasticities | 10,639 | 10,170 |  10,699 | -4.4% | +5.2% | +0.6% | no |
| Local values, current locations | 11,233 | 21,656 |  71,516 | +92.8% | +230.2% | +536.7% | yes |
| Local values, historical locations | 10,639 | 12,613 |  13,937 | +18.6% | +10.5% | +31.0% | yes |
| Direct tract estimates (no pooling) | 10,639 | 12,613 | 508,161 | +18.6% | +3929.0% | +4676.6% | yes |
| Direct tract estimates, historical locations | 10,639 | 12,613 | 727,894 | +18.6% | +5671.2% | +6742.0% | yes |
| Direct tract estimates, quadratic |  9,274 | 13,564 | 522,364 | +46.3% | +3751.0% | +5532.5% | yes |
| Uncovered counties at Cook/collar rate (low bound) | 10,639 | 11,216 |  13,867 | +5.4% | +23.6% | +30.3% | yes |
| Uncovered counties at pooled calibrated rate | 10,639 | 12,328 |  14,953 | +15.9% | +21.3% | +40.6% | yes |
| Uncovered counties at regression-predicted rate | 10,639 | 12,670 |  15,287 | +19.1% | +20.7% | +43.7% | yes |
| Uncovered at predicted rate, no extreme counties | 10,639 | 10,228 |  10,757 | -3.9% | +5.2% | +1.1% | no |
| Direct tract, uncovered at predicted rate | 10,639 | 12,670 | 508,159 | +19.1% | +3910.8% | +4676.6% | yes |
| Pooled tract rates capped at 10 | 10,639 | 12,613 |  11,306 | +18.6% | -10.4% | +6.3% | yes |
| Direct tract rates capped at 10 | 10,639 | 12,613 |  12,212 | +18.6% | -3.2% | +14.8% | yes |
| Direct tract rates capped at 5 | 10,639 | 12,613 |   9,402 | +18.6% | -25.5% | -11.6% | yes |
| Direct tract capped at 5, no extreme counties | 10,639 | 10,170 |   9,215 | -4.4% | -9.4% | -13.4% | yes |
| Direct tract capped at 5, historical locations | 10,639 | 12,613 |   9,544 | +18.6% | -24.3% | -10.3% | yes |

### By area (central)

| Area | Model 1 | Model 2 | Model 3 | M3 - M1 |
|---|---|---|---|---|
| Other | 6,804 | 8,780 | 11,406 | 4,602 |
| Collar | 1,833 | 1,839 |  2,279 |   446 |
| Cook | 2,002 | 1,993 |  1,548 |  -454 |

### By structure type (central)

| Type | Model 1 | Model 2 | Model 3 | M3 - M1 |
|---|---|---|---|---|
| multi | 6,545 | 6,767 | 6,620 |    75 |
| single | 4,094 | 5,846 | 8,612 | 4,519 |

### Counties with the largest Model 3 - Model 1 change (central)

| County | Model 1 | Model 2 | Model 3 | M3 - M1 |
|---|---|---|---|---|
| 17183 |     8 | 1,715 | 3,978 | 3,971 |
| 17093 |   626 |   111 |    94 |  -531 |
| 17031 | 2,002 | 1,993 | 1,548 |  -454 |
| 17043 |   274 |   525 |   639 |   366 |
| 17021 |    53 |   405 |   403 |   350 |
| 17073 |    45 |   449 |   336 |   290 |
| 17167 |   237 |   360 |   492 |   255 |
| 17179 |   191 |   287 |   370 |   179 |

## Counties with no county coefficient

These 76 counties (all Other Illinois; 8.5% of baseline permits) are given the frozen Other Illinois rate (2.39) in Models 1-3. They contribute 2,258 of Model 1's net permits (about 21% of the total) from 8.5% of the baseline. `04_uncovered_rates.R` tries alternatives for Models 2 and 3 only (Model 1 stays the published estimate):

| Fallback | Model 2 net permits in these counties |
|---|---|
| Central (linear) | 2,252 |
| Uncovered counties at Cook/collar rate (low bound) |   820 |
| Uncovered counties at pooled calibrated rate | 1,960 |
| Uncovered counties at regression-predicted rate | 2,310 |

- **Cook/collar rate (about 1):** a low bound that shows how much of the response is just the choice of 2.39.
- **Pooled calibrated rate (2.13):** authorization-weighted mean of the calibrated, non-extreme Other Illinois counties.
- **Regression-predicted rate:** log county rate regressed on county Census characteristics from the 2020 tract file (housing growth 2020-26 and median home value), fitted on the 23 calibrated non-extreme counties and shrunk toward the pooled rate by its leave-one-out skill (0.51). The best of eight candidates was chosen, so that skill is optimistic; with 23 points the fit is weak evidence. Predictions run only from 1.7 to 4.0 (clamped to the observed range). See `output/uncovered_regression.csv`.

## Direct tract estimates (no partial pooling)

Using each tract's own coefficient (pooling strength k near zero), still floored at zero and rescaled so each county keeps its historical-permit-weighted mean, makes the estimate explode: net permits of roughly 500,000 against a 95,947 baseline. The tract rate distribution (below) shows why: 109 of 2,421 tracts exceed 20 and the maximum is 285, because a tract's own coefficient is large relative to few historical permits. The permit response is `(price ratio)^rate`, so on a margin gain of roughly 6% a rate of 285 multiplies permits by millions, and today's permits land in some of these tracts. This is a sign that raw tract coefficients are too noisy to use directly, which is exactly what partial pooling is for, not a plausible forecast.

| pooling | median | p90 | p99 | max | tracts above 20 | tracts at zero | tracts |
|---|---|---|---|---|---|---|---|
| pooled (central k) | 1.54 | 5.04 | 24.3 | 53 | 25 | 127 | 2421 |
| direct (k near 0) | 1.29 | 10.7 | 49.5 | 285 | 109 | 465 | 2421 |

Capping the direct tract rate gives usable numbers, but the cap then drives the result (see the 'capped' rows in the scenario table: capped at 10 gives 12,212, capped at 5 gives 9,402, i.e. below Model 1). Capping the pooled rate at 10 reduces Model 3 from 15,232 to 11,306, so even the pooled result depends on a tail of very high rates, largely in Vermilion (county rate 35). The cap is an assumed ceiling with no empirical basis here.

## How to read this

- **The result is driven by a few small counties with very large coefficients, mainly Vermilion (17183).** Its county coefficient (35) is about 15 times the Other Illinois coefficient (2.39) it replaces, and it carries a large baseline, so Vermilion alone adds about 1,700 net permits in Model 2 and about 4,000 in Model 3 (table above). Excluding the counties flagged extreme (E > 5), Model 2 is 4.4% below Model 1 and Model 3 is only 0.6% above Model 1, below the 5% threshold. Under the plan's decision rule the geography effect is therefore not robust: it rests on whether these extreme county estimates (small 2001-2010 permit counts relative to stock; Christian has 8.4% stock coverage) are believable.
- Model 3 shifts permits from Cook and Kendall (17093) toward the extreme counties and single-family housing; multifamily changes by only about 1%. Single-family goes from 4,094 to 8,612 net permits because the high-coefficient downstate counties are mostly single-family in the baseline.
- Placing permits where 2001-2010 permits went ('historical locations') reduces Model 3 from 15,232 to 13,937; restricting to observed Chicago projects lowers it to 11,768. So within-county placement matters (about 1,300 permits) but less than the county coefficients.
- The pooling strength k matters a lot: halving k roughly quadruples the Model 3 - Model 2 gap, doubling it shrinks the gap. k is a judgment (median tract permits), not an estimate.
- The quadratic rows show that the coefficient specification moves results as much as geography does.
- The 'local values' rows are an exploratory extension (tract value relative to its county mean, bounded to 0.5-2) and are unstable: they interact tract elasticity and tract value, so treat them as illustrative only.
- These are scenario sensitivities, not significance tests; there is no sampling distribution for the choice of geography.

## What the comparison cannot tell policymakers

- The tract coefficients come from 2001-2010 and are applied to 2027-2031 conditions.
- Location of future permits is imputed (observed only for Chicago projects); tract mapping goes 2020 to 2010 (land area) to 2000 (housing-unit overlap), and about 0.005% of permits could not be matched and take the county rate.
- Counties outside the 26 with coefficients (including most of downstate Illinois) remain at the regional rate in all three models.
- Christian County's coefficient rests on 8.4% stock coverage; Vermilion, Christian and Henry have E > 5 (a judgment threshold of this analysis).
- The Census 2000-2010 relationship file (`il17trf.txt`) and 2020-2010 `tab20` file are summarized by their documented weight columns.

