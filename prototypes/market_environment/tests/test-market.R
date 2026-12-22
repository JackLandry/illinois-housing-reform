# Focused tests for the market-environment presets (docs/market_environment_plan.md, step 3).
# Run from the repository root: Rscript -e 'testthat::test_dir("prototypes/market_environment/tests")'
library(testthat)
suppressPackageStartupMessages(library(tidyverse))
lib <- if (file.exists("../market_lib.R")) "../market_lib.R" else "prototypes/market_environment/market_lib.R"
source(lib)

# Small inputs shaped like the real ones.
base <- tibble(type = c("single", "multi"), permits = c(500, 400), completions = c(490, 380), completions_new = c(400, 300))
scen <- tibble(scenario = c("ADUs", "Transit", "Parking", "Fees"),
               net_permits = c(100, 200, 10, 300), net_finished = c(70, 140, 7, 220),
               permits_low = c(20, 120, 1, 200), permits_high = c(300, 300, 30, 400),
               finished_low = c(14, 84, 0.7, 150), finished_high = c(210, 210, 21, 290))
w <- tibble(scenario = scen$scenario, w_permits = c(1, 0, 0, 0.35), w_finished = c(1, 0, 0, 0.4))
num <- c("net_permits", "net_finished", "permits_low", "permits_high", "finished_low", "finished_high")

test_that("the current preset (both multipliers 1) reproduces today's outcomes exactly", {
  s <- scale_scenarios(scen, w, 1, 1)
  expect_equal(s[num], scen[num])
  b <- market_baseline(base, 1, 1, stock_growth = 820)
  expect_equal(b$gross_permits, 900)
  expect_equal(b$net_finished, 820)
})

test_that("a multiplier of 0.5 on both types halves fee, parking and transit extras", {
  s <- scale_scenarios(scen, w, .5, .5)
  for (x in c("Fees", "Parking", "Transit"))
    expect_equal(unlist(s[s$scenario == x, num]), unlist(scen[scen$scenario == x, num]) * .5)
})

test_that("changing only m_mf leaves ADUs fixed", {
  s <- scale_scenarios(scen, w, 1, 1.7)
  expect_equal(unlist(s[s$scenario == "ADUs", num]), unlist(scen[scen$scenario == "ADUs", num]))
  expect_equal(s$net_permits[s$scenario == "Transit"], 200 * 1.7)
})

test_that("halving only m_sf halves ADU permits, completions and range ends, not transit or parking", {
  s <- scale_scenarios(scen, w, .5, 1)
  expect_equal(unlist(s[s$scenario == "ADUs", num]), unlist(scen[scen$scenario == "ADUs", num]) * .5)
  for (x in c("Transit", "Parking"))
    expect_equal(unlist(s[s$scenario == x, num]), unlist(scen[scen$scenario == x, num]))
})

test_that("fees blend the two multipliers by their single-family shares", {
  s <- scale_scenarios(scen, w, .8, .6)
  expect_equal(s$net_permits[s$scenario == "Fees"], 300 * (.35 * .8 + .65 * .6))
  expect_equal(s$net_finished[s$scenario == "Fees"], 220 * (.4 * .8 + .6 * .6))
})

test_that("only the difference in completions adjusts the ACS trend", {
  fixed <- market_baseline(base, .5, .5, stock_growth = 810)
  expect_equal(fixed$net_finished, 810 - 700 / 2)
  expect_equal(fixed$completions, 870 - 700 / 2)
  expect_equal(fixed$m_all, .5)
})

test_that("presets read exact window ratios, or take custom multipliers", {
  windows <- tibble(window = c("2010-2014", "2021-2025"), sf_ratio = c(.845, 1), mf_ratio = c(.687, 1))
  p <- preset_multipliers(list(list(name = "Weak", window = "2010-2014"),
                               list(name = "Custom", m_sf = .9, m_mf = .8)), windows)
  expect_equal(p$m_sf, c(.845, .9))
  expect_equal(p$m_mf, c(.687, .8))
  expect_error(preset_multipliers(list(list(name = "Missing", window = "1900-1904")), windows))
})

test_that("the shared results table reconciles with the market comparison", {
  f <- if (file.exists("../output/results_table.csv")) "../output/results_table.csv" else "prototypes/market_environment/output/results_table.csv"
  skip_if_not(file.exists(f), "run results_table.R first")
  r <- read_csv(f, show_col_types = FALSE)
  expect_equal(r$reform_net_finished, r$baseline_net_finished + r$additional_net_finished)
  expect_false(any(c("baseline_net_permits", "pct_net_permits") %in% names(r)))
  expect_equal(r$baseline_net_finished[r$period == "total" & r$market == "Current"][1], (5503532 - 5452461) * 5 / 3)
  expect_equal(r$pct_net_finished, r$additional_net_finished / r$baseline_net_finished)
  keys <- c("market", "reform", "setting", "case")
  counts <- c("baseline_net_finished", "additional_net_permits",
              "additional_net_finished", "reform_net_finished")
  yr <- filter(r, period == "year")
  tot <- filter(r, period == "total") |> arrange(across(all_of(keys)))
  expect_equal(nrow(tot), 4 * (1 + 7 * 3))
  expect_equal(nrow(yr), 5 * nrow(tot))
  expect_false(anyDuplicated(yr[c(keys, "year")]) > 0)
  expect_setequal(yr$year, as.character(2027:2031))
  summed <- yr |> summarise(across(all_of(counts), sum), .by = all_of(keys)) |>
    arrange(across(all_of(keys)))
  expect_equal(summed, select(tot, all_of(c(keys, counts))))
  expect_true(any(yr$setting == "Up to two homes" & yr$additional_net_finished < 0))
  expect_equal(nrow(filter(r, period == "total", case == "central", setting %in% c("Benchmark", "Up to six homes"))), 20)
})

test_that("each fee response uses its own mix for permits and completions", {
  mix <- filter(w, scenario == "Fees") |>
    mutate(w_permits_low = .2, w_permits_high = .3, w_finished_low = .4, w_finished_high = .5)
  scaled <- scale_scenarios(filter(scen, scenario == "Fees"), mix, 1, .5)
  expect_equal(scaled$permits_low, 200 * .6)
  expect_equal(scaled$permits_high, 400 * .65)
  expect_equal(scaled$finished_low, 150 * .7)
  expect_equal(scaled$finished_high, 290 * .75)
})
