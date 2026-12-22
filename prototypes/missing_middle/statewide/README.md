# Illinois Missing Middle

[Central model and results](implied.md) · [Construction costs and sales](cost_reconciliation.md) · [Earlier Option B results](output/summary.md) · [Policy comparison and ranges](policy.md) · [Activity alternatives](output/implied_scaled_scenarios.csv) · [Planned-site scenarios](output/implied_scenarios.csv) · [Prior simple model](output/simple.md) · [Detailed alternative](output/detailed.md)

**Option B asks which project makes the most money on a site already expected to receive one house.** It evaluates one through six homes in every market, including Chicago. Historical project shares do not select the alternatives. The central estimate adds separate estimates for newly active redevelopment and vacant sites, including demolitions. See the [three components](output/implied_scaled_channels.csv).

## Run from the repository root

Use the existing [R setup](../../../docs/REBUILD.md). Ordinary runs read aggregates offline.

```sh
Rscript prototypes/missing_middle/statewide/run_policy.R
Rscript prototypes/missing_middle/statewide/tests.R
# Optional detail and earlier comparisons
Rscript prototypes/missing_middle/statewide/run_implied.R
Rscript prototypes/missing_middle/statewide/run.R
Rscript prototypes/missing_middle/statewide/run_simple.R
Rscript prototypes/missing_middle/statewide/detailed.R
```

The central model uses relative financial surplus. Its outputs are `output/implied_scaled_*.csv`. Files starting with `implied_combined_` retain the geographic comparison. The earlier Option B comparison writes `output/summary.md` and `output/profit_*.csv`. The previous runs write `output/simple.md` and `output/simple_*.csv`, or `output/detailed.md` and unprefixed CSVs respectively. Existing `statewide_summary.csv` belongs to the detailed model. The middle rebuild stage runs the policy comparison. The app stage exports the selected model with `app/export_middle.R`.

## Earlier Option B comparison

1. Start with 51,403 planned houses. Assume 75% eligibility and test 50% to 100%. See the [local evidence](../suburban_eligibility.md). For each reporting county, combine 20 price points with the distribution of maximum project sizes that fit. A lot that fits four homes appears once and can choose one, two, three or four. Assume lot size and price are independent.
2. Apply the [ACS unit values](profit_values.csv) and [Chicago cost curve](../profitability/revised/cost_curve.csv) below. Compare each feasible building with the planned detached house. The working case requires a larger project to earn 11% of its gross revenue, the normal profit allowance from the [fee model](../../fee_proforma/assumptions.yml). This is an assumed investment hurdle. It is distinct from the older convention of reserving 11% of additional revenue.
3. Choose the highest dollar profit among passing alternatives and the original house. Break ties toward fewer homes. In a second run choose the highest return on total modeled capital instead, subject to the same margin requirement. No loan leverage, annualization or independent cost of capital is estimated.
4. Assume builder uptake starts at 50% of financially attractive planned-site switches and rises linearly to 90% by year five. The five-year shares (50%, 60%, 70%, 80%, 90%) scale proportionally when the starting share changes, capped at 100%. Multiply this builder path by the separate upzoning rollout schedule (3%, 35%, 50%, 84%, 100% of full response). The assumed builder path applies in Chicago too. Additional-site activity follows the upzoning rollout but does not receive a second builder-uptake adjustment. Annual flows count the gain over current law after permit-to-completion delays and subtraction of displaced house completions.

For n homes with total revenue R, the model uses

```text
capital = construction + $50,000 × n + 10.8% × R + site land value
profit = R − capital
return on capital = profit / capital
```

Land is fixed across sizes on a site. It cancels out of dollar-profit comparisons but affects the whole-project margin and return on capital. No second deduction is made for the 11% threshold.

## Which data support the differences by size?

**Values.** Use 2022–24 Illinois ACS owner reports. Fit log value separately for Chicago and elsewhere, with household weights and controls for room count, construction year, survey year and public use microdata area. Compare six rooms to eight. Use attached one-unit homes to represent duplex sides. Two-apartment buildings have ambiguous ownership scope. For three-to-four and five-to-nine units, use owner records reporting condo fees above $1 to reduce the risk that values cover entire buildings. This selection can miss individually owned units. Five-to-nine is a proxy for five and six. These are adjusted ratios of geometric means, not verified sale-price discounts.

