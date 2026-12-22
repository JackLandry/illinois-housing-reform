suppressPackageStartupMessages({library(testthat); library(tidyverse)})
root <- if (file.exists("parking_lib.R")) "." else if (file.exists("../parking_lib.R")) ".." else "prototypes/parking_il"
source(file.path(root, "parking_lib.R")); a <- yaml::read_yaml(file.path(root, "assumptions.yml"))
a$construction_elasticity <- 2
a$rent_multiple <- 110
d <- tibble(type = "large", units_here = 100, rent = c(2000, 2600, 4000), be_rent = 2500, cost = 250000, rent_to_price = 1, land_per_sqft = 20, lot_sqft_per_unit = 1361,
            renter_veh = 1.2, veh_per_adult = .5, required = 1.5, outside_share = c(1, 1, 0), in_chicago = FALSE)
half <- \(d) .5 * d$renter_veh
added <- \(...) { r <- run_parking(...); r$cost_5yr + r$density_5yr }

test_that("space cost is the cheaper of surface and garage", {
  expect_equal(space_cost(0, a, 0), a$space$surface_build_cost)
  expect_equal(space_cost(1e4, a, 0), a$space$garage_build_cost)
})
test_that("share of renter vehicles rises from Chicago's level to one space each", {
  expect_equal(car_share(c(.2, .5, .75, 1, 1.4), .6, .5, 1), c(.6, .6, .8, 1, 1))
  expect_equal(car_share(c(.2, 1.4), .6, .5, Inf), c(.6, .6))
})
test_that("parking cut rises with non-drivers, stays near zero where nearly all drive, and levels off", {
  x <- parking_cut(c(0, 10, 25, 40, 100), .68, .2, 25)
  expect_true(all(diff(x) > 0)); expect_equal(x[3], .34); expect_lt(x[1], .01); expect_lt(x[5], .6801)
})
test_that("car-ownership parking cuts fall as cars per household rise", {
  x <- parking_cut_from_cars(c(0, 1, 2, 4), .6, 2, 1.5)
  expect_true(all(diff(x) < 0)); expect_true(all(x >= 0 & x <= .6))
})
test_that("parking built never exceeds the old minimum", expect_true(all(run_parking(d, a, \(d) 12, .18)$voluntary == 1.5)))
test_that("parking cost lowers feasibility in proportion to total cost", {
  expect_equal(feasibility(2500, 2500, 250000, 0, 25000, 0, 50), 1)
  expect_equal(feasibility(2500, 2500, 250000, 1, 25000, 0, 50), 1 / 1.1)
})
test_that("each city's permits stay in that city, even without homes of that kind, and none are lost", {
  x <- tibble(place = c("A", "A", "B"), type = "large", weight = c(30, 10, 0), hu = 50)
  p <- tibble(place = c("A", "B"), type = "large", permit_units = c(100, 7))
  expect_equal(spread_units(x, p, "place")$units_here, c(75, 25, 7))
  expect_error(spread_units(x, tibble(place = "C", type = "large", permit_units = 5), "place"))
})
test_that("houses keep all their parking, so they gain nothing", {
  h <- mutate(d[1, ], type = "one", required = 2)
  r <- run_parking(h, a, \(d) 1, 0)
  expect_equal(r$voluntary, 2); expect_equal(r$cost_5yr + r$density_5yr, 0)
})
test_that("vehicle-gap sensitivity changes only large buildings and preserves current-law exemptions", {
  source(file.path(root, "../../states/_template/R/parking_vehicles.R"))
  p <- a
  p$curves <- tibble(curve = "central", max_cut = 0.5, steepness = 0.2, midpoint = 20)
  x <- d |> mutate(type = c("one", "small", "large"), units = units_here, noncar_pct = 3, required = 2)
  cohorts <- parking_vehicle_cohorts(x, p, rep(1, 3), 0.25, 0.77)
  r <- run_parking(mutate(cohorts, units_here = units), p, \(z) z$required * (1 - z$flat_cut), .18)
  expect_equal(r$voluntary[1:3], c(2, 2 * (1 - parking_cut(3, .5, .2, 20)), 1.25))
  expect_equal(r$outside_share, rep(x$outside_share, 2))
  expect_equal(sum(r$units_here), sum(x$units_here))
  expect_equal(r$cost_5yr[c(1, 3, 4, 6)] + r$density_5yr[c(1, 3, 4, 6)], rep(0, 4))
})
test_that("if houses did respond, they would gain only from cheaper building, save no land, and lose price rather than rent", {
  a$building_types$one$parking_responds <- 1
  h <- mutate(d[1, ], type = "one", rent = 400000, be_rent = 400000, cost = 400000, rent_to_price = 90, required = 2)
  r <- run_parking(h, a, \(d) 1, 0)
  expect_equal(r$density_5yr, 0); expect_equal(r$per_space, a$space$house_space_cost); expect_gt(r$cost_5yr, 0)
  expect_equal(run_parking(mutate(h, land_per_sqft = 500), a, \(d) 1, 0)$cost_5yr, r$cost_5yr)
  b <- a; b$space$value_share <- NULL; b$space$rent_loss_per_month <- 50; expect_equal(run_parking(mutate(h, rent_to_price = 200), b, \(d) 1, 0)$cost_5yr, 0)   # a lost space costs more in price than it saves
})
test_that("in thinly settled tracts, dropped parking makes building cheaper but frees no useful room", {
  thin <- run_parking(mutate(d, hh_per_sqmi = 500), a, half, .18); thick <- run_parking(mutate(d, hh_per_sqmi = 5000), a, half, .18)
  expect_equal(sum(thin$density_5yr), 0); expect_gt(sum(thick$density_5yr), 0); expect_equal(thin$cost_5yr, thick$cost_5yr)
})
test_that("reform adds homes only outside the state-law area and only when developers build less parking", {
  x <- added(d, a, half, .18); expect_true(all(x[1:2] > 0)); expect_equal(x[3], 0)
  expect_equal(added(d, a, \(d) 12, .18), c(0, 0, 0))
})
test_that("dropped spaces are worth half their cost on average, whatever the rent", {
  r <- run_parking(d, a, half, .18); none <- a; none$space$value_share <- 0; all <- a; all$space$value_share <- 1
  gain <- \(x) x$ratio_after / x$ratio_before - 1
  expect_equal(gain(r), gain(run_parking(d, none, half, .18)) / 2); expect_equal(gain(run_parking(d, all, half, .18)), c(0, 0, 0))
  expect_equal(gain(r) / 2, gain(run_parking(mutate(d, rent = rent * 2), a, half, .18)))
})
test_that("no gain when renters value a space above its cost", {
  b <- a; b$space$value_share <- NULL; b$space$rent_loss_per_month <- 5000; expect_equal(added(d, b, half, .18), c(0, 0, 0))
})
test_that("cost channel follows the elasticity", {
  b <- a; b$construction_elasticity <- 0; expect_equal(sum(run_parking(d, b, half, .18)$cost_5yr), 0)
  b$construction_elasticity <- 1; r <- run_parking(d, b, half, .18)
  expect_equal(r$cost_5yr[1], 100 * (1 - a$building_types$large$demolition_share_cost) * (r$ratio_after[1] / r$ratio_before[1] - 1))
})
test_that("demolitions reduce the cost channel but not the density channel", {
  b <- a; b$building_types$large$demolition_share_cost <- 0.10
  r0 <- run_parking(d, { z <- a; z$building_types$large$demolition_share_cost <- 0; z }, half, .18)
  r1 <- run_parking(d, b, half, .18)
  expect_equal(r1$cost_5yr, 0.90 * r0$cost_5yr)
  expect_equal(r1$density_5yr, r0$density_5yr)
})
test_that("density gain", { expect_equal(density_gain(1.5, 1.5, 1361, a), 0); expect_equal(density_gain(1, 0, 330, a), 1) })
test_that("existing-law line covers exactly what the scenario leaves out", {
  x <- mutate(d, outside_share = c(1, .3, 0), in_chicago = c(FALSE, FALSE, TRUE), type = c("one", "small", "large")); y <- inside_law(x, list(one = 2, small = 1, large = .5))
  expect_equal(x$outside_share + y$outside_share, c(1, 1, 1)); expect_equal(y$required, c(1.5, 1.5, .5))
})

