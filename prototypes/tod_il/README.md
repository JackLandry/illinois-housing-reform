# Illinois Transit-Oriented Density (TOD) Prototype

Model for [Participant Handbook](../../project%20rules/Participant%20Handbook.md#the-five-scenarios) Scenario 3 (**Transit-Oriented Density**): how many more homes Illinois would permit over five years if denser housing were legal by right near transit.

## Headline (2026-12-20)

The headline allows apartments by right near transit, with one home per 400 sq ft of land and total floor area up to twice the lot area (FAR 2.0). On a 25 × 125 ft lot that means up to seven homes and 6,250 sq ft of floor area. Four floors covering half the lot or five covering 40% both fit. The model estimates the effect of density. It does not separately estimate height or FAR effects. Missing Middle caps buildings at six homes and three stories on single-family lots. On a 5,000 sq ft lot, TOD allows up to 12 homes. The policies overlap, so their estimates cannot be added.

Using only residential streets for the Chicago comparison roughly halves the headline gain. The low end of the tested range covers this.

| New limit near transit | Net extra homes permitted, five years | Tested range | Net homes finished by year five | Tested range | Full pace from day one: permitted, finished |
|---|---:|---:|---:|---:|---:|
| **About 4-5 stories** (one per 400 sq ft) | 8,600 | 3,500 to 21,700 | 4,100 | 1,700 to 10,500 | 15,800, 10,900 |
| About 3-4 stories (one home per 1,000 sq ft of lot) | 3,600 | 1,700 to 9,400 | 1,800 | 800 to 4,600 | 6,700, 4,600 |

**Timing (estimated from charts).** The model estimates a full yearly pace. The headline follows the average of two permit series measured after large upzonings, Auckland's attached homes and São Paulo, read from published charts: 3%, 35%, 50%, 84% and 100% of the full pace in years one to five, or 54% of the full-pace permits. São Paulo's year five is assumed equal to its year four, where the series ends. Each year's permits then finish after 17.2 months, the Census Midwest build time for 2+ unit buildings (`prototypes/completion_timing/timing_lib.R`), so permits from late in year four onward miss the window ([timing evidence](../../docs/transit_response_timing.md)). The app also offers a faster assumed path (50%, 75%, then full pace from year three) and slow, fast-by-year-five and immediate cases. The earlier straight line and each measured series alone remain analysis comparisons, not app choices; see the [timing table](output/block_projection_summary.md#timing). The ramp is set by `ramp_case` and `ramp_cases` in `assumptions.yml`. The tables below this section show the model at full pace.

These come from the [block model](output/block_projection_summary.md). The [tract model](output/tod_projections_summary.md), the headline until 2026-12-15, is now a cross-check (9,200). It borrows one rate from Chicago's apartment-zoned tracts, which mix many density limits, so it cannot say what height or density it represents. The Handbook asks for the effect of a density increase. The transit footprint includes Amtrak but excludes ferry terminals; it is an [approximation of the parking-law geography](../parking_demand/README.md#people-over-parking-act-coverage-rebuilt-from-gtfs-2026-11-13), not a legal determination.

The tested range (since 2026-12-18) moves two assumptions together: the Chicago effect, from the bottom of its 95% range to twice the estimate, and the response outside Chicago, from half to one and a half times the Chicago effect. The doubling, half and one and a half are judgments, set in `range` in `assumptions.yml`. [Reasons and an Auckland check](output/block_projection_summary.md#tested-range). See also [Limits](#lot-and-block-version-2026-12-14).

### What changed in the bus map

The corrected route intersections and stop screen reduced statewide coverage from 1,323 to 1,238 km². After refitting, the stronger reform fell from 8,909 to 8,584 net permits and from 4,292 to 4,136 completions. The moderate case fell from 3,794 to 3,640 permits. These differences include recalibration. Even the unchanged rail boundary gets slightly different estimates because the Chicago building rates and demolition shares are reestimated across the full footprint.

### Additional checks

- [Suburban zoning plan](../../docs/tod_suburban_zoning_plan.md) describes which municipal maps to collect next and how to compare them with estimated zoning.
- [Construction shifted from elsewhere in Illinois](output/block_projection_summary.md#how-much-construction-would-have-happened-elsewhere-in-illinois) shows the statewide effect if 10%, 25% or 50% of gains would have happened elsewhere. The block projection writes unrounded results to `output/block_projection_displacement.csv`.
- [Bus crossings](output/transit_scopes.md) shows how many junctions pass the stop check and compares the three coverage definitions.

## Script map (what each file does and where each assumption lives)

Every script opens with a header giving purpose, inputs (labelled observed / estimated / assumed), outputs, its place in `scripts/rebuild.sh`, and how to run it.

**Live pipeline** (`stage_transit` in `scripts/rebuild.sh`, in this order):

| # | Script | Role | Reads | Writes |
|---|---|---|---|---|
| 1 | `build_tod_screen.R` | Tract screen: rent vs cost, feasibility class | ACS, FHFA land, PTAXSIM tax, transit coverage | see the OUTPUTS block in its header |
| 2 | `build_chicago_projects.R` | Chicago new-construction projects 2021-25 with zoning and approval route | city permits, 2016 zoning | `output/chicago_projects_2021_2025.csv` |
| 3 | `calibrate_chicago_tod.R` | Tract-level uplift: zoned-for-apartments vs restricted | 1, 2 | `output/chicago_uplift_gaps.csv` (hand-copied into `assumptions.yml`) |
| 4 | `build_chicago_lots.R` | Lot-level Chicago file (zoning, density limit, transit) | Cook parcels, zoning | `data/cache/tod_il/chicago_lots.rds` |
| 5 | `chicago_demolitions.R` | Demolitions linked to new building (teardown rate) | permits, 4 | `output/chicago_demolition_*.csv` |
| 6 | `fit_lot_model.R` | Lot-level building-rate model | 4 | `output/lot_density_ratios.csv`, `lot_building_rates.csv` |
| 7 | `fit_block_model.R` | Block-level Poisson rate model by density band (the headline coefficients) | Census blocks, 4 | `output/block_density_specs.csv`, `block_vs_lot_*.csv` |
| 8 | `project_blocks_il.R` | Statewide five-year projection and range | 7, `assumptions.yml` | `output/block_projection_il.csv` (headline), `block_projection_range.csv`, `.md` summary |

Helpers sourced by the above: `lot_lib.R` (shared constants, density codes), `block_places.R` (block to municipality), `block_baseline.R` (baseline permits per block), `chicago_units.R` (permit to unit counts).

**Run manually (not in `stage_transit`)**: `get_cook_parcels.R` (about 300 MB download), `extrapolate_tod_il.R` (tract-level cross-check), `run_transit_scopes.R` and `write_transit_scopes.R` (rail / crossings / corridor split), `plot_tod_il.R` (figures), `transit_map.R` (Leaflet map).

**Audit and exploratory (feed nothing in the headline)**: `analyze_ptaxsim.R`, `check_ccao_values.R`, `extract_cook_tract_tax.R` (tax inputs); `audit_boundary.R`, `comparison_weights.R` (sensitivity audits of the block model); `get_suburban_cook.R`, `validate_suburban_cook.R`, `cook_report.R`, `rank_suburban_places.R`, `compare_cook_zoning.R`, `cook_zoning_report.R`, `write_cook_zoning.R` (suburban Cook validation); `get_project_costs.R`, `project_feasibility.R` (height and cost check); `test_acs_zoning_screen.R` (ACS building-type screen).

Related: `prototypes/transit_frequency_il/` builds GTFS peak frequency (its own README) used to decide which stops count as frequent transit.

**Where the key assumptions are set**

| Assumption | Status | Where |
|---|---|---|
| Transit footprint distances, frequency thresholds | assumed (rule-based) | `assumptions.yml` `transit`; `transit_frequency_il/build_frequency.R` |
| Rent, cost, vacancy, tax, required yield | assumed (several sources not documented) | `assumptions.yml` `rental` |
| Chicago building uplift | estimated | `calibrate_chicago_tod.R`, copied to `assumptions.yml` `uplift_*` |
| Land-to-lot factor `NET` = 0.75 | assumed judgment | `project_blocks_il.R` |
| Response outside Chicago (0.5x to 1.5x) and Chicago range | assumed judgment | `assumptions.yml` `range` |
| Five-year ramp shares | assumed | `assumptions.yml` `extrapolation` (duplicated as literals in `write_transit_scopes.R`) |
| Demolition treatment | assumed cases | `assumptions.yml` `demolition_case` |
| Rail-share cut-off 0.10, fallback tax 0.022 | assumed, source not documented | named constants in `build_tod_screen.R` |

## Pipeline

Run from the repository root:

```bash
python scripts/download_data.py decennial_pl
python scripts/download_data.py gtfs_il
Rscript prototypes/transit_frequency_il/build_frequency.R
Rscript prototypes/parking_demand/pop_act_coverage.R
Rscript prototypes/tod_il/build_tod_screen.R
Rscript prototypes/tod_il/build_chicago_projects.R
Rscript prototypes/tod_il/calibrate_chicago_tod.R

# Lot and block version, which gives the headline (first script downloads about 300 MB of Cook parcels; the second takes about 10 minutes)
Rscript prototypes/tod_il/get_cook_parcels.R
Rscript prototypes/tod_il/build_chicago_lots.R
Rscript prototypes/tod_il/chicago_demolitions.R   # needs internet: reads the city permit portal
Rscript prototypes/tod_il/fit_lot_model.R
Rscript prototypes/tod_il/fit_block_model.R
Rscript prototypes/tod_il/project_blocks_il.R

# Tract cross-check and figures
Rscript prototypes/tod_il/extrapolate_tod_il.R
Rscript prototypes/tod_il/plot_tod_il.R

Rscript -e 'testthat::test_dir("prototypes/tod_il/tests")'
```

The two block scripts keep their slowest step (cutting Census blocks to the transit area) in `data/cache/tod_il/`. Each saved file has a fingerprint of its input files and the code that built it, and is rebuilt when either changes. Nothing needs to be deleted by hand after the transit coverage is updated.

### Scripts
1. `build_tod_screen.R` — Rolls up block-group GTFS/People-Over-Parking transit coverage (`prototypes/parking_demand/output/il_bg_act_coverage.csv` and `prototypes/transit_frequency_il/output/il_bg2020_transit.csv`) to 2020 Illinois census tracts, joins `labor_factor` and `land_qacre_2024` from `prototypes/cost_gap_il/output/il_tract_cost_gap.csv` plus ACS 2020–24 median gross rent (`B25064`), and classifies transit tracts into `pencils`, `near_cost`, and `infeasible` regimes.
2. `build_chicago_projects.R` (functions in `chicago_units.R`) — Counts homes permitted in Chicago in 2021–2025, one row per project, and labels each project by-right, rezoned, city-rezoned or Planned Development. The city's unit field is empty before 2024, so 2021–2023 come from permit text and the near-rail project file.
3. `calibrate_chicago_tod.R` — Compares five-year building rates across transit tracts by feasibility and **January 2016** zoning, for all projects and for by-right projects alone.
4. `extrapolate_tod_il.R` — Applies that rate to transit tracts not already zoned for apartments. Cross-check only. The pro-forma result is reported but does not change the total.
5. `chicago_demolitions.R` — Links Chicago demolition permits to new buildings, by density limit and by whether the lot had homes in 2020. Both projections use the shares.

## Chicago calibration and the tract cross-check

The cross-check uses **one rate for every eligible transit tract**: 0.76 extra homes per 100 existing homes over five years (95% range 0.41 to 1.16). It replaced three rates tied to the pro-forma result (2.5%, 0.5%, 0%) on 2026-12-14, after the [rebuilt calibration](output/chicago_calibration_summary.md) failed to support them. Results: [statewide projection](output/tod_projections_summary.md).

- **Check against Census:** 25,204 homes, against 24,368 in the Building Permits Survey (3% more). Single years run 0.88 to 1.26; two-year totals run 0.98 to 1.09. The likely reason is towers with foundation and full permits in different years, which was not checked project by project. On 2024–2025, where the city field gives the answer, the text rule finds 93% and 97% of homes.
- **By-right building** is about 0.8 points higher over five years in multifamily-zoned transit tracts than in restricted ones (95% range 0.4 to 1.2), and similar in "pencils" and "infeasible" tracts. Counting rezonings and Planned Developments, the gap is 3.2 points (1.3 to 6.1).
- **Why the projection uses by-right projects only:** Developers apply for rezonings and Planned Developments *because* a site pencils out, and there is no observable denominator for sites that wanted a zoning change. Restricting to by-right permits avoids that selection bias because 2020 housing stock (`hu_2020`) in already-zoned vs. restricted tracts provides a clean denominator. At the same time, because larger projects in `pencils` tracts often self-select *out* of base by-right zoning and into rezonings/PDs, the by-right-only rate is censored in high-demand areas—which also explains why the pro-forma screen does not separate `pencils` from `infeasible` in the by-right-only comparison.
- **These are comparisons between places,** not the effect of a reform. Apartment-zoned tracts also differ in location and demand.

### Chicago tracts the cross-check skips

The cross-check drops 274 of Chicago's 784 transit tracts, those where at least 30% of land is already zoned for apartments (or for apartments plus Planned Developments). The reason is double counting: giving them the full rate would credit the reform with what is already legal. But the cutoff is all or nothing. These tracts still hold 5,729 acres of restricted lots, 13% of the city's restricted land near transit. Those lots produced 1,188 of 3,577 by-right homes on restricted land in 2021-2025, or 33%.

The block model judges each piece of land by its own zoning, so it keeps them. They supply 18% of its Chicago gain (gross) at 3-4 stories and 23% at 4-5. The share is below 33% because much of the building there is on RT-4 land, which already allows 3-4 stories and so gains nothing at that limit.

Limits of the calibration: its rates are gross of demolitions; zoning pathway is read from the 2016 and current maps plus the near-rail file, so a smaller rezoning that kept the same class is missed; "by-right" can include Zoning Board relief; some project dates are the foundation permit's.

Inputs: `data/raw/chicago_permits/` (downloaded by `prototypes/parking_demand/chicago_rail_permits/00_get_data.R`) and Census totals in `data/chicago_bps_units.csv`.

## Lot and block version (2026-12-14)

This version learns building rates from individual Chicago lots, then predicts statewide by Census block. Unlike the tract version, it gives different answers for different density limits. **Cook parcels are used only to measure Chicago rates;** the projection reads no parcel file, and a test enforces that.

1. **Lots** (`build_chicago_lots.R`, `fit_lot_model.R`): 520,970 near-transit lots as they stood in 2020, with January 2016 zoning. By-right homes per square foot of land are compared between lots **in the same tract** with the same 2020 use.
2. **Blocks** (`fit_block_model.R`): the same model without parcels, as a check.
3. **Statewide** (`project_blocks_il.R`): extra homes = homes expected now x (rate at the new limit / rate at today's limit - 1).

| Lot area required per home | Building rate vs RS-3 (95% range), lots | Same, blocks | Extra homes before demolitions (95% range) | Net of demolitions (95% range) |
|---|---:|---:|---:|---:|
| 1,000-1,350 sq ft (about 3-4 stories) | 2.4x (1.9 to 3.1) | 2.6x | 7,900 (5,000 to 12,500) | **6,700** (4,400 to 10,300) |
| 400-700 sq ft (about 4-5 stories) | 4.4x (3.1 to 6.3) | 4.3x | 16,200 (8,700 to 27,100) | 15,800 (8,900 to 25,700) |
| 300 sq ft or less (about 6+ stories) | 13.3x (6.7 to 26.3) | 13.3x | 60,600 (26,900 to 129,900), not credible | not reported |

Story counts are approximate. The last row rests on 25 projects, mostly downtown or on business streets, and would nearly double all building in Chicago; treat it as a limit of the method, not an estimate.

**Teardown floor (assumed, December 21, 2026).** Looser zoning never removes fewer homes than today. Without this, 4–5 stories on RS-3 land showed 42 teardowns against 50 today. The headline is 7,124 net permits and 3,432 finished.

**Demolitions (estimated from Chicago permits, 2024-2025).** Net gain is homes built under the new limit less their demolitions, minus homes built today less *their* demolitions. Both sides count because low-density lots already see house-for-house replacement.

Worked example, RS-3 land, per 100 homes permitted today:

- **Today:** 100 homes built, 50 demolished, 50 net.
- **At 3-4 stories:** 258 homes built (2.58x). Demolitions equal 22.7% of them, 58, leaving 200 net.
- **Gain:** 150 net homes, against 158 gross.

The 22.6% is not the raw rate on land zoned for 3-4 stories, which is 13.6%. That land has more empty and commercial lots, where nothing is torn down. On lots that had homes, demolitions equal 33% of new homes. We keep today's split between lots with and without homes (69% of new homes on RS-3 land go on lots that had them). Using raw shares gives 7,600. Assuming every project replaces homes gives 6,100. Some groups are small: 50 permits for lots with homes at 4-5 stories. Demolitions permitted before 2024 cannot be matched, so shares may run low.

**City boundaries.** The [place lookup](block_places.R) uses the 2020 Census redistricting file. Chicago blocks enter only the mapped calculation. The rest of each shared tract can enter the suburban calculation. A Chicago block without eligible mapped zoning gets no inferred suburban activity. The block fit also drops out-of-city zoning fragments.

**Density between observed limits.** Outside Chicago we divide 75% of block land by the 2020 home count to approximate square feet per home. Below 2,500 the block stays outside the screen. At 5,000 or above it receives the large-lot rate. Between them we interpolate expected homes and net gains per acre. At 4,800 the weight on the large-lot rate is (4,800 − 2,500) / 2,500 = 92%. The other 8% uses the 2,500 rate. Each part receives its own baseline, density multiplier and demolition shares. This preserves total area and keeps all simulations on the same scale. The slope is an assumption because Chicago supplies no separate residential calibration point in this interval.

**Checks.** At the assumed 75% lot share, replacing Chicago’s zoning map and observed construction with the statewide inference procedure yields 88% of the mapped gross gain for 3–4 stories and 68% for 4–5 stories. This checks both assumptions together.

The [geographic validation](output/block_projection_summary.md#predicting-current-construction) holds out each of ten Chicago areas. Both validation and production call `fit_baseline()` in `block_baseline.R`. It predicts by-right homes from the density limit, tract home value and existing block housing density, scaling by eligible area. The flat comparison uses only the other nine areas’ homes per acre. A close aggregate fit hides large local errors. The largest overprediction was 132 homes against 15 observed.

**Which sites are comparable?** The [sensitivity table](output/block_projection_summary.md#how-the-comparison-sites-affect-the-result) varies the Chicago density ratios while holding statewide activity, geography and demolition shares fixed. Run the lot fit, block fit and projection in order to refresh it. The generated `block_specifications.csv` contains unrounded results. Business and commercial zoning is a proxy for corridors. Only 48 by-right homes were observed in its 2,500 reference band before fixed-effect exclusions. The commercial-only fit cannot supply the 5,000+ comparison.

Added controls use log distance to the nearest rail stop in meters plus a 100-meter offset inside the log, and log lot area in addition to the land exposure term. The optional property controls row uses the existing PTAXSIM and building file joins for value, homeowner exemption, built floor area relative to lot size and pre-1920 buildings. Its sample can change with data coverage. None of these comparisons isolates a causal effect. The stronger scenario is particularly sensitive to whether business streets are comparable to residential streets.

**Limits.**
- Same-tract comparison removes most neighborhood differences, not all: zoning may still follow sites builders prefer, such as main streets. It is not a before-and-after reform estimate.
- The statistical intervals in this section vary the density effect alone. The headline range also varies the response outside Chicago. Inferred zoning and relocation remain separate checks.
- Rates come from scattered lots. Upzoning everywhere at once would spread demand thinner.
- Density limits in `data/chicago_density_limits.csv` come from a third-party copy of the ordinance. Check them against the official text.

## Key Assumptions & Limitations
- All parameters live in `assumptions.yml`.
- **Today's building market is assumed.** Block rates come from Chicago building in 2021–25. If apartment building ran at its 2009–13 level, the 7,124 net extra permits (4–5 stories) would be about 3,800; at its 2015–19 peak, about 9,600 ([market-environment presets](../market_environment/output/summary.md); scaling with apartment building is an assumption).
- **Construction costs (sourced benchmarks & choice):**
  - *Rider Levett Bucknall (RLB) Quarterly Construction Cost Reports (2024–2025):* Chicago multi-family hard costs range from **\$220/GSF** (low-rise, standard spec) to **\$490/GSF** (high-rise/complex urban).
  - *Cumming Group Market Analytics (2024–2025):* 5-over-1 wood-over-podium hard costs run **\$200–\$275/GSF** nationally and **\$170–\$220/GSF** in lower-cost Midwest/Sunbelt markets.
  - *Choice in `assumptions.yml`:* We set the Midwest base (before county BLS QCEW `labor_factor`) to **\$195/sq ft** for a 3-story walk-up and **\$275/sq ft** for a 5-over-1 podium. Multiplied by Cook County's `labor_factor` (~1.15), that yields **~\$224/sq ft** (walk-up, matching RLB's \$220 Chicago low-rise floor) and **~\$316/sq ft** (5-over-1 podium), and **~\$175/sq ft** (walk-up) Downstate (`labor_factor` ~0.90). Because the model applies this to `850` *rentable* sq ft rather than gross sq ft (which includes ~15–20% circulation), the central values sit at the efficient end of Chicago GSF benchmarks; `±10%` is tested in sensitivity.
- **Underwriting & sizing parameters (sourced benchmarks):**
  - *Unit size (`850` sq ft):* Sits between **RentCafe / Yardi Matrix (2024–2025)** averages for new apartments in Chicago (**769 sq ft**) and nationally (**908–910 sq ft**).
  - *Non-tax operating expenses (`24%` of EGI) & vacancy (`5%`):* **NAA *Dollar of Rent* / *Income/Expense IQ* (2024–2025)** reports day-to-day operating costs excluding property taxes at **~26.6%–27.2%** of gross rent (with payroll/insurance), alongside standard 5% underwriting vacancy.
  - *Required yield on cost (`6.5%`, tested `6.0%–7.0%`):* **CBRE Cap Rate Surveys (2024–2025)** put Chicago Class A stabilized cap rates at **~5.5%–6.2%**; with a standard 100–150+ bps development spread, **6.5%** sits at the lower end of institutional development hurdles (**6.5%–7.5%**).
  - *Soft costs (`18%` of hard + fees):* Standard A&E, financing carry, and contingency allowance, kept separate from the explicit `\$5,000`/unit municipal fee line.
  - *Development fees (`\$5,000`/unit):* Grounded in Illinois municipal schedules rather than the Challenge's \$50k national placeholder—Chicago Group R-2 building permit fees run ~\$0.35–\$0.55/sq ft (~$350–\$600/unit, plus plan review and water/sewer tap-ons = ~\$2k–\$5k/unit), while suburban schedules (Elgin \$500/unit + sq ft, Kane County road impact ~\$800–\$1,050 effective, plus school/park land-cash and utility hookups) typically run ~\$3k–\$8k/unit.
- **Land value & teardown:** Statewide FHFA `land_qacre_2024` is imputed from single-family appraisals rather than multifamily/commercial land sales; in 87%–100% of transit tracts, the 1-unit teardown floor (`0.75 × B25077 + \$35k`) binds instead. Cook County Assessor parcel land values (`data/raw/cook_assessor`) are a potential Cook-only refinement.
- **People Over Parking Act baseline:** Near-transit parking minimums are already preempted statewide effective 2026-06-01, so the pro forma assumes `$0` required parking cost and isolates the effect of allowing higher residential density.
- **Suburban/downstate zoning:** Parcel-level zoning is not mapped outside Chicago; non-Chicago transit tracts are treated as newly eligible, so projections outside Chicago are an upper bound relative to municipalities that already allow mid-rise TOD by right.
- **Location shifts.** Some new building near transit could replace construction elsewhere in Illinois. The tract and block models leave this unmeasured. We removed the unsupported displacement discount. The estimates may overstate statewide gains.

## ACS building-type screen (exploratory, not in the projection)

`test_acs_zoning_screen.R` asks whether the tract's share of homes in 5+ unit buildings (ACS 2020-2024 table B25024, observed, tract level only) sharpens the density rule used outside Chicago. Chicago's real 2016 zoning is the answer key. "Truly low" means zoned at 2,500 sq ft per home or looser, excluding downtown districts.

| Rule | Land credited (acres) | Share truly low | Truly low land kept |
|---|---:|---:|---:|
| Density only (current) | 52,858 | 82.9% | 75.3% |
| + tract 5+ unit share < 50% | 48,724 | 87.2% | 73.0% |
| + tract 5+ unit share < 30% | 41,770 | 89.3% | 64.1% |

Using tract-grouped 5-fold holdout, a logit on density alone scores an area under the curve (AUC) of 0.68 for telling truly-low from other land. Adding the 5+ and 2-4 unit shares raises it to 0.79. The screen helps but is modest: at a 50% cutoff it raises precision 4 points and loses 2 points of true low-density land. Chicago is already 73% truly low, so the gain may be larger in suburbs with more mid-rise zoning, but that cannot be checked without their maps. Applied to non-Chicago land the model credits, a 50% cutoff would drop 10% of acres, 40% would drop 16%, and 30% would drop 28%. The six-suburb maps lowered the gain about 13%, so a cutoff near 40-50% is the same order of size.

Limits: building type shows what stands, not what zoning allows, and tracts are far larger than blocks. The ACS years overlap the permit years, so new apartments can partly cause the signal. Outputs: `acs_zoning_screen.csv`, `acs_zoning_screen_cv.csv`, `acs_zoning_screen_suburbs.csv`. The projection and app are unchanged; adopting the screen is pending (`docs/APP_PLAN.md`).

## Suburban Cook validation

The [county report](output/cook_validation.md) tests the transfer of Chicago building rates, the inferred zoning footprint in Evanston and the importance of alternate Chicago approval pathways. This is an optional diagnostic. No suburban data feed back into the statewide projection.

After the normal model build, use the Census BPS compiled file and 2020 Illinois redistricting file from the parking pipeline. Skip the first two commands if those outputs already exist. The download script needs the R package `digest` to cache batches of parcel locations.

```bash
python scripts/download_cook_assessor.py --year 2026
Rscript prototypes/parking_il/build_places.R
Rscript prototypes/tod_il/get_suburban_cook.R
Rscript prototypes/tod_il/compare_cook_zoning.R
Rscript prototypes/tod_il/validate_suburban_cook.R
```

The last command reruns the statewide projection and builds the report. Run `Rscript prototypes/tod_il/cook_report.R` to regenerate just the report from the local aggregate CSVs. The Cook and Evanston downloads are cached under `data/raw/tod_cook`. Use a fresh directory for a newer snapshot. The public feeds can change.

- **Geography.** Assign assessor coordinates to 2020 Cook blocks, check the exact transit polygon at each point, and match blocks to the production eligibility list. Join 2020 incorporated places to 2021–25 Census reports by county and place code. Pool other blocks in the county reporting area. Exclude missing reports from comparisons. The projection and validation both use place code 14000 to identify Chicago. Cross-county reporting and boundary changes can also create mismatches.
- **Housing measures.** Count each residential PIN once for assessor single-family buildings dated 2021–25. The 8,284 countywide records represent 8,197 distinct PINs, of which 7,938 had usable coordinates. Completion dates, reassessments, parcel changes and Census treatment of attached units can all separate this series from one-unit permits. The Chicago one-unit shares are 97.7% in the 5,000+ band and 84.6% in the 2,500 band. Applying them to the suburbs is an assumption.
- **Permit linkage.** The [Cook assessor](https://datacatalog.cookcountyil.gov/d/6yjf-dfxs) warns of incomplete municipal submissions and inconsistent coding. A matching PIN with a NEW BUILDING record issued in 2021–25 is corroboration only. The record can refer to other work on the same parcel. The comparison does not count permit records as dwelling units.
- **Zoning.** Intersect [Evanston districts](https://maps.cityofevanston.org/arcgis/rest/services/OpenData/ArcGISOpenData2Administrative/MapServer/11) with transit-covered portions of populated blocks. The city's [R1–R3 summary](https://www.cityofevanston.org/Documents/Departments/Community%20Development/Planning%20and%20Zoning/Zoning/Zoning%20Districts/R1-R3%20DISTRICT%20REGS%20-%20NOV%202023.pdf) lists 7,200 and 5,000 square feet for R1 and R2, and 3,500 per dwelling for two-family R3. These are approximate band assignments. The exercise omits exceptions, overlays and site-specific approvals.
- **Approval routes.** Count projects by their point in the transit footprint and January 2016 RS district. This differs slightly from assigning projects to the nearest modeled block piece. A planned development can include large buildings. Its share of homes can far exceed its share of projects. Suburban project-level approval histories remain an evidence gap.

## Six suburban zoning maps

[Results for Evanston, Oak Park, Skokie, Park Ridge, Wilmette and Arlington Heights](output/cook_zoning_comparison.md). After the standard block build and the 2020 Illinois redistricting download, run `Rscript prototypes/tod_il/compare_cook_zoning.R`. It reruns the projection, reads or downloads the six [municipal layers](data/cook_zoning_sources.csv) to `data/raw/tod_cook`, and writes the comparison. The optional assessor downloads are unnecessary here. GIS services can change. The comparison uses the December 2026 snapshot, not a reconstruction of zoning in 2016.

**Suburban zoning plan ([docs/tod_suburban_zoning_plan.md](../../docs/tod_suburban_zoning_plan.md)), status.** All five steps have been run once, but the verified-map goal is only partly met.

- **Step 1, ranking.** `Rscript prototypes/tod_il/rank_suburban_places.R` ranks suburban places by projected strong-policy gain (`output/suburban_place_ranking.csv`) and reports progress by county (`output/suburban_map_progress.csv`).
- **Steps 2-3, maps and rules.** 17 places are reviewed in `data/cook_zoning_sources.csv` (the six audited Cook towns plus Winnetka, Glencoe, Kenilworth, Des Plaines, Niles, Glenview, Lake Forest, River Forest, Orland Park, Downers Grove and Clarendon Hills; the list is longer than 15 because Winnetka etc. are counted once). Band assignments are in `data/cook_zoning_bands.csv`; district rules are in `data/suburban_zoning_districts.csv`; per-town reading notes are in `docs/tod_zoning_notes/`. No public map was found for Hinsdale, Highland Park, Berwyn or Cicero (about 390 permits of strong-policy gain), so they stay on the density proxy.
- **Step 4, same-land comparison.** `Rscript prototypes/tod_il/compare_suburban_zoning.R` values the same transit land with the proxy's band and the mapped band. It first reproduces the six-town results in `output/cook_zoning_comparison.csv` to 1e-6. Outputs: `suburban_zoning_comparison.csv`, `_largest_changes.csv`, `_unclassified_codes.csv`, `_treatments.csv`, `_checks.csv`.
- **Step 5, decision.** Reviewed land holds about 1,710 of 4,205 permits of suburban strong-policy gain (41%, short of the 50% goal). Replacing the proxy with verified bands on reviewed land lowers the statewide net permits by about 3% (strong 1,000-1,350 target) and about 3% (400-700 target); see `output/suburban_zoning_treatments.csv`. The six-town average is never applied to unreviewed places. The headline and the app are unchanged; adopting the verified bands is pending integration (see `docs/APP_PLAN.md`).
- **Not read.** Municode blocked most agents, so many ordinances were read through Zoneomics mirrors, search snippets or in part (see each notes file). Layer vintages vary (Kenilworth 2018, River Forest 2019, Winnetka 2023; Orland Park, Downers Grove and Clarendon Hills 2026). Oak Park has 711 transit acres outside its layer, which was not investigated. Orland Park and Clarendon Hills layers are parcel polygons, and their R-4/LSPD and R-3 treatments are judgment calls described in the notes. Wave-2 agents were not independently cross-checked.

**Refining the density proxy (`refine_proxy.R`).** The proxy keeps every block with at least 2,500 sq ft of land per home, even blocks with tens of thousands of square feet per home (parks, industry, campuses). Against the 17 reviewed towns it overstates strong-policy gain by about 19% on the same land. `Rscript prototypes/tod_il/refine_proxy.R` fits the share of each block's transit land that the maps treat as eligible, using land per home, number of homes, transit share of the block and tract median home value. It scores each town with a model fitted on the other 16 (leave-one-town-out). Result (`output/proxy_refinement_scores.csv`, `proxy_refinement_by_town.csv`): current proxy bias +19%, mean town error 34%, worst town 108%; regression bias -3%, mean town error 14%, worst town 52%; a simple "drop blocks above 15,000 sq ft per home" rule overcorrects (bias -23%). Caveats: the 17 towns are mostly high-gain Cook suburbs, so Will, Kane, McHenry and outer DuPage are out of sample; the targets are map-derived and inherit the reading limits listed above; fitted on 17 towns with 6 parameters. **Now applied in the analytical headline** (`refine()` in `project_blocks_il.R`, coefficients in `data/proxy_eligibility_coefs.csv`, all non-Chicago blocks including downstate): statewide net permits fall about 16-17% (1,000-1,350 target 3,640 to 3,001; 400-700 target 8,584 to 7,240; 300-or-less 30,560 to 26,123). Because the refined proxy now mostly matches the maps, the verified-map treatment moves the reviewed towns only about +0.7% (in-sample). The app is still at its earlier snapshot; see `docs/APP_PLAN.md`.

[District assignments](data/cook_zoning_bands.csv) use square feet per home, capped at 5,000. See the Evanston R1–R3 assignments above. Other codes are excluded. These are modeling choices based on district summaries, without adjustments for nonconforming lots, bonuses, overlay districts or project approvals.

| Municipal map | Basis for assignments |
|---|---|
| [Oak Park](https://www.arcgis.com/home/item.html?id=acf2aa126e404129b62378cdc0cc1a8d) | [Residential tables](https://www.oak-park.us/sites/default/files/zoning/2017_oak_park_zoning_ordinance_revised_08.28.24_reduced.pdf#page=40) put R-1, R-2 and R-3-50 at the 5,000 endpoint. R-3-35 and R-4 have 3,500 square feet. R-5 allows two homes on 5,000 square feet. |
| [Skokie](https://www.arcgis.com/home/item.html?id=12abb0902e9c4d4681feb835e0258fae) | [R1 and R2](https://www.skokie.gov/DocumentCenter/View/16919/R1-and-R2-Zoning-Fact-Sheet) have 6,600 and 4,800 square feet respectively. [R3](https://www.skokie.gov/DocumentCenter/View/16914/R3-Zoning-Fact-Sheet) lists 2,400 per multifamily unit, below the cutoff. The sensitivity moves R2 to the 5,000 endpoint given its proximity to 5,000. |
| [Park Ridge](https://www.arcgis.com/home/item.html?id=7218359114864a4f93d0a148d5b428fd) | The [city density table](https://parkridge.granicus.com/MetaViewer.php?clip_id=1452&meta_id=64686&view_id=1#page=2) lists 10,000 and 6,500 for R-1 and R-2, and 3,250 per two-family unit in R-3. |
| [Wilmette](https://www.arcgis.com/home/item.html?id=32f7d290121e48dc9da2a89d687a36cc) | The [Housing Commission summary](https://www.wilmette.gov/AgendaCenter/ViewFile/Agenda/_01152026-1484?packet=true#page=26) places R and R1 at or above 5,000. R2 allows 14.5 attached homes per acre, roughly 3,000 square feet each. Treat R-A as part of R. |
| [Arlington Heights](https://www.arcgis.com/home/item.html?id=0ba61ba9c1624ccf88aa6551a1080b30) | Assign estate and one-family R-E through R-3 to the 5,000 endpoint, using [8,750 for standard R-3 lots](https://arlingtonheights.novusagenda.com/agendapublic/AttachmentViewer.ashx?AttachmentID=16713&ItemID=12591#page=3). [R-4 two-family standards](https://arlingtonheights.novusagenda.com/agendapublic/AttachmentViewer.ashx?AttachmentID=10157&ItemID=7440#page=10) start at 5,000 per home. |

The comparison intersects transit-covered portions of populated blocks with municipal districts. Overlapping polygons are counted once, prioritizing excluded codes and then the higher-density eligible band. The matched comparison uses the same mapped land for both methods. The separate expansion check applies mapped district shares to the whole transit-covered portion of each block with any mapped land. Blocks without coverage stay excluded. Neither method establishes the use of unmapped land.

See [the proposed transit policy, boundary audit and Chicago evidence](../../docs/transit_policy_and_evidence.md).

## Three transit footprints and two density levels

[Six scenarios](output/transit_scopes.md) and [the evidence for modeling implementation delays](../../docs/transit_response_timing.md). Run from the root after the standard block model, with the same GTFS feeds.

```bash
Rscript prototypes/parking_demand/pop_act_coverage.R --tod-only
Rscript prototypes/tod_il/run_transit_scopes.R
```

The standard coverage build now saves the nested polygons and crossing checks. The first command refreshes those caches alone with unchanged feeds. After a method or feed change, rebuild shared coverage and the transit model first. The second checks that the full polygon agrees with the parking pipeline, intersects rail and rail-plus-crossings with the same Census blocks, and reruns the projection and timing comparisons. It writes unrounded estimates to `output/transit_scope_timing.csv`. The middle scenario tests every point for every route pair crossing at 30 degrees or more. Both routes must serve a qualifying stop within 150 meters of the crossing. This straight-line screen cannot verify platform access or schedules. It differs from the app's existing option, which removes bus crossings while retaining corridors. Intersections are allocated by land share inside the original transit footprint. A Chicago project's exact location within its block can differ from this approximation.

See [transit policy options](../../docs/transit_policy_options.md) for reform benchmarks, site feasibility and held-out zoning comparisons. Both policies remain open.
