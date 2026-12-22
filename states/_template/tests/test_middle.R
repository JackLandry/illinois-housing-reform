# Run from the repository root: Rscript -e 'testthat::test_file("states/_template/tests/test_middle.R")'
library(testthat)
setwd(normalizePath(file.path(getwd(), if (basename(getwd()) == "tests") "../../.." else ".")))
for (f in c("config", "data_census", "cohorts", "timing", "middle")) {
  source(file.path("states/_template/R", paste0(f, ".R")))
}

b <- middle_borrowed(".")
synth_areas <- tibble::tibble(
  county = c("18001", "18002", "18003"),
  name = c("Low land county", "Mid land county", "High land county"),
  one_unit_5yr = c(1000, 1000, 1000),
  multi_5yr = c(100, 200, 300),
  land = c(0.15, 0.25, 0.40),
  land_source = "FHFA county",
  price_proxy = c(300000, 350000, 400000),
  price_source = "ACS county new-build"
)

test_that("middle_capacity sums to 1 and handles nested shares", {
  cap <- middle_capacity(b$lot_fit$fit_share)
  expect_equal(nrow(cap), 6)
  expect_equal(sum(cap$mass), 1, tolerance = 1e-10)
  expect_true(all(cap$mass >= 0))
})

test_that("zero eligibility yields zero permits and zero finished homes", {
  r <- run_middle_case(synth_areas, b, eligibility = 0)
  expect_equal(r$summary$net_permit_change, 0)
  expect_equal(r$summary$net_finished_change, 0)
})

test_that("results are monotone in legal limit, cost premium and eligibility", {
  c2 <- run_middle_case(synth_areas, b, max_units = 2L)$summary
  c4 <- run_middle_case(synth_areas, b, max_units = 4L)$summary
  c6 <- run_middle_case(synth_areas, b, max_units = 6L)$summary
  expect_lte(c2$net_finished_change, c4$net_finished_change)
  expect_lte(c4$net_finished_change, c6$net_finished_change)

  p0 <- run_middle_case(synth_areas, b, larger_factor = 1.00)$summary
  p5 <- run_middle_case(synth_areas, b, larger_factor = 1.05)$summary
  p26 <- run_middle_case(synth_areas, b, larger_factor = 1.26)$summary
  expect_gte(p0$net_finished_change, p5$net_finished_change)
  expect_gte(p5$net_finished_change, p26$net_finished_change)

  e50 <- run_middle_case(synth_areas, b, eligibility = 0.50)$summary
  e100 <- run_middle_case(synth_areas, b, eligibility = 1.00)$summary
  expect_equal(e100$net_finished_change, 2 * e50$net_finished_change, tolerance = 1e-6)
})

test_that("accounting identities hold for planned-only and all-3-channel runs", {
  for (inc in c(FALSE, TRUE)) {
    r <- run_middle_case(synth_areas, b, include_additional = inc, baseline_net_finished = 10000)
    s <- r$summary
    expect_equal(s$net_permit_change, s$gross_permits_added - s$baseline_permits_displaced - s$incremental_removals, tolerance = 1e-6)
    expect_equal(s$net_finished_change, s$new_completions - s$forgone_completions - s$incremental_removals, tolerance = 1e-6)
    expect_equal(sum(r$annual$net_finished), s$net_finished_change, tolerance = 1e-6)
    if (!inc) {
      expect_equal(s$redevelopment_finished, 0)
      expect_equal(s$infill_finished, 0)
    }
  }
})
