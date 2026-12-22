# =====================================================================================================
# fit_lot_model.R -- how much more by-right building happens on lots zoned for more homes? (Chicago lots)
# =====================================================================================================
# PURPOSE: estimates, from Chicago's 2021-25 experience, the RATIO of by-right building on lots in a denser zoning
#   band to lots in the reference band (2,500 sq ft of lot per home). These ratios translate "allow denser housing" into
#   a building-rate multiplier. Several specifications are run so readers can see how sensitive the ratio is.
# INPUTS: data/cache/tod_il/chicago_lots.rds (from build_chicago_lots.R; OBSERVED parcels + permits);
#   data/chicago_density_limits.csv (zoning -> sq ft per home); optional PTAXSIM database
#   data/raw/cook_assessor/ptaxsim.db and chicago-adus assessor_buildings_2021.csv (OBSERVED, used for extra controls).
# OUTPUTS (output/): lot_density_ratios.csv (ratio, 95% CI by band and spec), lot_building_rates.csv,
#   lot_upzoning_chicago.csv (extra homes if Chicago RS/RT lots were upzoned to each target band).
# PIPELINE: 6th script of stage_transit. Feeds fit_block_model.R / project_blocks_il.R comparisons. Calibration only.
# RUN: Rscript prototypes/tod_il/fit_lot_model.R
# Worked example: a ratio of 3.0 for "1,000-1,350" means a by-right lot in that band had 3x the homes per square foot
#   of land permitted as a comparable lot in the 2,500 band.
# =====================================================================================================
# Lot-level by-right building rates in Chicago transit areas, 2021-2025, by how many homes zoning allows.
#
# Poisson model of by-right homes per lot: density band + what stood on the lot in 2020, per square foot of land.
# The main version compares lots WITHIN THE SAME TRACT (tract effects), so neighborhood demand does not drive the result.
# CALIBRATION ONLY: uses Cook parcels. Writes rates and scenario totals, never lot records.
#
# Run from repo root: Rscript prototypes/tod_il/fit_lot_model.R   (after build_chicago_lots.R)
suppressPackageStartupMessages({library(tidyverse); library(fixest)})
source("prototypes/tod_il/lot_lib.R")
OUT <- "prototypes/tod_il/output"; limits <- read_limits(); setFixest_notes(FALSE)
BANDS <- c("5,000+", "2,500", "1,000-1,350", "400-700", "300 or less")       # lot square feet required per home
# band_of(): bins a lot's required sq ft per home into the five bands (the band edges are modelling choices).
# Reference band for all ratios is "2,500" (relevel below). Lots under 500 sq ft are dropped as noise (ASSUMED cut-off).
band_of <- \(x) factor(case_when(x >= 5000 ~ BANDS[1], x >= 2500 ~ BANDS[2], x >= 1000 ~ BANDS[3], x >= 400 ~ BANDS[4], .default = BANDS[5]), BANDS)

lots <- readRDS("data/cache/tod_il/chicago_lots.rds") |>
  filter(near_transit, allowed > 0, !is.na(tract), use != "unknown", lot_sf >= 500) |>
  mutate(code = density_code(zone_2016), per_home = limits$lot_sf_per_home[match(code, limits$code)],
         band = relevel(band_of(per_home), BANDS[2]), use = relevel(factor(use), "single-family"),
         downtown = str_detect(code, "^D"), business = str_detect(code, "^BC"), y = units_byright, acres = lot_sf / 43560)

# ---- models ------------------------------------------------------------------------------------------------------------
# Each entry: formula and data. All are Poisson regressions of by-right homes y on lot features with an offset of
# log(lot size), so coefficients are ratios of homes PER SQUARE FOOT. "| tract" adds tract fixed effects: lots are
# compared only to other lots in the same tract, removing neighbourhood demand. The rest are robustness checks.
specs <- list(
  "Raw (no controls)"                     = list(y ~ band, lots),
  "+ 2020 use of the lot"                 = list(y ~ band + use, lots),
  "+ same tract (main)"                   = list(y ~ band + use | tract, lots),
  "Lot size and rail distance" = list(y ~ band + use + log(lot_sf) + log(rail_m + 100) | tract, lots),
  "Residential lot size and rail distance" = list(y ~ band + use + log(lot_sf) + log(rail_m + 100) | tract, filter(lots, !downtown, !business)),
  "Main, without downtown"                = list(y ~ band + use | tract, filter(lots, !downtown)),
  "Main, residential zones only"          = list(y ~ band + use | tract, filter(lots, !downtown, !business)),
  "Main, projects capped at 50 homes"     = list(y ~ band + use | tract, mutate(lots, y = pmin(y, 50))),
  "Main, lots under 10,000 sq ft"         = list(y ~ band + use | tract, filter(lots, lot_sf < 10000)))