test_that("parking feedback clears demand once across both policy areas", {
  x <- run_parking(d, a, half, 0)
  y <- parking_feedback(mutate(x, part = "outside"), a, 100000, .8)
  price <- unique(y$price_ratio_market)
  expect_lt(price, 1)
  expect_equal(sum(y$cost_5yr + y$density_5yr) * a$completion_ratio$large,
               100000 * (price^(-.8) - 1), tolerance = 1e-7)
  expect_lt(sum(y$cost_5yr), sum(x$cost_5yr))
  split <- bind_rows(outside = x, near = x, .id = "part") |>
    mutate(gain = gain * outside_share, outside_share = .5, across(c(cost_gross_5yr, cost_5yr, density_5yr), ~ .x / 2))
  expect_equal(unique(parking_feedback(split, a, 100000, .8)$price_ratio_market), price, tolerance = 1e-12)
  zero <- run_parking(d, a, function(z) z$required, 0)
  expect_equal(unique(parking_feedback(mutate(zero, part = "outside"), a, 100000, .8)$price_ratio_market), 1)
})

test_that("identical net savings match fee permits in all regions and response cases", {
  fees <- file.path(root, "../fees_il")
  source(file.path(fees, "fees_lib.R"), local = TRUE)
  source(file.path(fees, "passthrough_lib.R"), local = TRUE)
  rates <- yaml::read_yaml(file.path(fees, "assumptions.yml"))$census_permits
  x <- mutate(d, outside_share = 1, region = permit_region(c("17031", "17043", "17001")))
  expect_equal(x$region, c("Cook", "Collar", "Other"))
  for (spec in rates) {
    b <- a
    b$construction_elasticity <- unlist(spec)
    r <- run_parking(x, b, half, .18)
    saving <- r$dropped * r$per_space * (1 - b$space$value_share)
    comparable <- tibble(base = x$units_here, value = x$rent * b$rent_multiple)
    fee <- estimate_fees(comparable, saving, 1, 1, unname(unlist(spec)[x$region]), b$building_types$large$demolition_share_cost)
    expect_equal(r$cost_5yr, fee$net)
    y <- parking_feedback(mutate(r, part = "outside"), b, 100000, .8)
    net <- estimate_fees(comparable, saving, 1, 1, r$elasticity, b$building_types$large$demolition_share_cost, unique(y$price_ratio_market))
    expect_equal(y$cost_5yr, net$net)
  }
})
