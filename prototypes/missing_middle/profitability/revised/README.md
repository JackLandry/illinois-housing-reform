# Chicago development decisions, tested on 2024–25 permits

See the [Chicago and Portland zoning response test](zoning.md) for evidence on what changes when more homes are allowed.

**Use earlier construction activity to identify likely sites. Use sale prices and project costs to compare alternatives.** The new economics better distinguish a house from a small multifamily project, but they do not reliably determine whether an owner will build. Assuming every profitable lot develops still produces 18,032 sites against 570 actual by-right sites.

## Three decisions

1. On each of the [same Chicago lots](../README.md), calculate the surplus from keeping the property or building one through six homes. Keeping it earns zero additional dollars. Compare selling with renting the multifamily units and retain the better option. Apply the previous property values, demolition, $50,000 fee per unit, return requirements and legal screens. Change condo prices and construction costs separately and together.
2. Estimate the chance of seeing a by-right project over three years from 2021–23 activity on 322,237 original lots. Predict the following two years on 321,318 lots with no earlier permit. For a fitted three-year probability p the two-year probability is 1 − (1 − p)^(2/3). This assumes a constant annual chance, conditional on no development yet.
3. If construction occurs, estimate the chances of each feasible size using 2021–23 projects. Multiply each size probability by the lot's development probability and sum across lots. This separates the number of projects from the homes each project contributes. It does not presume that an owner immediately sells whenever a project clears its hurdle.

## Where permits appeared

The table uses the same earlier permit years to fit each probability model. Site characteristics include vacancy, lot area, zoning capacity and estimated property value. The last column measures the fraction of 570 later active sites in the highest-ranked tenth of lots.

| Model | Predicted active sites | AUC | Top tenth |
|---|---:|---:|---:|
| Site characteristics | 576 | 0.824 | 54.2% |
| Add original profitability | 575 | 0.837 | 58.9% |
| Add revised profitability instead | 574 | 0.835 | 56.0% |
| Site characteristics and earlier neighborhood permits | 569 | 0.883 | 67.2% |
| Site characteristics, earlier permits and revised profit | 568 | 0.885 | 68.4% |

AUC measures how often an active lot ranks above an inactive lot. The [new economic inputs alone](temporal.csv) did not improve that ranking over the original inputs. [Paired resampling by tract](loss_change.csv) also shows no clear improvement in probability error. Most of the gain came from adding [neighborhood construction history](history.csv). The combined model ranks sites slightly better than history alone, but history alone has slightly better overall probability loss. The aggregate total is a weak test because the baseline pace stayed fairly stable. Even the site-only model came close. In the [calibration table](calibration.csv), for example, the revised model without history predicted 62 permits in the ninth decile against 122 observed.

The neighborhood check uses log distance from the lot's block center to the fifth nearest 2017–20 house permit and separately to the fifth nearest 2–6 unit permit, adding 50 meters before taking logs. The 2,680 prior locations are deduplicated by street address and classified using permit descriptions. This exploratory addition followed inspection of the original test. It can reflect persistent demand, zoning, builder networks and reporting practices. It cannot identify the effect of a change in zoning.

As a separate check, fit on four groups of Chicago tracts and score the fifth, rotating across the original five folds. The top tenth captures 55.8% with the original economics, 55.1% with [updated economics](geographic.csv), and 66.1% with [updated economics and earlier activity](history_geographic.csv). This repeats the ranking improvement without using the target tract’s current permit outcomes in the fit.

## What builders chose

Among 551 sites with one through six homes, choosing the most profitable feasible building conditional on development gets **359 exact sizes right (65%)**, up from 321 (58%). Among 227 actual multifamily sites the gain is from 10 to 65. Updating prices alone gets 47 of those 227 right and updating costs alone gets 18. [Component comparisons](comparisons.csv) also show a drawback. If we require positive surplus and the correct size, hits fall from 128 to 87. There are 66 observed projects that exceed the model's space or zoning limits.

On 233 active sites where both a house and multifamily project fit, [the raw comparison](house_vs_multi.csv) gets 154 single-versus-multiple choices right, up from 56. Always guessing multifamily would get 195 right. The advantage of the new assumptions is mostly that they correct a severe bias toward houses.

The [statistical size model](size_scores.csv) gives each feasible project size its own weight and rewards or penalizes using full capacity. A second version adds the difference between each option's surplus and the best available surplus. Both get 385 of 551 sizes right. Simply picking the capped zoning limit without a cost model gets 383. The probability loss on the 485 feasible observed projects is essentially unchanged when adding profit. Historical choices reflect current zoning and are not a forecast of newly legalized options.

