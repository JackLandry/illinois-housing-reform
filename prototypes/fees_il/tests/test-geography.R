library(testthat)
library(tidyverse)
source(if (file.exists("../fees_lib.R")) "../fees_lib.R" else "prototypes/fees_il/fees_lib.R")
source(if (file.exists("../elasticity_geography/geography_lib.R")) "../elasticity_geography/geography_lib.R" else "prototypes/fees_il/elasticity_geography/geography_lib.R")

test_that("pooling matches the worked example", {
  expect_equal(pool_tract(1000, .2, 100, 1.5, 100), 1.75)
})

test_that("calibration keeps the county's historical permit-weighted mean", {
  tr <- tibble(stock = c(1000, 500, 300), coef = c(.2, 0.05, -.3), permits = c(100, 80, 20), usable = TRUE)
  out <- calibrate_county(tr, 1.5, 50)
  expect_equal(weighted.mean(out$rate, tr$permits), 1.5)
})

test_that("expanding to locations conserves the baseline", {
  d <- tibble(county = "a", type = "single", base = 100, value = 1)
  shares <- tibble(county = "a", type = "single", source = "x", tract = c("t1", "t2"), share = c(.3, .5), index = 1)
  expect_equal(sum(expand_locations(d, shares)$base), 100)
})
