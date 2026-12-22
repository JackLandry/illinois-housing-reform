library(testthat)
library(readr)
library(dplyr)

test_that("TOD tract screen output exists and has expected invariants", {
  out_path <- if (file.exists("../output/il_tract_tod_screen.csv")) {
    "../output/il_tract_tod_screen.csv"
  } else {
    "prototypes/tod_il/output/il_tract_tod_screen.csv"
  }
  skip_if_not(file.exists(out_path), "model output not built")

  df <- read_csv(out_path, show_col_types = FALSE)
  expect_gt(nrow(df), 3000)
  expect_true(all(c(
    "geoid", "has_transit", "transit_tier", "transit_share",
    "median_gross_rent", "break_even_rent", "rent_ratio", "tod_regime"
  ) %in% names(df)))

  # Transit share is bounded in [0, 1]
  expect_true(all(df$transit_share >= 0 & df$transit_share <= 1, na.rm = TRUE))

  # Regime classification matches rent_ratio thresholds
  pencils <- df |> filter(tod_regime == "pencils")
  expect_true(all(pencils$rent_ratio >= 1.0))

  infeasible <- df |> filter(tod_regime == "infeasible")
  expect_true(all(infeasible$rent_ratio < 0.85))
})

test_that("TOD statewide projections exist and respect eligibility/already-zoned rules", {
  proj_path <- if (file.exists("../output/il_tract_tod_projections.csv")) {
    "../output/il_tract_tod_projections.csv"
  } else {
    "prototypes/tod_il/output/il_tract_tod_projections.csv"
  }
  skip_if_not(file.exists(proj_path), "model output not built")
  root <- if (dir.exists("prototypes/tod_il")) "prototypes/tod_il" else ".."
  skip_if_not(file.exists(file.path(root, "output/chicago_demolition_cases.csv")), "model output not built")

  p <- read_csv(proj_path, show_col_types = FALSE)
  expect_true(all(p$net_permits_5yr >= 0, na.rm = TRUE))
  expect_true(all(p$net_completions_5yr <= p$net_permits_5yr + 1e-9, na.rm = TRUE))

  # Already-zoned Chicago TOD tracts should receive zero net uplift
  az <- p |> filter(already_zoned_tod)
  expect_true(all(az$net_permits_5yr == 0))

  # Every eligible tract gets the same gross rate, whatever the pro-forma result
  e <- p |> filter(eligible, covered_homes > 0)
  root <- if (dir.exists("prototypes/tod_il")) "prototypes/tod_il" else ".."
  rate <- yaml::read_yaml(file.path(root, "assumptions.yml"))$extrapolation$uplift_5yr
  expect_equal(e$gross_permits_5yr, e$covered_homes * rate, tolerance = 1e-9)
  expect_equal(e$net_permits_5yr, e$gross_permits_5yr - e$demolished_units_5yr, tolerance = 1e-9)
  # Net gain subtracts demolitions in restricted places too, not just on the extra homes
  ex <- yaml::read_yaml(file.path(root, "assumptions.yml"))$extrapolation
  k <- read_csv(file.path(root, "output/chicago_demolition_cases.csv"), show_col_types = FALSE) |> filter(model == "tract", case == ex$demolition_case)
  net <- (ex$restricted_rate_5yr + rate) * (1 - k$share_new) - ex$restricted_rate_5yr * (1 - k$share_now)
  expect_equal(sum(e$net_permits_5yr), sum(e$covered_homes) * net, tolerance = 1e-9)
  expect_true(all(p$net_permits_5yr[!p$eligible] == 0))
})

test_that("uplift rates in assumptions.yml match the Chicago calibration", {
  root <- if (dir.exists("prototypes/tod_il")) "prototypes/tod_il" else ".."
  skip_if_not(all(file.exists(file.path(root, "output", c("chicago_uplift_gaps.csv",
    "chicago_calibration_summary.csv")))), "model outputs not built")
  ex <- yaml::read_yaml(file.path(root, "assumptions.yml"))$extrapolation
  g <- read_csv(file.path(root, "output/chicago_uplift_gaps.csv"), show_col_types = FALSE) |>
    filter(feasibility == "all", measure == "by-right only")
  expect_equal(ex$uplift_5yr, g$gap, tolerance = 0.02)
  expect_equal(ex$uplift_grid, c(g$lo, g$gap, g$hi), tolerance = 0.02)
  r <- read_csv(file.path(root, "output/chicago_calibration_summary.csv"), show_col_types = FALSE) |>
    filter(has_transit, zoning_regime_2016 == "rs_rt_restricted", tod_regime != "missing_rent")
  expect_equal(ex$restricted_rate_5yr, sum(r$units_byright_sum) / sum(r$hu_2020_sum), tolerance = 0.02)
})
