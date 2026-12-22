# Archived Illinois ADU projection

> **ARCHIVED / superseded.** `apply_il.py` is a historical three-design projection. It is not called by `scripts/rebuild.sh` and does not produce the current Illinois ADU estimate. The live statewide estimate is built by `prototypes/adu_uptake_benchmarks/` and reported in `output/challenge_multilevel.md`.

## Files and data flow

| File | Role | Status |
|---|---|---|
| `apply_il.py` | Applies California-derived tract rates, removes existing legal-place activity, applies an adoption ramp and completion schedule, and writes historical Illinois tables. | Archived; retained for reproducibility. |
| `assumptions.toml` | Historical scenario, already-legal-place, baseline, ramp, calibration and completion inputs read by `apply_il.py`. | Historical assumptions; not current defaults. |
| `completion_cohorts.json` | Permit-to-completion cohorts from four municipalities. The current challenge model still reads this file for completion timing. | Shared live input for completions. |
| `tests/test_apply_il.py` | Focused tests for the historical projection mechanics. | Historical behavior only. |

Run the legacy tests from the repository root with `python -m pytest prototypes/adu_uptake_il/tests/test_apply_il.py`. To regenerate the superseded output, first run the historical California fit and then `.venv/bin/python prototypes/adu_uptake_il/apply_il.py`; this is not part of the current rebuild.

## Historical assumptions versus mechanics

The TOML file holds scenario rates, California year effects, legal-place shares and observed baseline rates, the assumed five-year adoption ramp, and Chicago's pilot counts. `apply_il.py` does the mechanics: it allocates relative tract propensity while holding a statewide rate fixed, subtracts modeled activity in places where ADUs are already allowed, and convolves annual permits with the completion-lag shares. For example, a permit in year 1 contributes to year-1 completions by lag 0, to year-2 completions by lag 1, and so on; completions beyond the fifth reporting year are not counted in the five-year total.

These are historical point scenarios, not causal estimates or current policy forecasts. Their original rates came from a California model and the assumptions file; the provenance of individual place-level baseline-rate estimates is described in the old output report, and should not be read as a current source-backed estimate.
