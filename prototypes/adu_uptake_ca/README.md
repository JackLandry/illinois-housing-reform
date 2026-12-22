# Archived California ADU prototypes

> **ARCHIVED / exploratory.** These California analyses informed earlier Illinois model iterations and optional building-footprint experiments. They do not generate the current Illinois statewide ADU estimate. The current estimate uses the six-place benchmark model in `../adu_uptake_benchmarks/`.

## What remains live

`build_tract_panel.py` is retained as a shared data helper: active `prototypes/adu_uptake_chicago/build_panel.py` and `prototypes/adu_uptake_benchmarks/prepare_inputs.py` import its `covariates()` function to construct ACS tract/place characteristics. It is an input utility, not a live California estimator. Other scripts in this directory are standalone experiments, historical California fits, source cleaning, or optional footprint preparation; none is called as a production estimator by `scripts/rebuild.sh`.

| Script family | Role | Status |
|---|---|---|
| `add_tracts.py`, `scag_land_use.py`, `tag_sf_*.py`, `lot_features.py` | Geocode/tag California permit records and derive experimental parcel/lot features. | Exploratory/archived; footprint analysis only. |
| `build_tract_panel.py`, `fit_tract_model.py`, `uptake_ca.py` | Build and fit the former California tract model. | Shared ACS helper remains imported; the former estimator is archived. |
| `fit_municipal_models.py`, `compare_footprint_features.py` | Compare municipal and footprint feature specifications. | Archived research comparisons. |
| `*.R` | Parcel/proxy, tract-regression, and permit-cleaning sensitivity analyses. | Exploratory / historical. |
| `tests/test_lot_features.py` | Tests the optional geospatial lot-feature helper. | Optional experiment test; not a current-model test. |

Run commands and path constants are in each script. Python scripts use the repository's pinned `.venv` dependencies. These studies use California HCD permit records and additional geospatial inputs; source details and reading limitations are recorded in their output reports and `docs/adu_lit_review.md`. Do not treat their coefficients as causal effects or as current Illinois assumptions.

## Historical assumptions and limitations

The old tract panel used California permit events and ACS 2020–24 single-family homes as a fixed exposure across permit years. Some archived versions used a weak single-family proxy based on event counts rather than parcel land use. Several California features use building-footprint/land-use data as proxies, not assessor-confirmed property eligibility. The shared `covariates()` helper uses Census ACS table fields; its calculations and state/level arguments are documented in `build_tract_panel.py`.

Python line counts in the California directory range from 51 to 270 lines per file; the larger archived files are `lot_features.py` (270) and `fit_municipal_models.py` (218), with `build_tract_panel.py` (169) retained as a shared helper. The combined geospatial feature workflow and its source-specific schemas make a wholesale R rewrite inappropriate without a separately verified parity test. No conversion was attempted.
