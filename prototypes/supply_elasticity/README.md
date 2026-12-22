# How much building follows a $25,000 fee cut?

[Simulation tables](output/fee_comparison.md) · [Calculation](compare_fees.R) · [Existing Illinois fee model](../fees_il/README.md)

*Timing note (2026-12-17): the comparisons in this folder assume builders respond at full pace from day one. The [main fee estimate](../fees_il/output/summary.md) now adds a response ramp ([timing](../../docs/fee_cut_elasticity_and_implementation.md#how-fast-builders-respond)), which gives 10,781 net permits instead of 12,277. Every figure below is at full pace; multiply by about 0.88 for the ramped equivalent.*

The main fee estimate uses Model A with the **linear Census permit** conversion and price feedback (12,277 at full pace). The quadratic Census alternative gives 10,709 and the former land-price approach gives 7,811. The simulation tables above explore alternative historical construction data. Model B is a stock sensitivity only.

Both models assume the $50,000 fee falls by half, infrastructure and approvals are maintained, and each dollar saved initially improves the project like another dollar of sale proceeds. The market response already allows for land competition. Neither run layers on the lot discount. The paper simulates a financing incentive under Opportunity Zones. It provides precedent for modeling a cost shock this way, but supplies no causal estimate of Illinois fees.

See the [Chicago supply and demand literature, county reconstruction and sensitivity tests](county_svar.md) for external checks on the main elasticities.

## Independent construction counts

The [Census comparison](output/census_check.md) tests the conversion denominator using two Census sources. The main fee calculation uses the Building Permits Survey. It covers the same 2001–10 years and counts the model's outcome. It gives **12,277** additional net permits with the linear specification and **10,709** with the quadratic, including price feedback. The ACS gives **9,704** and **8,331**. The authors’ predicted response coefficients are held fixed, so these tests cannot validate the causal effect of a fee cut.

**Why change the denominator?** Sangamon and Vermilion counties report zero builds in the historical property file, yet Census reports 7,275 and 476 permitted units. In Kankakee the corresponding counts are four and 4,469. The original screen already excludes many such observations. Replacing the counts can change both the construction rate and which places contribute to it.

* **ACS all** uses the authors’ 2008–12 ACS estimates mapped to the same 2,421 Census 2000 tracts. Their prepare_data_hs.do adds owner and renter occupied homes built in 2000–09 (qy3e004 and qy3e014). The script verifies that sum against new_acs_0010. Sum the tract coefficient times 2000 occupied units and divide by the sum of these ACS counts within each area, splitting overlapping regions by wgt. The ACS is independent of the assessor counts but comes from the same replication archive. It measures occupied survivors, has sampling error, and includes 2000 instead of 2010. Those years span very different construction markets. **ACS screened** repeats this on the original screened tracts. Adding back the excluded tracts changes the linear result by only 177 permits. Changing the stock and flow measures on the same screen accounts for most of the difference.
* **Permits** sums authorized dwelling units in all building sizes from the [Census county files](https://www2.census.gov/econ/bps/County/) for all ten years in each of the 26 represented counties. Weight predicted coefficients by occupied units within county. Multiply each county mean by its [2000 housing unit base](https://www2.census.gov/programs-surveys/popest/datasets/2000-2010/intercensal/housing/hu-est00int-tot.csv), then divide the area sum by area permits. This matches whole-county stocks and flows but assumes represented tracts describe the county. Permits can lapse and some construction requires no permit. The coverage check drops Christian and Jo Daviess, where represented occupied units fall below 80% of total county stock. This heuristic also reflects vacancy. The linear result falls by 249 units.
* **Uncovered counties.** Substituting 2 for the Other Illinois elasticity in all 76 uncovered counties changes the linear permit result from 12,277 to 11,790 and the ACS result from 9,704 to 9,852. Most of the source difference persists. The area called Other Illinois includes some Chicago metro counties beyond the collars.

Run `Rscript prototypes/supply_elasticity/check_census.R` after obtaining the original inputs below and the county files via `python scripts/download_data.py bps`. The script reruns both original models, downloads the Census county base if absent, and regenerates the comparison with county counts and three local CSVs. Only Model A uses a construction denominator. Model B is unchanged.

## What was replicated

I reviewed the data, conversion and policy sections of the [September 2023 paper](https://drive.google.com/file/d/1L4iUwSdUjqy1VMsvalJ6SgAWeYDkVwU2/view?usp=sharing), the full four-page estimate guide and relevant parts of the authors’ [replication extract](https://drive.google.com/file/d/1esFLfT3Sr0LIvvkhF9AJ09RW5sn_8IDT/view?usp=sharing), including prepare_data_hs.do, step5b_decompositions.do and its log, and step7_oz.do. The complete [Dataverse archive](https://doi.org/10.7910/DVN/LFGAAW) was inventoried only. This exercise reproduces the conversion and adapts the policy framework. It does not reestimate the regressions or reproduce the welfare tables.

In step 5b the tract flow elasticity equals gamma01a_newunits_FMM (linear) or gamma01b_newunits_FMM (quadratic) times units_2000 divided by new_0010, the 2001–10 construction count. Merge on region_all and ctracts2000. Weight by wgt to split tracts in multiple regions. The script checks the authors’ national weighted medians against their log.

| Sample | Linear | Quadratic |
|---|---:|---:|
| All usable ratios | 1.9447 | 1.1176 |
| At least five new units and 5,000 square feet of new construction | 1.7905 | 1.0618 |

The paper’s 1.9 is the first linear median. For Illinois, pool the screened tract ratios using historical new construction weights within Cook, the five collar counties and the remainder. This equals summed predicted additional units per log price change divided by actual historical new units. Retain signed tract coefficients when pooling. These group elasticities differ from tract medians and replace the [earlier statewide-denominator shortcut](output/summary.md) for this analysis.

The screen retains 1,678 of 2,421 distinct Illinois tracts. Zero reported construction can reflect incomplete records. The alternative positive-flow run includes small flows. Restricting further to primary_sample, the authors’ actual estimation sample, leaves only 69 screened tracts outside Cook and the collar counties. The linear elasticity there drops from 2.40 to 1.24. That change drives much of the statewide uncertainty. The authors caution that metro differences are less precisely identified than within-metro variation.

## How the models differ

**A. Permit response.** Use the existing 97,250-unit baseline and county/type values. For each cell, multiply baseline permits by (p + 25000/value)^elasticity minus one. The price ratio p is 1 at fixed prices. The same area elasticity applies to both types. Subtract projected replacements and apply 84% completion for houses and 60% for apartments to net permits as a proxy for five-year stock gains. This assumes replacement losses follow the same timing. Solve for one statewide p that equates these gains to 5,571,820 current addresses times (p^−0.8 − 1). The demand slope follows the paper for comparison. Unit demand tests use −1. Normalized scenarios rescale the permit-weighted elasticity to 2. Half pooling averages that rescaled elasticity with 2. Neither calibration is estimated.

**B. Stock response.** Use the authors’ 2011 linear total-unit coefficients, floored at zero as in step 7, with 2001 quadratic as a sensitivity. Within each county, average log(1 + 25000/value) over its permit mix to obtain s. Use the area mix in eight counties without positive baseline permits. For tract elasticity g and demand magnitude d = 0.8, local log price change is −gs/(g+d), or zero in the fixed-price case. Stock grows by exp(g × (s + log price change)) − 1. Weight tract predictions by historical occupied units times wgt within each county and scale to the county's 2026 address count. This avoids treating 2000 boundaries as current tracts. It assumes that the old spatial mix still applies. No separate demolition or completion adjustment applies to this net stock outcome.

The natural stock horizon is a decade. Applying half the response by year five is an assumption. At 25% the local linear case still gives about 20,600 units. Stock and permit results can be compared only after choosing a timing convention, and the local and statewide price mechanisms differ. Fixed prices remove that latter difference.

**Coverage.** The 26 Illinois counties with any tract predictions account for 88,973 baseline permits and 4,709,827 addresses. Coverage within counties may be partial. All 76 uncovered counties borrow the other Illinois group elasticity in A and its historical tract mix in B. The covered columns show contributions within statewide runs. Even there, the linear stock model gives 31,058 added homes versus 6,317 in the screened flow model with feedback. Rural extrapolation alone cannot explain the gap.

## Why the stock model runs high

The last table isolates two differences holding the screened sample, 2001 linear specification, current stock, county incentives and fixed prices constant. Multiply the sum of county addresses times log incentives by half the area's historical stock-weighted coefficient. Switching from all stock changes to new construction reduces this first-order calculation from 65,516 to 40,372. A fee on new units need not stimulate conversions or prevent losses like a broad increase in home prices would.

Next multiply the construction response by the ratio of twice current baseline permits per address to historical decade construction per initial unit. This brings the estimate to 11,066 gross units. Historical screened tracts built much faster, especially outside Cook. Historical construction and contemporary permits cover different places and stages of development. This diagnostic illustrates the scale difference, without attributing it all to a slowdown. It does not exactly reproduce either simulation because it also simplifies the geography and nonlinear response. The stock model is a stress test, with no basis for averaging its result into the permit estimate.

## Reproduce

From the repository root, install tidyverse, haven and yaml. Put gammas_hat_all.dta from analyze_replication/datasets and hs_data_analyze.dta from data_construct/combined in data/raw/baum_snow_han/ using the linked replication extract (archive SHA-256 7becf32661e1cf69a4427aee851054914d45ca642f9e76efb363761a6b69cd0f). The September 2023 [estimates download](https://sites.google.com/site/baumsnow/research) also contains the gamma file. Raw data stay local. Generate the fee model by_county.csv and cost gap il_tract_cost_gap.csv first. Run:

    Rscript prototypes/supply_elasticity/compare_fees.R

The script regenerates the Markdown tables and local CSVs for area rates, scenario totals, area contributions and the fixed-price diagnostic. It checks four author medians, tract weights, baseline totals, market clearing, the full-saving benchmark and aggregate coverage.
