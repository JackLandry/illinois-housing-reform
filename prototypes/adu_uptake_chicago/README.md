# Chicago ADU pilot analysis

## Pipeline status and order

`bash scripts/rebuild.sh` invokes `build_panel.py` during the `shared` stage. It creates `data/cache/chicago_adu_tract_panel.csv`, which is an input to the current benchmark challenge model. The pipeline does **not** call `fit_model.py` or `compare_california.py`; those are archived research comparisons and their reports do not determine the current statewide result.

| Script | Purpose and inputs | Outputs / execution |
|---|---|---|
| `build_panel.py` | Links Chicago ADU construction-assumption projects to the ordinance-stage property stock, Census tracts, ACS characteristics and assessor housing features. Inputs are dated files produced by `chicago-adus/scripts/rebuild_inputs.sh`, Census TIGER tracts, ACS 2020–24 tables, and the 2026 Cook County residential-characteristics extract. | Live `shared` stage. Run `python scripts/rebuild.sh shared` or `.venv/bin/python -I prototypes/adu_uptake_chicago/build_panel.py`. Writes the panel, project audit and metadata under `data/cache/`. |
| `fit_model.py` | Fits a descriptive Poisson model with eligible site-years as an offset; compares feature sets by holding out whole community areas. | Archived model comparison; writes `output/chicago_adu_model.*`. |
| `compare_california.py` | Applies the legacy California fit to Chicago pilot tracts and compares unadjusted and pilot-calibrated predictions. | Archived cross-check; writes `output/california_pilot_comparison.md`. |

## What the live panel counts

A row represents an ordinance stage × tract × housing type × calendar year. `eligible_sites` counts eligible sites; multiplying by the fractional year exposure (`observed_years`) produces site-years. For example, 100 eligible sites exposed for six months contribute about 50 site-years. `units` counts application-reported units associated with the selected construction permits; it is not a verified occupancy/completion count. The panel separately records units flagged as legalizations and Pilot-to-Expansion carryovers. Missing unit counts remain zero in the count field and are explicitly audited upstream rather than imputed.

Spatial points are assigned to Cook County Census tracts in projected coordinates. Community areas are used as held-out validation groups, not as the model's policy geography. Tract-level assessor summaries use single-family sites with one parcel PIN and one building card; matched outcome sites are excluded to avoid using the outcomes in the tract predictors. Garage and basement flags are descriptive proxies, not eligibility rules.

The active panel is an observed-data assembly, not a causal estimate. The assumed construction date comes from permit matching; eligibility comes from the ordinance/assessor screening pipeline; tract/ACS and property attributes are observed or derived. The statewide challenge model and its uncertainty/sensitivity discussion are documented in the [benchmark README](../adu_uptake_benchmarks/README.md) and its generated report.

## Conversion assessment

`build_panel.py` is the live Python panel builder (191 lines). It depends on geospatial point-in-polygon and nearest-neighbor joins plus helper logic in `chicago-adus/scripts/analyze_development_rates.py` and `prototypes/adu_uptake_ca/build_tract_panel.py`. No R translation is used in the pipeline: conversion has not been verified against the existing CSV output, so the Python implementation is retained. The standalone fit and California comparison (307 and 158 lines) are archived rather than converted because they are non-pipeline exploratory analysis.
