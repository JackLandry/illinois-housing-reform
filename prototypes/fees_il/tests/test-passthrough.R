library(testthat)
library(tidyverse)
here <- if (file.exists("../passthrough_lib.R")) ".." else "prototypes/fees_il"
source(file.path(here, "fees_lib.R"))
source(file.path(here, "passthrough_lib.R"))

test_that("hand-typed lot sizes are read correctly", {
  expect_equal(lot_sqft(c("1/4", ".25", "0.25 acres", "50x125", "50 X 125", "3125", "3,125 sq ft", "IRREGULAR", "unknown", NA)),
               c(10890, 10890, 10890, 6250, 6250, 3125, 3125, NA, NA, NA))
})

test_that("the share falls from all to none as the gap grows", {
  expect_equal(gap_share(c(-5000, 0, 10000, 12500, 25000, 90000), 25000), c(1, 1, .6, .5, 0, 0))
  expect_equal(gap_share(c(0, 12500, 90000), 25000, least = .25), c(1, .625, .25))
})

test_that("a typical lot uses the published lot-size slope and bigger lots add less than in proportion", {
  expect_equal(yard_value(400000, 10890, 10890, .12, .4), 48000)
  expect_lt(yard_value(400000, 21780, 10890, .12, .4), 96000)
})

test_that("areas use the most local average with enough sales, weighted by permits", {
  lots <- tibble(county = "17043", region = "Collar", town = rep(c("a", "b"), c(5, 30)), tier = NA_character_, share = rep(c(1, 0), c(5, 30)))
  permits <- tibble(county = c("17043", "17043", "17089"), region = "Collar", town = c("a", "c", "d"), tier = NA_character_,
                    type = "single", units = c(30, 10, 5))
  x <- area_shares(lots, permits)
  expect_equal(x$source, c("Town", "County", "Region"))
  expect_equal(x$share, c(1, 5 / 35, 5 / 35))
  expect_equal(county_shares(x)$share[1], (30 + 10 * 5 / 35) / 40)
})

test_that("shares by row match one shared share, and a full share gives the benchmark", {
  d <- tibble(county = c("1", "2"), type = "single", base = 1000, value = c(350000, 200000))
  expect_equal(estimate_fees(d, 50000, .5, c(1, 1), 2, 0), estimate_fees(d, 50000, .5, 1, 2, 0))
  mixed <- estimate_fees(d, 50000, .5, c(1, 0), 2, 0)
  expect_equal(mixed$gross[2], 0)
  expect_equal(mixed$lost, c(25e6, 25e6))   # governments give up the full cut either way
  expect_equal(market_ratio(d, 50000, .5, c(.4, .4), 2, 0, 1e5, .7, 1), market_ratio(d, 50000, .5, .4, 2, 0, 1e5, .7, 1))
})
