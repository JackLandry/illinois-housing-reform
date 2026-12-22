# Rebuilding the estimates from source data

This page explains how to go from a fresh copy of the repository to the model results the app and reports show, what that needs, and where the rebuild is still incomplete. It also says what would have to change to run the method for a state other than Illinois.

Running the app needs none of this. The app reads committed result tables and works offline (see the [README](../README.md)). This page is for someone who wants to check how those tables were made, or remake them.

## In short

```bash
sh scripts/setup.sh
```

```bash
Rscript scripts/setup-r.R
```

```bash
bash scripts/rebuild.sh --check
```

```bash
bash scripts/rebuild.sh
```

**Nothing has to be saved by hand.** Inputs are downloaded automatically or included as frozen tables. One of those is Portland's ADU permit report, which a script cannot download without a PortlandMaps API key, so the repository holds [a copy](../prototypes/adu_uptake_benchmarks/data/portland_adu_permits.csv.gz) saved on December 15, 2026, trimmed to the columns the scripts read. The `shared` stage unpacks it.

1. `scripts/setup.sh` creates the Python environment from the pinned `requirements.txt`.
2. `scripts/setup-r.R` installs the R packages at pinned versions (see [Pinned R packages](#pinned-r-packages)).
3. `bash scripts/rebuild.sh --check` reports missing prerequisites for the default stages and suggests commands to produce them. Use `bash scripts/rebuild.sh --check app` for the optional app export. It runs nothing.
4. `scripts/rebuild.sh` downloads the public data, then runs the model stages in dependency order. Each stage checks its own inputs first and stops with a clear message if one is missing.

To rerun only part of it, name the stages, for example `bash scripts/rebuild.sh outcomes market`. They always run in pipeline order, whatever order you type them. `--list` prints every command without running anything.

## Prerequisites

| What | Version used | Why |
|---|---|---|
| R | 4.5.2 (CI pins the same) | All current models |
| Python | 3.14 (3.15 also works: the December 18, 2026 clean run used it) | Data download script, ADU city-panel preparation |
| Node.js | 18 or later | App tests only |
| GDAL, GEOS, PROJ, udunits | Any recent | Needed by the R packages `sf` and `units` for map data. macOS: `brew install gdal geos proj udunits`. Ubuntu: `sudo apt-get install libgdal-dev libgeos-dev libproj-dev libudunits2-dev` |
| `curl`, `unzip`, `bunzip2` | System | Downloads and unpacking |
| Disk | About 40 GB free | Measured on the December 18, 2026 clean run: 34 GB for the repository after the rebuild, of which 31 GB is downloaded data. The largest pieces are the ACS summary file (12 GB), PTAXSIM (9.4 GB unpacked), land cover (3.6 GB) and the Census address counts (2.9 GB). The demolition step uses about 3 GB of temporary space on top. The pinned R packages take 0.4 GB. |

**Time.** Measured on the December 18, 2026 clean run, on a home connection and an Apple-silicon laptop: about two hours for the downloads, most of it the 12 GB ACS summary file, and about 40 minutes for the model stages (shared and transit about 23 minutes, parking 3, fees, ADU, outcomes and market about 14). These are single-run times, interrupted by the fixes listed below, so treat them as rough.

## Pinned R packages

R has no `requirements.txt`, so the pinning works differently. Posit Package Manager keeps a frozen copy of CRAN for every day. `scripts/setup-r.R` installs from the copy dated in [`scripts/r-snapshot-date.txt`](../scripts/r-snapshot-date.txt) (currently 2026-12-15). Installing from a frozen copy gives the same version of every package, and of every package they depend on, on any machine and on any later date. On Linux the copy also serves prebuilt binaries, which keeps CI fast.

- [`scripts/r-packages.csv`](../scripts/r-packages.csv) lists the 37 packages the code uses directly, with their pinned versions, licenses and the folders that use them.
- `Rscript scripts/setup-r.R --tests` installs only what the test suite needs. CI uses this.
- `Rscript scripts/setup-r.R --check` compares what is installed with the pinned versions and changes nothing.
- `Rscript scripts/r_dependencies.R` regenerates the package list and the [R dependency inventory](R_DEPENDENCIES.md) after code changes. To move to a newer snapshot, edit the date and rerun it, then rerun the tests.

`setup-r.R` also pins every package those 37 depend on, all the way down (113 more on the current snapshot). R's installer adds a missing dependency but leaves an installed one alone even when it is too old: on the developer's machine it kept `rlang` 1.1.7, and the snapshot's `httr2` 1.3.0, which needs `rlang` 1.3.0 or later, then failed to load. The script now compares each dependency with the snapshot and reinstalls the ones that differ. It also raises R's download time limit from 60 seconds to 30 minutes, because large packages such as `sf` and `terra` took longer than a minute to arrive from the snapshot server and were silently skipped.

**Reproduced under the snapshot.** The committed results were produced on the developer's machine, where many packages are older than the snapshot (for example `data.table` 1.17.8 against 1.18.6.1). On December 18, 2026 every model stage was rerun from a fresh copy of the repository with all 150 packages at their snapshot versions, installed into a separate library. The headline results came out the same apart from small changes that trace to newer source data, not to package versions (see [Clean-checkout run](#clean-checkout-run-december-18-2026)).

## The stages

| Stage | What it runs | What it produces |
|---|---|---|
| `download` | `scripts/download_data.py` (17 sources), the Cook County Assessor download, five model download scripts (Chicago permits and zoning, Cook County parcels, vacant-lot sales, new-home sales and rents, resales), and the Chicago ADU sources (`chicago-adus/scripts/rebuild_inputs.sh download`) | Everything under `data/raw/`, plus dated source folders in `chicago-adus/` |
| `shared` | Completion timing, the tract cost screen, vehicles per adult, transit frequency, the 2026 parking-law footprint, the Chicago ADU permit matches and eligible sites, and the ADU city panels | Inputs used by several reforms |
| `transit` | The Chicago calibration, lot and block models and the statewide block projection | `prototypes/tod_il/output/` |
| `parking` | Permits by place, new-home placement, the voluntary-parking curve and the statewide run | `prototypes/parking_il/output/` |
| `fees` | Land prices, demolitions, apartment sites, home values and the fee model | `prototypes/fees_il/output/` |
| `adu` | Rebuild six original panels and Illinois inputs, combine with frozen extra markets, fit the pooled model and simulate all three scenarios | `prototypes/adu_uptake_benchmarks/output/statewide_scenarios.{md,json}` |
| `middle` | [Missing middle](../prototypes/missing_middle/statewide/policy.md): `run_policy.R` evaluates limits of two, four and six homes and writes the central six-home summary, using shipped aggregate inputs and shared completion timing | `prototypes/missing_middle/statewide/output/policy_*.csv` and `implied_scaled_summary.csv` |
| `outcomes` | Puts every scenario, now including Missing Middle, and the baseline on the same outcome (net homes finished); needs `middle` | `prototypes/outcomes_il/output/` |
| `market` | The four building-market presets for all five reforms, plus the [annual and five-year results](../prototypes/market_environment/README.md#reading-the-annual-export) (`results_table.csv`) and comparison tables | `prototypes/market_environment/output/` |
| `app` | Rewrites the app’s generated data files, including the fee grid and county property-tax inputs. **Runs only when named.** | `app/*.js` data files |

The order matters because the stages feed each other. Transit needs the parking-law footprint from `shared`. Parking needs the Chicago projects from `transit`. Fees need both, plus the Census place table (`data/cache/il_bps_places_2021_2025.csv`) that the parking stage writes. `outcomes` needs all five reforms, including `middle`.

Optional checks and sensitivity scripts, such as the fee model's holdout tests and the parking placement checks, are not part of the rebuild. Each model's README lists them.

## Reproducing the reviewed fee estimates

By default, the fees stage fetches current Chicago demolition and construction permits. To compare with the reviewed app using the same raw files and upstream stages, run the following from the repository root.

```bash
FEE_TEARDOWN_SNAPSHOT=1 bash scripts/rebuild.sh fees outcomes market
CHECK_MODEL_OUTPUTS=1 sh scripts/test.sh
Rscript scripts/test-r.R
```

The switch reads [eight aggregate estimates](../prototypes/fees_il/chicago_teardown_snapshot.tsv) from the reviewed fee run’s `demolition_chicago.csv`. They cover two building sizes and four demolition lookback periods. The script still recomputes regional open-land adjustments, building mix, price feedback and timing. The switch has no effect on transit or other live inputs.

The December 21 review found that the three-year small-building estimate rose from 778.21 to 779.66 demolished homes per 2,979 new homes. Using live records gave 10,637 net permits and 7,556 net homes finished for the fee cut in the Current market. The reviewed figures are 10,639 and 7,558. Both versions give 7,600 finished homes at headline precision.

## Optional transit checks

Six tests need outputs outside the standard analytical rebuild. After the main stages, generate the tract comparison, transit geography and suburban Cook validation inputs before rerunning the R suite.

```bash
Rscript prototypes/tod_il/extrapolate_tod_il.R
Rscript prototypes/tod_il/run_transit_scopes.R
Rscript prototypes/tod_il/get_suburban_cook.R
Rscript prototypes/tod_il/compare_cook_zoning.R
Rscript prototypes/tod_il/validate_suburban_cook.R
Rscript scripts/test-r.R
```

The geography check uses the full-pace gain as a share of gross permits for comparison with earlier transit work. Policy comparisons in the shared market table use net permits after the response ramp and divide by current-law net permits.

## Where the rebuild is incomplete

**Live sources (a rerun can give different numbers).** These are fetched from services that publish only their current version, so a rerun later gets newer records than the committed results used:

| Source | Used by | Version in the committed results |
|---|---|---|
| City permit portals for Bend, Durham, Minneapolis, Portland, Raleigh, Seattle and Tempe | ADU benchmark panels | Dated exports from December 15, 2026 are kept in `data/raw/adu_benchmarks/` on the developer's machine and reused when present. A clean checkout fetches current records, except Portland's ADU report (see [In short](#in-short)). |
| Chicago ADU applications and permits, Cook County parcels and buildings, City zoning | ADU model's Chicago pilot areas; transit lot model and calibration | Applications, parcels and zoning from October 18, 2026; permit matches from October 28. Only the reports in `chicago-adus/` are committed, because the data files are large. A clean checkout builds a new dated snapshot, and the models read the newest one ([how](../chicago-adus/README.md#what-the-statewide-models-need-from-here)). |
| Chicago building permits and zoning (city data portal) | Transit calibration, completion shares | Pulled 2026; see [data provenance](DATA_PROVENANCE.md) |
| GTFS feeds of 26 transit agencies | Transit frequency, parking-law footprint | The selected feed files and SHA-256 checksums are recorded in the tracked transit-frequency summary. The raw archives remain gitignored; select the same dated folder with `GTFS_DIR` and bundle the chosen files with `python scripts/archive_gtfs_snapshot.py` to preserve an exact local input snapshot. Some feeds are stale at the source. |
| RTA People Over Parking Act map layers | Checking the parking-law footprint | Downloaded 2026-11-13 |
| Census compiled permit file | Parking permits by place, the Census place table, ADU places file | Committed results used `BPS_Compiled_File_202608.zip`. Census renames the file at each update and no longer serves the old one; a download on December 18, 2026 got `BPS_Compiled_File_202609.zip`. The scripts read the newest compiled file present. A notice Census posts with the file (dated November 25, 2026) says production of this Master File is on hold after the September 2026 update, so `202609` may stay the latest. |

**Inputs frozen in the repository.** These were derived once and committed, so the rebuild reads them instead of remaking them:

| Input | Why it is frozen | To remake it |
|---|---|---|
| Regional supply elasticities (0.970 Cook, 0.982 collar counties, 2.393 elsewhere) in `prototypes/fees_il/assumptions.yml` | Re-deriving them needs the Baum-Snow and Han replication files, which are on Google Drive behind a link on the authors' page, with no direct download | Download the files listed in [the supply elasticity README](../prototypes/supply_elasticity/README.md) into `data/raw/baum_snow_han/` and run `Rscript prototypes/supply_elasticity/check_census.R` |
| [Pooled ADU donors](../prototypes/adu_uptake_benchmarks/pooled_donors.tsv.gz) | 299 extra markets. The live model refits using this aggregate snapshot and the six original markets. Refreshing it requires the research panels, including California’s permit table (`python scripts/download_data.py hcd_apr`). | [Inputs and scenario export](../prototypes/adu_uptake_benchmarks/README.md) |
| ADU closeout timing in `prototypes/adu_uptake_il/completion_cohorts.json` | Built from Austin, Seattle, Minneapolis and Portland closeouts | Run `python scripts/download_data.py austin_adu seattle_adu`, then the calibration in [Permit-to-completion validation](permit_to_completion_validation.md). Minneapolis comes from the `shared` stage and Portland from the frozen copy in the repository |

## Clean-checkout run, December 18, 2026

The full sequence was run from a fresh clone of commit `5ed03b4` into an empty folder, with the pinned Python and R packages installed into their own environment and library. In the first pass two sets of local files were copied in, because no stage produced them: the city ADU permit exports in `data/raw/adu_benchmarks/` and the Chicago ADU pilot files. A second pass, later the same day, removed that shortcut (items 7 to 10). The Portland report was still saved by hand in that run; a frozen copy was added to the repository on December 21.

**What broke and was fixed**, in the order the run hit it:

1. `setup-r.R`: eight large packages timed out on R's 60-second download limit; then the snapshot's `httr2` would not load over an older installed `rlang`. Fixed as described under [Pinned R packages](#pinned-r-packages).
2. `download_data.py`: the Census server dropped the 12 GB ACS summary file mid-transfer (curl error 92), which curl's ordinary retry does not cover. Downloads now retry on every error and resume from the partial file.
3. The compiled Census permit file had been renamed (`202608` to `202609`). The two scripts that read it and the input check now take the newest file present.
4. `rebuild.sh` ran `completion_timing.R` before `chicago_ever_built.R`, whose output it reads. The order is swapped.
5. The parking scripts wrote to `prototypes/parking_il/output/`, which is not in git and so did not exist. They now create it.
6. `data/cache/il_bps_places_2021_2025.csv`, read by the fee model and the cost check, had no script that made it. `parking_il/build_places.R` now writes it from the same Census records. Rebuilt from the `202609` file it has the same 933 places and matching permit counts and populations for every place in both files; suburban Cook County's 2021–25 permits in buildings of five or more homes, the figure the fee model uses, are 2,829 in both. Three places differ in name or county between the two Census files.

The second pass started from another fresh clone with neither set of files:

7. **Chicago ADU inputs.** Nine scripts in `chicago-adus/` make the files the models read, but they had to be run by hand, and the readers named fixed dates such as `processed_20261018`. `chicago-adus/scripts/rebuild_inputs.sh` now runs them, and the readers take the newest folder. It takes about 15 minutes.
8. **Retired City download address.** Chicago's portal stopped serving its bulk `rows.csv` exports (error 410). The application download now uses the portal's API. It returns the same 1,038 historical applications as the October export.
9. **County parcel query.** The first page of parcels timed out on the County portal. The script now gives that query an upper bound, which takes 10 seconds instead of failing.
10. **City ADU permits.** Four of the seven cities could not be fetched by the script as written. Minneapolis, part of Raleigh and part of Tempe had no download at all, and the Raleigh and Seattle downloads left out columns the models read. All now download, using the queries recorded with the original files. Minneapolis returns the same 553 permits.

**Historical six-place verification (before the pooled update).** With every city's permits downloaded again (Portland's report excepted), the six-place model gives the same 2,771 additional permits and 1,916 completions, and its training data and [report](../prototypes/adu_uptake_benchmarks/output/challenge_multilevel.md) are identical. One Raleigh permit from December 2025 has since left that city's list, but it was issued after Raleigh's modeled window, which ends in July 2025. The Chicago rebuild finds the same 28 permits over 60,436 eligible site-years in the North and Northwest pilot areas, and the same 55,197 eligible single-family sites across all five. Comparison fits in the [benchmark summary](../prototypes/adu_uptake_benchmarks/output/non_ca_adu_summary.md), which do not feed the estimate, move by up to about 3%.

**How the results compare.** The rebuilt outputs were compared with those committed at `5ed03b4`. The five-year statewide results did not change for ADUs, development fees or the baseline. Two moved slightly:

| Scenario | Committed | Rebuilt | Why |
|---|---:|---:|---|
| Transit-oriented density, net extra permits (3–4 stories, current market) | 3,794 | 3,783 | Transit schedules (GTFS) downloaded on December 18 rather than November 11; 14 fewer tracts pass the transit screen (1,419 against 1,433) |
| Parking reduction, net homes finished | 35 | 36 | The newer Census permit file |

These differences describe the historical rebuild at that revision. For the current comparison, rebuild parking to export `annual_inputs.csv` and rebuild the fees stage before the market stage so `fee_range.csv` includes building shares for each response case. Run `CHECK_MODEL_OUTPUTS=1 node --test app/tests/model.test.js` after generating the shared results table.

**Things a rebuild changes or cannot reach:**

- **Transit schedules age.** `build_frequency.R` measures service on a fixed reference Wednesday (November 18, 2026). Feeds downloaded later may no longer include that date; the script then uses each feed's nearest typical Wednesday and lists it as stale. On December 18 that applied to 13 agencies including CTA and Pace, against 4 in the committed run.
- **Optional checks drop out of committed reports.** `prototypes/market_environment/output/summary.md` loses its "proportional scaling against a rerun of the fee model" section, because `check_fee_rerun.R` is optional and not part of the rebuild.
- **Download failures that do not matter.** The download script reports failures for the BLS occupational wage files (blocked, 403), some Census metro-area permit files (rate-limited, 429), one Census documentation page (404) and five agencies' own GTFS links. No model reads the first three, and each of those five agencies' feeds came through from its second source.
- **The ADU model stops if its history changes.** `challenge_multilevel.R` requires exactly 28 Chicago permits and 60,436 site-years, and one known borderline Raleigh permit. If a city later revises those records, the script stops for review instead of quietly changing the estimate.
- **Other retired downloads.** The optional National Transit Database download (`download_data.py ntd`) uses the same kind of retired address and now fails. No model reads it.
- **Tests that still skip after a full rebuild.** Six transit tests: one needs `il_tract_tod_projections.csv` from `extrapolate_tod_il.R`, which the rebuild does not run, and five need optional validation scripts.


## Using the method for another state

The Challenge favors methods that can be applied in states with less complete data. A portable version of the method in [`states/`](../states/README.md) takes the state as a setting and has been run for Indiana as a first pass: the baseline, ADUs, fees, transit and parking, but not Missing Middle. The main Illinois code described on this page is separate and still names Illinois or its Census code (17) in about 230 lines across 63 files. What follows sorts the inputs by how easily they carry over, so a reader can judge the effort.

**National data that works for any state as is.** Census Building Permits Survey (baseline permits, market presets, permits by place); ACS 5-year tables (vehicles, tenure, home values, rents); Census address-count files (removals and placement of new homes); TIGER boundaries and 2020 blocks; the 2020 redistricting file; NLCD land cover; FHFA house price index and land prices; BLS; EPA Smart Location Database; Census construction timing (by region). For these, porting means changing the state code in the download and filter steps.

**Parts that transfer as estimated relationships, not data.**
- **ADUs.** The model is already estimated on cities outside Illinois (305 markets across seven states). For another state it needs only that state's ACS tract traits and a list of places where ADUs are already legal. This is the scenario that carries over most easily.
- **Transit density.** The block model is calibrated on Chicago. Another state would reuse those estimates and supply its own transit stops (GTFS, published for most agencies) and blocks. Whether Chicago's response fits a smaller metro is an open question, and it is the same question this model already faces downstate.
- **Fees.** The supply elasticities come from a national study of metro tracts (Baum-Snow and Han), so they exist for other states' metro areas. Rural areas would use a regional value as Illinois's "elsewhere" does.

**Illinois-specific inputs that another state would need to replace.**

| Input | Used for | Substitute in a state with less data |
|---|---|---|
| Illinois property transfer declarations (MyDec) | New-home sale values in the fee model | ACS owner-reported home values by tract (not tested as a replacement here). Some states, often called non-disclosure states, do not publish sale prices at all (general knowledge, not checked for this project). |
| Cook County Assessor and PTAXSIM | Lot sizes in the Chicago transit calibration | Not needed outside the calibration city |
| List of places that already ended parking minimums | Leaving them out of the reform | A list for the other state. Parking built today comes from Census renter vehicles, so local ratios are not needed |
| The 2026 Illinois parking law's transit footprint | Separating existing law from the reform | The other state's own law, or none |
| Chicago's share of permits ever built | Completions | Reuse Chicago's shares; the model already applies them statewide |

## Related files

- [`scripts/rebuild.sh`](../scripts/rebuild.sh): the stages and their input checks
- [`scripts/download_data.py`](../scripts/download_data.py): automated downloads; `--list` shows every source
- [Data provenance](DATA_PROVENANCE.md): source, version, access date and terms of each dataset
- [R dependency inventory](R_DEPENDENCIES.md) and [Disclosures](DISCLOSURES.md#r-packages-and-the-dependency-license-rule): package licenses and how the license rule is handled
