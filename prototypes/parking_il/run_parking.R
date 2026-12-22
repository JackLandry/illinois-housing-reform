# =====================================================================================================================
# run_parking.R  --  the parking-requirement scenario: five-year statewide effect on Illinois housing, relative to baseline
# =====================================================================================================================
# PURPOSE (plain English)
#   Estimates how many extra homes Illinois would get over five years if residential parking minimums ended where they still
#   bind, for houses, 2-4 unit buildings and 5+ unit buildings. Separately it reports the effect of the existing state law
#   (which already removed minimums near transit). include_removed_minimums in assumptions.yml switches whether already-removed
#   minimums count too; removed_minimums*.csv shows both settings. See docs/parking_model_explained.md for the story.
#
# THE MECHANICS IN ONE PARAGRAPH (the functions are in parking_lib.R)
#   For every block-group piece (a block group inside one municipality) and building type: take baseline parking (`required`),
#   guess how much parking builders would still choose with no minimum (`voluntary`), price the saved spaces, and turn the better
#   profit ratio into extra permits (elasticity) plus extra homes per lot (density). Then scale to each place's real permits.
#   Worked example (hypothetical numbers): 100 apartments permitted in a tract, baseline 1.5 spaces, builders would choose 0.9,
#   saving 0.6 spaces x $20,000 x 50% = $6,000 net on a $300,000 unit. In Cook, a 2% gain adds about 1.94 permits
#   (before price feedback, demolition and completion lags).
#
# INPUTS (label: O = observed, E = estimated by another script, A = assumed)
#   assumptions.yml                                  A  (every judgment; sources inside the file)
#   output/voluntary_calibration.csv                 E  calibrate_voluntary.R (Chicago's parking per vehicle with no minimum)
#   output/cut_curves.csv, il_tract_noncar_commute.csv, cars_per_household_curves.csv   E  calibrate_curve.R
#   output/block_group_place_homes.csv, tract_homes_by_size.csv   O/E  build_new_homes.R
#   output/permits_by_place.csv                      O  build_places.R (Census Building Permits Survey, spread by place)
#   il_municipal_parking_minimums.csv                O  hand-compiled municipal code survey (60 places; 44 with a numeric ratio)
#   ../parking_demand/output/il_tract_vehicles_tenure_structure.csv, il_tract_vehicles_per_adult.csv, il_bg_act_coverage.csv   O/E  stage_shared
#   ../tod_il/output/il_tract_tod_screen.csv, chicago_projects_2021_2025.csv ; ../tod_il/assumptions.yml   E/A
#   ../cost_gap_il/output/il_tract_cost_gap.csv      E  rents/prices, break-even rents, housing stock
#   ../fees_il/assumptions.yml (demand elasticity, ramp), ../completion_timing/timing_lib.R   A/E
#   data/raw/tiger/cb_2020_17_bg_500k.zip            O  block-group land area
#
# OUTPUTS (prototypes/parking_il/output/, gitignored)
#   il_tract_parking.csv (the central run, one row per piece and type), by_type.csv, by_area.csv, by_place.csv, sensitivity.csv
#   (one row per test), no_state_law_sensitivity.csv (read by app/tests/model.test.js), removed_minimums.csv,
#   removed_minimums_sensitivity.csv, existing_law.csv.
#
# WHERE IT RUNS   scripts/rebuild.sh -> stage_parking (last). Needs stage_tod, stage_cost_gap and stage_shared first.
# HOW TO RUN      Rscript prototypes/parking_il/run_parking.R   (from the repo root, after the earlier parking scripts)
#
# SECTIONS  1 setup and constants | 2 how much parking is built with no minimum (rules) | 3 tract table | 4 apartment minimums,
#           placement of homes in places | 5 permits per piece | 6 response timing | 7 scenario function run() and the central
#           result | 8 summaries by type, area and place | 9 sensitivity tests (the `tests` table; each row changes ONE assumption) |
#           10 outputs for the switch settings | 11 existing state law near transit (shown beside, not inside, the scenario).
# =====================================================================================================================
suppressPackageStartupMessages(library(tidyverse))
source("prototypes/parking_il/parking_lib.R")
OUT <- "prototypes/parking_il/output"
dir.create(OUT, recursive = TRUE, showWarnings = FALSE)  # not in git; absent on a clean checkout
a <- yaml::read_yaml("prototypes/parking_il/assumptions.yml"); tod <- yaml::read_yaml("prototypes/tod_il/assumptions.yml")$rental
source("prototypes/fees_il/passthrough_lib.R")
fee_a <- yaml::read_yaml("prototypes/fees_il/assumptions.yml")
responses <- fee_a$census_permits
a$construction_elasticity <- unlist(responses[[a$response]])
# Value local apartment rents with the same capitalization assumptions as impact fees.
a$rent_multiple <- 12 * (1 - tod$vacancy) * (1 - tod$non_tax_opex_share) / (fee_a$cap_rate + fee_a$property_tax_rate)
soft <- tod$soft_cost_share_of_hard_and_fees
TYPES <- names(a$building_types); CHICAGO <- "14000"   # Census place FIPS for Chicago
# Unit conversions (exact definitions, not assumptions).
SQM_PER_SQMI <- 2589988   # square metres in a square mile (rounded, as originally coded)
SQFT_PER_QACRE <- 10890   # square feet in a quarter acre: tod_il's typologies give units per quarter acre
read_tracts <- \(path, id = "geoid") read_csv(path, col_types = cols(.default = col_guess(), !!id := "c"))
fill <- \(x) coalesce(x, median(x, na.rm = TRUE))

