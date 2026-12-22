# baseline_il: ARCHIVED first-pass baseline

**Status: archived.** This folder is not run by `scripts/rebuild.sh`, and no script, document table or app file reads its outputs (checked by searching the repository for `baseline_il`; the only references are the method note [`docs/BASELINE_TREND_METHODS.md`](../../docs/BASELINE_TREND_METHODS.md) and a plan item in [`docs/outcome_definitions_plan.md`](../../docs/outcome_definitions_plan.md)). It is kept because that method note cites its numbers.

**What it does.** `baseline_il.py` differences statewide Census Address Count List (ACL) housing-unit totals between snapshots (December 2023, 2024, 2025 and July 2023 to 2026) to get Illinois net housing-unit change per year. It then compares that with Building Permits Survey (BPS) gross permitted units and ACS 1-year housing units, and projects the central trend (mean annual change) with a low/high range over 5 years. Result recorded in the method note: about 37,400 net units a year, range 23,800 to 47,000.

**Why archived.** The model's baseline is now measured in permits and completions by structure type, with completion lags and removals, built in [`prototypes/outcomes_il/`](../outcomes_il/) and [`prototypes/completion_timing/`](../completion_timing/). This script's net-unit trend is a cross-check on that baseline, not an input.

**Running it anyway** (Python, not part of the documented R workflow): `python scripts/download_data.py addcount bps`, then `python prototypes/baseline_il/baseline_il.py`; tests: `pytest prototypes/baseline_il`. Assumptions are in `assumptions.toml`.