### The total hides an important mix error

The [combined model](combined_sizes.csv) predicts 568 active sites against 570 observed, but only 938 homes in one-to-six-home projects against 1,029 observed. The [revised model without neighborhood history](totals.csv) predicts 957 homes. Better site ranking did not improve the home total.

| Homes per project | Observed sites | Expected sites with history and profit |
|---|---:|---:|
| 1 | 324 | 384 |
| 2 | 85 | 53 |
| 3 | 94 | 78 |
| 4 | 16 | 11 |
| 5 | 3 | 8 |
| 6 | 29 | 22 |

Nineteen observed sites had more than six homes. About 13 expected active sites have no feasible prototype under the model’s simplified physical limits. These are included in the activity comparison and excluded from the home totals above. An active site is an original lot with permits. It can encompass multiple buildings or part of an assembled development.

## Price and construction data

**Condo prices.** [Cook County Assessor parcel sales](https://datacatalog.cookcountyil.gov/Property-Taxation/Assessor-Parcel-Sales/wvhk-k5uv) provide class 299 records for Chicago townships in 2021–23. Apply the assessor deed and repeat-sale filters and a $40,000 floor. Use a document once, allowing accessory parcels only if their combined assessments are at most 20% of the main parcel's and they share its ten-digit key. Retain the first eligible transfer per PIN. Exclude parcels already assessed as condos in 2016. Use 2023 assessor points and match to the nearest full 2–6 unit 2017–23 residential permit within 20 meters, issued three months to four years before sale. Screen sales to $75,000–$3 million in December 2024 dollars and drop matches with more sales than permitted units.

This gives [156 sales across 123 likely recent buildings](sales.csv). A spatial match cannot guarantee a first sale or exclude a conversion. One five-unit building appears. Give each building one vote using its median sale price. Regress log price on log nearby resale value and log building size. Beyond the fifth and 95th percentiles of local resale values, keep the predicted price proportional to the local resale value. Holding out one building at a time, median absolute percentage error falls from 26.5% to 16.1% and [mean absolute dollar error](price_checks.csv) falls from $247,643 to $161,915. This checks prices in markets with observed sales. The existing house price model still uses 378 earlier new-house comparables. Unit size, sales mix and amenities remain possible sources of error.

**Costs.** Link Chicago permit records (`prototypes/tod_il/output/chicago_projects_2021_2025.csv`, generated by the rebuild and not committed because it lists addresses) by permit number to reported project cost. Retain 1,613 of 1,750 earlier projects after excluding likely mixed uses, partial work and values outside $50,000–$1 million per unit in 2024 dollars. Use the house median. For 2–6 units, regress log median total cost on log size with counts as weights. [Raw and fitted costs](cost_curve.csv) differ sharply for five units. Using raw medians makes five units win on 4,450 lots versus 796 with smoothing.

| Homes | Earlier cost records used | Reported median per home | Smoothed model per home |
|---|---:|---:|---:|
| 1 | 1,014 | $372,179 | $372,179 |
| 2 | 139 | $222,393 | $196,974 |
| 3 | 326 | $169,801 | $187,775 |
| 4 | 49 | $250,456 | $181,510 |
| 5 | 27 | $113,200 | $176,795 |
| 6 | 58 | $213,512 | $173,033 |

Against [1,183 later permit reports](cost_validation.csv), average absolute error per home falls from $177,266 to $132,154. Almost all improvement comes from houses. For multifamily it moves from $106,093 to $105,223. Raw medians do better on that particular cost test, but generate implausible size choices. Reported costs are declarations rather than audited spending. The same cost per size is applied citywide, and fees or soft costs may overlap reported amounts.

## Reproduction

Run the [original preparation and validation](../README.md#rebuild) first. Run from repository root with the earlier R dependencies plus tidyverse, jsonlite, Python 3 and curl. The downloader caches the sales without buyer or seller names. Parcel-level files remain under data/cache/middle_profit.

```sh
D=prototypes/missing_middle/profitability/revised
python3 "$D/download.py"
Rscript "$D/inputs.R"
Rscript "$D/compare.R"
Rscript "$D/cost_check.R"
Rscript "$D/probability.R"
Rscript "$D/history.R"
Rscript "$D/size.R"
```

The earlier permit outcomes train the forward test. Activity after 2023 and later cost reports are for validation only. Some geographic, assessor, tax and rent inputs overlap the test period, so this is a retrospective evaluation. The separate geographic test uses other neighborhoods' contemporary outcomes. All results refer to the sampled Chicago lots, not total city construction.