# ---- 2. How much parking gets built with no minimum (the "rules") ----
# A rule is a function of the tract table d returning spaces per home. by_cars: Chicago's observed parking per renter vehicle (calibrate_voluntary.R),
# raised toward 1 per vehicle as car ownership rises. by_curve: baseline parking times (1 - cut), the cut being the fitted S-curve in non-driver share.
# central_rule is the S-curve; by_car_curve is the exploratory cars-per-household variant.
cal <- read_csv(file.path(OUT, "voluntary_calibration.csv"), show_col_types = FALSE)
by_cars <- \(period, full_at = a$voluntary$full_at) { z <- cal[cal$period == period, ]
  \(d) car_share(d$veh_per_adult, z$k, z$veh_per_adult, full_at) * d$renter_veh }
curves <- read_csv(file.path(OUT, "cut_curves.csv"), show_col_types = FALSE)
by_curve <- \(name) { z <- curves[curves$curve == name, ]
  \(d) d$required * (1 - parking_cut(d$noncar_pct, z$max_cut, z$steepness, z$midpoint)) }
central_rule <- by_curve("central")
car_curves <- read_csv(file.path(OUT, "cars_per_household_curves.csv"), show_col_types = FALSE)
by_car_curve <- \(metric) {
  z <- filter(car_curves, curve == "central", measure == metric)
  if (nrow(z) != 1) stop("Expected exactly one central car-ownership curve for ", metric)
  x <- if (metric == "all_hh") "all_veh_per_hh" else "renter_veh"
  \(d) d$required * (1 - parking_cut_from_cars(d[[x]], z$max_cut, z$steepness, z$midpoint))
}

# ---- 3. Tract table: land, vehicles, commuting, rents and costs joined by tract ID ----
# Missing values (small tracts) are filled with the statewide median via fill(): an ASSUMPTION that affects few tracts.
# Land value per space: land_unit * units_per_qacre / SQFT_PER_QACRE = land $ per sq ft; apartment_lot = lot sq ft per apartment.
land <- sf::st_read("/vsizip/data/raw/tiger/cb_2020_17_bg_500k.zip", quiet = TRUE) |> sf::st_drop_geometry() |>
  summarise(sqmi = sum(ALAND) / SQM_PER_SQMI, .by = c(STATEFP, COUNTYFP, TRACTCE)) |> transmute(geoid = paste0(STATEFP, COUNTYFP, TRACTCE), sqmi)
