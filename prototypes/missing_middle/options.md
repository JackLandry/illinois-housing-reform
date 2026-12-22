# More homes per project and more projects

The [duplex analysis](suburban.md) measures one route to additional homes. This extension allows two through six homes on planned sites and estimates a separate change in how often sites develop. It covers 32,337 baseline one-unit permits in suburban Cook, DuPage, Kane, Will, Lake, McHenry and Kendall. These scenarios replace the duplex-only results for comparison. Do not add them to TOD, whose rates already include changes in site activity.

## Five-year additional net permits

| Fraction of Chicago frequency difference assumed | Planned sites | Additional sites, net homes | Total | Finished by year five |
|---|---:|---:|---:|---:|
| None | 3,532–8,195 | 0 | 3,532–8,195 | 1,702–3,948 |
| 10% | 3,532–8,195 | 885–886 | 4,418–9,079 | 2,128–4,374 |
| 25% | 3,532–8,195 | 2,212–2,215 | 5,746–10,406 | 2,769–5,014 |

The two endpoints differ in whether unmatched standard lots get no switching or the matched rate. They are scenarios, not confidence intervals. At 10% transfer, lowering smaller-home prices by 10% cuts the total to 2,814–5,434. Neither suburban switching nor the frequency transfer has been measured.

## How many sites develop?

Compare the share of Chicago lots with any by-right permit during 2021–25 in RT districts allowing multiple homes and RS districts with calculated capacity of one. Include inactive lots, compare within tracts and prior use, and control for lot size. The [frequency estimates](frequency_estimates.csv) include a check counting all approval routes. The ratios are associations. Builders and zoning may both favor high-demand locations.

* Prior detached homes show 60% more active sites (95% interval 12% to 127%). Counting all approvals gives 48%.
* Vacant sites show 48% more activity (interval from 5% less to 130% more). The data are consistent with no change.

For each county multiply baseline residential and infill opportunities by the respective percentage increase and an independently chosen transfer fraction. For example, 10% transfer means approximately 6% more replacements and 4.8% more infill projects at full pace. Apply the existing TOD timing once. That adds about 125 replacement sites and 186 vacant infill sites within five years. Subtract one displaced home per additional replacement. Greenfield and unresolved sites participate in planned-site switching only. Chicago's comparisons offer little evidence for newly activated subdivisions. One-unit permits approximate baseline sites. Prior residential use does not establish a teardown.

## What size do builders choose?

For the table use the [Chicago size distribution](frequency_mix.csv) among 297 by-right RT lots with two through six homes permitted during the window. Counts are aggregated per original lot. In this scenario each builder considers one alternative drawn from that mix. Test each size against a single house and weight profitable, physically screened alternatives by their observed frequency. Half of feasible alternatives proceed, as in the previous exercise. Newly activated sites take the county's average switching project size, with a separate two-unit sensitivity. Do not multiply new activity by uptake again.

Use the [same price comparisons, fees, return allowance, county proxies and timing](suburban.md). Assume a 2,000 sq ft house versus 1,500 sq ft per alternative home. At $104 per extra square foot this reproduces the duplex test. Each subsequent home costs another $156,000 plus $50,000 in fees. The separate-lot screen requires the parcel to fit one local median compact lot per home. The stacked alternative tests only whether floor area fits within three full floors. Neither establishes buildability. Prices come from compact sales, with no observed size-specific prices, extra common space costs, absorption or rents.

The best-margin alternative lets each builder consider every size and choose the highest return. It strongly favors the largest feasible building because each subsequent unit has the same price and marginal cost. For example, 1,326 of 3,486 matched lots select six units at unchanged prices on separate lots. Treat that as a stress test.

## Reproduce

After the permit anchor and suburban builds, run these commands from the repository root.

```sh
Rscript prototypes/missing_middle/frequency.R
.venv/bin/python prototypes/missing_middle/suburban_options.py
```

[Project choices](suburban_choices.csv) report expected counts before uptake among matched sites. [Combined scenarios](suburban_options.csv) report cumulative five-year net permits and finished homes. Filter to Chicago mix, separate lots, cost 104, discount 0, cap 6 and same mix for the table. [Frequency-only scenarios](frequency_cases.csv) retain the earlier rounded 5% suburban substitution assumption for comparison. The scripts check the prior Chicago frequency estimate, site totals, demolition accounting and every corresponding duplex-only result.
