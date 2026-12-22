# Indiana

First-pass port of the Illinois method. Run from the repository root:

```
python scripts/download_data.py acs_b25001      # once; other inputs are already under data/raw
Rscript states/run_state.R in
```

Results: `output/summary.md` (headline table, sensitivities, limits), plus `baseline.csv`, `adu_*.csv`, `fees_*.csv`,
`parking_*.csv`, `middle_*.csv`, `elasticity_estimates.csv`. Configuration: `state.yml` and the Indiana overrides in
`local_parameters.yml`. What is still borrowed or unverified: `LOCAL_INPUTS.md`.
Code is shared: `../_template/R/`. See `../README.md` for labels and how states are added.