veh <- read_tracts("prototypes/parking_demand/output/il_tract_vehicles_tenure_structure.csv") |>
  select(geoid, renter_veh = renter_veh_per_hh, all_veh_per_hh, all_hh)
tracts <- read_tracts("prototypes/tod_il/output/il_tract_tod_screen.csv") |>
  mutate(units_per_qacre = map_dbl(best_typology, \(t) tod$typologies[[t]]$units_per_qacre %||% NA_real_),
         land_per_sqft = land_unit * units_per_qacre / SQFT_PER_QACRE, apartment_lot = SQFT_PER_QACRE / units_per_qacre, tract_inside = .data[[a$coverage_col]]) |>
  select(geoid, area_group, tract_inside, land_per_sqft, apartment_lot, est_new_rent, break_even_rent, total_cost_unit) |>
  left_join(veh, by = "geoid") |>
  left_join(land, by = "geoid") |> mutate(hh_per_sqmi = all_hh / sqmi) |>
  left_join(read_tracts("prototypes/parking_demand/output/il_tract_vehicles_per_adult.csv") |> select(geoid, veh_per_adult), by = "geoid") |>
  left_join(read_tracts(file.path(OUT, "il_tract_noncar_commute.csv")) |> select(geoid, noncar_pct), by = "geoid") |>
  left_join(read_tracts("prototypes/cost_gap_il/output/il_tract_cost_gap.csv", "GEO_ID") |> select(geoid = GEO_ID, price_ratio = R, house_cost = mppc_std), by = "geoid") |>
  mutate(  across(c(renter_veh, all_veh_per_hh, veh_per_adult, noncar_pct), fill))

# ---- 4. Apartment minimums and where each municipality's homes are ----
# Apartment minimums: use the survey and updates only to identify repeals.
survey <- read_csv("prototypes/parking_il/il_municipal_parking_minimums.csv", col_types = cols(fips_place = "c", .default = col_guess())) |> filter(!is.na(rep_spaces_per_unit))
surveyed <- deframe(select(survey, fips_place, rep_spaces_per_unit))
local_rule <- c(unlist(a$local_rule_now), surveyed); local_rule <- local_rule[!duplicated(names(local_rule))]

# One row per building type in each part of a block group that lies in one municipality (or outside all of them).
pieces <- read_csv(file.path(OUT, "block_group_place_homes.csv"), col_types = cols(bg = "c", geoid = "c", county = "c", place_key = "c"))
evidence <- placement_evidence(pieces, read_csv(file.path(OUT, "tract_homes_by_size.csv"), col_types = cols(geoid = "c"))) |>
  filter(method %in% c(a$placement, "existing")) |> select(bg, place_key, type, method, weight) |> pivot_wider(names_from = method, values_from = weight) |>
  # A city with no growth of some size falls back on its existing homes of that size.
  mutate(weight = if (sum(.data[[a$placement]]) > 0) .data[[a$placement]] else existing, .by = c(place_key, type))
