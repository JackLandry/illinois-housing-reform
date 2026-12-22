# Does the Chicago model predict the gain from allowing more homes?

**It captures some of the Chicago difference, but its response to changing zoning alone is unreliable.** The best-looking Portland total hides offsetting errors. Use the model to explore how development could change, with separate assumptions for additional sites and homes per project. These results do not establish a statewide response rate.

All numbers below measure primary homes permitted before subtracting demolitions. The earlier [model test](README.md) asked where construction happens under existing zoning. Here we ask how much higher construction is under more permissive zoning, then ask what the model predicts if we change permission on the same lot.

## Chicago, 2024–25

Use the probability model with neighborhood history and profitability and the conditional size model fitted on 2021–23. Hold back 2024–25 permits. Compare single-home RS lots and RT lots with room for at least two homes within the same tract, prior use and 500 square foot lot-size band. Both groups must have room for the modeled 2,000 square foot house. Keep cells with both groups, including those with no permits. Give both sides the same weight per cell, proportional to the product of group sizes divided by their sum. Cap observed homes at six per original lot. A site counts once if it has a by-right permit.

| Prior use and measure | Observed, restrictive → permissive | Model on those groups | Only change permission on the same RT lots |
|---|---:|---:|---:|
| House, active sites per 1,000 lots | 1.65 → 2.55 | 1.44 → 2.30 | 1.42 → 2.30 |
| House, homes per active site | 1.10 → 2.91 | 1.00 → 2.05 | 1.00 → 2.05 |
| Vacant, active sites per 1,000 lots | 4.67 → 10.03 | 6.35 → 10.64 | 6.66 → 10.64 |
| Vacant, homes per active site | 1.09 → 3.32 | 1.00 → 2.10 | 1.00 → 2.10 |

[Detailed results](zoning_chicago.csv). The matched house comparison includes 82 active RS and 19 active RT sites. The vacant comparison has 26 and 13. Rates are weighted, so dividing raw counts by group totals will not reproduce them. Actual projects sometimes exceed the calculated legal capacity because of assemblies, permit matching or incomplete zoning rules.

* On house lots, the observed activity difference is +54% versus +59% predicted for the matched groups. The model predicts 3.27 times as many homes per lot versus 4.07 observed.
* On vacant land, activity is +115% versus +68% predicted. Homes per lot are 6.53 times as high versus 3.52 predicted.
* The difference between predicted and observed activity is too uncertain to call a precise match or a statistically clear failure. Resampling tracts 2,000 times gives [95% intervals](zoning_intervals.csv) for the observed activity ratios of 0.71–2.89 and 0.66–4.48. These condition on the fitted model. Changing the bin width from 250 to 1,000 square feet moves the observed house activity increase from 39% to 28%, with 54% at 500.

The same-lot test reduces the RT lot's limit to one, then restores its actual capacity. Reuse the lot, envelope, market inputs, permit history and fitted coefficients. Recalculate the best available surplus, activity probability and expected size. Activity rises 62% on house lots and 60% on vacant lots. If the model changes profit but holds the direct zoning coefficient fixed, those increases fall to 23% and 20%. Much of the apparent response comes from an association the model learned between zoning and activity. That association may include unmeasured differences between neighborhoods. Neither the zoning nor prior permit history was randomly assigned.

## Portland, annual averages

The [Portland panel](../../longitudinal.md) follows July 2021 R2.5, R5 and R7 lots outside the phase-one overlay. Compare August 2019–July 2021 with August 2021–July 2026. One active site-year can include multiple buildings. The first row below uses a stylized one-to-four permission change. The model takes Portland's pre-reform annual active count, multiplies by the Chicago model's predicted change in activity, then applies the model's predicted post-reform project size.

| Prior house lots | Before | After observed | After modeled |
|---|---:|---:|---:|
| Active sites per year | 103 | 101.2 | 121.0 |
| Homes per active site | 1.55 | 3.01 | 2.58 |
| Four-home sites per year | 2 | 24.4 | 16.6 |
| Homes per year | 160 | 304.4 | 311.9 |

The model predicts 152 extra homes per year versus 144 observed. But it expects 18 extra projects where there were about two fewer. It also predicts too few homes per project. Capping observed sites mechanically at four reduces the post-reform total to 257.2. The original 304.4 includes larger developments, so close agreement with that number is particularly fragile.

* A narrower group of 4,000–6,000 square foot house lots at or above the first-phase area thresholds goes from 57.5 to 108.6 homes per year. The model predicts 111.7, again with more active sites (43.4 versus 39.2) and smaller projects (2.57 versus 2.77).
* On vacant lots, the model predicts annual activity rising from 80 to 99.5. It fell to 32.2. Predicted production is 258 homes per year versus 73 observed. Across both prior uses, the resulting prediction is 570 versus 377, starting at 266. The change in the vacant lot inventory and the building cycle can matter independently of permission.
* Changing the assumed pre-reform limit from one to two moves the house-lot prediction from 312 to 226. Starting at one and changing the new limit to three, four or six gives 370, 312 or 435 homes per year. The model sometimes predicts less activity with more permission. It learned separate associations for each limit and has no guarantee that these represent the causal response to relaxing a constraint.

### Limits of the transfer

[Portland scenarios](zoning_portland.csv) use Chicago lot economics, weighted to the historical Portland lot distribution by prior use and 500 square foot area bins, pooling below 3,000 and at or above 10,000. Recalculate the Chicago options using a three-story envelope, converting two-year activity probabilities to annual equivalents. Portland's prior pace anchors the count, not the modeled probability level. Prior activity includes some multi-home projects. The one- and two-home starting limits are alternative benchmarks, not a reconstruction of each lot's rights. The restricted sample uses the project's [area screens](../../thresholds.py). The table also reports a later post period beginning August 2022, holding pre-reform years fixed.

This checks whether Chicago's response travels with lot size and use. Portland sale prices, costs, other rule changes and market cycles are not held constant. No outside comparison passed the [pre-reform trend test](../../counterfactual.md). The observed before-and-after change cannot isolate what the reform caused. No timing ramp or completion adjustment is applied.

## Reproduction

Run the [revised model](README.md#reproduction) through size.R and the [Portland panel](../../longitudinal.md) first. The updated compare.R, history.R and size.R save unmasked profits and fitted parameters locally. Then run from the repository root.

```sh
Rscript prototypes/missing_middle/profitability/revised/zoning.R
```

The test reconstructs the original lot probabilities and total expected homes before changing permissions, checks that activity times size reproduces the housing ratio, and verifies Portland baseline totals.
