# Illinois ADU benchmark pipeline

## Earlier screened expansion

The [screened analysis](../../docs/adu_screened_results.md) uses a shared home-value coefficient, random city and state intercepts, fixed years and California periods. After preparing the expanded cache, run `fit_screened.R` for the selected forecast, `validate_screened.R` for matched sample checks and `compare_expanded.R` for all specifications. Bellevue, Cary and Montgomery County remain in the raw comparison cache for explicit sensitivity runs only. These scripts do not write app inputs.

## Live rebuild order and inputs

After the shared stage, run `bash scripts/rebuild.sh adu outcomes market` from the repository root. The ADU stage runs `model_non_ca_adus.R`, `challenge_multilevel.R` and `statewide_scenarios.R`. The final script fits the [pooled model](../../docs/adu_pooled_model.md), simulates 50,000 state outcomes, and writes [annual paths and sensitivity results](output/statewide_scenarios.md) and [unrounded JSON](output/statewide_scenarios.json). The outcomes stage reads those paths.

To refresh only the offline ADU module after panel preparation, run `Rscript prototypes/adu_uptake_benchmarks/statewide_scenarios.R --app`. Run `CHECK_MODEL_OUTPUTS=1 node --test app/tests/model.test.js` after refreshing downstream outcomes and market tables. The full `app` stage also rebuilds the other app modules.

### Donor snapshot

The shared stage runs `prepare_inputs.py` for the original markets. The live fit combines the six original panels and Illinois inputs with [pooled_donors.tsv.gz](pooled_donors.tsv.gz), a frozen aggregate table for the 299 other markets. It contains screened counts, tract identifiers, eligible homes, calendar, phase and six ACS traits. It requires no raw parcel records or land-cover raster to refit. The snapshot holds 18,541 rows. California is limited to 2020–22.

To refresh the frozen table from prepared research inputs, rebuild the California regional and Tacoma screens, `expanded_panel.R`, the Wake and Boise panel from `wake_boise_donors.R`, and the land lookups from `land_features.R` and `open_land_expanded.R` used to select the research sample. Run `Rscript prototypes/adu_uptake_benchmarks/freeze_pooled_donors.R` from the root, review the new snapshot and rerun the live stages. For a Tacoma timing-only refresh that keeps the existing frozen tract sample and all other donor rows unchanged, run `Rscript prototypes/adu_uptake_benchmarks/expanded_panel.R` followed by `Rscript prototypes/adu_uptake_benchmarks/refresh_tacoma_ramp.R`. The latter rebuilds Tacoma's five full May-to-May periods from its dated permit screen without requiring the optional land-cover lookups. The [research notes](../../docs/adu_support_nonlinearity.md) cover screens and limitations. The optional historical fit needs `challenge_multilevel.R --with-thurston` and local Thurston inputs.