bg_cover <- read_csv("prototypes/parking_demand/output/il_bg_act_coverage.csv", col_types = cols(GEOID = "c")) |> select(bg = GEOID, bg_inside = strict_with_bus_hubs)
base <- pieces |> inner_join(tracts, by = "geoid") |> left_join(bg_cover, by = "bg") |> left_join(evidence, by = c("bg", "place_key"), relationship = "one-to-many") |>
  mutate(outside_share = 1 - pmin(1, pmax(0, coalesce(bg_inside, tract_inside))), in_chicago = place_key == CHICAGO, house = type == "one", hu = homes,
         # Houses are sold: price against the price that covers cost. The rest are rented.
         rent = if_else(house, price_ratio * house_cost, est_new_rent), be_rent = if_else(house, house_cost, break_even_rent),
         cost = if_else(house, house_cost, total_cost_unit),
         # What $1 of monthly rent is worth in price, at the rental model's own yield and tax rate.
         rent_to_price = if_else(house, fill(total_cost_unit / break_even_rent), 1), land_per_sqft = fill(land_per_sqft),
         lot_sqft_per_unit = case_when(house ~ 1, type == "large" ~ apartment_lot, in_chicago ~ a$building_types$small$lot_sqft_chicago, .default = a$building_types$small$lot_sqft_elsewhere),
         required = map2_dbl(type, in_chicago, \(t, chi) a$building_types[[t]][[if (chi) "required_chicago" else "required_elsewhere"]]),
         # Keep the historical column name required for downstream consumers.
         # Only a zero local rule affects eligibility. Positive ratios do not set supply.
         required_before = if_else(house, required, a$spaces_per_renter_vehicle * renter_veh),
         eligible = house | coalesce(unname(local_rule[place_key]), 1) > 0,
         required = if_else(eligible, required_before, 0)) |>
  filter(!is.na(rent), !is.na(be_rent)) |>
  select(bg, geoid, county, place_key, in_chicago, area_group, type, hu, weight, existing, rent, be_rent, cost, rent_to_price, land_per_sqft, lot_sqft_per_unit,
         renter_veh, all_veh_per_hh, veh_per_adult, noncar_pct, hh_per_sqmi, required, required_before, eligible, outside_share)
stopifnot(!anyNA(base$hh_per_sqmi))

# ---- 5. Permits: each municipality's own count, spread over its tracts by existing homes of the same kind ----
place_permits <- read_csv(file.path(OUT, "permits_by_place.csv"), col_types = cols(place_key = "c", county = "c"))
permits <- place_permits |> pivot_longer(all_of(TYPES), names_to = "type", values_to = "permit_units") |> filter(permit_units > 0)
nowhere <- anti_join(permits, base, by = c("place_key", "type"))   # no matching tract with rents or prices: use the whole county
cat("Permits spread over their county because the municipality has no usable tract:", sum(nowhere$permit_units), "of", sum(permits$permit_units), "\n")
place_spread <- \(b) spread_units(b, anti_join(permits, nowhere, by = c("place_key", "type")) |> summarise(permit_units = sum(permit_units), .by = c(place_key, type)), "place_key")$units_here
by_place_units <- place_spread(base)
by_county <- \(p) spread_units(base, summarise(p, permit_units = sum(permit_units), .by = c(county, type)), "county")
tract <- mutate(base, region = permit_region(county), units_here = by_place_units + by_county(nowhere)$units_here)

# Test: Chicago's permits at the places its projects were really permitted.
chicago_real <- read_csv("prototypes/tod_il/output/chicago_projects_2021_2025.csv", show_col_types = FALSE) |>
  sf::st_as_sf(coords = c("longitude", "latitude"), crs = 4326) |> sf::st_transform(4269) |>
  sf::st_join(sf::st_read("/vsizip/data/raw/tiger/cb_2020_17_bg_500k.zip", quiet = TRUE) |> select(bg = GEOID), join = sf::st_nearest_feature) |> sf::st_drop_geometry() |>
  mutate(type = case_when(units == 1 ~ "one", units < 5 ~ "small", .default = "large")) |> summarise(real = sum(units), .by = c(bg, type))
real_chicago <- \(d) d |> left_join(chicago_real, by = c("bg", "type")) |>
  mutate(units_here = if_else(in_chicago, sum(units_here[in_chicago]) * coalesce(real, 0) / sum(real[in_chicago], na.rm = TRUE), units_here), .by = type) |> select(-real)