| Smaller product | Chicago, relative to a house | Elsewhere |
|---|---:|---:|
| One side of a pair | 75.1% | 62.1% |
| Home in a three- or four-unit building | 67.9% | 55.0% |
| Home in a five- or six-unit building | 65.5% | 50.3% |

Use all vintages because the post-2009 sample outside Chicago contains just 11 qualifying three-to-four and 14 five-to-nine records. The newer statewide comparison changes the result substantially. A separate all-ages pooled test helps distinguish geography from vintage. These estimates incorporate size once. Local sale prices come from screened residence filings including 2,106 Chicago transactions. The class includes some attached homes. The lot screen and pooled price fallback are described under the earlier simple calculation below. The alternative city lot test uses 1,366 observed Chicago one-home sites and the same compact-area requirement. It can exclude viable stacked projects.

**Costs.** The [permit study](../profitability/revised/README.md) uses 1,613 earlier Chicago permit reports. It uses a house median of $372,179 and a smoothed cost per home of $196,974, $187,775, $181,510, $176,795 and $173,033 for sizes two through six. Multiply by size and the county's existing construction labor factor relative to Cook. These are reported costs, with size and finish differences. The figures do not establish fees or soft costs are fully excluded. Local land cost is the planned house price times the county median tract land share. Use the statewide median where missing.

**Important diagnostic.** At these cost levels 76.9% of planned house opportunities show a modeled loss even though the baseline treats them as viable. Keep the baseline fixed. A stress test caps all sizes' construction costs by the same proportional factor where needed for the house to earn 11%, excluding sites with no positive construction budget from switching. It yields 17,821 additional finished homes. This adjustment may make larger projects unrealistically cheap. The working result of 4,844 should remain a scenario pending cost reconciliation. The smaller-loss diagnostic removes the margin requirement and can select loss-making projects.

**Data and checks.** [Input fingerprints](output/profit_inputs.csv) cover the aggregate files. [Selected projects](output/profit_choices.csv) are weighted price and capacity groups. Their site counts and switches precede the adoption ramp. [Annual flows](output/profit_flows.csv) apply timing. Run `Rscript prototypes/missing_middle/statewide/prepare_profit.R` only to regenerate the four Option B inputs from existing local housing ZIPs and sales, the tract cost-gap CSV and cached Chicago lot records. No new data collection is required. Only selected fields and project notes were reviewed. Underlying deeds, permit reports and source terms were not independently reverified.

## Earlier simple comparison

### How the one-alternative calculation works

1. **Start with planned houses.** Allocate 51,403 one-unit permits across reporting areas. Assume 75% are eligible. A permit is an imperfect proxy for a lot where only one home is allowed. Holding sites fixed means demolitions cancel. Extra redevelopment of previously inactive sites is excluded.
2. **Estimate how many projects switch.** Chicago retains the local differences of 1.75 and 1.99 extra homes per active residential and vacant infill site. These associations already reflect builder choices. Other Chicago sites stay unchanged. Elsewhere each builder considers one alternative. Multiply eligible projects by that size's regional share, the fraction of prices that clear the financial test, the fraction of lots with enough area and assumed 50% uptake. Use local two-to-four building counts and reserve 39/297 of choices for five and six homes based on Chicago evidence. The subdivision setting scales greenfield opportunities.
3. **Count the additional homes.** Each switch adds the size of the new project less one. Apply the shared adoption schedule once and follow completions of the new building and the displaced house through 2031. The [annual gains](output/simple_annual.csv) can be negative early because larger buildings take longer.

### One price comparison outside Chicago

The [preparation script](prepare_simple.R) uses 2022–24 Illinois ACS owner-occupied homes built since 2010 outside Chicago. The sample includes 561 attached and 4,166 detached one-unit homes. Regress log owner-reported value on attachment, room count, public use microdata area, survey year and construction year using housing weights and categorical controls. Exclude the two-apartment category because reported values could cover the entire building.

