# =====================================================================================================
# validate_tod_stability.R -- is Chicago's by-right density multiplier stable across years, big projects and tracts?
# =====================================================================================================
# PURPOSE (plain English)
#   fit_lot_model.R estimates how many more by-right homes per square foot of land Chicago lots near transit received when
#   zoning allowed more homes (e.g. about 4.3x for the 400-700 sq-ft-per-home band versus the 2,500 reference band, 2021-25).
#   This script tests whether that number depends on the period or on a few large projects:
#     1. EARLY vs LATE: refit on 2021-23 and on 2024-25 separately (lots with no permits stay in as zeros). The earlier fit is
#        the "prediction" of the later relative rate; we report both ratios with 95% intervals, for each band.
#     2. DROP BIG PROJECTS: remove the largest 1, 5 and 10 by-right projects (by homes) and refit.
#     3. DROP TRACTS: remove each of the 10 tracts with the most by-right homes, one at a time, and refit.
#     4. TWO PARTS: separate "does any project get built on the lot" (share of lots with a project) from "homes per active lot".
#   Worked example: if 2021-23 gives 4.0x and 2024-25 gives 4.6x for the 400-700 band with overlapping intervals, the multiplier is
#   stable across the two windows; if one window gives 2x and the other 8x, the single 4.3x hides a period effect.
#
# STATUS  Validation (docs/reform_validation_plan.md, check 3). Does not change any central estimate.
# INPUTS  data/cache/tod_il/chicago_lots.rds and project_lots.csv (build_chicago_lots.R; OBSERVED permits linked to parcels),
#         prototypes/tod_il/data/chicago_density_limits.csv (zoning -> sq ft per home, from a third-party mirror). Specification and
#         sample filters are copied from fit_lot_model.R's main specification ("+ same tract": band + 2020 use | tract).
# OUTPUTS output/validate_tod_stability.csv (one row per check and band: ratio, 95% interval, lots, homes)
# RUN     Rscript prototypes/tod_il/validate_tod_stability.R   (repo root, after build_chicago_lots.R)
# CAVEATS Ratios are per square foot of land; early and late windows have different lengths (3 and 2 years), which cancels in a
#   ratio. Zoning is the 2016 map, so rezonings after 2016 are measured with error. Selection of where density was granted is
#   not addressed, and neither is transfer to suburbs; this tests stability inside Chicago only. The Illinois TOD results were
#   NOT re-run with any alternative multiplier here.
# =====================================================================================================
suppressPackageStartupMessages({library(tidyverse); library(fixest)})
source("prototypes/tod_il/lot_lib.R")
OUT <- "prototypes/tod_il/output"; limits <- read_limits(); setFixest_notes(FALSE)
BANDS <- c("5,000+", "2,500", "1,000-1,350", "400-700", "300 or less")
band_of <- \(x) factor(case_when(x >= 5000 ~ BANDS[1], x >= 2500 ~ BANDS[2], x >= 1000 ~ BANDS[3], x >= 400 ~ BANDS[4], .default = BANDS[5]), BANDS)
EARLY <- 2021:2023; LATE <- 2024:2025; TOP_TRACTS <- 10; TOP_PROJECTS <- c(1, 5, 10)

lots <- readRDS("data/cache/tod_il/chicago_lots.rds") |>
  filter(near_transit, allowed > 0, !is.na(tract), use != "unknown", lot_sf >= 500) |>
  mutate(code = density_code(zone_2016), per_home = limits$lot_sf_per_home[match(code, limits$code)],
         band = relevel(band_of(per_home), BANDS[2]), use = relevel(factor(use), "single-family"))
proj <- read_csv("data/cache/tod_il/project_lots.csv", col_types = cols(pin10 = "c", .default = col_guess())) |> filter(pathway == "by_right")

# Homes on each lot, from the by-right project records. `drop` lists permit numbers to exclude.
homes_on_lots <- \(years, drop = character()) proj |> filter(year %in% years, !permit %in% drop) |>
  summarise(y = sum(units), .by = pin10)
build <- \(years, drop = character()) lots |> select(-any_of("y")) |> left_join(homes_on_lots(years, drop), by = "pin10") |> mutate(y = coalesce(y, 0))
# Sanity check: the full-period rebuild must match fit_lot_model.R's units_byright.
full <- build(2021:2025)
stopifnot(abs(sum(full$y) - sum(lots$units_byright)) < 1e-6)

fit_bands <- \(data, label, subset_active = FALSE) {
  if (subset_active) data <- filter(data, y > 0)
  m <- tryCatch(fepois(y ~ band + use | tract, data = data, offset = ~log(lot_sf), cluster = ~tract), error = \(e) NULL)
  if (is.null(m)) return(tibble())
  ct <- coeftable(m); k <- str_detect(rownames(ct), "^band")
  tibble(check = label, band = str_remove(rownames(ct)[k], "^band"), ratio = exp(ct[k, 1]), lo = exp(ct[k, 1] - 1.96 * ct[k, 2]),
         hi = exp(ct[k, 1] + 1.96 * ct[k, 2]), lots = nobs(m), homes = sum(data$y))
}

by_project <- proj |> summarise(homes = sum(units), .by = permit) |> arrange(desc(homes))
top_tracts <- full |> summarise(homes = sum(y), .by = tract) |> slice_max(homes, n = TOP_TRACTS, with_ties = FALSE) |> pull(tract)

res <- bind_rows(
  fit_bands(full, "Full 2021-25 (reproduces main spec)"),
  fit_bands(build(EARLY), "Early 2021-23"),
  fit_bands(build(LATE), "Late 2024-25"),
  map_dfr(TOP_PROJECTS, \(k) fit_bands(build(2021:2025, by_project$permit[seq_len(k)]), sprintf("Drop largest %d by-right projects", k))),
  map_dfr(top_tracts, \(t) fit_bands(filter(full, tract != t), paste("Drop tract", t))),
  # Two parts: any project on the lot (Poisson on 0/1), and homes per lot among lots that got a project.
  fit_bands(mutate(full, y = as.numeric(y > 0)), "Part 1: lots with any project (0/1)"),
  fit_bands(full, "Part 2: homes per active lot", subset_active = TRUE))
write_csv(res, file.path(OUT, "validate_tod_stability.csv"))

ref <- filter(res, check == "Full 2021-25 (reproduces main spec)") |> select(band, full_lo = lo, full_hi = hi)
summ <- res |> filter(!str_starts(check, "Part")) |> left_join(ref, by = "band") |>
  summarise(min_ratio = min(ratio), max_ratio = max(ratio), checks = n(), outside_full_ci = sum(ratio < full_lo | ratio > full_hi), .by = band)
options(width = 170)
print(as.data.frame(filter(res, check %in% c("Full 2021-25 (reproduces main spec)", "Early 2021-23", "Late 2024-25")), digits = 3))
print(as.data.frame(summ), digits = 3)
print(as.data.frame(select(filter(res, str_starts(check, "Part") | str_starts(check, "Drop largest")), check, band, ratio, lo, hi), digits = 3))
