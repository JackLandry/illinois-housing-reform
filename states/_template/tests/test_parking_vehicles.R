library(testthat)
root <- normalizePath(file.path(getwd(), if (basename(getwd()) == "tests") "../../.." else "."))
source(file.path(root, "states/_template/R/parking.R"))
source(file.path(root, "states/_template/R/parking_vehicles.R"))
source(file.path(root, "states/_template/R/cohorts.R"))
source(file.path(root, "states/_template/R/timing.R"))

test_that("vehicle-gap cohorts preserve baseline, avoid double counting and leave exempt places alone", {
  p <- list(curves = tibble(curve = "central", max_cut = 0.5, steepness = 0.2, midpoint = 20))
  d <- tibble(type = "large", units = c(100, 200, 300), required = c(2, 0, 2), noncar_pct = c(3, 3, 30))
  old <- parking_cut(d$noncar_pct, 0.5, 0.2, 20)
  r <- parking_vehicle_cohorts(d, p, c(1, 1, 1), 0.25, 0.34)
  expect_equal(sum(r$units), sum(d$units))
  expect_equal(r$flat_cut[1:3], c(0.375, old[2], old[3]))
  expect_equal(r$flat_cut[4:6], old)
  expect_equal(parking_vehicle_cohorts(d, p, c(3, 3, 3), 0.25, 1)$flat_cut[1:3], old)
  expect_equal(parking_vehicle_cohorts(d, p, c(1, 1, 1), 0.25, 0)$units[1:3], rep(0, 3))
  expect_error(parking_vehicle_cohorts(d, p, c(1, NA, 1), 0.25, 0.34), "Vehicle estimates")
  expect_error(parking_vehicle_cohorts(d, p, c(1, 1, 1), 0.25, 1.1), "binding share")
})

test_that("only 5+ unit buildings receive the larger vehicle-based cut", {
  p <- list(curves = tibble(curve = "central", max_cut = 0.5, steepness = 0.2, midpoint = 20))
  d <- tibble(type = c("one", "small", "large"), units = 100, required = 2, noncar_pct = 3)
  r <- parking_vehicle_cohorts(d, p, rep(1, 3), 0.25, 0.77)
  old <- parking_cut(3, 0.5, 0.2, 20)
  expect_equal(r$flat_cut[1:3], c(0, old, 0.375))
  expect_equal(r$flat_cut[4:6], c(0, old, old))
})

test_that("county fallback is visible and does not invent a statewide vehicle mean", {
  d <- tibble(place_key = c("12345", "54321"), county = c("18001", "18003"))
  veh <- tibble(place_key = c("12345", "county18001", "county18003"),
                all_hh = c(10, 100, 200), renter_hh = c(0, 30, 40),
                all_vehicles_per_hh = c(2, 2.5, 3), renter_vehicles_per_hh = c(NA, 1, 1.5))
  r <- parking_vehicle_inputs(d, veh)
  expect_equal(r$all_vehicle_source, c("place", "county fallback"))
  expect_equal(r$renter_vehicle_source, rep("county fallback", 2))
  expect_equal(r$renter_hh, c(30, 40))
  expect_equal(r$renter_vehicles_per_hh, c(1, 1.5))
})

test_that("cohorts preserve the central result at zero binding and increase supply for a vehicle gap", {
  p <- parking_borrowed(root)
  d <- tibble(type = c("small", "large"), units = c(500, 1000), home_value = 200000, required = 2,
              noncar_pct = 3, outside_share = 1, dense_share = 0.2)
  total <- function(share, cushion = 0.25, input = d) {
    r <- parking_vehicle_cohorts(input, p, c(1, 1), cushion, share)
    parking_sum(parking_total(r, p, 3000000, flat_cut = r$flat_cut))
  }
  central <- parking_sum(parking_total(d, p, 3000000))
  expect_equal(total(0), central, tolerance = 1e-9)
  expect_gt(total(0.34)$permits_5yr, central$permits_5yr)
  expect_gt(total(0.77)$permits_5yr, total(0.34)$permits_5yr)
  expect_lt(total(0.34, 0.5)$permits_5yr, total(0.34)$permits_5yr)
  expect_equal(total(0.77, input = mutate(d, required = 0))$permits_5yr, 0)
})
