# Would a builder develop this Chicago lot?

See the [updated Chicago test](revised/README.md) for permit-linked condo prices, cost by project size and the probability of obtaining a permit.

**Estimated profit improves the ranking of likely permit sites slightly. It fails to explain building size.** The model favors single houses on many sites where Chicago builders actually put up multiple homes. Using it to decide how many homes Illinois will gain would give misleading results.

## How the decision works

Keeping the property earns zero **additional** dollars. If you build, you give up the existing property, even if you already own it. For each feasible building with one through six homes, estimate what a builder could pay for the site after construction, fees and a normal return. Subtract the estimated property value and any demolition bill. Choose the highest positive surplus, or keep the lot as it is. Negative surplus means the project misses the return target.

[One worked example](example.csv) is an existing house on about 3,200 square feet. Its estimated purchase and demolition cost is $247,111. A replacement house sells for an estimated $486,020, leaving $380,067 after soft costs and the required return. Subtract $208,000 construction, $50,000 fees and $247,111 for the site. The result is about $125,000 short. All the larger options fall further short here. The example uses a real lot close to the median site cost and local prices among 3,000–3,300 square foot house lots screened for six homes. No identifying information is published.

## Test against actual Chicago permits

Start with 2020 single-family and vacant parcels in Chicago residential RS, RT and RM districts. Require positive assessed value, at least 500 square feet and calculated capacity for at least one home. Of 322,237 candidate lots, remove 919 already associated with a 2021–23 new-construction permit. For the remaining **321,318**, check against 2024–25 by-right permits linked to original lots within 30 meters. Count a lot once and sum its permitted homes. “By right” means the zoning class stayed unchanged under the [project classification](../../tod_il/build_chicago_projects.R). There may still be special approvals. No by-right permit is the observed proxy for doing nothing. There were 605 active lots across all approval routes.

### Where did construction happen?

| Test | Result |
|---|---:|
| Lots with positive modeled surplus | 52,121 |
| Lots with a by-right permit | 570 |
| Both | 270 |
| Permit rate among positive lots | 0.52% |
| Permit rate among other lots | 0.11% |

A financially attractive opportunity can sit unused. The screen has no sale probability, financing constraint or owner willingness to move. It is a stock of opportunities, not two years of predicted starts. Of the 570 active sites, 276 were vacant. The model flagged 203 of those but only 67 of the 294 prior house lots. [Counts by prior use](screen.csv) and [results by surplus](rates.csv).

We also tested whether profit helps predict **which** lots get permits. Divide tracts into five groups. Train on four groups and score the fifth, rotating until every lot has an out-of-sample score. The share in the top tenth measures how many of the 570 permit sites would appear on a list of the highest-scoring 10% of lots.

| Predictors | Permit sites in top tenth | AUC |
|---|---:|---:|
| Raw surplus alone | 36.0% | 0.692 |
| Vacant status, lot size and zoning capacity | 50.2% | 0.729 |
| Same plus estimated property value | 53.3% | 0.821 |
| Same plus property value and profit | 55.8% | 0.834 |

AUC is the chance an active site ranks above an inactive one. Adding profit to property value and site characteristics finds 14 more active lots in the top tenth. The overall log loss improves by 29.2, with a [tract resampling interval](increment.csv) of 6.9–52.5 conditional on the fitted predictions. Gains are concentrated on prior house lots. For vacant sites the top-tenth capture rate falls from 36.2% to 31.2%. The calibrated models learn the citywide activity rate from other neighborhoods in the same years. Their near-correct aggregate totals do not establish forecasting accuracy. [Full validation](validation.csv) and [fold counts](folds.csv).

### What did builders choose?

Among 551 active lots with 1–6 permitted homes, the highest-surplus building matches 321 (58%) when forced to choose a building. Always guessing a single house gets 324 right. Guessing zoning capacity capped at six gets 383 right. Allowing the model to choose no development reduces the correct building predictions to 128. The other 19 active lots had more than six permitted homes. Even among the 551, 66 observed outcomes exceed the modeled zoning or space constraints, potentially reflecting lot assemblies, mapping, building sizes or special permissions.

On the 233 sites with 1–6 observed homes and space for both a house and multiple homes, 195 received multifamily permits. Profit differences alone correctly distinguished single from multiple on only 56 sites. Adding that difference to vacancy, lot size and capacity left held-out accuracy at 194 of 233 and worsened AUC from 0.730 to 0.708. [Building-size tests](size_accuracy.csv) and [house versus multifamily](house_vs_multi.csv).

