library(testthat)
suppressPackageStartupMessages(library(tidyverse))
scope_root <- if (dir.exists("prototypes/tod_il")) "prototypes/tod_il" else ".."
test_that("nested footprints reproduce both statewide projections and timing factors", {
  ramp_cases <- yaml::read_yaml(file.path(scope_root,"assumptions.yml"))$extrapolation$ramp_cases
  expect_equal(unlist(ramp_cases$quick3), c(0.5, 0.75, 1, 1, 1))
  expect_equal(mean(unlist(ramp_cases$quick3)), 0.85)
  path <- file.path(scope_root,"output","transit_scope_timing.csv")
  skip_if_not(file.exists(path), "Run run_transit_scopes.R to build optional geography checks")
  x <- read_csv(path, show_col_types = FALSE)
  p <- read_csv(file.path(scope_root,"output","block_projection_il.csv"), show_col_types = FALSE) |>
    filter(area == "Illinois")
  expect_equal(nrow(x), 6L)
  expect_equal(nrow(distinct(x,scope,target)), 6L)
  expect_setequal(x$scope, c("rail","hubs","full"))
  for (d in split(x,x$target)) {
    d <- d[match(c("rail","hubs","full"),d$scope),]
    expect_true(all(diff(d$net) >= 0))
    ref <- filter(p,target == d$target[1])
    expect_equal(d$net[3], ref$net_permits)
    expect_equal(d$low[3], ref$net_lo)
    expect_equal(d$high[3], ref$net_hi)
  }
  expect_equal(x$slow, x$net*.25)
  # Central: average of the Auckland and Sao Paulo series (assumptions.yml), 54.4% of the full-pace permits.
  central <- mean(unlist(yaml::read_yaml(file.path(scope_root,"assumptions.yml"))$extrapolation$ramp_cases$upzonings))
  expect_equal(x$central, x$net*central)
  expect_equal(x$fast, x$net*.75)
  expect_equal(x$immediate, x$net)
})

test_that("relocation reduces statewide gains once after timing and demolitions", {
  out <- file.path(scope_root, "output")
  skip_if_not(file.exists(file.path(out, "block_projection_il.csv")))
  x <- read_csv(file.path(out, "block_projection_displacement.csv"), show_col_types = FALSE)
  p <- read_csv(file.path(out, "block_projection_il.csv"), show_col_types = FALSE) |>
    filter(area == "Illinois")
  expect_equal(nrow(x), 8L)
  for (d in split(x, x$target)) {
    ref <- filter(p, target == d$target[1])
    expect_equal(d$shifted_share, c(0, .1, .25, .5))
    expect_equal(d$permits, ref$net_permits_ramp * (1 - d$shifted_share))
    expect_equal(d$finished, ref$net_completions_ramp * (1 - d$shifted_share))
  }
})
