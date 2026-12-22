library(testthat)
suppressPackageStartupMessages(library(tidyverse))
root <- if (dir.exists("prototypes/tod_il")) "prototypes/tod_il" else ".."
source(file.path(root, "chicago_units.R"))
out <- \(f) read_csv(file.path(root, "output", f), show_col_types = FALSE)

test_that("permit text is read as the right number of new homes", {
  expect_equal(text_units("ERECT NEW 3 STORY, 4 DU BUILDING WITH 4 CAR GARAGE"), 4)
  expect_equal(text_units("ERECT A NEW TWO STORY FRAME TWO DWELLING UNIT BUILDING WITH BASEMENT"), 2)
  expect_equal(text_units("ERECT A 2 STORY SINGLE FAMILY RESIDENCE WITH DETACHED 2 CAR GARAGE"), 1)
  expect_equal(text_units("FULL BUILDING PERMIT FOR A 31-STORY BUILDING (154 EFFICIENCY UNITS & 339 DWELLING UNITS)"), 493)
})

test_that("phases and work on existing buildings add no homes, but full permits citing a phase do", {
  expect_equal(text_units("CAISSONS ONLY PERMIT FOR NEW CONSTRUCTION OF A 5 STORY 44 DWELLING UNIT BUILDING"), 0)
  expect_equal(text_units("REVISION TO PERMIT 1 FOR NEW CONSTRUCTION OF 43 DU"), 0)
  expect_equal(text_units("NEW 2 CAR GARAGE FOR EXISTING 3 STORY 6 UNIT RESIDENCE"), 0)
  expect_equal(text_units("FULL BUILDING PERMIT FOR 8 STORY BUILDING WITH 98 DWELLING UNITS. CAISSONS ONLY PERMIT UNDER 101050276"), 98)
  expect_equal(text_units(NA), 0)
})

test_that("phases of one project are linked and separate small buildings are not", {
  xy <- cbind(c(0, 10, 10, 500), 0)
  expect_equal(link_projects(c("1 A", "3 A", "5 A", "9 B"), c(50, 50, 4, 50), xy), c(1, 1, 3, 4))
})

test_that("every calibration year has homes and is close to the Census permit survey", {
  skip_if_not(file.exists(file.path(root, "output/chicago_units_vs_bps.csv")), "model output not built")
  d <- out("chicago_units_vs_bps.csv")
  expect_equal(sort(d$year), 2021:2025)                       # the old calibration had nothing for 2021-2023
  expect_true(all(between(d$ratio, 0.7, 1.4)))
  # Towers can have foundation and full permits in different years, so accuracy is judged on two-year totals.
  d <- arrange(d, year)
  pair <- \(x) head(x, -1) + tail(x, -1)
  expect_true(all(between(pair(d$units) / pair(d$bps_units), 0.85, 1.15)))
  expect_true(between(sum(d$units) / sum(d$bps_units), 0.9, 1.1))
})

test_that("the text rule recovers the city's own count where one exists", {
  skip_if_not(file.exists(file.path(root, "output/chicago_text_rule_check.csv")), "model output not built")
  d <- out("chicago_text_rule_check.csv")
  expect_true(all(between(d$text_rule / d$city_field, 0.85, 1.15)))
})

test_that("calibration totals add up and by-right never exceeds all", {
  skip_if_not(all(file.exists(file.path(root, "output", c("chicago_calibration_summary.csv",
    "chicago_units_per_km2.csv", "chicago_projects_2021_2025.csv")))), "model outputs not built")
  cal <- out("chicago_calibration_summary.csv"); land <- out("chicago_units_per_km2.csv")
  expect_true(all(cal$units_byright_sum <= cal$units_5yr_sum))
  expect_true(all(land$units_byright <= land$units) && sum(land$units_byright) > 0)
  expect_gt(sum(cal$units_5yr_sum) / sum(out("chicago_projects_2021_2025.csv")$units), 0.98)
})
