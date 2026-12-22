# Fee elasticity geography (research comparison)

Does the geographic level of the supply elasticity (region, county, tract) change the Illinois fee-cut estimate? Plan: `docs/fee_elasticity_geography_plan.md`. This folder changes no production assumption, published result or app export.

Run from the repository root, after `prototypes/fees_il/run_fees.R`:

1. `Rscript prototypes/fees_il/elasticity_geography/01_calibrate.R` - county elasticities and tract allocation (checks that county rates reproduce the frozen regional coefficients).
2. `Rscript prototypes/fees_il/elasticity_geography/02_locations.R` - maps today's permit locations to 2000 tracts (downloads the Census 2000-2010 relationship file `il17trf.txt` to `data/raw/tiger/`, gitignored).
3. `Rscript prototypes/fees_il/elasticity_geography/03_compare_models.R` - runs Models 1-3 and writes `output/comparison.md`, `scenario_totals.csv`, `county_type_results.csv`, `coverage_audit.csv`.

Tests: `Rscript -e 'testthat::test_file("prototypes/fees_il/tests/test-geography.R")'`.

Tract-level files stay in the gitignored `data/cache/fees_il/elasticity_geography/`.

## Judgment calls (assumed, not estimated)
- Extreme county: elasticity above 5 (flagged, tested by dropping them).
- Pooling strength k: median positive tract permit count 2001-2010; tested at half and double.
- Negative pooled tract rates are floored at 0, then rescaled so each county's historical-permit-weighted mean equals its county rate; rescaling outside 0.2-5 is rejected.
- Tract value index (exploratory only) is bounded to 0.5-2.

## Source gaps
- Baum-Snow and Han (2024): their tract data are used as provided.
- Census 2000-2010 relationship file and 2020-2010 `tab20` file: used through their documented overlap columns (housing-unit and land-area).

## Extensions (04 and the later scenario rows in 03)
- `04_uncovered_rates.R` builds alternative rates for counties with no county coefficient (Cook/collar low bound, pooled calibrated mean, regression on Census characteristics with leave-one-out shrinkage). Run it before 03.
- 03 also runs direct tract estimates (pooling strength near zero) and capped versions. Uncapped direct tract rates are not credible (see `output/comparison.md`).
