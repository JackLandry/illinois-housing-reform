# Can the planned house pay for itself?

The refined model puts 76.9% of eligible planned houses below break-even. That is a warning about how we pair costs with prices. Actual builder profits are unobserved. Keep the baseline pipeline intact.

## Statewide check

The [permit-weighted calculation](output/audit_bridge.csv) assigns 20 price points per market or county using new residential transfers, which can include attached homes and condos. The average modeled sale is $525,159 in 2024 dollars. Subtract estimated land, 10.8% of revenue for soft costs and $50,000 in fees. That leaves $296,786 for construction at break-even or $239,019 after reserving 11% profit. The assumed construction cost averages $344,592.

The [local permit valuations](output/audit_permit_values.csv) from the Census Building Permits Survey average $344,751 using those same market weights. These are reported values with uncertain cost coverage. The raw place file has 51,404 one-unit authorizations in 2021–25, one more than the reconciled baseline. The survey and transfer records cover different cohorts. Neither file tracks every permitted house to sale.

| Market | Model construction | Local permit average | Share below break-even using model → local |
|---|---:|---:|---:|
| Illinois | $344,592 | $344,751 | 77% → 71% |
| Kendall | $324,189 | $219,191 | 85% → 50% |
| McHenry | $344,325 | $258,827 | 90% → 65% |
| DuPage | $367,481 | $533,730 | 65% → 80% |
| Suburban Cook | $372,179 | $514,409 | 65% → 75% |

A market average still assigns the same construction cost to a starter house and a custom house. Omitting the separate fee drops the statewide loss share to 63% with model costs or 56% with local valuations. This tests potential overlap only. We have no evidence supporting removal of all fees.

## Follow actual houses

[Cook assessor matches](output/audit_filings.csv) require a unique single-family record and a screened new sale within zero to two years of construction. At the observed prices the model puts 34% of 611 Chicago houses and 61% of 1,399 suburban Cook houses below break-even. The broader sales categories give 36% and 65%. Filtering property type helps only a little.

[Chicago permit matches](output/audit_linked.csv) require one qualifying single-parcel one-unit permit ($50,000–$1 million declared) and the first qualifying sale 90 days to three years later. Median price rises from $952,000 to $1.32 million in this subset. For these same 354 houses, switching from a fixed $372,179 to individual declarations reduces modeled losses from 26% to 19%. Median declared cost per assessor square foot is $152. Assessor area can differ from constructed area.

[By size](output/audit_sizes.csv), the change is most helpful for the 119 homes over 1,600 through 2,400 square feet (50% to 39%). For the 177 over 2,400 through 3,200 it goes from 11% to 17%. All 12 smaller homes still fail. The median sale in that smallest group is only $268,000 against $359,000 median declared construction. Check whether those transfers represent full market prices before drawing conclusions.

For 135 parcels with a prior sale within two years before permitting, using that transfer as a land proxy and the declared cost gives 3 modeled losses and 123 clearing the 11% target. The same subset already had only 7 modeled losses with the original assumptions. Its median final price is $1.85 million. Prior transfers may include a structure and may differ from the builder's acquisition cost.

## Implications for Option B

Both versions compare one through six homes on planned sites including Chicago. The [scenario results](output/profit_scenarios.csv) report additional homes finished in 2027–31 after subtracting forgone houses.

| Change in sequence | Net added |
|---|---:|
| Original B, one 66.4% relative price and $104 per extra square foot | 11,606 |
| Introduce ACS prices by geography and product | 4,247 |
| Also use construction costs by building size adjusted for local labor | 6,503 |
| Also rank by dollar profit and require 11% margin on the entire alternative | 4,844 |

Original B reserves 11% of incremental revenue as profit and asks whether the upgrade covers its extra costs. Common land costs cancel. Refined B includes land in the whole-project test. The ACS ratios use attached homes as the duplex proxy.

Only [8.5% of projected switches](output/audit_fallback.csv) start with a modeled loss on the house. Raising every house's profit to at least 11% of its sale price leaves every choice unchanged. Each winning alternative already earns at least 11% on higher total revenue. This isolates the fallback assumption. Changing shared costs or alternative prices can still move the estimate substantially.

Use the incremental test with updated prices and costs as a comparison while checking which costs truly change with additional units. A custom owner can value the finished home above resale value, and a contractor can earn a fee even if immediate resale would lose money. Existing land reduces cash needed but still has economic value. The available records cannot measure how often these explanations apply.

Run `Rscript prototypes/missing_middle/statewide/reconcile_costs.R` from the repository root with the existing local sales, assessor, permit and survey files. It writes only aggregate audit tables and checks the fallback comparison. The main forecast is unchanged.
