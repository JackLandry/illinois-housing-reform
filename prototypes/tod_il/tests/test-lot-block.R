library(testthat)
suppressPackageStartupMessages(library(tidyverse))
root <- if (dir.exists("prototypes/tod_il")) "prototypes/tod_il" else ".."
source(file.path(root, "lot_lib.R"))
lim <- read_limits(file.path(root, "data/chicago_density_limits.csv"))
out <- \(f) read_csv(file.path(root, "output", f), show_col_types = FALSE)

test_that("homes allowed follow the zoning tables", {
  expect_equal(homes_allowed(c("RS-3", "RS-3", "RS-1", "RT-4", "RM-5", "B3-2", "DX-5"), c(3125, 6250, 20000, 3125, 3125, 3125, 10000), lim), c(1, 2, 1, 3, 7, 3, 50))
  expect_equal(homes_allowed(c("C3-3", "DS-3", "M1-2", "PD 30", "POS-1", NA), rep(10000, 6), lim), rep(0, 6))    # homes barred or set case by case
  expect_equal(homes_allowed("RT-4", 800, lim), 1)                                                              # small lots keep one home
})

test_that("statewide projection code reads no parcel data", {
  code <- unlist(map(c("fit_block_model.R", "project_blocks_il.R"), \(f) read_lines(file.path(root, f)))) |> str_remove("#.*$")
  expect_false(any(str_detect(code, "cook_parcels|chicago_lots|project_lots|assessor")))
})

test_that("the block version reproduces the lot version", {
  skip_if_not(file.exists(file.path(root, "output/block_vs_lot_ratios.csv")) &&
                file.exists(file.path(root, "output/block_vs_lot_totals.csv")), "model outputs not built")
  r <- out("block_vs_lot_ratios.csv"); t <- out("block_vs_lot_totals.csv")
  expect_true(all(between(r$block / r$lot, 0.85, 1.15)))
  expect_true(all(between(t$block, t$lo, t$hi)))
})

test_that("projection areas add up and rise with allowed density", {
  skip_if_not(file.exists(file.path(root, "output/block_projection_il.csv")), "model output not built")
  p <- out("block_projection_il.csv")
  s <- p |> summarise(parts = sum(extra_permits[area != "Illinois"]), total = extra_permits[area == "Illinois"], .by = target)
  expect_equal(s$parts, s$total, tolerance = 1e-6)
  expect_true(all(diff(s$total) > 0))
})

test_that("every band that gains homes has demolition shares, and net totals use them", {
  skip_if_not(file.exists(file.path(root, "output/chicago_demolition_cases.csv")) &&
                file.exists(file.path(root, "output/block_projection_il.csv")), "model outputs not built")
  k <- out("chicago_demolition_cases.csv") |> filter(model == "block"); p <- out("block_projection_il.csv")
  # Two- and three-flat land (1,000-1,350) gains homes at the denser limits; leaving it out once zeroed its gain
  need <- tibble(current = c("5,000+", "2,500", "5,000+", "2,500", "1,000-1,350"), target = c(rep("1,000-1,350", 2), rep("400-700", 3)))
  expect_equal(nrow(anti_join(need, k, by = c("current", "target"))), 0)
  expect_true(all(between(k$share_now, 0, 1) & between(k$share_new, 0, 1)))
  s <- p |> summarise(parts = sum(net_permits[area != "Illinois"]), total = net_permits[area == "Illinois"], .by = target)
  expect_equal(s$parts, s$total, tolerance = 1e-6)
})

test_that("a cached file is rebuilt when an input or the code changes, or has no fingerprint", {
  dir <- tempfile(); dir.create(dir); f <- file.path(dir, "x.rds"); input <- file.path(dir, "in.txt"); writeLines("1", input)
  build <- function() readLines(input)
  expect_true(cached_rds(f, input, build))
  expect_false(cached_rds(f, input, build))
  writeLines("2", input)
  expect_true(cached_rds(f, input, build))
  expect_equal(readRDS(f), "2")
  expect_true(cached_rds(f, input, function() "new code"))
  unlink(paste0(f, ".key"))
  expect_true(cached_rds(f, input, build))
  expect_error(cached_rds(f, file.path(dir, "gone"), build))
})

test_that("the report uses the current geographic validation and statewide estimates", {
  files <- c("block_holdout_areas.csv", "block_projection_il.csv", "block_specifications.csv")
  skip_if_not(all(file.exists(file.path(root, "output", files))), "model outputs not built")
  h <- out(files[1])
  expect_equal(n_distinct(h$fold), 10L)
  expect_equal(h$ratio, h$predicted / h$built)
  report <- read_file(file.path(root, "output/block_projection_summary.md"))
  expect_match(report, sprintf("%.2f to %.2f", min(h$ratio), max(h$ratio)), fixed = TRUE)
  p <- out(files[2]) |> filter(area == "Illinois")
  s <- out(files[3])
  expect_true(all(is.finite(s$ratio) & s$ratio > 0))
  expect_equal(is.na(s$net), s$model == "Business and commercial only")
  expect_true(all(c("Residential only", "Business and commercial only", "Lots with use, size and rail distance") %in% s$model))
  main <- filter(s, model == "All blocks")
  expect_equal(nrow(main), 2L)
  expect_equal(main$net, p$net_permits[match(main$target, p$target)])
})
