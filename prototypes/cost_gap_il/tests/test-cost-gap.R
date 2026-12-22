# Tests of the core logic of the cost-gap screen (no data files needed).
library(testthat)
library(dplyr)
root <- if (dir.exists("prototypes/cost_gap_il")) "prototypes/cost_gap_il" else ".."
source(file.path(root, "cost_gap_lib.R"))
A <- load_assumptions(file.path(root, "assumptions.yml"))

test_that("MPPC matches the hand calculation", {
  c <- A$cost
  hard <- 2000 * c$construction_per_sqft
  expected <- hard * (1 + c$basic_land_share_of_construction) /
    (1 - c$soft_cost_share_of_price - c$profit_share_of_price)
  expect_equal(mppc(2000, A), expected)
})

test_that("a cost cut is grossed up by the margin", {
  # A $25k cost cut lowers the break-even price by more than $25k, because margins are shares of price.
  margin <- A$cost$soft_cost_share_of_price + A$cost$profit_share_of_price
  expect_equal(mppc(2000, A) - mppc(2000, A, cost_cut = 25000), 25000 / (1 - margin))
})

test_that("the labor factor moves only the labor share of cost", {
  expect_equal(labor_factor(100, 100, 0.4), 1)
  expect_equal(labor_factor(150, 100, 0.4), 1.2)   # wages +50% -> cost +20%
  expect_equal(labor_factor(50, 100, 0.4), 0.8)
})

test_that("regime boundaries belong to near cost and missing R is 'no data'", {
  lo <- A$regimes$below_cost
  hi <- A$regimes$constrained
  expect_equal(classify_regime(c(lo - 0.01, lo, hi, hi + 0.01, NA), A),
               c("below cost", "near cost", "near cost", "constrained", "no data"))
})

rel_rows <- function(...) {
  tibble::tribble(~geoid20, ~geoid10, ~area_part, ~area20, ...)
}

test_that("the crosswalk is a land-area-weighted mean", {
  rel <- rel_rows("A", "x", 75, 100, "A", "y", 25, 100)
  vals <- tibble::tibble(geoid10 = c("x", "y"), v = c(100, 200))
  out <- area_crosswalk(rel, vals, "v", min_coverage = 0.5)
  expect_equal(out$v, 125)
  expect_equal(out$coverage, 1)
})

test_that("a missing value drops out of the average instead of counting as zero", {
  rel <- rel_rows("A", "x", 90, 100, "A", "y", 10, 100, "B", "y", 100, 100)
  vals <- tibble::tibble(geoid10 = c("x", "y"), v = c(100, NA))
  out <- area_crosswalk(rel, vals, "v", min_coverage = 0.5) |> arrange(geoid20)
  expect_equal(out$v[1], 100)
  expect_equal(out$coverage[1], 0.9)
  expect_true(is.na(out$v[2]))
})

test_that("tracts with too little coverage are blanked", {
  rel <- rel_rows("A", "x", 30, 100)
  vals <- tibble::tibble(geoid10 = "x", v = 100)
  expect_true(is.na(area_crosswalk(rel, vals, "v", min_coverage = 0.5)$v))
})
