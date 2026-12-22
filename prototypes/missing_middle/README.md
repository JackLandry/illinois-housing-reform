# Portland historical sites

See the [Chicago and Portland zoning response test](profitability/revised/zoning.md) for the comparison of model predictions with observed development.

See the [Chicago profitability test](profitability/README.md) for the comparison of doing nothing with building one to six homes.

See the [Evanston lot comparison](evanston_comparison.md) for a preliminary suburban zoning and construction check.

Start with [where Chicago is a useful comparison](local_evidence.md) for the regional evidence and updated scenarios.

See the [two-to-six-home and development frequency scenarios](options.md) for the expanded suburban analysis.

See the [suburban duplex calibration](suburban.md) for the sales-based sensitivity analysis.

See the [local permit baseline](permit_anchor.md) for Chicago zoning responses applied to Illinois one-unit construction.

See the [statewide TOD comparison](statewide_tod.md) for the full-eligibility test including vacant land.

See the [Chicago statewide comparison](chicago.md) for the Illinois replacement scenarios and transit sensitivity tests.

December 17, 2026. Supersedes the historical data availability discussion in [the feasibility memo](../../docs/missing_middle_feasibility.md). Run from the repository root with the project Python environment and curl.

```sh
.venv/bin/python prototypes/missing_middle/portland_zoning.py
.venv/bin/python prototypes/missing_middle/portland_lots.py
.venv/bin/python prototypes/missing_middle/check_portland_sites.py
```

Local files are in data/raw/portland_rip, with per-layer source metadata alongside the GeoPackages. Tax lot pages use data/cache/portland_rip. Start with fresh directories for a new source vintage. All geometries are stored in EPSG 2913 (feet).