| Script | Pipeline position / role | Main products or inputs |
|---|---|---|
| `prepare_inputs.py` | `shared` stage; live city inputs and cache preparation | City permit exports, ACS/TIGER, BPS, Chicago panel; writes `data/cache/adu_benchmarks/` |
| `model_non_ca_adus.R` | First live `adu` step; classifies and screens city permit panels, estimates benchmark rates | Writes permit classifications, model comparison tables, and validation cache |
| `challenge_multilevel.R` | Second live `adu` step; constructs the challenge training panel | Requires cached city panels, Chicago pilot panel, ordinance-stage files and ACS |
| `pooled_core.R`, `statewide_scenarios.R` | Live fit, scenario generation and optional app export | Original panels and pooled donor snapshot |
| `fit_challenge.R` | Historical Poisson comparison only | Writes `output/challenge_multilevel.md` |
| `support_nonlinearity.R` | Optional diagnostic after `challenge_multilevel.R`; Illinois covariate support and nonlinear/clipping sensitivity | Writes `output/support_nonlinearity.md`, `support_by_covariate.csv`, `nonlinearity_scenarios.csv`, figure; does not change the estimate |
| `land_features.R`, `land_dispersion_models.R` | Optional diagnostics; NLCD land cover, density and ACS value dispersion per tract (about 25 minutes of raster reading, cached), then added to the Poisson model | Write `data/cache/adu_benchmarks/tract_land_features.csv` and `output/land_dispersion_*`; do not change the estimate |
| `collect_pnw_donors.R` / `pnw_validation.R` / `jackson_validation.R` | Exploratory: download Thurston WA, Pierce WA, Medford OR and Jackson OR permit layers; compare Thurston and Medford observed ADU rates with the live model's predictions. |
| `collect_more_donors.R` / `more_donors_validation.R` | Exploratory: download Greensboro, Wake County, Tucson, Albuquerque and Boise permit layers; screen to existing-home ADUs and compare observed rates with the live model (Tucson is downloaded but not modeled). |
| `wake_boise_donors.R` | Exploratory: refined Wake County and Boise tract-year donor panels (2021-25), live-model comparison, and Illinois effect of adding them as training donors. |
| `support_with_wake.R` | Exploratory: how much of Illinois lacks a donor equivalent (clip, joint and nearest-tract measures) with the original six donors, + Wake and + Wake + Boise. |
| `hierarchical_model.R` | Exploratory candidate main model: pooled California + other donors, negative binomial, city and state random effects, state-varying home-value slope, California capped at 50% of weight, no regime dummies; Illinois ranges and holdouts. |
| `multigen_features.R` | Fetches a multigenerational-household proxy (ACS B09021) for tracts in the donor states and Illinois |
| `hierarchical_covariates.R` | Tests dropping two traits, a home-value spline and the multigenerational proxy in the pooled model |
| `open_land_expanded.R` | NLCD open-land share for the California and Washington tracts in the expanded panel (feeds `hierarchical_model.R`). |
| `validate_markets.R`, `new_home_adu_rate.R`, `build_rate_figure.R`, `adoption_timing.R` | Optional diagnostics or figures; not final-number stages | Their individual outputs in `output/` |
| `collect_wa_suburbs.R`, `screen_wa_suburbs.R` | Exploratory candidate donors (Bellevue, Tacoma; Tacoma enters the frozen snapshot, Bellevue is set aside) | Raw exports in `data/raw/adu_benchmarks/{bellevue,tacoma}/`; `output/wa_suburb_adu_screen.md` and `output/wa_suburb_adu_permits.csv` |
| `collect_suburb_donors.R`, `screen_suburb_donors.R` | Exploratory candidate donors (Montgomery County MD, Cary NC); not in the rebuild or final estimate | Raw exports in `data/raw/adu_benchmarks/{montgomery_md,cary}/`; `output/suburb_donor_adu_screen.md` and `output/suburb_donor_adu_permits.csv` |
| `footprint_*.R`, `explore_adoption.py` | Optional / archived exploratory work; not used in final estimate | Footprint feature cache and descriptive reports |

## What is observed, estimated, and assumed