stock <- sum(read_csv("prototypes/cost_gap_il/output/il_tract_cost_gap.csv", col_select = hu_2026, show_col_types = FALSE)$hu_2026, na.rm = TRUE)
demand <- fee_a$feedback$demand
# ---- 6. Response timing (since 2026-12-17) ----
# Cheaper projects (cost channel) respond like the fee cut; more homes on a site (density channel) respond like an upzoning.
# Shares are of the full-pace five-year permits, by building type (completion_timing/timing_lib.R).
source("prototypes/completion_timing/timing_lib.R")
bt <- mutate(build_times(), type = recode(type, multi = "large"))
tod_ex <- yaml::read_yaml("prototypes/tod_il/assumptions.yml")$extrapolation
ramp_cost <- unlist(fee_a$timing$cases[[fee_a$timing$central]]); ramp_density <- unlist(tod_ex$ramp_cases[[tod_ex$ramp_case]])
by_type_share <- \(w, k) map_dbl(ramp_shares_by_type(w, bt), k)[TYPES]
a$timing <- list(cost_permits = by_type_share(ramp_cost, "permit_share"), cost_finished = by_type_share(ramp_cost, "finished_share"),
                 density_permits = by_type_share(ramp_density, "permit_share"), density_finished = by_type_share(ramp_density, "finished_share"))
immediate <- map_dbl(ramp_shares_by_type(rep(1, 5), bt), "finished_share")[TYPES]
stopifnot(max(abs(immediate - unlist(a$completion_ratio)[TYPES])) < .005)
# ---- 7. Scenario function ----
el <- a$existing_law
near_rule <- \(rule = central_rule, period = a$voluntary$central) { chicago_rule <- by_cars(period); \(d) if_else(d$in_chicago & d$type != "one", chicago_rule(d), rule(d)) }
# The switch. Off: homes outside the state-law area, under today's local rules.
# On: the old local rules come back, and homes near transit (inside the area) are counted too, with Chicago's old minimum there.
# `change` alters the tracts for one test, after the old rules are restored. Near transit, a test that changes the curve changes it outside Chicago's 2+ unit buildings only.
# `local` can be turned off to count the state law alone, which is the app's second starting point.
run <- \(removed, change = identity, p = a, rule = central_rule, chicago_required = el$chicago_required, local = removed, price_feedback = TRUE) {
  d <- change(if (local) mutate(tract, required = required_before, eligible = TRUE) else tract)
  result <- bind_rows(outside = run_parking(d, p, rule, soft),
            near = if (removed) run_parking(inside_law(d, chicago_required), p, near_rule(rule), soft), .id = "part")
  # Before market feedback, exempt locations must receive no direct benefit.
  exempt <- !result$eligible | result$outside_share == 0
  stopifnot(all(result$cost_gross_5yr[exempt] == 0), all(result$density_5yr[exempt] == 0))
  ramp_parking(if (price_feedback) parking_feedback(result, p, stock, demand) else result, p) }
total <- \(...) run(...) |> summarise(cost_channel = sum(cost_5yr), density_channel = sum(density_5yr),
                                      completions_5yr = sum(cost_5yr * cost_done + density_5yr * density_done), .by = type)
# ---- 7b. Central result under the chosen switch ----
on <- a$include_removed_minimums
stopifnot(isTRUE(on) || isFALSE(on))
cat("Already-removed minimums counted:", on, "\n")
set <- \(...) modifyList(a, list(...))
space <- \(...) modifyList(a$space, list(...))
fixed_loss <- \(x) { p <- a; p$space$value_share <- NULL; p$space$rent_loss_per_month <- x; p }   # set() cannot remove a value
limited <- \(x) set(building_types = modifyList(a$building_types, list(small = list(parking_limited_share = x), large = list(parking_limited_share = x))))
finish <- \(d) mutate(d, permits_5yr = cost_channel + density_channel, pct_of_baseline = 100 * permits_5yr / (5 * a$baseline_permits_per_year))
central <- run(on)
write_csv(central, file.path(OUT, "il_tract_parking.csv"))

