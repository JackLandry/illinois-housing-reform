# Parking requirement reduction ([Participant Handbook](../../project%20rules/Participant%20Handbook.md#the-five-scenarios) Scenario 4)

**Question.** Under the [Participant Handbook](../../project%20rules/Participant%20Handbook.md) Scenario 4 (statewide 2027–2031 horizon relative to current-law baseline), if Illinois ended minimum parking requirements for new homes everywhere, how many more homes would be permitted?

**New to this model? Start with [the parking model, explained from scratch](../../docs/parking_model_explained.md).** It covers the background, every step, a worked example and the weaknesses.

| Starting point | Homes permitted, 2027–2031 | Range | Finished by 2031 |
|---|---:|---:|---:|
| **Current law** (the scenario): end minimums where state law has not | 49 | 13 to 162 | 31 |
| **Removed minimums counted too:** the reform includes the minimums already removed | 335 | 252 to 564 | 198 |

The range (since 2026-12-18) moves two assumptions together: how much parking builders drop (sharper or gentler curve) and how strongly building responds (weak or strong regional fee response). Also changing how often parking limits the number of homes gives 9 to 173 under current law.

**Timing (since 2026-12-17).** Builders do not respond in full at once. The model has two channels. Cheaper buildings (the cost channel) respond like the fee cut: the pace rises evenly to full over six quarters (42%, 96%, then 100% of the full yearly pace; [Mayer and Somerville 2000](../../docs/fee_cut_elasticity_and_implementation.md#how-fast-builders-respond)). More homes on a lot (the density channel) respond like a zoning change near transit (3%, 35%, 50%, 84%, 100%; [transit timing](../../docs/transit_response_timing.md)). Each year's permits finish after Census Midwest build times (`prototypes/completion_timing/timing_lib.R`). The [sensitivity table](output/sensitivity.csv) is ramped.

**Statewide price feedback.** As in the fee model, we use the Illinois address count and demand elasticity of −0.8. We solve for the price at which extra demand equals net homes finished by 2031. Lower rents reduce apartment construction statewide, including outside the reform area. We hold the gain from extra lot capacity fixed and assume no response for houses. Under current law, rents fall about 0.001% relative to baseline. Net permits fall from 49.71 to 49.38 and finished homes from 31.71 to 31.49.

## Parking before reform

The rental sample anchors the estimate for all multi-unit permits, including condos. Renter households include some detached homes, so the match is imperfect. For eligible apartments, multiply ACS renter vehicles per household by **1.25**. The historical output column `required` now holds estimated baseline spaces per unit. Towns' parking rules do not set this figure. A zero rule marks a local repeal (Champaign), which removes the town from the reform; positive rules have no effect. The existing state-law mask scales affected permits.

To reproduce the calibration run `Rscript prototypes/parking_il/density_proxy.R` after the main model and CMAP download. In `output/cmap_vehicle_calibration.csv`, 15 non-senior suburban rental components with positive parking counts outside the state-law footprint (20+ units, 2015–25 starts) report 4,404 spaces for 2,752 homes. Dividing spaces by the sum of units times tract renter vehicles per household gives 4,404 / 3,513 = 1.254. Only nine records were completed (multiplier 1.16). The correlation across the 15 records is −0.04, so this calibrates the aggregate level and leaves local variation uncertain.

| Baseline | Additional permits | Finished |
|---|---:|---:|
| 1.0 per renter vehicle | 39.8 | 25.3 |
| 1.25 per renter vehicle | 49.4 | 31.5 |
| 1.5 per renter vehicle | 58.9 | 37.6 |
| 1.60 per apartment | 53.1 | 33.8 |

## The switch for already-removed minimums

`include_removed_minimums` at the top of `assumptions.yml` chooses the starting point. Change it and rerun `run_parking.R`.

| Setting | Starting point | Result |
|---|---|---:|
| `false` (default) | Today's rules. This is the scenario. | 49 |
| `true` | State law gone and the local repeals restored | 335 |

- **What `true` restores.** State-law areas and local repeals such as Champaign. Partial cuts in Moline and Elmhurst leave those places eligible under both settings. The app's alternative restores only state-law areas.
- **Which outputs follow the switch.** `il_tract_parking.csv`, `by_type.csv`, `by_area.csv`, `by_place.csv` and `sensitivity.csv`. `removed_minimums.csv` and `removed_minimums_sensitivity.csv` always show both settings and the difference, so the effect of the removals can be read without changing anything. Both also give the state law alone (`state_law_only`, 266), which is what `no_state_law_sensitivity.csv` still holds for the app's test. `no_state_law.csv` is gone.
- **App starting point.** Its starting-point control still restores the state law only (266).

## The existing state law

The state-law-only counterfactual adds about 216 permits and 125 finished homes relative to current law.

The Challenge defines the baseline as the current regulatory environment, so the existing law is not a gain from a new reform. But the 2021-2025 permits used as the baseline predate it, so its effect would otherwise appear nowhere. It is shown beside the scenario (`output/existing_law.csv`), not added to it. Only the second row above, the switch set to `true`, combines the two.

Most of the uncertainty in the existing-law line is Chicago. Before the state law, the city already allowed an automatic cut to half near transit, widened that in 2022, and ended most minimums near CTA rail in 2025 ([rules by period](../../docs/chicago_transit_parking_rebuild.md#what-the-rules-were)). With an old Chicago apartment minimum of 0.5 spaces per unit, the estimate is sensitive to the prior rule. Some of the Chicago effect therefore belongs to the city's reforms, not the state law. Many Chicago projects are also rezoned, and those barely changed their parking, so 1.0 is an upper case. In this line Chicago buildings with 2+ homes use what its own projects near rail built (0.86 spaces per renter vehicle, rising with cars per adult); houses, and everywhere else, use the curve below.

The law bars minimums within 1/2 mile of a rail station, qualifying ferry terminal, or crossing of frequent bus corridors, and within 1/8 mile of a frequent bus corridor. Sections 5-5 and 5-10 of the [compiled statute](https://www.ilga.gov/legislation/ILCS/details?ActID=4651) were read directly, but not the full legislation. The [mapped footprint](../parking_demand/README.md#people-over-parking-act-coverage-rebuilt-from-gtfs-2026-11-13) excludes ferry terminals and otherwise approximates those definitions; it does not establish legal eligibility.

## How it works

1. **Scope.** All new homes outside the area the state law covers: an estimated 63,900 of the 95,900 permitted in 2021-2025. Each municipality's permits are spread over its own block groups by address growth from 2020 to 2026, scaled by the size of homes built there since 2000 (`build_new_homes.R`). This was the best of six methods against real permits (`test_placement.R`). Adding ACS characteristics (income, vacancy and others) did not place apartments better (`test_placement_acs.R`, [details](../../docs/parking_model_explained.md#could-census-characteristics-do-better-tested-2026-12-16)). Those five years stand in for the next five.
2. **Single-family homes keep their parking.** Their builders are assumed to build the same garage and driveway with or without a rule (`parking_responds: 0`). This is an assumption. A Census check is consistent with it: in 2025, about 97% of new single-family homes sold in the Midwest had a garage for two or more cars ([Survey of Construction](https://www.census.gov/construction/chars/xls/soldparking_cust.xls)). It does not show what builders would do without a rule.
3. **Parking before.** Use the ACS baseline above. Houses keep two spaces.
4. **Parking after.** Parking falls by a percentage of baseline parking, set by the share of the tract's commuters who do not drive to work (ACS 2020-2024, remote workers left out). The curve is S-shaped: little change where nearly everyone drives, a large cut where many do not.

   | Commuters who do not drive | Cut in parking |
   |---:|---:|
   | 5% | 2% |
   | 10% | 5% |
   | 15% | 11% |
   | 20% | 19% |
   | 25% | 27% |
   | 30% | 31% |
   | 40% or more | 34-35% |

   - *Where it comes from:* seven cities in [Sohoni & Lee 2025](https://doi.org/10.1177/0739456X251343047), Table 3, listed in `reform_cities.csv`. Each city's cut is a difference-in-differences: the change in parking (as % of the old minimum) where minimums ended, less the change in the paper's comparison area, divided by the starting level. Buffalo and Hartford have no comparison area. The cuts are Grand Rapids -8%, Hartford 6%, Buffalo 14%, Cincinnati 23%, Somerville 25%, Honolulu 47% and Champaign 49%. The earlier method ignored the comparison areas and gave 150 homes at the time and gives 56 now.
   - *Left out:* Washington, where the old minimum was too low to matter, and San Francisco, where parking was already far below the minimum.
   - *Why remote workers are left out:* they often own cars, and their number jumped after 2020. The paper counts them as not driving, so they are removed from the cities too, using each city's 2017-2021 remote share.
5. **Cost saving.** For 2+ units, a space costs the cheaper of a surface space ($8,000) plus its land, or a garage space ($35,000), each plus soft costs. Half the saving is lost, because dropped spaces were worth something to residents: between nothing and their full cost, since builders drop only spaces worth less than they cost. Costs come from [`tod_il`](../tod_il/README.md) and [`cost_gap_il`](../cost_gap_il/README.md). We capitalize local tract rents using the occupancy, expenses, cap rate and tax assumptions from the fee model. The fee model uses county rents.
6. **More homes, two ways.**
   - *Cheaper to build:* use the [fee model](../../docs/fee_cut_elasticity_and_implementation.md) formula `(price ratio + net saving / apartment value)^elasticity − 1`. A net saving of 1% of value raises permits by about 0.97% in Cook, 0.98% in the five collar counties and 2.39% elsewhere before price feedback. Replacement demolitions are subtracted: 24% for 1-4 unit buildings and 0.6% for larger ones, both from Chicago.
   - *More room on the lot:* each dropped space frees 330 sq ft for more homes, in the half of 2+ unit projects where parking is assumed to limit the unit count, and only in tracts with at least 2,000 households per square mile (`density_gain_min_hh_per_sqmi`, a judgment). In Chicago and Seattle about a third of projects built only the required parking, and over two-thirds where Seattle required one space.

Chicago's parking counts inform only the existing-law line and the "half" in step 6. It does not show that parking reform raised the number of homes built.

## What moves the result

### Household-vehicle gap, 5+ buildings only (explored December 20, 2026)

The separate [vehicle-gap exploration](output/vehicle_gap_summary.md) uses ACS
B25046 aggregate vehicles divided by B25003 occupied households at the tract
level, with explicit county fallbacks. Only buildings with 5+ homes in tracts
with <=10% non-driver commute share can receive a larger cut. Buildings with
2-4 homes retain the existing curve, and single-family homes remain excluded.

The test asks what happens if, in car-dependent places, some builders provide only as many spaces as residents own
vehicles, plus a cushion. Parking before reform is already 1.25 spaces per renter vehicle, so **a renter-based
target with a 25% cushion or more adds nothing**: the result stays at 49 permits and 31 finished homes. Gains appear
only if builders would go lower than that. All results assume 34% to 77% of builders are constrained by the minimum;
neither share is measured for Illinois suburbs.

| Target after reform | Net permits | Net finished |
|---|---:|---:|
| Renter vehicles, no cushion | 121–211 | 77–135 |
| Renter vehicles + 10% | 89–139 | 57–89 |
| Renter vehicles + 25% or 50% | 49 | 31 |
| All-household vehicles, no cushion | 63–81 | 41–52 |
| All-household vehicles + 25% | 51–53 | 33–34 |

These are sensitivities, not confidence intervals or a new headline. Rerun on December 21, 2026; the December 20 run
started from the earlier rule-based parking, which is why it showed larger gains.

The calculation preserves native tract economics, minimums still in force,
transit exemptions, land prices, demolition, response timing and shared
statewide price feedback. It uses separate constrained/unconstrained cohorts
and never adds the vehicle-gap cut to the existing curve cut. The current-law
reconstruction must reproduce the saved central result before outputs are
written. No existing parking or app outputs are overwritten.

Neither vehicle mean isolates new large apartments: all households include
detached homeowners, and renters include older buildings, rented houses,
students and seniors. The ACS numeric extracts and repository descriptions
were inspected, not the full ACS methodology/questionnaire or original
binding studies for this run. Local-code read levels remain as documented.
This result is not comparable to the older car-dependent plan's scratch runs,
which also changed land prices and predated the current curve and timing.

Run `Rscript prototypes/parking_il/explore_vehicle_gap.R` after the current-law
parking rebuild. It writes `output/vehicle_gap_*` tables and the linked summary.

See `output/sensitivity.csv`. The biggest drivers are how much parking falls in car-dependent places and what dropped spaces were worth. A flat 10% cut everywhere (2+ units) gives 172 homes. If dropped spaces were worth $142 a month (a national estimate for garages), the gain falls to 14. The density cutoff for the room-on-the-lot step matters too: none gives 79, 4,000 gives 44.

An exploratory curve using ACS cars per household instead of commute share gives 386 permits (249 completions), versus 49 (31) centrally. It fits the seven reform cities worse and is almost flat, so it is a stress test, not a replacement estimate. The comparison and its limits are in [the model explanation](../../docs/parking_model_explained.md#step-5-predict-how-much-parking-builders-drop); city inputs and fits are in `output/reform_cities_cars.csv` and `output/cars_per_household_curves.csv`.

An [exploratory density analysis](../../docs/parking_density_proxy.md) shows where expected apartments and dropped spaces fall, checks coverage of the available CMAP projects, and tests two assumed gradual curves. Neither curve is calibrated to observed parking-constrained sites; neither changes the central model.

## What it cannot tell you

- **Most of the state is outside the curve's evidence.** About 91% of the homes in scope are in places with fewer non-drivers than any of the seven cities.
- **Non-drivers can still own cars.** Commuter-rail suburbs get large predicted cuts. Removing them gives 47.
- **Location within a city is often wrong.** The method puts 58% of Chicago's apartments and 37% of its houses in the right tract. Using Chicago's real locations leaves the current-law result at 49 and changes 335 to 316.
- **Houses are zero by assumption.** Letting them cut parking like apartments gives 84. **2-4 unit buildings use the same curve with no separate evidence,** and borrow apartment costs, and their lot sizes are assumptions.
- See [the source list](../../docs/parking_sources.md).
- **Parking before reform rests on a small sample.** The 1.25 spaces per renter vehicle comes from 15 suburban projects and does not capture local differences. Which towns have already repealed minimums is also only partly known.
- **The curve rests on seven cities that disagree.** A sharper curve gives 18 homes, a gentler one 109, dropping Cincinnati (2 buildings in the reform area beforehand) 52, and counting the two citywide reforms as no effect 29.
- **It assumes today's building market.** Fewer apartments would mean fewer homes for the reform to act on: in a 2009–13 style market the 49 permits fall to 26, and in the 2015–19 apartment boom they rise to 66 ([market-environment presets](../market_environment/output/summary.md), which assume the effect scales with apartment building).
- **Some comparison areas are weak.** Honolulu's cut comes mostly from parking rising in its comparison area, and Somerville's comparison area got the same citywide changes. Somerville also added parking maximums.
- **City values are approximate.** Non-driver shares were read by eye from the paper's Figure 4, and citywide remote-work shares stand in for the reform areas.
- **A rough outside check.** Seattle and London builders supplied about 40% less parking than formerly required (secondhand); the curve predicts 34% for Seattle. See [sources](../../docs/parking_sources.md#what-the-december-15-additions-change).
- **Suburbs that require 2 spaces are untested.** The cities mostly required 1 to 1.5, so a stricter rule may be forcing more extra parking than the curve assumes.
- What dropped spaces were worth and the half of projects limited by parking are judgments. Build times and shares ever built (at full pace from day one, 83% single-family, 73% 2-4 units, 69% 5+ finished by year five) are [estimated from Census timing and Chicago permits that were built](../completion_timing/output/summary.md). Homes added on already planned sites are assumed to replace nothing.
- Some projects could move from elsewhere in Illinois. We removed the unsupported displacement discount from both the scenario and existing-law calculation. The statewide gain could therefore be smaller.
- **Not covered:** conversions, homes that need a zoning change, street-parking spillover, and cities that keep parking through discretionary approval.
- **Some overlap.** Both ways of adding homes count freed land, so their sum leans slightly high.

Cook County Assessor records do not feed this model: the one assessor-based parking count is dropped and assessor condo flags are ignored.

## Run (from the repo root)

```bash
Rscript prototypes/parking_il/build_places.R   # a few minutes; reads a 3.6 GB file
Rscript prototypes/parking_il/build_new_homes.R
Rscript prototypes/parking_il/calibrate_voluntary.R
Rscript prototypes/parking_il/calibrate_curve.R
Rscript prototypes/parking_il/test_placement.R   # optional check of step 1
Rscript prototypes/parking_il/test_placement_acs.R   # optional: would ACS characteristics help?
Rscript prototypes/parking_il/run_parking.R
Rscript prototypes/parking_il/density_proxy.R       # optional: also needs CMAP data from download_cmap.R
Rscript -e 'testthat::test_file("prototypes/parking_il/tests/test-parking.R")'
```

Needs the `tod_il` and `cost_gap_il` tract outputs, the `parking_demand` vehicle and cars-per-adult tables and Chicago project file, the ACS 2020-2024 table file in `data/raw/acs`, the compiled Census permit file in `data/raw/bps/master_data_set`, the 2020 Census redistricting file in `data/raw/decennial_pl`, and the 2020 and 2026 address counts in `data/raw/addcount`. All assumptions are in `assumptions.yml`.

## Script map (added for transparency; read with the sections above)

Every script starts with a header block giving its purpose, inputs (observed / estimated / assumed), outputs, position in
`scripts/rebuild.sh` and how to run it. Pure arithmetic lives in `parking_lib.R`; every judgment lives in `assumptions.yml`.

**Live, in the order `scripts/rebuild.sh` runs them** (`stage_shared` first, then `stage_parking`):

| # | Script | What it does | Writes (in `output/`) |
|---|---|---|---|
| 0a | `../parking_demand/acs_vehicles_tract.R` | ACS vehicles per household by tenure, per tract | `il_tract_vehicles_tenure_structure.csv` |
| 0b | `../parking_demand/plot_vehicles_per_adult.R` | Vehicles per adult, per tract | `il_tract_vehicles_per_adult.csv` |
| 0c | `../parking_demand/pop_act_coverage.R` | Where the state law applies (GTFS peak frequency) | `il_bg_act_coverage.csv` |
| 1 | `build_places.R` | Census permits by municipality and building size | `permits_by_place.csv` |
| 2 | `build_new_homes.R` | Block groups split by municipality; existing homes and new addresses | `block_group_place_homes.csv`, `tract_homes_by_size.csv` |
| 3 | `calibrate_voluntary.R` | How much parking Chicago projects build with no minimum | `voluntary_calibration.csv` |
| 4 | `calibrate_curve.R` | Fits the S-curve to seven reform cities; tract non-driver shares | `cut_curves.csv`, `il_tract_noncar_commute.csv`, car-curve files |
| 5 | `run_parking.R` | The scenario, sensitivity tests and existing-law line | `il_tract_parking.csv`, `sensitivity.csv`, `by_*.csv`, `existing_law.csv`, ... |

`parking_lib.R` is sourced by 3, 4, 5 and the checks; `tests/test-parking.R` tests it.

**Exploratory, not run by `rebuild.sh`, and not feeding the model:** `download_cmap.R` and `compare_cmap.R` (do suburban projects build below the
local minimum?), `density_proxy.R` (density bands as a proxy for parking-limited sites), `summarize_municipal_minimums.R` (how much of the permits the
minimums survey covers), `test_placement.R` and `test_placement_acs.R` (how well the placement evidence locates homes).
Archived Python in `../parking_demand/` (`block_population_in_footprint.py`, `transit_commute_share.py`) and the `../septic/` side test are also unused by this model.

### Data flow

```
ACS, GTFS, TIGER (observed) ──► parking_demand scripts ─┐
Building Permits Survey ──► build_places ──► build_new_homes ─┤
Chicago projects (tod_il) ──► calibrate_voluntary ────────────┼─► run_parking ──► output/*.csv ──► docs / app inputs
Seven reform cities (reform_cities.csv) ──► calibrate_curve ──┤        ▲
tod_il + cost_gap_il tract rents and costs ───────────────────┘        └── assumptions.yml (all judgments)
```

### Key assumptions and where each is set

| Assumption | Value | Where | Status / source |
|---|---|---|---|
| Scope of the reform | End every minimum still in force under current state and local rules; do not restore earlier removals | `assumptions.yml` `include_removed_minimums` | Scenario definition; the main result uses today's rules as its starting point |
| Parking drop rises with non-driver share (S-curve ceiling, midpoint) | fitted | `calibrate_curve.R` from `reform_cities.csv` | Estimated from seven cities (Sohoni & Lee 2025); `not_driving_pct` read by eye from their Figure 4 |
| Curve steepness (central / sharp / gentle) | 0.2 / 0.5 / 0.1 | `assumptions.yml` `curve` | Judgment; source not documented |
| Builders' response to cheaper buildings (construction elasticity) | Regional linear, weak, quadratic and strong | `../fees_il/assumptions.yml` census_permits | Sourced in `docs/fee_cut_elasticity_and_implementation.md` |
| Share of apartments where parking limits unit count | 0.5 | `assumptions.yml` `building_types` | Judgment; source not documented (tests 0 to 1) |
| Minimum tract density for lot-room gains | 2,000 households per sq mi | `assumptions.yml` | Judgment; source not documented (tests 0, 1,000, 4,000) |
| Value of a dropped space to renters (share of cost) | 0.5 | `assumptions.yml` `space` | Reasoned midpoint, not estimated (tests 0.25, 0.75) |
| Space build costs and size | $8,000 surface, $35,000 garage, 330 sq ft | `assumptions.yml` `space` | Loosely sourced (VTPI; WGI 2024); see the file's comments |
| Lot size per small building | 1,000 (Chicago) / 2,000 sq ft elsewhere | `assumptions.yml` | Assumption; source not documented |
| Baseline parking for apartments | 1.25 spaces per renter vehicle | `assumptions.yml` `spaces_per_renter_vehicle` | CMAP calibration above |
| Chicago's parking with no minimum | per renter vehicle, fitted | `calibrate_voluntary.R` | Estimated from Chicago projects |
| Extra supply vs lower prices (demand elasticity) | -0.8 | `../fees_il/assumptions.yml` `feedback.demand` | Assumed; source not documented there. Shared with the fee model |
| Response speed and completion lags | ramps and completion ratios | `run_parking.R` section 6, `assumptions.yml` | From `fees_il`, `tod_il`, `completion_timing` |
| Baseline permits | 19,189 a year | `assumptions.yml` | Observed Census permits 2021-25, mean |
