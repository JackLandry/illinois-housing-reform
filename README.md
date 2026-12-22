# Illinois Housing Reform Simulation

How many more homes could Illinois finish by 2031 under five proposed housing reforms? This simulation compares each reform with current law across 3,265 census tracts. Change the assumptions or the building market to see how the statewide estimates move.

**Try the tool offline.** Download and unzip the repository, then open [app/index.html](app/index.html) in a browser. No installation or account is required. Start on **Compare**, open a reform to change an assumption, then return to Compare and expand **All results in a table** to download the CSV.

[Policy brief](docs/submission/policy_scenario_comparison.pdf) · [Worked examples](docs/scenarios_explained.md) · [Documentation and code map](docs/README.md) · [Tests](#run-and-test-the-app-snapshot) · [Rebuild guide](docs/REBUILD.md)

## Challenge deliverables

See [section 7 of the Official Rules](project%20rules/Official%20Rules.md), the [submission files and export instructions](docs/submission/README.md) and the [GitHub release checklist](docs/REPO_SETUP_GUIDE.md).

| Deliverable | Where | Status |
|---|---|---|
| Interactive tool | [`app/index.html`](app/index.html): download the repository and open the file in a browser, or run `sh scripts/run.sh` ([guide](app/README.md)) | Ready |
| Slide deck (PDF, up to 30 slides) | [slides.pdf](docs/submission/slides.pdf) (28 slides) | Draft for review |
| Demo video (up to 5 minutes) | Recording pending ([script](docs/submission/demo_script.md)) | **Pending** |
| Model & Assumptions Overview (up to 25 pages) | [PDF](docs/submission/model_and_assumptions_overview.pdf) (24 pages) or [web version](docs/MODEL_AND_ASSUMPTIONS.md) | Ready |
| Policy Scenario Comparison (up to 4 pages) | [PDF](docs/submission/policy_scenario_comparison.pdf) (4 pages) or [web version](docs/POLICY_SCENARIO_COMPARISON.md) | Ready |
| Source code and license | This repository, under [Apache 2.0](LICENSE); [setup and tests](#run-and-test-the-app-snapshot), [model rebuild](docs/REBUILD.md) | [Verify public access and scans](docs/REPO_SETUP_GUIDE.md) |
| Software bill of materials (SBOM) | [sbom.spdx.json](docs/submission/sbom.spdx.json), exported from GitHub's dependency graph December 21, 2026. GitHub does not detect R packages, so those are in [R dependencies](docs/R_DEPENDENCIES.md) | Ready |
| Data provenance | [docs/DATA_PROVENANCE.md](docs/DATA_PROVENANCE.md) | Ready |
| Disclosures (AI tools, services, dependencies) | [docs/DISCLOSURES.md](docs/DISCLOSURES.md) | Ready |

## What this tool does

Under current law and current market conditions, Illinois would add an estimated **85,118 net homes in 2027–2031** if the 2022–25 housing stock trend continued. The table shows how much each reform would add to that baseline. Reforms can affect the same projects, so **do not add the rows**.

| Benchmark reform | Additional net homes finished | Sensitivity range in homes | Additional net permits |
|---|---:|---:|---:|
| [Development fees cut from $50,000 to $25,000 per unit](prototypes/fees_il/README.md) | 7,558 | 4,291–11,044 | 10,639 |
| [Missing Middle, up to six homes](prototypes/missing_middle/statewide/implied.md) | 5,483 | 906–15,051 | 14,266 |
| [Accessory dwelling units](prototypes/adu_uptake_benchmarks/output/statewide_scenarios.md) | 4,317 | 1,819–10,464 | 6,269 |
| [Transit-oriented density, 4–5 stories](prototypes/tod_il/README.md) | 3,432 | 1,414–8,412 | 7,124 |
| [Parking requirement reduction](docs/parking_model_explained.md) | 31 | 8–105 | 49 |

Each range varies [assumptions specific to that reform](app/README.md#the-range-on-the-page) while holding the market fixed. The [four-market comparison](prototypes/market_environment/output/comparison_tables.md) shows what changes in a downturn or apartment boom. The [underlying CSV](prototypes/market_environment/output/results_table.csv) includes annual and five-year estimates.

A permit can lead to construction after 2031 or never result in a finished home. Redevelopment can also remove existing homes. See [how we count homes](docs/MODEL_AND_ASSUMPTIONS.md#what-we-count) and the [baseline calculations](prototypes/outcomes_il/output/summary.md).

## Validation

How well do the models predict outcomes in places they haven't seen? Across ten Chicago areas held out one at a time, the transit model predicted 3,423 homes against 3,405 observed. Large local errors canceled out. In seven cities that changed parking rules, the commuting model predicted parking reductions about as well as the average reduction in the other six cities.

The [validation summary](docs/MODEL_AND_ASSUMPTIONS.md#how-well-do-the-models-predict-observed-outcomes) covers the baseline and all five reforms. The [detailed reform checks](docs/reform_validation_results.md) explain what the comparisons can tell us and where evidence is still thin, especially for the response to a $25,000 fee cut.

## Run and test the app snapshot

Run commands from the repository root. Each section below can be used independently.

| Task | Command | Requirements |
|---|---|---|
| Serve the app at [localhost](http://127.0.0.1:8000) | `sh scripts/run.sh` | Python 3. Stop with Ctrl-C. |
| Test the app alone | `node --test app/tests/*.test.js` | Node.js 18+ |
| Install Python dependencies in `.venv` | `sh scripts/setup.sh` | Python 3.14+ and internet access |
| Test Python prototypes and the app | `sh scripts/test.sh` | Python setup above and Node.js 18+ |

The [app guide](app/README.md) explains the controls, the alternative parking baseline and how to refresh the generated files.

### R model tests

The current models use R. Install the [system prerequisites](docs/REBUILD.md#prerequisites) first. CI uses R 4.5.2 and a [dated package snapshot](docs/REBUILD.md#pinned-r-packages).

```sh
Rscript scripts/setup-r.R --tests
Rscript scripts/test-r.R
```

[CI](.github/workflows/ci.yml) runs both test suites on pushes and pull requests. Some R tests need generated tables and will skip on a fresh checkout. The full app comparison runs in CI using the aggregate tables included here. Run it locally before or after a rebuild with the following command.

```sh
CHECK_MODEL_OUTPUTS=1 node --test app/tests/*.test.js
```

## Rebuilding the models

Read the [rebuild guide](docs/REBUILD.md) before downloading data. Allow about 40 GB of free space. The rebuild downloads public inputs automatically and uses frozen copies for some sources, including [Portland’s ADU report](prototypes/adu_uptake_benchmarks/data/portland_adu_permits.csv.gz). Live sources can change over time. The default rebuild leaves the app unchanged.

```sh
bash scripts/rebuild.sh --list   # Show commands in dependency order
bash scripts/rebuild.sh --check  # Identify missing inputs
```

## Data

Inputs include public Census ACS, Building Permits Survey, FHFA, BLS, and local
sources. Raw data is not committed. `scripts/download_data.py` (`--list` shows
every source) and the download stage of `scripts/rebuild.sh` fetch them into the
gitignored `data/raw/`. A few derived inputs are frozen in the repository
instead; [Rebuilding the estimates](docs/REBUILD.md#where-the-rebuild-is-incomplete)
lists them. See [data/README.md](data/README.md) for
sources and sizes, and [docs/DATA_PROVENANCE.md](docs/DATA_PROVENANCE.md) for
provenance and unverified terms.

## Further reading

- [Documentation and code map](docs/README.md) connects each reform to its implementation, tests and supporting studies.
- [Indiana example](states/README.md) applies the baseline and five reforms to a second state.
- [Participant Handbook](project%20rules/Participant%20Handbook.md) defines the challenge benchmarks. The [Official Rules](project%20rules/Official%20Rules.md) take precedence.

## License

This project is licensed under the **Apache License 2.0** (see [LICENSE](LICENSE)). The license covers this project's code, not the source data, which keeps its own terms ([data provenance](docs/DATA_PROVENANCE.md)). [Disclosures](docs/DISCLOSURES.md) lists dependency licenses and the exceptions.

## Team

Jack Landry ([@JackLandry](https://github.com/JackLandry)). All contributors must agree to the license and the challenge's [Official Rules](https://housingchallenge.turnout.rocks/rules.html).
