library(testthat)
here <- Find(\(d) file.exists(file.path(d, "proforma_lib.R")), c("..", ".", "prototypes/fee_proforma"))
source(file.path(here, "proforma_lib.R"))
a <- yaml::read_yaml(file.path(here, "assumptions.yml"))
margin <- a$for_sale$soft_cost_share_of_price + a$for_sale$profit_share_of_price

test_that("a fee cut lowers break-even price by the cut grossed up by the margin shares", {
  p0 <- for_sale_break_even_price(300000, 50000, a)
  p1 <- for_sale_break_even_price(300000, 25000, a)
  expect_equal(p0 - p1, 25000 / (1 - margin))
})

test_that("profit share equals the normal margin exactly at the break-even price", {
  p <- for_sale_break_even_price(300000, 50000, a)
  expect_equal(for_sale_profit_share(p, 300000, 50000, a), a$for_sale$profit_share_of_price)
  expect_true(for_sale_pencils(p, 300000, 50000, a))
  expect_false(for_sale_pencils(p - 1, 300000, 50000, a))
})

test_that("a fee cut never turns a feasible project infeasible", {
  prices <- seq(250000, 600000, by = 5000)
  expect_true(all(for_sale_pencils(prices, 300000, 25000, a) >= for_sale_pencils(prices, 300000, 50000, a)))
})

test_that("rental budget adds up and soft costs scale with fees", {
  b0 <- rental_budget(50000, a); b1 <- rental_budget(25000, a)
  expect_equal(b0$total, b0$hard + b0$land + b0$fees + b0$soft)
  expect_equal(b0$total - b1$total, 25000 * (1 + a$rental$soft_cost_share_of_hard_and_fees))
})

test_that("break-even rent and yield on cost are inverses", {
  b <- rental_budget(50000, a)
  rent <- rental_break_even_rent(b$total, a)
  expect_equal(rental_yield_on_cost(rent, b$total, a), a$rental$required_yield_on_cost)
})

test_that("fees_after_cut applies the cut share to the $50,000 benchmark", {
  expect_equal(fees_after_cut(a), 25000)
  expect_equal(fees_after_cut(a, 0.2), 40000)
})