Permit/application rows and ACS housing characteristics are observed inputs (subject to each city portal's definitions and vintage). Tract rates and the city-level adoption terms are estimated from screened permit counts. Illinois neighborhood allocations, the transfer of donor-city relationships, the statewide one-policy setup, and the conversion from permits to completions are modeled assumptions; they are not causal effects. The main fit holds the donor-market random effect at its median (zero on the log scale), uses a pooled early ramp identified by Raleigh and Durham, and uses the existing completion-lag cohorts. The report presents leave-one-city-out and alternative-window checks rather than interpreting those as probability intervals.

The code separates assumptions from mechanics imperfectly: scenario/model choices are declared near the top of `fit_challenge.R` and in `prototypes/adu_uptake_il/assumptions.toml` (historical only), while permit filters and panel-building rules are in `model_non_ca_adus.R` and `challenge_multilevel.R`. Consult the comments in those scripts and the generated report before changing a cutoff or source-city filter.

`prepare_inputs.py` is 600 lines and combines multiple live municipal API/download workflows, metadata, spatial exports, ACS caches, Chicago pilot counts and a Census BPS extract. It is not a small, isolated table conversion. It remains Python and is not removed or replaced; a parity-verified R translation has not been produced.

# Non-California single-family ADU benchmarks

**Use the [six-place multilevel estimate](output/challenge_multilevel.md) for Illinois.** `fit_challenge.R` rewrites `app/adu.js` only when run with `--app`. The pooled six-place fit is a sensitivity check.

## Building-footprint experiment

The [footprint comparison using the current five-city challenge model](output/footprint_challenge.md) tests estimated tract-level lot size and open space. The [older calendar-year pooled comparison](output/footprint_experiment.md) is a separate sensitivity. These measures are derived from Microsoft machine-generated building outlines and road centerlines, not statewide parcel records. They are experimental predictors, not property boundaries or screens for whether an ADU can be built. The existing Illinois projection and app do not use them.

Run the input preparation and benchmark model commands in **Reproduce the comparison** below first, then `Rscript prototypes/adu_uptake_benchmarks/challenge_multilevel.R`, to build `data/cache/adu_benchmarks/validation.rds` and `challenge_panel.rds`. Then, from the repository root, run:

```sh
.venv/bin/python scripts/download_data.py msfootprints tiger_roads
mkdir -p data/raw/tiger
test -f data/raw/tiger/cb_2024_us_tract_500k.zip || curl -fL https://www2.census.gov/geo/tiger/GENZ2024/shp/cb_2024_us_tract_500k.zip -o data/raw/tiger/cb_2024_us_tract_500k.zip
Rscript prototypes/adu_uptake_benchmarks/footprint_experiment.R --prepare
.venv/bin/python -I prototypes/adu_uptake_ca/lot_features.py --state 17 --counties 031 --tracts-file data/cache/adu_benchmarks/footprint_tracts.txt --output-dir data/cache/adu_benchmarks/footprint_features --force
.venv/bin/python -I prototypes/adu_uptake_ca/lot_features.py --state 27 --counties 053 --tracts-file data/cache/adu_benchmarks/footprint_tracts.txt --output-dir data/cache/adu_benchmarks/footprint_features --force
.venv/bin/python -I prototypes/adu_uptake_ca/lot_features.py --state 37 --counties 063 183 --tracts-file data/cache/adu_benchmarks/footprint_tracts.txt --output-dir data/cache/adu_benchmarks/footprint_features --force
.venv/bin/python -I prototypes/adu_uptake_ca/lot_features.py --state 41 --counties 005 017 051 067 --tracts-file data/cache/adu_benchmarks/footprint_tracts.txt --output-dir data/cache/adu_benchmarks/footprint_features --force
Rscript prototypes/adu_uptake_benchmarks/footprint_experiment.R
Rscript prototypes/adu_uptake_benchmarks/footprint_challenge.R
.venv/bin/python -m pytest -q prototypes/adu_uptake_ca/tests/test_lot_features.py
```

The footprint download is approximately 13.7 GB; raw and tract feature files stay in the ignored data directories. The `--force` flag rebuilds these **partial-county** feature files if the benchmark tract list changes; they are kept separate from full-county California features. The Microsoft download script fetches the provider's current manifest, so a clean rerun may use a newer snapshot than this experiment's 2026-02-03 vintage. See the report for the temporal-leakage warning and source-reading limits.

## Current Housing Challenge model

The [six-place multilevel fit](output/challenge_multilevel.md) uses the cleaned existing-home classifications and the same eligible-home counts as the city panels. New-house projects are counted separately and excluded. After rebuilding the benchmarks with `model_non_ca_adus.R`, run `Rscript prototypes/adu_uptake_benchmarks/challenge_multilevel.R` followed by `Rscript prototypes/adu_uptake_benchmarks/fit_challenge.R` from the repository root. The main fit includes Chicago's North and Northwest pilot areas in 2022–25 (28 permits), Bend in 2020–24 and Portland in 2020–25. The [ordinance history](ordinance_timelines.md) explains the cutoff dates. The report compares alternative Oregon windows.

### Why only Raleigh and Durham identify the early ramp

The fit estimates first- and second-year adoption effects separately from the mature annual rate (year three onward). Only Raleigh and Durham have screened permit observations coded to those early phases: the model starts their clocks on July 22, 2020 and October 1, 2019, respectively. Their eligible existing-home permit records contribute 119 Raleigh and 205 Durham permits. The other four places help estimate the mature rate, but their selected observation windows do not provide comparable early years for this model. The six-place fit uses 1,194 existing-home permits overall; it does not fit a separate ramp for each city.

The exclusions reflect policy history and data limits, not evidence that the other places had no ramp:

- **Portland:** ADUs were allowed citywide well before the 2020–25 estimation window. Fee waivers and later rule changes created several possible starting points, rather than one comparable first year after legalization.
- **Minneapolis:** ADUs were legalized in 2014, then eligibility and parking rules changed in 2021. The selected model window is 2022–25; pre-2021 permits reflect a different policy regime and are not used as a comparable early-adoption phase.
- **Bend:** The 2020–24 window includes major state and local rule changes, while pre-2020 permit descriptions are mostly blank and earlier rules required owner occupancy and parking. The available record does not support a clean, screened early-versus-mature adoption path.
- **Chicago:** The North and Northwest pilot began in 2021, but only 28 eligible permits were observed over the four full years used in the fit. Those years are treated as mature-rate observations rather than used to estimate two additional early-year effects from a small pilot sample.

Thus, the app's early ramp is a pooled estimate from Raleigh and Durham, transferred to Illinois; it is not a measured Illinois response or a causal estimate of what a law change would do. Durham's expansion included some places where ADUs could already be built, and Raleigh's permissions vary by location, which further limits how literally to interpret the ramp.

## Deprecated four-city Illinois calibration

The [validation report](output/market_validation.md) compares models on omitted cities. The deprecated [Illinois projection](../adu_uptake_il/output/summary.md) uses the four-city pooled model without city indicators. The multilevel alternative uses a random city intercept. The older fixed-effects comparisons below depend on choosing a reference city.

Run the existing input preparation and `Rscript prototypes/adu_uptake_benchmarks/model_non_ca_adus.R` first to cache the screened panels. Then run `Rscript prototypes/adu_uptake_benchmarks/validate_markets.R` from the repository root with data.table, mgcv and jsonlite installed. This rebuilds the report and [frozen calibration](output/market_calibration.json). These outputs are historical only.

## Earlier standalone and fixed-effects comparisons

**Portland remains the closest standalone match to Chicago's observed total (`1.05×` after screening out new-house ADUs, vs. `0.93×` unscreened), while pooling single-ADU cities still stabilizes Sun Belt slopes.** Across Chicago's North and Northwest pilot areas (60,436 eligible single-family site-years, 2022–2025; 28 observed events), standalone Portland predicts **29.5** permit events (**1.05×**; **23.0** or **1.00×** in 2022–2024). Adding **Durham, NC** (`2020–2025`), **Bend, OR** (`2020–2024`), and **Minneapolis, MN** (`2022–2025`) tests Sun Belt, high-growth Oregon, and older Midwestern neighborhoods, while **Tempe, AZ** (`2025` onward) and **Evanston, IL** (`2021–2025`) provide descriptive comparisons.

## Direct comparison with Chicago, 2022–2025 and 2022–2024

North and Northwest had neither Chicago's owner-occupancy requirement nor its annual block cap. They contain 9,045 and 6,064 eligible single-family sites (**60,436** site-years over 2022–2025; **45,327** site-years and 23 observed events over common years 2022–2024).

### Four-year comparison (2022–2025)

| Source | Source rate per 1,000 per year | North (obs 19) | Northwest (obs 9) | Combined (obs 28) | Predicted / observed | Unclipped |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Chicago observed | 0.463 | 19 | 9 | 28 | — | — |
| Raleigh model | 0.353 | 92.3 | 59.0 | 151.3 | 5.40× | 405.8 |
| Durham model | 0.796 | 141.3 | 96.1 | 237.4 | 8.48× | 334.4 |
| Portland model | 0.660 | 16.8 | 12.7 | 29.5 | 1.05× | 29.5 |
| Seattle model | 2.320 | 81.9 | 64.0 | 145.9 | 5.21× | 148.6 |
| Minneapolis model | 0.096 | 4.7 | 2.7 | 7.4 | 0.26× | 7.4 |

### Common-years comparison including Bend (2022–2024)

Bend's single-ADU baseline ends in 2024 because Ordinance NS-2532 legalized two ADUs per lot effective July 18, 2025. Over 2022–2024 (23 observed events: 15 North, 8 Northwest), all six modeling cities have observed year effects:

| Source | 2022–24 rate per 1,000 | North (obs 15) | Northwest (obs 8) | Combined (obs 23) | Predicted / observed | Unclipped |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Raleigh model | 0.307 | 60.2 | 38.5 | 98.8 | 4.29× | 264.9 |
| Durham model | 0.833 | 110.9 | 75.4 | 186.3 | 8.10× | 262.4 |
| Portland model | 0.687 | 13.1 | 9.9 | 23.0 | 1.00× | 23.0 |
| Bend model | 1.638 | 63.9 | 39.8 | 103.6 | 4.51× | 102.5 |
| Seattle model | 2.265 | 60.0 | 46.9 | 106.8 | 4.65× | 108.8 |
| Minneapolis model | 0.099 | 3.6 | 2.1 | 5.7 | 0.25× | 5.7 |

### Pooled single-ADU models vs. Portland

**Why Sun Belt cities overpredict alone, and what pooling fixes.** In standalone models, **78.3%** of Chicago pilot site-years fall below Raleigh's minimum tract median year built (`1954`; `81.7%` below its 1st percentile `1959`), **76.5%** fall below Durham's (`1951`), and **63.4%** fall below Bend's (`1941`; `68.2%` below `1944`). Because newer Southern/Bend cities have steep negative age slopes fitted on post-1950 tracts, transferring them alone multiplies Chicago predictions by 4.3×–8.5×. By contrast, Portland (`1938–2012`), Seattle (`1938–2013`), and Minneapolis (`1938–2011`) cover **100%** of Chicago's housing-age distribution (`0.0%` below min).

Pooling single-ADU cities with city and year fixed effects (excluding Seattle's multiple-ADU/condo market) supplies pre-1950 support (`0.0%` out-of-sample) and eliminates the Sun Belt age extrapolation, cutting Raleigh's 2022–2025 prediction from 151.3 to **32.8** (**1.17×**) and Durham's from 237.4 to **57.7** (**2.06×**). At Portland's intercept, the 2022–2025 pool predicts **26.1** (**0.93×**; North 14.3, Northwest 11.8), and the 2022–2024 pool including Bend predicts **22.3** (**0.97×**; North 12.7, Northwest 9.6). However, city intercepts still span **6.2** (Minneapolis, **0.22×**) to **57.7** (Durham, **2.06×**) in 2022–2025 (and **69.0** for Bend in 2022–2024). The Illinois model now uses a common regression selected by held-out city tests; the frozen `market_calibration.json`, Illinois estimates (`prototypes/adu_uptake_il/`), and app stay at their pre-update snapshot pending review of the new-house-screened rates.

### Effect of removing new-house ADUs (±365 days)

| City (window) | Unscreened ADUs | New-house ADUs (±365d) | Existing-home ADUs | Share new-house | Rate before | Rate after | Change |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Portland (2018–2025) | 1,300 | 155 | 1,145 | 11.9% | 0.930 | 0.819 | -11.9% |
| Raleigh (2021–2025) | 204 | 40 | 164 | 19.6% | 0.400 | 0.321 | -19.6% |
| Seattle (2020–2025) | 4,489 | 2,192 | 2,297 | 48.8% | 4.428 | 2.266 | -48.8% |

- **Why Portland's Chicago match moved from `0.93×` to `1.05×` even as its citywide rate fell `-11.9%`:** New-house ADUs were concentrated in newer outer tracts, so removing them steepened Portland's negative housing-age slope (`-0.267` to `-0.339` per SD) and flattened its `share_sf_detached` slope (`+0.850` to `+0.671`), raising predicted uptake on Chicago's older housing stock.

## Gross Illinois projections

Annual permit events across 3,509,548 single-family homes, held at each model's 2025 year effect (before baseline subtraction, ramp, or completion rate; Bend is omitted because its single-ADU window ends in 2024).

| Model | Clipped | Unclipped |
| --- | ---: | ---: |
| Raleigh | 1,224 | 1,985 |
| Durham | 1,951 | 2,088 |
| Portland | 1,296 | 1,530 |
| Seattle | 11,975 | 15,973 |
| Minneapolis | 95 | 91 |

The prior California and four-city projections are deprecated.

**Under other building markets (assumed).** The rates are per eligible single-family home, not a share of baseline building, so nothing in this model ties ADUs to the market. The [market-environment presets](../market_environment/output/summary.md) assume ADU uptake moves with Illinois single-family building: 2,771 permits become about 2,200 in a 2009–13 style market and 2,650 in the 2015–19 apartment boom. A California check of ADUs against other building was tried and dropped ([abandoned ideas](../../docs/abandoned_ideas.md#market-environment-an-adu-elasticity-from-california)).

## Model and data

The [R script](model_non_ca_adus.R) fits separate city Poisson regressions and pooled city+year fixed-effects Poisson regressions with a log eligible single-family home offset. Predictors (`log_value`, `owner_share`, `share_sf_detached`, `share_ba_plus`, `median_yr_built`, `share_no_vehicle`) are standardized within each training sample; tract-clustered HC1 standard errors are reported in [non_ca_adu_summary.md](output/non_ca_adu_summary.md). For full legal histories, verbatim statutory/code quotes, and why each city's window starts where it does, see [ordinance_timelines.md](ordinance_timelines.md). Source-city exposure uses 2020–24 ACS single-family homes scaled by each tract's area share inside the 2023 Census place boundary, retaining tracts with ≥5% city area, ≥20 eligible homes, and complete covariates, and including zero-permit years.

- **Raleigh, NC (2021–2025):** [City permits](https://www.arcgis.com/home/item.html?id=c9f5941ac92a49328e19022212e4c390) inside city limits regardless of rental intent, in [zones](https://www.arcgis.com/home/item.html?id=6e03606265fc42f89e6be2f16b227f26) R-1, R-2, R-4, R-6, or R-10, with exposure scaled by those zones' share of residential land area. Concurrent new single-family builds (`±365` days on parcel `pin`) are screened using [Building_Permits](https://services.arcgis.com/v400IkDOw1ad7Yad/arcgis/rest/services/Building_Permits/FeatureServer/0) (`workclass IN ('New Residential Dwelling','New Single Family Dwelling','New Building ')` and `censuslandusecode = 101`; 5,556 rows from 2019 onward, avoiding `workclassmapped` which marks many `New Residential Dwelling` permits as `Existing`), excluding `40` of `204` modeled ADUs (`41` of `216` in-city; `39` within `±180` days) to leave `164` existing-home ADUs (`Raleigh` lacks a usable post-2019 residential demolition series).
- **Durham, NC (2020–2025):** [All building permits](https://webgis.durhamnc.gov/server/rest/services/PublicServices/Inspections/MapServer/12) from October 1, 2019 onward (39,837 records), combining `BLD_Type = Accessory Dwelling`, `PROJECT_TYPE` ADU tags, and description/project-name matches. Excludes voids/holds, negated mentions, solar/deck/contractor-change/demolition permits, concurrent new primary SFD builds (within ±180 days on `PIN15`/`PID`), non-single-family hosts (`Duplex`, `Townhouse`, `Unit C`), missing coordinates, out-of-city permits, and duplicate parcel permits (leaving 226 qualifying first-ADU permits; 74 conversions, 0 legalizations). Matching Raleigh's `PD` exclusion, intersecting with [Durham zoning](https://webgis.durhamnc.gov/server/rest/services/PublicServices/Planning/MapServer/12) excludes `PDR` (Planned Development Residential, `30.3%` of residential land under site-specific plans/HOAs, yielding `5` ADUs; plus `2` in `CG`/`CN`) from both permits and tract exposure (`49,646` eligible SF homes across `60` tracts; `219` standard-residential permits, `214` modeled). *Reconciliation note:* For Oct 1, 2019–Oct 1, 2023, `BLD_Type` + `PROJECT_TYPE` yields 193 issued records (174 in city) and description matching raises non-negated issued matches to 296 (264 in city; 147 after existing-SF eligibility filters). Durham's [Expanding Housing Choices Final Report](https://www.durhamnc.gov/DocumentCenter/View/53660/Expanding-Housing-Choices-Final-Report-PDF) (December 6, 2023; read, pp. 1–8) counts 232 ADU permits (`20` in full-year 2019, `30` in 2020, `62` in 2021, `49` in 2022, `71` through Oct 1, 2023; `95` EHC-enabled) across city and county while explicitly excluding ADUs permitted with new primary home construction; our 2023 count to Oct 1 (`72` excl. same-permit new SFD/duplex builds) matches closely, while earlier years reflect Jan–Sep 2019 permits and pre-2023 `Single Family House`/`Accessory Structure` coding before `BLD_Type = Accessory Dwelling` became standard in 2023.
- **Portland, OR (2018–2025):** [PortlandMaps ADU report](https://www.portlandmaps.com/reports/?type=accessory-dwelling-unit) with positive new units, Final/Issued/Under Inspection status, excluding 3+ unit subtypes and 9 `-REV-` revisions; recovers 58 locations by unique tax lot and omits 114 without reliable coordinates. Concurrent new single-family builds (`±365` days on tax lot / `PROPGISID1`, paired with [BPS_Thematic_Layers/MapServer/8](https://portlandmaps.com/arcgis/rest/services/Public/BPS_Thematic_Layers/MapServer/8), 3,584 rows, plus residential demolitions from `Public/BDS_Permit_Residential_Demo/MapServer/15`, 3,385 rows; excluding 6 standalone `NEW_UNITS == 1` ADUs coded as `Single Family Dwelling` and deduplicating `mhld` cottage clusters by `PROPGISID1`) removes `155` of `1,300` modeled ADUs (`154` within `±180` days; `17` same-permit), leaving `1,145` existing-home ADUs.
- **Bend, OR (2020–2024):** [Permit points](https://services5.arcgis.com/JisFYcK2mIVg9ueP/ArcGIS/rest/services/Permit_Applications_Point/FeatureServer/0) for ADUs (`UseDesc = Accessory Dwelling Unit` and manufactured ADUs) plus new SFD permits from July 2019 onward. Of 297 initial 2020–2024 new-construction ADU records, 285 had issued/closed/finaled status and 238 remained after the ±180-day `TAXLOT` new-SFD screen (244 after ±90 days; all 6 extra matches in 91–180 days were confirmed concurrent SFD+ADU builds). Adding manufactured ADUs and qualifying additions while excluding non-ADU/reissue/duplicate-`TAXLOT` records yields 241 qualifying permits (239 in modeled tracts; 51 conversions, 8 legalizations). Year 2025 (31 pre-July 18, 17 post-July 18) is separated because [Ordinance No. NS-2532](https://bendoregon.gov/wp-content/uploads/2025/12/NS-2532-Ordinance.pdf) (adopted June 18, 2025; read, pp. 1–40; see also p. 30 historical ADU chart `2000–2023`) legalized two ADUs per single-unit lot (`800` sq ft max first ADU, `500` sq ft max second ADU, no parking requirement, sewer-capacity screen, excluding middle-housing land divisions and cottage developments).
- **Seattle, WA (2020–2025):** Combined [DADU](https://www.arcgis.com/home/item.html?id=f59b69f4089448a68a0dedbd7dcf98a9) and [AADU](https://www.arcgis.com/home/item.html?id=b64a1cf17e0a4223a408e411a15029ae) records in NR/SF zones (`81.7%` of residential land area; excludes `125` ADUs in Lowrise `LR`/`L` zones alongside `14.3%` ACS 1-unit attached homes against the citywide `168,957` ACS `sf_homes` denominator; high-uptake two-ADU comparison). Concurrent new single-family builds (`±365` days matched by `DevSite_ID`, then normalized `Address`, plus `PRMT_NR` same-permit match) from Seattle's `Residential_Building_Permits_Issued_and_Final/FeatureServer/0` and `Residential_Building_Permits_Issued_not_yet_complete/FeatureServer/0` (11,595 raw new-SFD rows deduplicated by `PRMT_NR`, plus 5,947 demolition rows) exclude `2,192` of `4,489` modeled ADUs (`2,179` within `±180` days; `1,517` sharing `PRMT_NR`), leaving `2,297` existing-home ADUs.
- **Minneapolis, MN (2022–2025):** Preserved 553-row local candidate export from [CCS Permits](https://services.arcgis.com/afSMGVsC7QlRK1kZ/arcgis/rest/services/CCS_Permits/FeatureServer/0) (source count 553 verified, plus live checks of all `Res` `Conversion` and `Accessory`-occupancy permits since 2022 showing zero untagged ADUs), alongside dated new-SFD (`841` rows) and SFD-wrecking (`660` rows) extracts from the same service (`2015–2026`). Removing trade permits (56 in 2022–2025), commercial/adult-daycare false matches (40), expired/cancelled permits (8), negated mentions (25), repairs/non-unit edits (7), new-primary SFD builds (5), duplex/TFD/multifamily hosts (12), and prior-parcel duplicates (2) leaves **35** qualifying first-ADU permits (`0.096` per 1,000 SF homes/year across 91,116 SF homes; 9 internal conversions, 26 detached/addition units, 4 legalizations). Under the same rules over `2016–2025`, qualifying ADUs dropped from `26, 22, 25, 18` (`2017–2020`) to `9, 10, 7, 10, 8` (`2021–2025`), matching Metropolitan Council totals (`12` in 2022, `8` in 2023 via search summary); Minneapolis kept owner-occupancy and deed-covenant rules on internal ADUs even after dropping owner-occupancy for detached/attached units in March 2021, while cold-climate detached construction costs (`$150k–$400k+`) limit feasibility relative to West Coast markets.

### Descriptive comparisons (not modeled)

- **Tempe, AZ (2025 onward):** [ADU permits](https://services.arcgis.com/lQySeXwbBg53XWDi/arcgis/rest/services/ADUPermits/FeatureServer/0) (156 total records; only one full year in 2025 plus partial 2026). Excluding removed/non-issued records, renewals/remodels (4), new primary SFDs (3), `R-2` (`1`: `BP251279` at `936 E WEBER DR`, an existing SF conversion allowed under AZ HB 2720 in `R-2`), second/RE permits (1), blank zoning (`5` located inside Tempe), and missing coordinates (2) leaves 24 located `R1-*`/`AG` first-ADU permits in 2025 across 39,443 ACS SF homes (`20.0%` attached; **0.608** per 1,000, or 31 = **0.786** per 1,000 including blank-zone/unlocated SF-zone rows).
- **Evanston, IL (2021–2026 YTD):** [Accela portal](https://aca-prod.accela.com/EVANSTON/Default.aspx) lacks bulk export and work-description keyword search, and detail pages (`CapDetail.aspx`) are gated by Cloudflare bot verification. Under Zoning Code Section 6-4-6-10, ADUs are legal citywide in `R1–R6` with no minimum lot size or owner-occupancy requirement; transit proximity (`TODArea`) only waives the 1-space parking mandate (`41` of `49` parcel-matched `2021–2026` YTD ADUs are outside `TODArea`, spanning `R1`: `20`, `R3`: `14`, `R4a`: `6`, `R5`: `5`, `R2`: `3`, `R4`: `1`). Across `2021–2026` YTD (through Dec 15, 2026), `DETACHED ADU` (`62` rows: `33` issued/completed, `8` expired, `8` in review/pending, `13` `TMP` drafts) and `INTERIOR ADU` (`39` rows: `17` issued/completed, `9` in review/pending, `13` `TMP` drafts) total **50** issued/completed ADUs (`7, 3, 10, 14, 11` in `2021–2025`, plus `5` in `2026` YTD). Joining pre-ADU `2020` Cook County Assessor classes (`ptaxsim.db`) matches `45/45` `2021–2025` permits and shows **28** (`21` Detached, `7` Interior) were on pre-existing single-family parcels (`class 202–210, 234, 278`), **16** (`8` Detached, `8` Interior) on existing `class 211` (`2–6`-flat) properties, and **1** (`25INTA-0578`) on `class 315` (`531 Hinman Ave`) — yielding a single-family-only `2021–2025` rate of **0.439** per 1,000 ACS SF homes/yr (**0.553** per 1,000 of `10,121` Cook 2020 SF parcels) vs. **0.705** dividing all `45` ADUs by `12,758` ACS SF homes. Kept descriptive pending a FOIA request (kept locally, not in the repository) for permit issue dates and work descriptions.

## ADUs built with new houses

[`new_home_adu_rate.R`](new_home_adu_rate.R) estimates the share of new single-family houses (permitted 2020–2024) that get an ADU on the same parcel within ±365 days—or describe an ADU inside the house permit itself—for Portland (`17.5%`, `161/919` lots), Raleigh (`1.0%`, `36/3,625`), Seattle (`61.2%`, `1,143/1,867` sites; `97.2%` on condo/plat sites vs. `34.4%` fee-simple), Minneapolis (`1.9%`, `6/323`), Durham (`0.9%`, `38/4,085`), Bend (`2.0%`, `46/2,293`), and California (`3.6%`, `5,915/164,167`; `20.4%` in LA County) ([results](output/new_home_adu_summary.md)). This is a separate pathway from the existing-home rates above and is not yet in the Illinois estimates.

- **Consistent existing-home screening above:** All six modeling cities now exclude ADUs built with a new house (Durham, Bend, Minneapolis, Portland, Raleigh, and Seattle).
- **Lot-sharing and same-permit effects:** Counting each taxlot or development site once collapses multi-house parent lots such as Portland `MHLD` cottage clusters (`1,422` raw permits on `919` taxlots; `11.8%` permit-level) and Seattle condo/unit-lot developments (`2,272` raw permits on `1,867` sites), whereas Raleigh has `3,647` raw permits on `3,625` unique PINs.
- **Durham's 119 "new-primary" exclusions are not 119 paired ADUs.** Many are duplexes in the Ascend Brightleaf Casitas development, matched on the word "casita". They were already excluded from the 214 modeled permits.

## Reproduce the comparison

Run from the repository root with `.venv/bin/python`, `curl`, and the R packages `data.table`, `sf`, `tigris`, `tidyverse`, `lubridate`, `sandwich`, `lmtest`, and `testthat`.

```sh
.venv/bin/python -I prototypes/adu_uptake_benchmarks/prepare_inputs.py
Rscript prototypes/adu_uptake_benchmarks/model_non_ca_adus.R
Rscript prototypes/adu_uptake_benchmarks/new_home_adu_rate.R
Rscript prototypes/adu_uptake_benchmarks/tests/test-benchmarks.R
```

Existing snapshots (`raleigh/raleigh_adu_permits.csv`, `portland/portland_adu_permits.csv`, `seattle/seattle_*.csv`, `minneapolis/minneapolis_adu_permits.csv`) and dated exports (`durham/`, `bend/`, `tempe/`, plus the dated `*_new_sfd_permits_*.csv` and `*_demo_permits_*.csv` files) are preserved automatically if already present.

The Portland ADU report needs a PortlandMaps API key to download, so `data/portland_adu_permits.csv.gz` holds a trimmed copy of it (4,953 records, saved 2026-12-15), which `prepare_inputs.py` unpacks when no local export is present. To update it, export the full table from the [report page](https://www.portlandmaps.com/reports/?type=accessory-dwelling-unit) and replace the file with the same columns.

## Other reference data

| Source | Original inventory | Coverage caveat |
| --- | --- | --- |
| Austin, TX (Socrata `qsf3-fhnv`) | 3,244 ADU permits, 1993–2026 | ADU tags decline after HOME Phase 1 merged ADUs into two- and three-unit rules. |
| Massachusetts (EOHLC `ADUSurveyResults_2026Midyear`) | 2,824 applications and 2,084 approvals, 2025 through June 2026 | Statewide survey under the Affordable Homes Act. |

### Pew Charitable Trusts, October 2026

The [Pew report](https://www.pew.org/en/research-and-analysis/reports/2026/10/accessory-dwelling-units-can-meaningfully-boost-housing-supply) covers 346 large U.S. cities using proprietary ATTOM permit data (residents and new 1–2 unit permits as denominators rather than SF stock):

| Ordinance group | Cities | 2025 ADU permits per 100,000 residents | ADU share of permits in one- and two-unit structures |
| --- | ---: | ---: | ---: |
| Permissive | 158 (46%) | 81 | 45.1% |
| Permissive outside California (subset) | — | 26 | 11.2% |
| Restrictive | 118 (34%) | 7 | 3.9% |
| No ordinance or prohibited | 70 (20%) | 1 | 0.4% |