[City zoning archive](https://www.portlandmaps.com/arcgis/rest/services/Public/PPD_Zoning_Archive/MapServer) counts matched distinct object IDs. Raw snapshots preserve geometry issues. The site screen repairs zone geometry before assigning zones to interior points.

| File stem | Layer | Coverage | Polygons | Invalid |
|---|---:|---|---:|---:|
| zoning_2019 | 194 | Aug 21 2018–Feb 29 2020 | 8,220 | 24 |
| zoning_2021_07 | 182 | Mar 1–Jul 31 2021 | 8,445 | 24 |
| zoning_2021_08 | 183 | Aug 1 2021–Jun 30 2022 | 9,172 | 30 |
| zoning_2022_07 | 184 | Jul 1–Sep 30 2022 | 9,468 | 26 |

[WFGPDX public RLIS copy](https://www.arcgis.com/home/item.html?id=98f29d0316a341269bf0156f5ff0edc2) filtered to JURIS_CITY = PORTLAND. Item created July 2020, modified November 2020. [Service](https://services8.arcgis.com/FlKEUjdJWqEzc2F6/arcgis/rest/services/RLIS_Taxlots/FeatureServer/0) last edit October 2021. Latest sale December 2019, 31 records built in 2020, none later excluding 539 coded 9999. Treat as circa 2020 with unverified geometry vintage. Confirm against Metro RLIS before causal analysis. Do not redistribute the raw copy without verifying terms.

taxlots_wfg.gpkg contains 231,180 distinct TLIDs, including 161,902 SFR and 12,291 VAC. Of 431 invalid geometries, five fall in these categories. site_screen.gpkg keeps 174,188 valid SFR/VAC polygons with zoning fields and z overlay flags by date. Each map uniquely matches 174,185 points. Verify split zoning by intersection before assigning treatment. Tax lot area is a proxy for legal lot area. Verify exceptions and preexisting permissions.

Counts below require SFR, unchanged base zone across four snapshots and no z overlay in either reform snapshot. Below includes cutoff minus 250, above includes cutoff but excludes cutoff plus 250. Buffered counts omit lots within 10 sq ft of cutoff, inclusive.

| Zone | Threshold | Below | Above | Buffered below | Buffered above |
|---|---:|---:|---:|---:|---:|
| R5 | 4,500 | 2,079 | 2,377 | 1,626 | 2,043 |
| R7 | 5,000 | 673 | 555 | 256 | 323 |
| R2.5 | 3,200 | 370 | 734 | 338 | 718 |

Post-reform zone stability is a diagnostic sample restriction only. Freeze the causal sample using pre-reform rules, retain later changes as outcomes, and count applications by original site before judging statistical power. See [permit linkage and power results](threshold_results.md).

[Longitudinal results and reproduction steps](longitudinal.md)

[Counterfactual city comparison](counterfactual.md)

## Status, scope, and reproducibility

This directory is an **exploratory / illustrative research area**, not a stage in
the canonical rebuild. `scripts/rebuild.sh` does not invoke any code here, and
none of the Python or R scripts here is part of that command's dependency chain.
The scripts are retained to show how local evidence, scenario sensitivities and
validation checks were assembled; their generated CSVs, plots and Markdown
interpretations are intermediate research artifacts, not automatic app inputs
or independently validated forecasts. The README and linked analysis notes are
the explanation of the assumptions. Do not treat a script's output as an
updated challenge estimate unless it has been reviewed and explicitly integrated
into the canonical model.

The Python files are exploratory/acquisition utilities. They are **not being
converted** into rebuild steps. Their module headers label them archived or
illustrative, identify the input type and output role, and link back here. Some
query live public endpoints, so rerunning them may produce different results.
R scripts below support the exploratory calculations and figures, but are also
not invoked by `scripts/rebuild.sh`.

Run any command from the repository root, after satisfying its inputs. Python
scripts may require packages listed in the repository's existing environment;
no additional dependency is implied by this map. The command at the top of this
README includes some manually sequenced Portland utilities; it is not a full,
clean-checkout rebuild contract. Consult each linked analysis note for required
prior outputs and source vintages. Source URLs in code or notes identify the
reported authority; this directory index does not independently re-verify every
source's full terms, update history, or data quality.

## Script map

### Python exploratory and acquisition scripts

| Script | Purpose and inputs | Outputs / where to read results |
| --- | --- | --- |
| `check_feeds.py` | Queries public Portland and Minneapolis permit feeds to inspect the available records. Observed feed fields; query dates and filters are analyst choices. | Aggregate diagnostics to stdout; no raw applicant records are saved. See `local_evidence.md`. |
| `check_portland_sites.py` | Checks the Portland zoning/site layers and candidate-site screen. Inputs are downloaded zoning and tax-lot layers; spatial rules are assumptions. | Local diagnostics/intermediates; see `threshold_results.md`. |
| `portland_zoning.py` | Acquires historical Portland zoning snapshots from the public map service. | Raw layer snapshots and service metadata under `data/raw/portland_rip`; source tables are described in the existing README text above. |
| `portland_lots.py` | Acquires the public RLIS tax-lot layer and filters Portland lots. | Tax-lot cache/GeoPackage under `data/cache/portland_rip`; use the recorded vintage cautiously. |
| `portland_permits.py`, `portland_demos.py` | Acquire Portland permit and demolition records for exploratory replacement-site analysis. | Local raw/cache inputs used by the longitudinal build; see `longitudinal.md`. |
| `longitudinal.py` | Groups permit/demolition events into annual site-year observations. Observed records are combined using assumed linkage, cohort and site eligibility rules. | Site-year/intermediate CSVs used in `longitudinal.md` and the illustrative Illinois arithmetic. |
| `comparison.py` | Compares local permit activity and zoning groups to assess possible comparison samples. | Intermediate comparison outputs; see `counterfactual.md`. |
| `local_evidence.py` | Aggregates local project counts and observed unit mixes to inform transfer sensitivity. | Evidence tables; see `local_evidence.md`. |
| `thresholds.py` | Constructs Portland parcel samples around lot-size zoning thresholds. | Threshold sample intermediates; definitions and limitations are in `threshold_results.md`. |
| `suburban.py`, `suburban_sites.py`, `suburban_options.py` | Explore suburban site evidence, matching, market response and alternative scenario assumptions. Inputs combine observed local records with estimated/assumed filters and response parameters. | Suburban/options tables and estimates; see `suburban.md`, `evanston_comparison.md`, and `options.md`. |
| `house_demo.py` | Tiny illustrative helper for a user-supplied demonstration description. | Printed example only; not a model. |
| `illinois/blocks.py`, `illinois/collar.py`, `illinois/collar_update.py`, `illinois/cook.py` | Prepare or query block, county and Cook County inputs for exploratory Illinois comparisons. | Local intermediate input tables; see `illinois/README.md`. Exact input vintages and service queries are in each script. |
| `illinois/cook_sales.R`, `illinois/cook_sales_lib.R` | Inventory selected 2021–25 Cook MyDec residential filings and link candidate sales to 2025 assessor characteristics and parcel locations. | Aggregate coverage tables and a first-decision note; transaction records and the manual review queue stay under ignored `data/raw` and `data/cache`. See `illinois/README.md`. |
| `illinois/prior.py`, `illinois/compare_sites.py` | Match comparison-prior data and compare candidate sites. | Matching/comparison intermediates; see `illinois/README.md`. |
| `illinois/estimates.py` | Calculates exploratory Illinois response estimates from prepared evidence. Observed site inputs are combined with analyst-selected radius, cap, weighting, transfer and retention settings. | Estimated scenario tables; see `illinois.md`. These settings are not fitted statewide reform effects. |
| `profitability/revised/download.py` | Acquires inputs for the revised Chicago profitability check. | Local raw/cache data for that prototype; source and method discussion in `profitability/revised/README.md`. |

### R calculation and validation scripts

| Script | Role and main inputs | Outputs / documentation |
| --- | --- | --- |
| `chicago.R` | Chicago comparison and replacement-site scenario calculation; combines observed TOD/site inputs with assumed eligibility and transfer mechanics. | Scenario/comparison tables; `chicago.md`. |
| `evanston_comparison.R` | Compares permit records with assessor changes using explicit linkage and sample rules. | Evanston comparison and validation CSVs; `evanston_comparison.md`. |
| `frequency.R` | Sensitivity to local site-activation frequency and development mix. | Frequency/mix CSVs; `options.md`. |
| `local_support.R` | Summarizes evidence supporting or challenging local transfer assumptions. | Support and validation tables; `local_evidence.md`. |
| `permit_anchor.R` | Scales illustrative replacement effects to observed Illinois one-unit permit/removal baselines. | Permit-anchor scenario outputs; `permit_anchor.md`. |
| `plot_comparison.R`, `plot_portland.R` | Plot previously generated comparison and Portland longitudinal outputs; no new causal evidence is created. | Diagnostic figures; `chicago.md` and `longitudinal.md`. |
| `statewide_tod.R` | Tests statewide expansion of a transit-oriented screen as a comparison/diagnostic, not as the canonical TOD model. | Statewide comparison tables; `statewide_tod.md`. |
| `statewide/run.R`, `statewide/tests.R` | Standalone Illinois Missing Middle scenario using existing aggregate inputs, explicit working assumptions and shared completion timing. | Generated statewide, annual, regional and sensitivity tables plus a limitations report under `statewide/output/`; see [`statewide/README.md`](statewide/README.md). Not part of the app or canonical rebuild. |
| `threshold_power.R` | Computes a design/power sensitivity for the parcel-threshold sample using selected event rates and effect sizes. | Power diagnostics; `threshold_results.md`. Rates and target effects are assumptions, not estimated causal effects. |
| `profitability/prepare.R`, `profitability/model.R`, `profitability/diagnostics.R`, `profitability/validate.R` | Prepare inputs, estimate project feasibility, summarize diagnostics and compare predictions to observed project outcomes. | Intermediate/profitability/sensitivity/validation CSVs; `profitability/README.md`. |
| `profitability/revised/inputs.R`, `history.R`, `cost_check.R`, `size.R`, `probability.R`, `compare.R`, `zoning.R` | Revised inputs, historical checks, cost/size/probability models and Chicago/Portland zoning comparisons. Observations, fitted quantities and policy rules are separated in the linked notes and code. | Revised intermediates, diagnostic CSVs and comparisons; `profitability/revised/README.md` and `profitability/revised/zoning.md`. |

### Not part of this directory

`scripts/download_data.py` is the sanctioned multi-source downloader and is
documented in its module docstring. `scripts/download_cook_assessor.py` is a
live input stage in `scripts/rebuild.sh`. `scripts/chicago_replacement_units.py`
and `scripts/download_obi_zoning.py` are explicitly marked archived/exploratory;
neither is invoked by the canonical rebuild. The OBI downloader is referenced by
the optional archived California ADU prototype (`prototypes/adu_uptake_ca/tag_sf_obi.py`),
which is not a canonical Illinois stage. The Chicago diagnostic is cited in
`docs/BASELINE_TREND_METHODS.md` as a one-off analysis, not a build step. The
Cook Assessor downloader remains a live rebuild input and is not archived.