# ---- 8. Summaries: weighted averages use homes in scope (permits x share outside the state-law area) as weights ----
wtd <- \(x, w) if (sum(w) > 0) weighted.mean(x, w) else NA_real_
describe <- \(d, ...) d |> mutate(w = units_here * outside_share) |>
  summarise(homes_5yr = sum(units_here[part == "outside"]), homes_in_scope = sum(w), noncar_pct = wtd(noncar_pct, w), spaces_before = wtd(required, w), spaces_after = wtd(voluntary, w),
            cost_per_space = wtd(per_space, w), cost_channel = sum(cost_5yr), density_channel = sum(density_5yr), permits_5yr = cost_channel + density_channel, .by = c(...))
write_csv(describe(central, type), file.path(OUT, "by_type.csv"))
write_csv(describe(central, area_group, type), file.path(OUT, "by_area.csv"))
# Where to look up real parking rules first.
write_csv(describe(central, place_key) |> left_join(summarise(place_permits, place = first(place), .by = place_key), by = "place_key") |> relocate(place) |> arrange(desc(permits_5yr)), file.path(OUT, "by_place.csv"))

# ---- 9. Sensitivity tests: each row re-runs the model changing the named assumption(s); read off sensitivity.csv ----
# `rule` swaps the parking rule, `p` the assumptions, `change` the tract table. The "Low"/"High" rows move several assumptions together.
rentals <- \(x, d = tract) mutate(d, required = if_else(type == "one" | !eligible, required, .env$x))
# Train commuters in well-off suburbs often own a car each. Not driving to work does not mean needing no parking there.
commuters_keep <- \(d) if_else(d$noncar_pct > 20 & d$veh_per_adult > .8, d$required, central_rule(d))
tests <- tribble(~test, ~changed,
  "Central", list(),
  "Fixed prices", list(price_feedback = FALSE),
  "Cars per household: all households", list(rule = by_car_curve("all_hh")),
  "Cars per renter household", list(rule = by_car_curve("renter_hh")),
  "Sharper curve (fits the cities best)", list(rule = by_curve("sharp")),
  "Gentler curve", list(rule = by_curve("gentle")),
  "Curve fitted without Cincinnati", list(rule = by_curve("no_cincinnati")),
  "Curve from before-and-after changes, no control groups (earlier)", list(rule = by_curve("before_after")),
  "Curve with no effect in citywide reforms (Buffalo, Hartford)", list(rule = by_curve("citywide_zero")),
  "Every tract cuts parking 10%", list(rule = \(d) .9 * d$required),
  "Houses cut parking like apartments (earlier)", list(p = set(building_types = modifyList(a$building_types, list(one = list(parking_responds = 1))))),
  "No cut where over 20% do not drive but cars per adult exceed 0.8", list(rule = commuters_keep),
  "County permits spread by existing homes (earlier method)", list(change = \(t) mutate(t, units_here = spread_units(t, summarise(permits, permit_units = sum(permit_units), .by = c(county, type)), "county")$units_here)),
  "Spread by existing homes inside each city (earlier method)", list(change = \(t) mutate(t, weight = existing) |> (\(b) mutate(b, units_here = place_spread(b)))()),
  "Chicago homes at their real locations", list(change = real_chicago),
  "1.0 spaces per renter vehicle", list(change = \(t) rentals(t$renter_veh, t)),
  "1.5 spaces per renter vehicle", list(change = \(t) rentals(1.5 * t$renter_veh, t)),
  "Flat 1.60 spaces per apartment", list(change = \(t) rentals(1.6, t)),
  "All apartment spaces structured at $52,000", list(p = set(space = space(surface_build_cost = 1e9, garage_build_cost = 52000))),
  "All apartment spaces garages at $35,000", list(p = set(space = space(surface_build_cost = 1e9))),
  "Dropped spaces were worth a quarter of their cost", list(p = set(space = space(value_share = .25))),
  "Dropped spaces were worth three quarters of their cost", list(p = set(space = space(value_share = .75))),
  "Dropped spaces were worth $50 a month (earlier)", list(p = fixed_loss(50)),
  "Dropped spaces were worth $142 a month", list(p = fixed_loss(142)),
  "Land prices half as high", list(change = \(t) mutate(t, land_per_sqft = land_per_sqft / 2)),
  "Land prices twice as high", list(change = \(t) mutate(t, land_per_sqft = land_per_sqft * 2)),
  "Weak regional response", list(p = set(construction_elasticity = unlist(responses$weak))),
  "Quadratic regional response", list(p = set(construction_elasticity = unlist(responses$quadratic))),
  "Strong regional response", list(p = set(construction_elasticity = unlist(responses$strong))),
  "Elasticity 0.5", list(p = set(construction_elasticity = .5)),
  "Elasticity 3", list(p = set(construction_elasticity = 3)),
  "Elasticity 1.2 (Illinois, converted from Baum-Snow and Han)", list(p = set(construction_elasticity = 1.2)),
  "Room on the lot counts at any density (earlier)", list(p = set(density_gain_min_hh_per_sqmi = 0)),
  "Room on the lot counts from 1,000 households per sq mi", list(p = set(density_gain_min_hh_per_sqmi = 1000)),
  "Room on the lot counts from 4,000 households per sq mi", list(p = set(density_gain_min_hh_per_sqmi = 4000)),
  "Parking never limits unit count", list(p = limited(0)),
  "Parking limits unit count in a third of projects (2+ units)", list(p = limited(1/3)),
  "Parking limits unit count in two-thirds of projects (2+ units)", list(p = limited(2/3)),
  "Parking always limits unit count (2+ units)", list(p = limited(1)),
  "Low: sharper curve, weak regional response, never limits units", list(rule = by_curve("sharp"), p = modifyList(limited(0), list(construction_elasticity = unlist(responses$weak)))),
  # The tested range moves the two main assumptions. The Low and High rows around it also move how often parking limits unit count.
  "Range low: sharper curve, weak regional response", list(rule = by_curve("sharp"), p = set(construction_elasticity = unlist(responses$weak))),
  "Range high: gentler curve, strong regional response", list(rule = by_curve("gentle"), p = set(construction_elasticity = unlist(responses$strong))),
  "High: gentler curve, strong regional response, always limits units", list(rule = by_curve("gentle"), p = modifyList(limited(1), list(construction_elasticity = unlist(responses$strong)))))
