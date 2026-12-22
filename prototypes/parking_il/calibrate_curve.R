# =====================================================================================================================
# calibrate_curve.R  --  how far does parking fall when minimums end, as a function of how many commuters do not drive?
# =====================================================================================================================
# PURPOSE (plain English)
#   The central parking model says: when a minimum ends, builders drop a share of the required spaces, and that share
#   rises (S-shaped) with the share of commuters who do not drive to work, because those neighbourhoods need fewer
#   spaces. The evidence for the S-curve is seven cities that ended minimums (Sohoni & Lee 2025). This script fits the
#   curve   cut = max_cut * plogis(steepness * (noncar_pct - midpoint))   (parking_cut() in parking_lib.R)
#   to those cities, and prepares the Illinois tract inputs the curve is applied to.
#   Worked example (Grand Rapids, reform_cities.csv): parking went 127.2 -> 123.4 (% of old minimum) where minimums ended,
#   but 123.7 -> 109.2 in the comparison area. Cut = -((123.4 - 127.2) - (109.2 - 123.7)) / 127.2 = -(-3.8 + 14.5) / 127.2 = -8.4%
#   (parking fell LESS than in the comparison area, so the reform "cut" is slightly negative).
#
# INPUTS
#   prototypes/parking_il/reform_cities.csv   OBSERVED from Sohoni & Lee 2025 (doi 10.1177/0739456X251343047), Table 3:
#        parking_before / parking_after, control_before / control_after (% of the old minimum).
#        not_driving_pct is READ BY EYE from the paper's Figure 4 (approximate, includes remote workers as not driving).
#        remote_pct is the ACS 2017-2021 citywide remote-work share (B08301), the release closest to the paper's figures.
#        `use` = FALSE drops Washington and San Francisco (see README "Left out").
#   prototypes/parking_il/assumptions.yml (curve: steepness, cars_per_hh_steepness)   ASSUMED (judgment): see below.
#   data/raw/acs/acs5_2024_table_based/5YRData.zip   OBSERVED (survey estimate): B08301 (commute mode) and B25044 (vehicles).
#
# OUTPUTS (prototypes/parking_il/output/)
#   cut_curves.csv                 fitted max_cut and midpoint for the central / sharp / gentle curves and three variants
#                                  (no_cincinnati, before_after, citywide_zero). Read by run_parking.R.
#   reform_cities_commuters.csv    the cities with the remote-adjusted non-driver share and cut columns.
#   il_tract_noncar_commute.csv    Illinois tract noncar_pct (remote workers left out). Read by run_parking.R, test_placement.R.
#   reform_cities_cars.csv, cars_per_household_curves.csv   the exploratory cars-per-household alternative (not central).
#
# WHERE IT RUNS   scripts/rebuild.sh -> stage_parking (fourth). Supports docs/parking_model_explained.md (step 4).
# HOW TO RUN      Rscript prototypes/parking_il/calibrate_curve.R   (from the repo root)
#
# SENSITIVITY NOTE  Only max_cut and midpoint are fitted. The steepness is a JUDGMENT (no city sits where the S-curve
# jumps, so the data cannot pin it down). run_parking.R's sensitivity rows "Sharper curve" and "Gentler curve" re-run the model
# with the other two steepness values; read their size in output/sensitivity.csv.
# Remote workers are taken out of both sides here, because they often own cars and their number jumped after 2020.
# =====================================================================================================================
suppressPackageStartupMessages(library(tidyverse))
source("prototypes/parking_il/parking_lib.R")
DIR <- "prototypes/parking_il"; OUT <- file.path(DIR, "output")
dir.create(OUT, showWarnings = FALSE)

