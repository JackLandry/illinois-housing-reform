# Tests of the R models behind the headline results. Install the pinned
# packages first with `Rscript scripts/setup-r.R --tests`.

# Purpose: run focused R tests for the active model and scenario code.
# Inputs: R source/tests and the pinned package set; tests use fixture/available data as declared by each test.
# Outputs: test results to stdout; no intended model-output changes.
# Pipeline: verification only, not a rebuild stage.
# Documentation: README.md. Run: Rscript scripts/test-r.R (install with Rscript scripts/setup-r.R --tests).
# Exit status: 0 when all selected tests pass; nonzero on missing packages or test failure.
# 1. Fail early with a setup command if the documented test dependency set is incomplete.
packages <- c("data.table", "jsonlite", "readxl", "sf", "testthat", "tidyverse", "yaml")
missing <- packages[!vapply(packages, requireNamespace, logical(1), quietly = TRUE)]
if (length(missing)) {
  stop("Missing R packages: ", paste(missing, collapse = ", "),
       ". Run `Rscript scripts/setup-r.R --tests` first.", call. = FALSE)
}

# 2. Run the benchmark test file and each model-area test directory in a fixed order.
source("prototypes/adu_uptake_benchmarks/tests/test-benchmarks.R")
for (directory in c(
  "prototypes/cost_gap_il/tests",
  "prototypes/fee_proforma/tests",
  "prototypes/fees_il/tests",
  "prototypes/market_environment/tests",
  "prototypes/new_construction_values_il/tests",
  "prototypes/outcomes_il/tests",
  "prototypes/parking_demand/tests",
  "prototypes/parking_il/tests",
  "prototypes/tod_il/tests",
  "states/_template/tests"
)) {
  testthat::test_dir(directory, stop_on_failure = TRUE)
}

source("prototypes/missing_middle/statewide/tests.R")