# Tests that only matter near transit, so they change nothing when the switch is off.
high <- tests$changed[[which(str_starts(tests$test, "High:"))]]
tests <- bind_rows(tests, tribble(~test, ~changed,
  "Chicago had no minimum left near transit (its own July 2025 repeal, applied to all of it)", list(chicago_required = list(one = 0, small = 0, large = 0)),
  "Chicago apartment minimum near transit 1.0, as if the city had not cut it", list(chicago_required = el$chicago_required_high),
  "High, and Chicago apartment minimum near transit 1.0", c(high, list(chicago_required = el$chicago_required_high))))
# Leave-one-out curves (validate_leave_one_out.R, optional): each refits the curve without one reform city, as a validation range.
loo_file <- file.path(OUT, "loo_curves.csv")
if (file.exists(loo_file)) {
  loo <- read_csv(loo_file, show_col_types = FALSE)
  tests <- bind_rows(tests, tibble(test = paste("Leave out", loo$left_out), changed = pmap(loo, \(left_out, max_cut, steepness, midpoint)
    list(rule = \(d) d$required * (1 - parking_cut(d$noncar_pct, max_cut, steepness, midpoint))))))
}
by_test <- \(d) d |> mutate(type = paste0(type, "_permits")) |> summarise(v = sum(cost_channel + density_channel), .by = c(test, type)) |> pivot_wider(names_from = type, values_from = v)
tally <- \(r) r |> finish() |> summarise(across(c(cost_channel, density_channel, permits_5yr, completions_5yr, pct_of_baseline), sum), .by = test) |> left_join(by_test(r), by = "test")
# ---- 10. Run every test under three switch settings ----
# current_law: minimums already removed stay removed; state_law_only: the state law alone; removed_counted: old local minimums restored and counted.
settings <- list(current_law = list(FALSE), state_law_only = list(TRUE, local = FALSE), removed_counted = list(TRUE))
both <- map(settings, \(s) tests |> mutate(r = map(changed, \(x) do.call(total, c(s, x)))) |> select(-changed) |> unnest(r))
tallies <- map(both, tally)
sens <- tallies[[if (on) "removed_counted" else "current_law"]]
write_csv(sens, file.path(OUT, "sensitivity.csv"))