# Optimiser settings (numerical, not assumptions). Start values: max_cut on the logit scale 0 (= 50%) and midpoint 28 % non-drivers
# (a numerical starting guess); maxit/reltol are tight so the fit converges.
OPTIM_START <- c(0, 28); OPTIM_CONTROL <- list(maxit = 20000, reltol = 1e-12)
# Grid search for the cars-per-household curve: number of candidate midpoints, and the padding (in 1/steepness units) beyond the data range.
MIDPOINT_GRID_N <- 20001; MIDPOINT_PAD <- 10
# Non-driver shares at which the fitted central curve is printed for a quick look.
PRINT_NONCAR <- c(5, 10, 15, 20, 25, 30, 40, 50)
a <- yaml::read_yaml(file.path(DIR, "assumptions.yml"))
curve_a <- a$curve
# ---- 1. Per-city cut (difference-in-differences) and remote-adjusted non-driver share ----
# noncar: the paper counts remote workers as non-drivers. To remove them from both numerator and denominator:
#   noncar = 100 * (1 - (1 - not_driving/100) / (1 - remote/100)).  Example: 20% "not driving", 8.8% remote -> 100*(1-0.8/0.912) = 12.3%.
# control_change: change in the comparison area (0 where none exists: Buffalo, Hartford, which are citywide).
cities <- read_csv(file.path(DIR, "reform_cities.csv"), show_col_types = FALSE) |>
  mutate(noncar = 100 * (1 - (1 - not_driving_pct / 100) / (1 - remote_pct / 100)), control_change = coalesce(control_after - control_before, 0),
         cut = -((parking_after - parking_before) - control_change) / parking_before,
         cut_before_after = 1 - parking_after / parking_before,                           # earlier method: control group ignored
         cut_citywide_zero = if_else(is.na(control_before), 0, cut))                      # Table 4: no citywide effect once the trend is included

# ---- 2. Fit the S-curve (central, sharp, gentle, and three variants) ----
# The steepness is set in assumptions.yml; the maximum cut and the midpoint are fitted by least squares
# (max_cut is optimised on the logit scale via plogis() so it stays between 0 and 1). The variants refit the central steepness to
# different inputs: without Cincinnati (only 10 projects beforehand), with the earlier no-comparison-group cut, and with
# the citywide reforms set to no effect.
fit <- function(steepness, d, col = "cut") {
  o <- optim(OPTIM_START, \(p) sum((d[[col]] - parking_cut(d$noncar, plogis(p[1]), steepness, p[2]))^2), control = OPTIM_CONTROL)
  tibble(max_cut = plogis(o$par[1]), steepness, midpoint = o$par[2], sse = o$value)
}
curves <- imap_dfr(curve_a$steepness, \(k, n) fit(k, filter(cities, use)) |> mutate(curve = n, .before = 1)) |>
  bind_rows(fit(curve_a$steepness$central, filter(cities, use, city != "Cincinnati")) |> mutate(curve = "no_cincinnati"),
            fit(curve_a$steepness$central, filter(cities, use), "cut_before_after") |> mutate(curve = "before_after"),
            fit(curve_a$steepness$central, filter(cities, use), "cut_citywide_zero") |> mutate(curve = "citywide_zero"))
write_csv(curves, file.path(OUT, "cut_curves.csv"))
write_csv(cities, file.path(OUT, "reform_cities_commuters.csv"))

# ---- 3. Illinois tract inputs for the curve ----
# Illinois tracts: share of commuters (remote workers left out) who do not drive or carpool, ACS 2020-2024.
# B08301_E001 = all workers, _E002 = car/truck/van, _E021 = worked from home. noncar_pct = 100 * (1 - car / (all - remote)).
# Example: 1,000 workers, 700 drive, 100 work from home -> 100 * (1 - 700/900) = 22%.
read_delim(pipe("unzip -p data/raw/acs/acs5_2024_table_based/5YRData.zip data/prt01/prod/sumfile_new/output/2024/5YRData/acsdt5y2024-b08301.dat"),
           delim = "|", col_types = cols(.default = "c"), progress = FALSE) |>
  filter(str_starts(GEO_ID, "1400000US17")) |>
  transmute(geoid = str_remove(GEO_ID, "^1400000US"), across(c(all = B08301_E001, car = B08301_E002, remote = B08301_E021), as.numeric),
            noncar_pct = if_else(all > remote, 100 * (1 - car / (all - remote)), NA)) |>
  write_csv(file.path(OUT, "il_tract_noncar_commute.csv"))

