# Run from the repository root:  Rscript -e 'testthat::test_dir("states/_template/tests")'
library(testthat)
setwd(rprojroot_root <- normalizePath(file.path(getwd(), if (basename(getwd()) == "tests") "../../.." else ".")))
for (f in c("config", "data_census", "cohorts", "timing", "adu", "fees", "parking")) source(file.path("states/_template/R", paste0(f, ".R")))
cfg_il <- list(root = ".", state_fips = "17", cache = "data/cache/states/il",
               borrowed = yaml::read_yaml("states/_template/borrowed/illinois_parameters.yml"))

test_that("a cohort permitted in year 1 completes after its build time", {
  x <- cohort_completions(tibble(permit_year = 1, type = "single", permits = 1200, months = 12, ever_completed = 0.9), 3)
  expect_equal(x$completions, c(0, 1200 * 0.9, 0))
})

test_that("fee response is zero with no cut and market feedback clears", {
  d <- tibble(base = c(100, 50), value = c(200000, 90000), demo = 0)
  expect_equal(sum(estimate_fees(d, 50000, 0, 1, 2, 0)$gross), 0)
  p <- market_ratio(d, 50000, 0.5, 1, 2, c(0, 0), 10000, c(1, 1), 0.8)
  expect_lt(p, 1); expect_gt(p, 0)
})

test_that("state-specific parameters override only the shared defaults", {
  cfg_in <- load_state("in")
  expect_equal(cfg_in$borrowed$fees$cap_rate, 0.056)
  expect_equal(cfg_in$borrowed$fees$property_tax_rate, 0.02)
  expect_equal(cfg_in$borrowed$fees$value_ratio, list(single = 1.803, multi = 13.033))
  expect_equal(cfg_in$borrowed$fees$demolition$single, 0.141)
  expect_true(cfg_in$borrowed$fees$use_county_new_build_values)
  expect_false(isTRUE(cfg_il$borrowed$fees$use_county_new_build_values))
})

test_that("apartment fee values rescale to the selected cap and tax load", {
  base <- c(200, 1000)
  type <- c("single", "multi")
  expect_equal(scale_fee_value(base, type, 0.056, 0.02, 0.056, 0.02), base)
  expect_equal(scale_fee_value(base, type, 0.056, 0.02, 0.056, 0.01),
               c(200, 1000 * 0.076 / 0.066))
})

test_that("fee values use county new-build estimates and fall back to the state premium", {
  single <- fee_new_construction_value(c(200000, 300000), c(350000, NA), 1.75, 1.75)
  expect_equal(single$value, c(350000, 525000))
  expect_equal(single$value_source, c("ACS county new-build estimate", "ACS state-ratio fallback"))
  configured <- fee_new_construction_value(300000, NA, 1.75, 1.65, fallback_source = "Configured value ratio")
  expect_equal(configured$value_source, "Configured value ratio")
  multi <- fee_new_construction_value(1000, 1400, 1.4, 13.3, multiplier = 12)
  expect_equal(multi$value, 1000 * 12 * 13.3)
  expect_error(fee_new_construction_value(0, NA, 1.4, 13.3))
})

test_that("parking supply elasticity changes project response and market feedback", {
  p <- parking_borrowed(".")
  d <- tibble(type = "large", units = 10000, home_value = 200000, outside_share = 1, required = 2,
              noncar_pct = 50, dense_share = 0)
  low <- parking_total(d, p, 2000000, flat_cut = 0.5, elasticity = 0.5)
  high <- parking_total(d, p, 2000000, flat_cut = 0.5, elasticity = 3)
  expect_gt(high$permits_5yr, low$permits_5yr)
  expect_lt(high$price_ratio_market, low$price_ratio_market)
})

test_that("parking local sensitivity cases apply only to configured Census places", {
  cfg <- list(parking_sensitivities = list(
    list(label = "Example place has no minimums", place_keys = "36003", required = 0)))
  change <- parking_config_sensitivities(cfg)[["Example place has no minimums"]]$change
  out <- change(tibble(place_key = c("36003", "12345"), required = c(1, 2)))
  expect_equal(out$required, c(0, 2))
})

adu_model <- adu_fit(cfg_il)

test_that("ADU model uses all 305 markets, orders its range and subtracts existing permits", {
  tracts <- tibble(sf_homes = c(1000, 2000, 0), log_value = log(c(150000, 300000, 200000)), owner_share = c(.7, NA, .6),
                   share_sf_detached = .8, share_ba_plus = .3, median_yr_built = 1975, share_no_vehicle = .05)
  out <- run_adu(cfg_il, tracts, fit = adu_model, draws = 2000)
  expect_equal(c(out$summary$donor_markets, out$summary$donor_states, out$summary$tracts_scored), c(305, 7, 2))
  expect_lt(out$summary$range_low_permits, out$summary$permits_5yr)
  expect_gt(out$summary$range_high_permits, out$summary$permits_5yr)
  expect_equal(sum(out$annual$permits), out$summary$permits_5yr)
  expect_lt(out$summary$finished_5yr, out$summary$permits_5yr)
  half <- run_adu(cfg_il, tracts, deduction = out$summary$gross_per_year / 2, fit = adu_model, draws = 2000)$summary
  expect_equal(half$permits_5yr, out$summary$permits_5yr / 2)
})

test_that("ADU model reproduces the published Illinois gross permits when run on Illinois", {
  skip_if_not(file.exists("data/cache/states/il/acs5_2024_b25077_1400000US.rds"))
  published <- jsonlite::fromJSON("prototypes/adu_uptake_benchmarks/output/statewide_scenarios.json")$scenarios$central$gross
  expect_equal(run_adu(cfg_il, fit = adu_model, draws = 2000)$summary$gross_per_year, published, tolerance = 0.001)
})

test_that("Illinois baseline extends the three-year ACS trend", {
  skip_if_not(file.exists("data/raw/acs1_b25001/acsdt1y2022-b25001.dat"))
  source("states/_template/R/baseline.R")
  cfg <- c(cfg_il, list(bps_years = 2021:2025, window_start = 2027, acs1_years = 2022:2025))
  expect_equal(run_baseline(cfg)$baseline$net_finished, (5503532 - 5452461) * 5 / 3)
})
