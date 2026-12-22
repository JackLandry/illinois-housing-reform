library(testthat)
library(tidyverse)
source(if (file.exists("../fees_lib.R")) "../fees_lib.R" else "prototypes/fees_il/fees_lib.R")
source(if (file.exists("../municipal_lib.R")) "../municipal_lib.R" else "prototypes/fees_il/municipal_lib.R")

d <- tibble(county = "17031", type = "single", base = 1000, value = 350000)
model <- function(cut = .5, effective = 1, demo = .064) {
  estimate_fees(d, 50000, cut, effective, 2, demo)
}

test_that("effective savings enter before exponentiation and demolitions come last", {
  expect_equal(model()$gross, 1000 * ((375 / 350)^2 - 1))
  expect_equal(model(effective = .5)$gross, model(cut = .25)$gross)
  expect_equal(model()$net, model()$gross * .936)
  expect_equal(model(cut = 0)$loss, 0)
  expect_equal(model(cut = 0)$net, 0)
  expect_error(model(effective = 1.01))
  expect_error(estimate_fees(mutate(d, value = 0), 50000, .5, 1, 2, .064))
})

test_that("fee receipts count all baseline and gross additional units at statutory rates", {
  r <- model()
  expect_equal(r$loss, 50000 * d$base - 25000 * (d$base + r$gross))
  expect_equal(r$loss, model(demo = 0)$loss)
  expect_equal(model(effective = 0)$loss, 25000 * d$base)
  expect_true(is.na(fee_totals(model(effective = 0))$per_net))
  # Wiebe's 100 units at $100k vs 150 at $75k raises receipts by $1.25 million.
  w <- estimate_fees(tibble(base = 100, value = 50000), 100000, .25, 1, 1, 0)
  expect_equal(w$gross, 50)
  expect_equal(w$loss, -1250000)
})

test_that("county baselines conserve all units and the screen is diagnostic", {
  p <- tibble(county = "17031", name = "Cook", type = c("single", "multi", "multi"), units = c(20, 10, 10))
  t <- tibble(county = "17031", type = c("single", "single", "multi"), weight = c(3, 1, 1),
              value = c(400000, 200000, 180000), gap = c(0, 25000, 50000))
  x <- county_inputs(p, t, 1000)
  expect_equal(x$base, c(500, 500))
  expect_equal(x$value[x$type == "single"], 350000)
  y <- estimate_fees(x, 50000, .5, 1, 2, .064)
  expect_gt(y$gross[y$type == "multi"], y$gross[y$type == "single"])
  s <- check_screen(y, t, 25000)
  expect_equal(sum(s$additional), sum(y$gross))
  expect_equal(s$baseline[s$screen == "Newly feasible"], 125)
  expect_error(county_inputs(p, filter(t, type == "single"), 1000))
  z <- estimate_fees(tibble(base = 0, value = NA_real_), 50000, .5, 1, 2, .064)
  expect_equal(z$gross, 0)
})

test_that("municipal shares preserve each county and building type", {
  counties <- tibble(county = c("1", "1", "2"), type = c("single", "multi", "single"),
                     county_base = c(100, 40, 60), county_value = c(400, 200, 300))
  places <- tibble(county = c("1", "1", "1", "2", "2"), type = c("single", "single", "multi", "single", "single"),
                   town = c("a", "b", "a", "b", "unincorporated"), units = c(3, 1, 2, 1, 2))
  x <- municipal_inputs(counties, places)
  expect_equal(x$base, c(75, 25, 40, 20, 40))
  values <- calibrate_local(x, c(300, 500, NA, 200, 400), x$county_value)
  check <- mutate(x, value = values) |>
    summarise(value = weighted.mean(value, base), target = first(county_value), .by = c(county, type))
  expect_equal(check$value, check$target)
  expect_equal(values[3], 200)
  expect_error(municipal_inputs(counties, filter(places, type != "multi")))
})

test_that("for-sale screen agrees with the existing pro forma and rental taxes enter once", {
  root <- if (dir.exists("../../fee_proforma")) "../../fee_proforma" else "prototypes/fee_proforma"
  source(file.path(root, "proforma_lib.R"), local = TRUE)
  pro <- yaml::read_yaml(file.path(root, "assumptions.yml"))
  r <- list(vacancy = .05, non_tax_opex_share = .2, required_yield_on_cost = .065,
            fees_per_unit = 5000, soft_cost_share_of_hard_and_fees = .18)
  sf <- tibble(county = "17031", sf_stock = 1, R = c(.7, .95, 1.2), mppc_std = 350000)
  mf <- tibble(county = "17031", renter_hh_bg_sum = 1, est_new_rent = 2000,
               eff_tax_rate = .02, total_cost_unit = 245000)
  t <- tract_inputs(sf, mf, pro, r, .055)
  keep <- 1 - pro$for_sale$soft_cost_share_of_price - pro$for_sale$profit_share_of_price
  for (save in c(0, 25000)) {
    expect_equal(t$gap[t$type == "single"] <= save,
      for_sale_pencils(sf$R * sf$mppc_std, sf$mppc_std * keep - 50000, 50000 - save, pro))
  }
  expect_equal(t$value[t$type == "multi"], 2000 * 12 * .95 * .8 / .075)
  expect_equal(t$gap[t$type == "multi"], 245000 + 45000 * 1.18 - 2000 * 12 * .95 * .8 / .085)
})

test_that("feedback reproduces the five-year illustration and vanishes without a saving", {
  x <- mutate(d, base = 5000)
  p <- market_ratio(x, 50000, .5, 1, 2, 0, 100000, 1, 1)
  expect_equal(round((1 - p) * 350000), 2325)
  expect_equal(round(estimate_fees(x, 50000, .5, 1, 2, 0, p)$gross), 669)
  expect_equal(market_ratio(x, 50000, .5, 0, 2, 0, 100000, 1, 1), 1)
})

test_that("regional responses clear demand with completions weighted by housing type", {
  x <- tibble(base = c(100, 200), value = c(500000, 250000),
              elasticity = 9, price_ratio = .5)
  e <- c(.97, 2.39)
  done <- c(.84, .60)
  demo <- c(.2, .04)
  p <- market_ratio(x, 50000, .5, 1, e, demo, 100000, done, .8)
  expected <- x$base * ((p + 25000 / x$value)^e - 1) * (1 - demo)
  expect_true(p < 1)
  expect_equal(sum(expected * done), 100000 * (p^(-.8) - 1), tolerance = 1e-6)
  expect_equal(market_ratio(x, 50000, 0, 1, e, demo, 100000, done, .8), 1)
})