Holding room count fixed, the attached-to-detached ratio is 0.838. The six-to-eight-room ratio is 0.792. Together they give **0.664**. Six and eight rooms stand in for 1,500 and 2,000 sq ft. Rooms only approximate floor area. The ratio compares adjusted geometric means. Apply it once because it already includes size and attachment. The ACS groups paired homes with townhouses. Applying this ratio to each home in larger buildings is an assumption.

For a $500,000 house, each smaller home is valued at about $332,150. Two bring in roughly $164,300 more than the house. Reserving 21.8% for soft costs and profit leaves about $128,500. The extra 1,000 sq ft costs $104,000 and the fee is $50,000. The duplex fails this test. The rule for each size n from two to six is

```text
0.782 × house price × (n × ACS ratio − 1)
    > $50,000 × (n − 1) + $104 × (1,500 × n − 2,000)
```

Use 20 equally weighted points from each county's screened 2021–25 new residence sale distribution in approximate 2024 dollars, excluding Chicago. Each represents one twentieth of transactions. Counties with fewer than 20 filings use pooled sales outside Chicago and the seven suburban markets. Illinois category B includes attached homes, so it only approximates detached prices. There is no second compact-home discount.

For the area check, allow one typical compact lot per home. The median among 800–3,000 sq ft lots in the Will, Kane and DuPage sample is 1,631 sq ft. Apply the share of all 9,632 mapped sites large enough for each size across markets outside Chicago. This assumes price and lot fit are independent. It may miss stacked buildings and cannot confirm three-story designs. Test removing this screen separately.

### Reproducing the inputs

[Input fingerprints](output/simple_inputs.csv) cover the aggregate files. To regenerate the price ratio, sale price points and lot shares, run `Rscript prototypes/missing_middle/statewide/prepare_simple.R` with the existing 2022–24 housing ZIPs and 2021–25 sales in `data/raw/new_construction_values_il/` and `data/cache/il_collar/sites.csv`. Normal runs use the shipped aggregates. Only selected fields were examined. The underlying public records, terms and linked documentation were not independently verified. Review terms before publication.

## Detailed alternative

The earlier working case also models new development sites. Relative to that case the simplified calculation excludes about 267 net finished homes from extra sites and adds about 431 through revised planned-site switching. These differences offset one another. Similar totals do not establish that either set of assumptions is correct.

The detailed workflow uses `inputs.R` to reconcile geography and counts, `projects.R` to estimate switches and extra sites, `prices.R` for county transfers and `timing.R` for completion cohorts. The [report](output/detailed.md) includes regional results, the legacy check and sensitivities. The [manifest](output/input_manifest.csv) records input fingerprints.

## How county prices affect switching

Only the detailed version transfers Kane and Will economics to the 17,255 historical one-unit opportunities beyond Chicago and the seven suburban markets.

1. Use county median new residence sale prices. Require 20 filings, pooling thinner counties using the permit-weighted average of qualifying medians within the reporting group. The 21 qualifying counties represent 73.4% of permits among 86 counties with activity.
2. Compare each county price separately with Kane and Will. Assume both the alternative and displaced home revenues change by that ratio r. Hold costs and fees fixed.
3. Let f be $50,000 × (homes − 1) / (1,500 × homes − 2,000). Dividing the profit test by r gives an equivalent construction cost per extra square foot of (cost + f) / r − f.
4. Interpolate feasibility between $79, $104 and $154 per sq ft, holding the nearest endpoint beyond the grid. Weight Kane and Will by permits and apply the local building mix and uptake once. Additional development remains zero outside Chicago and the seven markets.
5. For example, Adams County's median of $254,073 is 57% of Kane's $442,408. At $104 per extra sq ft, with $50 in fees per extra sq ft for a duplex, the implied cost is $218. Using the nearest $154 test may overstate feasibility. Setting feasibility to zero above the grid lowers statewide finished homes from 3,271 to 3,111.

The [county detail](output/county_price_context.csv) repeats each receiving county across two comparison counties and five building sizes. Count each receiving county once when adding permits. The county names and codes were extracted from the existing 2024 Census cartographic boundary archive.

All scenarios are exploratory. Review eligibility, transferability and the [pending app work](../../../docs/APP_PLAN.md) before integrating results.