# Preserve the two response ramps and building sizes for the annual market export.
both$current_law |>
  filter(test == "Central" | str_starts(test, "Range ")) |>
  mutate(case = case_when(test == "Central" ~ "central", str_starts(test, "Range low") ~ "low", TRUE ~ "high")) |>
  summarise(across(c(cost_channel, density_channel), sum), .by = c(case, type)) |>
  write_csv(file.path(OUT, "annual_inputs.csv"))

# Read by app/tests/model.test.js: the app's second starting point restores the state law only.
write_csv(tallies$state_law_only, file.path(OUT, "no_state_law_sensitivity.csv"))

# Both settings side by side (and the state law alone), whichever way the switch is set. The difference is what removing those minimums adds.
compare <- \(d, keys) d |> bind_rows(.id = "setting") |> select(setting, all_of(keys), permits_5yr, completions_5yr) |>
  pivot_wider(names_from = setting, values_from = c(permits_5yr, completions_5yr)) |>
  mutate(permits_5yr_from_removed = permits_5yr_removed_counted - permits_5yr_current_law,
         completions_5yr_from_removed = completions_5yr_removed_counted - completions_5yr_current_law)
by_type_both <- map(both, \(r) finish(filter(r, test == "Central")))
write_csv(compare(by_type_both, "type"), file.path(OUT, "removed_minimums.csv"))
write_csv(compare(tallies, "test"), file.path(OUT, "removed_minimums_sensitivity.csv"))

# ---- existing state law, near transit: shown beside the scenario, not inside it ----
# Chicago buildings with 2+ homes use what its own projects near rail built. Houses, and everywhere else, use the curve.
law <- \(case, chicago_required, rule = near_rule()) run_parking(inside_law(tract, chicago_required), a, rule, soft) |>
  mutate(part = "outside", case = case, area = if_else(in_chicago, "Chicago", if_else(area_group == "Cook (incl. Chicago)", "Suburban Cook", area_group))) |>
  parking_feedback(a, stock, demand) |> ramp_parking(a) |>
  mutate(completions_row = cost_5yr * cost_done + density_5yr * density_done) |>
  (\(x) left_join(describe(x, case, area, type), summarise(x, completions_5yr = sum(completions_row), .by = c(case, area, type)), by = c("case", "area", "type")))()
laws <- bind_rows(law("Central: Chicago apartment minimum already 0.5", el$chicago_required), law("High: Chicago apartment minimum still 1.0", el$chicago_required_high),
                  law("Central, Chicago share from after Jul 2025", el$chicago_required, near_rule(period = a$voluntary$low)))
write_csv(laws, file.path(OUT, "existing_law.csv"))

show <- \(d) print(as.data.frame(mutate(d, across(where(is.double), \(x) round(x, 2)))))
show(describe(central, type)); show(describe(central, area_group, type)); show(sens)
show(compare(by_type_both, "type")); show(compare(tallies, "test"))
show(filter(laws, str_starts(case, "Central:"))); show(summarise(laws, across(c(permits_5yr, completions_5yr), sum), .by = case))
