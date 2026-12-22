# Documentation and code map

Start here to find your way around the repository. It separates the documents a reader should read first from working notes, and it says which code feeds the final numbers.

For the interactive tool, see the [app guide](../app/README.md). For the PDFs, demo script and export commands, see the [submission folder](submission/README.md).

## Methods and evidence

| Document | What it is |
|---|---|
| [MODEL_AND_ASSUMPTIONS.md](MODEL_AND_ASSUMPTIONS.md) | Technical companion: method, equations, assumptions (each labelled observed, estimated or assumed), limits. |
| [POLICY_SCENARIO_COMPARISON.md](POLICY_SCENARIO_COMPARISON.md) | Plain-language comparison of the reforms. |
| [scenarios_explained.md](scenarios_explained.md) | Each benchmark scenario, step by step. |
| [DATA_PROVENANCE.md](DATA_PROVENANCE.md) | Every data source, how it is retrieved and its limits. |
| [REBUILD.md](REBUILD.md) | Clean checkout to results: setup, stages, what is incomplete, using another state. |
| [ASSUMPTIONS_REGISTER.md](ASSUMPTIONS_REGISTER.md) | Working note: every weakly sourced assumption, its source or lack of one, and a priority ranking. |
| [research_simulation_literature_review.md](research_simulation_literature_review.md) | Cross-scenario review of ex-ante housing policy simulation methods, evidence, and transfer limits. |
| [DISCLOSURES.md](DISCLOSURES.md) | AI assistance, external services, licenses. |
| [R_DEPENDENCIES.md](R_DEPENDENCIES.md) | Pinned R packages and licenses. |

[Validation results](reform_validation_results.md) report the completed checks. The [validation plan](reform_validation_plan.md) records the original proposals. Dated plans, self-assessments and exploratory notes may describe earlier versions.

## Code map

Run `bash scripts/rebuild.sh --list` from the repository root to see the commands in order. Despite the folder name, `prototypes/` contains the current Illinois models alongside earlier work. The [rebuild stages](REBUILD.md#the-stages) identify which scripts feed the estimates.

| Stage | Folders | Language |
|---|---|---|
| Download | `scripts/download_data.py`, `scripts/download_cook_assessor.py`, `chicago-adus/scripts/` | Python (downloaders), R |
| Shared inputs | [Completion timing](../prototypes/completion_timing/completion_timing.R), `cost_gap_il`, `parking_demand`, `transit_frequency_il`, `adu_uptake_chicago`, `adu_uptake_benchmarks` (`prepare_inputs.py`) | R, plus Python for the two ADU panel builders |
| Transit-oriented density | [`prototypes/tod_il`](../prototypes/tod_il/README.md) | R |
| Parking | [`prototypes/parking_il`](../prototypes/parking_il/README.md) | R |
| Development fees | [`prototypes/fees_il`](../prototypes/fees_il/README.md), `fee_proforma`, `new_construction_values_il`, `supply_elasticity` | R |
| ADUs | [`prototypes/adu_uptake_benchmarks`](../prototypes/adu_uptake_benchmarks/README.md) | R |
| Missing Middle | [`prototypes/missing_middle/statewide`](../prototypes/missing_middle/statewide/README.md) | R |
| Outcomes and market | [Net homes finished](../prototypes/outcomes_il/outcomes.R), [market scenarios](../prototypes/market_environment/README.md) | R |
| App | [App guide](../app/README.md) (reads committed result tables, works offline) | JavaScript |
| Second-state example | [`states/`](../states/README.md) (portable version of the method, run for Indiana) | R |

**Not part of the final numbers.** Superseded or illustrative work is marked ARCHIVED in its file header and README: `prototypes/baseline_il`, `adu_uptake_ca`, `adu_uptake_il`, parts of `parking_demand`, and the earlier pilots and Python in `missing_middle` outside its `statewide` folder.

## Language mix

R holds the models. Python remains for data download, the Chicago ADU panel builders (`build_panel.py`, `prepare_inputs.py`) and archived prototypes. The cost screen was converted to R and checked against the Python output (largest difference 2e-4, from rounding).

## Reading the code

Every live script opens with a header: purpose, inputs (observed, estimated or assumed), outputs, its place in `rebuild.sh`, the document it supports and how to run it. Assumptions live in each folder's `assumptions.yml` where one exists. Where a value's source could not be found, the comment says "source not documented".

## Optional analyses outside the benchmark results

For the separate Indiana parking exploration, after the national data downloads
and `Rscript states/run_state.R in baseline`, run
`Rscript states/explore_parking_vehicles.R in`. It compares ACS household vehicles
with local minimums without changing the headline or app; see
[the state documentation](../states/README.md). Its focused tests run with
`Rscript -e 'testthat::test_file("states/_template/tests/test_parking_vehicles.R")'`.

For the same 5+-home-building exploration in Illinois, run
`Rscript prototypes/parking_il/explore_vehicle_gap.R` after its current-law
parking rebuild. It uses native Illinois tract economics and transit exemptions,
not the portable state's borrowed averages; see
[the Illinois parking README](../prototypes/parking_il/README.md#household-vehicle-gap-5-buildings-only-explored-december-20-2026).

For the archived California regional ADU permit screen, run
`Rscript prototypes/adu_uptake_ca/screen_existing_home_adus.R` after the HCD
Table A2 input and SCAG/OBI tagged permit caches exist. It excludes same-parcel
SFD permit pairs and unusable APNs from those regional samples; it does not
change the current Illinois estimate. See the [screen results and limitations](ca_adu_regional_permit_screen.md).