# ---- 4. Exploratory alternative: curve on cars per household (a stress test, not the central model) ----
# ACS 2024 B25044 counts for the reform cities. Honolulu uses the county geography
# because the city and county are consolidated; the other six use city places.
geographies <- tribble(
  ~city, ~geoid, ~geography,
  "Grand Rapids", "1600000US2634000", "City place",
  "Buffalo", "1600000US3611000", "City place",
  "Honolulu", "0500000US15003", "Honolulu County",
  "Hartford", "1600000US0937000", "City place",
  "Cincinnati", "1600000US3915000", "City place",
  "Champaign", "1600000US1712385", "City place",
  "Somerville", "1600000US2562535", "City place"
)
vehicle_table <- read_delim(
  pipe(sprintf("unzip -p %s %s",
               shQuote("data/raw/acs/acs5_2024_table_based/5YRData.zip"),
               shQuote("data/prt01/prod/sumfile_new/output/2024/5YRData/acsdt5y2024-b25044.dat"))),
  delim = "|", col_types = cols(.default = "c"), progress = FALSE
) |>
  filter(GEO_ID %in% geographies$geoid) |>
  mutate(across(starts_with("B25044_E"), as.numeric)) |>
  transmute(
    geoid = GEO_ID,
    all_hh = B25044_E001,
    renter_hh = B25044_E009,
    all_vehicles = B25044_E004 + 2 * B25044_E005 + 3 * B25044_E006 + 4 * B25044_E007 + 5 * B25044_E008 +
      B25044_E011 + 2 * B25044_E012 + 3 * B25044_E013 + 4 * B25044_E014 + 5 * B25044_E015,
    renter_vehicles = B25044_E011 + 2 * B25044_E012 + 3 * B25044_E013 + 4 * B25044_E014 + 5 * B25044_E015
  ) |>
  mutate(all_veh_per_hh = all_vehicles / all_hh, renter_veh_per_hh = renter_vehicles / renter_hh)
stopifnot(nrow(vehicle_table) == nrow(geographies), !anyNA(vehicle_table$all_veh_per_hh),
          !anyNA(vehicle_table$renter_veh_per_hh))
cars <- geographies |>
  left_join(vehicle_table, by = "geoid") |>
  left_join(select(cities, city, cut, use), by = "city")
write_csv(cars, file.path(OUT, "reform_cities_cars.csv"))

# Fit by grid search over the midpoint; for each midpoint the best max_cut has a closed form (least squares through the origin:
# sum(cut * s) / sum(s^2), where s is the curve's shape), clipped to 0-1. Vehicles are B25044 counts with "5 or more" coded as 5 (a lower bound).
fit_car_curve <- function(steepness, d, x) {
  x_values <- d[[x]]
  midpoint_grid <- seq(min(x_values) - MIDPOINT_PAD / steepness, max(x_values) + MIDPOINT_PAD / steepness,
                       length.out = MIDPOINT_GRID_N)
  candidates <- map_dfr(midpoint_grid, \(midpoint) {
    curve_share <- plogis(-steepness * (x_values - midpoint))
    max_cut <- min(1, max(0, sum(d$cut * curve_share) / sum(curve_share^2)))
    tibble(max_cut, midpoint, sse = sum((d$cut - max_cut * curve_share)^2))
  })
  best <- slice_min(candidates, sse, n = 1, with_ties = FALSE)
  tibble(max_cut = best$max_cut, steepness, midpoint = best$midpoint, sse = best$sse,
         r_squared_vs_mean = 1 - best$sse / sum((d$cut - mean(d$cut))^2),
         midpoint_outside_city_range = best$midpoint < min(x_values) | best$midpoint > max(x_values))
}
car_curves <- imap_dfr(a$curve$cars_per_hh_steepness, \(k, name) {
  bind_rows(
    fit_car_curve(k, filter(cars, use), "all_veh_per_hh") |> mutate(measure = "all_hh"),
    fit_car_curve(k, filter(cars, use), "renter_veh_per_hh") |> mutate(measure = "renter_hh")
  ) |> mutate(curve = name, .before = 1)
})
write_csv(car_curves, file.path(OUT, "cars_per_household_curves.csv"))
print(as.data.frame(cities)); print(as.data.frame(curves))
central <- filter(curves, curve == "central")
print(tibble(noncar = PRINT_NONCAR) |> mutate(cut_pct = 100 * parking_cut(noncar, central$max_cut, central$steepness, central$midpoint)))
print(as.data.frame(cars)); print(as.data.frame(car_curves))
