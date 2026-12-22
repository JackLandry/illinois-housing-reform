# Illinois development fee reduction

[Five-year results](output/summary.md) · [Evidence and fiscal accounting](../../docs/fee_cut_elasticity_and_implementation.md) · [Participant Handbook Scenario 5](../../project%20rules/Participant%20Handbook.md#the-five-scenarios)

The linear Census permit model estimates **10,639 net additional units permitted** over 2027–2031 and **7,558 finished** by 2031. Halving the assumed $50,000 fee generates 11,656 additional permits and an estimated 1,018 replacement demolitions. The quadratic specification gives **9,274**. The former land-price model gives **6,743** at fixed prices with elasticity 2. Baseline permits use the observed 2021–2025 five-year total (95,947), held constant as the assumed pace for 2027–2031.

**Tested range (since 2026-12-18): 6,100 to 15,700 net permits, 4,300 to 11,000 finished.** It varies how strongly building responds, with the `weak` and `strong` coefficients in `assumptions.yml` ([results and sources](output/summary.md#tested-range)). The responses are estimated from past increases in home prices, when lots tended to cost more too, so they already reflect higher land costs. The range therefore takes no separate landowner discount, and the former land-price model no longer sets the low end.

**Timing (since 2026-12-17).** Builders do not respond in full at once. The pace rises evenly to full over six quarters, reading [Mayer and Somerville (2000)](../../docs/fee_cut_elasticity_and_implementation.md#how-fast-builders-respond): 42% of the full yearly pace in 2027, 96% in 2028, then 100%. That is 88% of the full five-year response. Each year's permits finish after Census Midwest build times (`prototypes/completion_timing/timing_lib.R`), so 81% of single-family and 65% of apartment permits issued over 2027–2031 are finished by 2031. At full pace from day one the model gives 12,117 net permits and 9,000 finished. Slower cases from Caldera and Johansson (2011) give 5,628 and 3,922 finished ([timing cases](output/summary.md#response-timing)). Every row of the sensitivity table includes the ramp. The municipal comparison uses the central ramp; the elasticity comparison uses full pace at fixed prices.

**Reproducing the app.** The default rebuild reads live Chicago teardown records. Use the [reviewed teardown estimates](../../docs/REBUILD.md#reproducing-the-reviewed-fee-estimates) to hold this input fixed when comparing against the app.

## How construction responds

The full $25,000 improves project economics assuming infrastructure and approvals continue. The market response already reflects competition for land. Applying another lot discount could count that constraint twice. The [Census calibration](../supply_elasticity/README.md#independent-construction-counts) converts Baum-Snow and Han’s predicted new-unit responses to construction elasticities using 2000 county stock and 2001–10 Census authorizations. Permits match the policy outcome and cover the same years as the paper. The linear relationship with developed land follows the authors’ construction illustration. Their more flexible quadratic alternative is particularly consequential in the collar counties.

| Area | Linear, main | Quadratic sensitivity |
|---|---:|---:|
| Cook | 0.970 | 0.936 |
| DuPage, Kane, Lake, McHenry and Will | 0.982 | 0.395 |
| Other Illinois | 2.393 | 2.332 |

The same area coefficient applies to both types. The 76 counties without tract predictions borrow the Other Illinois coefficient. Giving them elasticity 2 yields 11,790. The ACS alternative gives 9,704 with the linear specification. See [county coverage and sensitivity results](../supply_elasticity/output/census_check.md). These historical responses to prices do not establish the causal effect of fees.

**Under other building markets.** The response is a percentage of baseline permits, so fewer baseline permits mean fewer extra homes. In a 2009–13 style market the 10,639 net extra permits fall to about 6,700, and in the 2015–19 apartment boom they rise to about 12,700 ([market-environment presets](../market_environment/output/summary.md)).

## Script map, data flow and where each assumption is set

**Live pipeline** (`bash scripts/rebuild.sh fees`, stage `stage_fees`, in this order):

| # | Script | What it does | Writes |
|---|---|---|---|
| 1 | `build_passthrough.R` | Price gap of vacant lots over the same land as yard, per sale | `data/cache/fees_il/` sale gaps; `output/passthrough*` |
| 2 | `build_demolition.R` | Teardowns per extra home, by area and type | `output/demolition_rates.csv` |
| 3 | `build_apartment_sites.R` | Where 2+ unit permits go, by tract (weights) | `data/cache/fees_il/apartment_sites.csv` |
| 4-5 | `../new_construction_values_il/run.R`, `costs.R` | Regional new-home/apartment values and costs | that folder's `output/` |
| 6 | `build_values.R` (sources `build_alt_values.R`, `valuation_lib.R`) | County home and apartment values | `data/cache/fees_il/production_values.csv` and others |
| 7 | `run_fees.R` (uses `fees_lib.R`, `passthrough_lib.R`) | The model: permits, demolition, price feedback, timing, range, sensitivity | `output/summary.md`, `sensitivity.csv`, `fee_range.csv`, `timing_cases.csv`, `by_county.csv`, `land_by_county.csv`, `feasibility.csv` |

**Downloads** (stage `download`, run first): `download_lots.R`, `download_resales.R`, `../new_construction_values_il/download.R`.

**Optional / exploratory** (not in `stage_fees`; none changes the main estimate): `validate_values.R`, `compare_elasticity.R`, `compare_municipal.R` (with `municipal_lib.R`), `build_lihtc.R` (with `lihtc_lib.R`, `subsidized_lib.R`), `../supply_elasticity/*` (independent checks; `check_census.R` re-derives the frozen elasticities), `../fee_proforma/run_proforma.R` (per-unit pro forma cross-check).

**Data flow.** Observed permits (Census BPS) set the baseline's shape by county and type, rescaled to the 5-year baseline. Values (sales, rents) give each county's value per home. `run_fees.R` computes the margin gain = saving / value, applies the frozen elasticity by area to get extra permits, subtracts demolitions, lets the extra supply lower prices (`market_ratio()`), applies the timing ramp, and sums to Illinois.

| Assumption | Kind | Set in |
|---|---|---|
| $50,000 fee, 50% cut | assumed (Challenge) | `../fee_proforma/assumptions.yml` |
| Baseline 95,947 permits (5 years) | observed 2021-25, held flat | `assumptions.yml` `baseline_per_year` |
| Elasticities by area, weak/strong range | estimated elsewhere, frozen | `assumptions.yml` `census_permits` |
| Share of saving reaching builders (1.0) | assumed | `assumptions.yml` `effective_share` |
| Cap rate 5.75%, apartment vacancy/opex | assumed | `assumptions.yml` `cap_rate`; `../tod_il/assumptions.yml` |
| Occupancy .95, NOI share .76, property tax 2.2% | assumed (named constants) | top of `run_fees.R` (the first two are checked against `tod_il`) |
| Demolition window and open-land threshold | assumed | `assumptions.yml` `demolition` |
| Price demand 0.8, completion shares | assumed / estimated | `assumptions.yml` `feedback` |
| Response ramp | assumed from literature | `assumptions.yml` `timing` |
| Sensitivity grids (fees, shares, elasticities, cuts) | assumed | top of `run_fees.R` |

Settings with no documented source (see comments in `assumptions.yml`): demand 0.8, `cap_tests`, `elasticity: 2`, the 2.2% property-tax rate.

## Reproduce the run

Run from the repository root with R, tidyverse (including dplyr 1.1 or newer), yaml, scales, sf, data.table, httr2 and testthat (plus terra and jsonlite for the demolition rates). The tests use small fixtures and the existing for-sale assumptions.

```sh
Rscript -e 'testthat::test_dir("prototypes/fees_il/tests")'
Rscript prototypes/fees_il/download_lots.R
Rscript prototypes/fees_il/build_passthrough.R
Rscript prototypes/fees_il/build_demolition.R   # needs internet, the Census address, block, NLCD land cover and permit files, and about 3 GB of temporary space
Rscript prototypes/fees_il/build_apartment_sites.R   # after the parking model and Chicago projects
Rscript prototypes/new_construction_values_il/download.R   # then run.R and costs.R in the same folder
Rscript prototypes/fees_il/download_resales.R
Rscript prototypes/fees_il/build_values.R                 # includes build_alt_values.R
Rscript prototypes/fees_il/run_fees.R
Rscript prototypes/fees_il/validate_values.R              # optional holdouts and scenario replication
Rscript prototypes/fees_il/compare_elasticity.R           # optional former land-price sensitivity
Rscript prototypes/fees_il/compare_municipal.R            # optional municipality sensitivity, after run_fees.R
```

The pass-through steps also need httr2 and readxl, plus these local inputs.

- FHFA land values and price indexes from `python scripts/download_data.py fhfa fhfa_land`, and the Census ACS file from `acs`.
- `prototypes/parking_il/output/permits_by_place.csv` (permits by town) from [the parking model](../parking_il/README.md) and `prototypes/tod_il/output/chicago_projects_2021_2025.csv` (Chicago projects) from [the transit model](../tod_il/README.md).

The main run uses the following inputs. The six calibrated coefficients are stored in assumptions.yml. To independently reproduce and verify them against the main results, follow the [replication instructions](../supply_elasticity/README.md#reproduce) and run `Rscript prototypes/supply_elasticity/check_census.R` after run_fees.R.

- Annual Census BPS county files from `python scripts/download_data.py bps` in `data/raw/bps/county/co2021a.txt` through `co2025a.txt`.
- `prototypes/cost_gap_il/output/il_tract_cost_gap.csv` from the [cost-gap pipeline](../cost_gap_il/README.md).
- `prototypes/tod_il/output/il_tract_tod_screen.csv` from [the statewide rental screen](../tod_il/README.md). Its upstream steps include [transit frequency](../transit_frequency_il/README.md), `Rscript prototypes/parking_demand/pop_act_coverage.R` and `Rscript prototypes/tod_il/build_tod_screen.R`. The fee model uses all tracts in that file regardless of transit coverage.
- [Fee schedule and margins](../fee_proforma/assumptions.yml), [rental assumptions](../tod_il/assumptions.yml) and [scenario settings](assumptions.yml).

The scripts write `output/summary.md`, `output/passthrough.md` and CSV tables under the output directory. Sale-level records stay in `data/cache/fees_il` and are not published. CSVs are local build products. The model does not write app files.

## County versus municipality comparison for the former land-price model

The [municipal comparison](output/municipal_comparison.md) keeps the 95,947 baseline and each county/type total fixed but calculates the response using local values and pass-through shares, with the central response ramp. It gives **6,993** net additional permits versus **6,743** in the county model, a difference of **250 (3.7%)**. Local home values alone give 6,920; local pass-through alone gives 6,759. Their separate changes do not add exactly to the combined change because values and pass-through vary together. These are sensitivity results, not an uncertainty interval.

The existing town and regional new-house sales medians supply single-family values. Apartment values are **estimated**, not observed at individual building sites: each municipality's permits are spread across tracts using the parking model's recent address-growth method, then weighted by tract rent-derived values. Both types' local values are calibrated to preserve each county/type mean, and pass-through shares already average to the county inputs. The Census municipality's assigned county may not match every building's county. The comparison retains county demolition rates, the same statutory fee and elasticity, and the original 98-county coverage.

These runs read `land_by_county.csv`. The main model writes `by_county.csv` separately. The municipal comparison uses the central ramp; the elasticity comparison uses the same ramp at fixed prices. A 3.7% local-geography change is smaller than the differences from major fee-model assumptions, and the comparison does not establish that the finer apartment values predict a fee reform more accurately. Chicago remains one municipality for its values. Both methods inherit weaknesses in the lot-gap measure and can miss future building where historical permits were zero.

## Illinois LIHTC developments (subsidized baseline check)

To inspect how much of the 2+ unit baseline reflects subsidized tax-credit construction rather than unsubsidized market-rate projects, run:

```sh
python scripts/download_data.py lihtc_il
Rscript prototypes/fees_il/build_lihtc.R
```

This creates standardized project tables in `data/il_lihtc_ihda.csv` (1,387 IHDA 4% and 9% awards, 1985–2026) and `data/il_lihtc_hud.csv` (1,445 HUD Illinois records through 2020 placed in service, including Chicago DOH `ILB*` properties), plus a regional and county comparison in [output/lihtc_summary.md](output/lihtc_summary.md).

## From county permits to statewide additions

1. Sum authorized dwelling units in the 1-unit, 2-unit, 3–4-unit and 5+ columns. Group the latter three together. The five-year mix smooths lumpy permits. The 95,947 observed permits in 2021–2025 also set the projected five-year baseline. BPS includes 98 counties. Edwards, Gallatin, Hamilton and Scott are absent. Their shares are unknown. Cells with zero observed construction cannot generate entry.
2. For the earlier neighborhood comparison and budget screen use the cost-gap model’s implied standardized new-home value (`R × mppc_std`), weighted within counties by single-family stock. This keeps the FHFA and ACS fallback tiers consistent with the for-sale budget. The values are proxies for potential new construction.
3. Treat 2+ units as rentals. The main estimate uses adjusted contract rents at permit locations as described below. The older neighborhood comparison and budget screen use tract gross rents, regional premiums and local tax estimates.
4. The 5.75% capitalization rate is a statewide proxy from [Northmarq’s 2024 Chicago multifamily report](https://www.northmarq.com/sites/default/files/docs/NMMarketInsights_2024Q4_Chicago.pdf) (highlights and investment sales section read). It covers sales of existing properties as well as any new ones. Test 5% and 7%. The distinct 6.5% required yield on development cost is used only in the budget check. Rent and value estimates are in approximately 2024 dollars. Interpret the challenge cut in the same dollars.
5. Use the updated values below. Multiply baseline units by `(price ratio + 25000 / value)^regional elasticity − 1`. Solve the statewide price ratio jointly with replacements and completion timing as described below. Multiply by each year's share of the full pace (the ramp above). Holding prices fixed gives 10,831 net permits. Using building cost in place of market value gives 8,497. The model assumes the incentive applies throughout 2027–2031.
6. Subtract existing homes torn down for the extra permits, at a rate that differs by area and building type ([rates](output/demolition_rates.csv), built by `build_demolition.R`): **rate = Chicago teardown rate × (1 − share of new homes on open land)**.
   - *Chicago rate (estimated from permits).* Homes removed by demolition permits matched to a new building by address or parcel number, up to 3 years before the new permit: 26.1% for 1–4 unit buildings, 0.7% for 5+. Demolition permits go back to 2006 but record homes removed only from 2024, so older ones are given the recent average. Demolitions with no matched building (about two-thirds of removed homes, many of them emergency demolitions) are left out, on the view that they would happen without the reform.
   - *Open land (estimated from maps).* The share of Census addresses added 2020–2024 with newly developed land (NLCD 2014–2024) in their block, at 1,000 m² per home: single-family (blocks adding 20 or fewer) 2% in Cook, 28% in the collar counties, 46% elsewhere. No parcels are used.
   - *Applied rates.* Single-family: 25.7% Cook, 18.9% collar, 14.1% elsewhere. 2+ units: 3.7%, 2.5%, 4.5%, mixing 2–4 and 5+ rates by each area's permits. Statewide, 8.4% of extra permits.
   - *Weaknesses.* Applying Chicago's rate to developed land elsewhere is an assumption with no test, and is the largest one here. Land graded before 2014 counts as developed. Address counts include list corrections, map cells are 30 m, and the two cover different years.
   - *Sensitivity.* See [the summary](output/summary.md) for how the result changes with each demolition choice.

   The result measures permitted units net of projected site demolitions. It omits unrelated removals, conversions and completion timing.

## Where home values come from

[Validation and alternatives](value_validation.md) · [Input builder](build_values.R)

**Houses.** Use 2021–25 Illinois transfers in December 2024 dollars. Regress individual new-sale prices on the town’s median resale price and indicators for Chicago, suburban Cook, the five collar counties and other Illinois. Blend the fitted price with the town’s observed new-home median. With n new sales, the median receives weight n/(n+10). Thus no sales means prediction alone and ten means equal weights. Ten is an assumption. Use regional resale medians below ten local resales. The screen drops prices below $50,000 and identifiable Cook condos. Elsewhere the filings can include condos. Average across towns within each county using single-family permits.

**Apartments.** In the 2022–24 ACS, compare survey-weighted mean monthly contract rent for units built since 2020 against the average older rent in those same areas, weighted to the locations of recent rentals. The statewide ratio is 1.408816. Apply it to each Public Use Microdata Area’s older mean rent, using the region below ten older records. Assign permit tracts by interior point and average rents within county by estimated apartment permits. Chicago sites come from project records. Elsewhere the parking model distributes municipal permits using address growth. Convert monthly rent to value with `rent × 12 × 0.95 × 0.76 / (0.0575 + 0.022)` for occupancy, operating costs, capitalization and property tax.

| Values used | Net extra permits |
|---|---:|
| Previous town sales and regional rents | 9,778 |
| Change houses only | 10,497 |
| Change apartments only | 10,061 |
| Both changes, main estimate | 10,639 |

The budget check uses separate neighborhood estimates. It does not screen projects out of the permit response.

## Pass-through by area

**Former land-price sensitivity only.** [Shares by area](output/passthrough.md) · [Overlap with elasticity](output/elasticity_comparison.md)

**The idea.** Where zoning allows few more homes, builders already compete for the few buildable lots. If fees fall, they can bid the saving into land prices, and no homes are added. Following [Gyourko and Krimmel (2021)](https://www.nber.org/papers/w28993), compare what a builder pays for a lot with what a homeowner pays for the same land as extra yard. A large gap suggests limits on building.

1. **Lot price (observed).** [Illinois transfer records](https://data.illinois.gov/d/it54-y4c6) of single vacant parcels sold for a residence in 2021–25. Drop new construction, major remodeling, split parcels, related parties, partial interests, distressed and auction sales, purchases by neighbors, prices of $1,000 or less, lots outside 2,000 square feet to 2 acres, and lots priced at or above a typical local house. 4,909 sales remain.
2. **Value as extra yard (estimated).** `slope × house value × (lot ÷ typical lot)^curve`. FHFA publishes both coefficients by county: the slope is the percent rise in house price for a 1% larger lot (0.12 in DuPage), and the curve does the same for land value. House values are FHFA's 2022 ZIP code averages, or the Census median where FHFA has none, moved to the sale year with FHFA price indexes.
3. **Normal lot costs (calibrated).** Vacant lots often already have streets and utilities. Subtract the median gap outside the nine-county Chicago area, about $8,000. This assumes zoning adds nothing to the typical lot there.
4. **Share (assumed).** All of the saving counts at a gap of $0 or less, none at a gap as large as the fee cut, with a straight line between.
5. **Average.** Average the shares of individual sales, never the median, because shares cluster at 0% and 100%. Use a town's own average with 5 or more sales, then the county's with 30 or more, then the region's. Weight towns by permitted homes, separately for houses and apartments. Chicago reports permits as one town, so group its ZIP codes into thirds by house value and weight them by where projects were permitted.

**Example.** A $70,000 lot sits near $400,000 houses in DuPage. Its value as yard is 0.12 × $400,000 = $48,000. Less $8,000 of normal lot costs, the gap is $14,000. The share is 1 − 14,000 ÷ 25,000 = 44%, so $11,000 of the saving counts.

**Weaknesses, largest first.**

- **Apartments borrow shares measured on lots for houses.** Giving apartments the full saving raises the result to 13,251.
- **Chicago rests on few sales.** About 90% of its permitted apartments are in higher-priced ZIP codes, where the share comes from 62 sales.
- **The elasticity may already reflect tight zoning.** Raising the elasticity to match full-saving gross permits by construction keeps the total close to the full-saving benchmark (16,097) and mostly moves homes between places. The summary reports the statewide total.
- **Normal lot costs are uncertain.** $0 gives 6,526 and $25,000 gives 9,848.
- **Our gaps 15–30 miles from downtown Chicago are about 2.5 times the published ones.** Likely reasons are land price growth since 2013–18 and that many of our lots are finished single lots in built-up suburbs, while the paper includes larger undeveloped tracts. Shrinking ours to match moves the former model to 7,960.
- **Weak demand also produces small gaps.** Permit weighting limits this, because places with few permits count for little.
- **Data.** Lot sizes are typed by hand and filings are unverified. FHFA values stop in 2022.

## Three checks

**Budgets.** For houses the saving needed to break even equals the gap between the cost-gap threshold and the implied price, times one minus the soft-cost and profit shares. The test checks equivalence to [the existing for-sale pro forma](../fee_proforma/proforma_lib.R). The $50,000 fee is already in the original threshold.

For apartments, replace the transit screen’s $5,000 fee with $50,000 and adjust the initial soft cost allowance. Then hold non-fee costs fixed. The saving needed is the cost less the amount rent can support at the required yield plus local tax rate. Use the screen’s preferred walk-up or podium with no added parking allowance. This is a rough proxy for smaller buildings and condominiums.

Spread the baseline and extra permits across tracts using existing single-family stock and estimated apartment permit locations. Count how many fall in budgets that already clear the threshold, newly clear it or remain below it. These allocations are hypothetical. They cannot identify the sites of actual projects or demonstrate that individual permits were infeasible. At local estimated rents the screen misses nearly as much baseline building as incremental building. Test rents 25% and 50% higher for *both* valuation and feasibility. Comparing actual new-build rents and site budgets with these projections is the priority for validation.

**Receipts.** At issuance all baseline and additional permits pay the applicable statutory fee. Subtract reduced-rate receipts on induced permits from the discount on baseline units. Report the loss per extra permit and per net addition. A negative loss means receipts rise. A zero denominator gives an undefined ratio. These amounts exclude future taxes and spending.

**Price feedback.** The main and quadratic models equate demand growth, `5,571,820 × (price ratio^−0.8 − 1)`, to the sum of net permits times the share finished by 2031 under the ramp: 81% for single-family homes and 65% for apartments ([build times](../completion_timing/output/summary.md); 83% and 69% at full pace from day one). This assumes replacement losses follow the same timing. The July 2026 address count approximates the stock. One statewide price change cannot capture local price differences or cross-border moves. The main run gives a 0.169% price decline and 7,558 net additions by 2031.