ptax_db <- "data/raw/cook_assessor/ptaxsim.db"
# Optional extra-controls spec: only if the PTAXSIM database and 2021 building file are present. The filter keeps tax codes starting
# 70-77 (presumably the City of Chicago; source not documented). Market value is estimated as assessed
# value / assessment level: 25% for class 5xx (commercial) and 10% otherwise (Cook's 2020 levels; source not documented here).
bldg_21 <- tail(sort(Sys.glob("chicago-adus/denominator_sources_*/assessor_buildings_2021.csv")), 1)
if (file.exists(ptax_db) && length(bldg_21)) {
  con <- DBI::dbConnect(RSQLite::SQLite(), ptax_db)
  p20 <- DBI::dbGetQuery(con, "
    SELECT SUBSTR(pin, 1, 10) AS pin10, class, av_clerk, exe_homeowner
    FROM pin
    WHERE year = 2020 AND SUBSTR(tax_code_num, 1, 2) IN ('70','71','72','73','74','75','76','77')
  ") |>
    mutate(fmv = av_clerk / if_else(str_starts(class, "5"), 0.25, 0.10)) |>
    summarise(log_fmv = log(pmax(sum(fmv, na.rm = TRUE), 1000)),
              ho_exe = as.numeric(any(exe_homeowner > 0, na.rm = TRUE)), .by = pin10)
  DBI::dbDisconnect(con)
  b21 <- read_csv(bldg_21, col_types = cols(pin = "c", char_yrblt = "d", char_bldg_sf = "d", .default = col_skip())) |>
    mutate(pin10 = substr(pin, 1, 10)) |>
    summarise(yrblt = suppressWarnings(min(char_yrblt, na.rm = TRUE)), bldg_sf = sum(char_bldg_sf, na.rm = TRUE), .by = pin10)
  lots_ptax <- lots |>
    inner_join(p20, by = "pin10") |>
    left_join(b21, by = "pin10") |>
    mutate(exist_far = coalesce(bldg_sf / lot_sf, 0),
           pre_1920 = as.numeric(is.finite(yrblt) & yrblt > 1850 & yrblt < 1920))
  specs[["+ PTAXSIM & bldg controls | tract"]] <- list(
    y ~ band + use + ho_exe + log_fmv + exist_far + pre_1920 | tract, lots_ptax
  )
}

fits <- map(specs, \(s) fepois(s[[1]], data = s[[2]], offset = ~log(lot_sf), cluster = ~tract))
# ratio = exp(coefficient); 95% interval = exp(coef +/- 1.96 x clustered standard error). Clustering by tract.
ratios <- imap(fits, \(m, name) { ct <- coeftable(m); k <- str_detect(rownames(ct), "^band")
  tibble(model = name, band = str_remove(rownames(ct)[k], "^band"), ratio = exp(ct[k, 1]), lo = exp(ct[k, 1] - 1.96 * ct[k, 2]), hi = exp(ct[k, 1] + 1.96 * ct[k, 2])) }) |> bind_rows()
write_csv(ratios, file.path(OUT, "lot_density_ratios.csv"))

rates <- lots |> summarise(lots = n(), acres = sum(acres), projects = sum(y > 0), homes = sum(y), homes_per_100_acres = 100 * sum(y) / sum(acres), .by = band) |> arrange(band)
write_csv(rates, file.path(OUT, "lot_building_rates.csv"))

# ---- what upzoning the low-density residential lots would add, at each target density --------------------------------------
# Extra homes = homes now built on RS/RT lots x (target band's rate / current band's rate - 1), summed over lots.
low <- lots |> filter(str_detect(code, "^R[ST]"))
base <- low |> summarise(y = sum(y), .by = band)
extra <- function(b, target, data_base = base) {       # b: named log ratios against the 2,500 band
  b <- c(setNames(0, BANDS[2]), b); cur <- b[as.character(data_base$band)]
  sum(data_base$y * pmax(exp(b[[target]] - cur) - 1, 0))
}
set.seed(20261214)   # fixes the 2,000 coefficient draws below, so ranges are reproducible
# Ranges: draw 2,000 coefficient vectors from the fitted multivariate normal (mean = estimates, covariance = vcov),
# recompute extra homes for each draw, and take the 2.5th and 97.5th percentiles.
scen <- map(c("+ same tract (main)", "Main, residential zones only", "Raw (no controls)"), \(nm) {
  m <- fits[[nm]]; k <- str_detect(names(coef(m)), "^band"); b <- setNames(coef(m)[k], str_remove(names(coef(m))[k], "^band"))
  V <- vcov(m)[k, k]; draws <- MASS::mvrnorm(2000, b, V); colnames(draws) <- names(b)
  map(intersect(BANDS[3:5], names(b)), \(t) { d <- apply(draws, 1, extra, target = t)
    tibble(model = nm, target_band = t, extra_homes = extra(b, t), lo = quantile(d, .025), hi = quantile(d, .975)) }) |> bind_rows() }) |> bind_rows()
write_csv(scen, file.path(OUT, "lot_upzoning_chicago.csv"))

options(width = 170); print(rates); print(as.data.frame(ratios), digits = 3); cat("Homes now on RS/RT lots:", sum(base$y), " lots:", nrow(low), "\n"); print(as.data.frame(scen), digits = 3)