**The price assumptions warrant particular scrutiny.** On 169 actual multifamily sites within modeled limits, median estimated condo sale value was $260,000 per home. The median price required to cover costs and beat a house was $425,000. Only seven passed both tests as for-sale projects. These are modeled prices. The gap could reflect understated new condo values, overstated replacement-house values or costs, different floor plans, or rental projects. [Break-even checks](break_even.csv).

## Inputs and limits

- [Preparation](prepare.R) links 2020 Cook PTAXSIM assessments to [Chicago lots](../../tod_il/build_chicago_lots.R). Use ten times assessed value, adjusted by nearby existing house sales relative to assessments. Apply that same adjustment to vacant land as a proxy. Add $35,000 when replacing a house. Location uses block centers. Sales come from the local Illinois transfer files for 2021–23 in approximate December 2024 dollars. Exclude the subject block. Use block medians and the nearest 12 blocks for resale and assessment comparisons and six for new houses. New house pricing relies on only 378 matched sales. The local-only diagnostic requires both outermost house and condo comparables within five kilometers.
- [Building choices](model.R) use the [2016 zoning table](../../tod_il/data/chicago_density_limits.csv), including lot area per home, maximum units, floor-area ratio and a three-story envelope. Ignore parking, setbacks, financing availability and assemblies. A 2,000 square foot house uses local sale dollars per square foot and a [$104 construction benchmark](../../cost_gap_il/assumptions.yml). A multifamily unit uses 850 square feet and the [Chicago walk-up cost](../../new_construction_values_il/output/cost_check.md) of $183,817. Test the challenge's $50,000 fee per unit and a $5,000 sensitivity. Construction inputs may embed some fees. For sale, retain 78.2% of revenue after 10.8% soft costs and 11% profit. Use local condo resale prices plus an assumed 10% new-build premium, without unit-size adjustments. These different house and apartment cost bases can favor houses.
- Compare selling with renting each multifamily building. Rental value uses the [TOD tract inputs](../../tod_il/assumptions.yml): annual estimated new rent times 95% occupancy and 76% after non-tax expenses, divided by 6.5% required yield plus effective property tax. Deduct 118% of hard costs and fees, then the site. The rental alternative is unavailable on 11,449 lots. Removing it does not change the count of positive lots. ACS, tax and assessor vintages overlap or postdate the test period. This is a retrospective comparison with earlier sale prices, not a clean time forecast.
- [Sensitivity](sensitivity.csv) varies costs, fees, prices, acquisition and tenure. An extra check uses 83 sales on 70 newly appearing small condo parcels as a rough price premium. Their median ratio to nearby resales was 1.61. Conversions and unit sizes can confound this proxy. It raises exact conditional size matches among actual 2–6 home projects from 10 to 45 of 227, still weak. The [validation script](validate.R) transforms surplus with inverse hyperbolic sine in $100,000 units, bounded at ±$2 million, assigning the lower bound when no design fits. [Diagnostics](diagnostics.R) calculate the for-sale thresholds separately.
- [Current options](options.csv) and [expanded options](options_reform.csv) count physical and financial opportunities separately. Opening RS lots with one calculated home to 2–6 homes while retaining existing house constraints changes 7,161 choices. **6,765 go to six homes.** The model gives each extra unit the same price and cost, so a profitable extra unit usually makes the largest feasible building win. This mechanical result is a warning against using the [reform comparison](reform_screen.csv) to forecast permits.

## Rebuild

From the repository root after the Chicago lot, TOD screen, project linkage and Illinois cost checks, with Cook PTAXSIM, assessor characteristics, Illinois transfer extracts and the missing-middle block cache present, run the following. Requires data.table, DBI, RSQLite, yaml and FNN (tested with 1.1.4.1).

```sh
Rscript prototypes/missing_middle/profitability/prepare.R
Rscript prototypes/missing_middle/profitability/validate.R
Rscript prototypes/missing_middle/profitability/diagnostics.R
```

Individual lot surplus tables stay in `data/cache/middle_profit/existing.csv` and `reform.csv`. Zero is the no-build alternative and negative infinity marks infeasible designs. The app remains unchanged.
