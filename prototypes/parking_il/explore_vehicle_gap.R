# Exploratory only. Run after run_parking.R: Rscript prototypes/parking_il/explore_vehicle_gap.R
# Reuses prepared current-law inputs and native Illinois economics; never overwrites headline/app outputs.
suppressPackageStartupMessages(library(tidyverse))
source("prototypes/parking_il/parking_lib.R")
source("prototypes/completion_timing/timing_lib.R")
source("states/_template/R/data_census.R")
source("states/_template/R/parking_vehicles.R")
out <- "prototypes/parking_il/output"
a <- yaml::read_yaml("prototypes/parking_il/assumptions.yml")
fees <- yaml::read_yaml("prototypes/fees_il/assumptions.yml")
rental <- yaml::read_yaml("prototypes/tod_il/assumptions.yml")$rental
a$construction_elasticity <- unlist(fees$census_permits[[a$response]])
a$rent_multiple <- 12 * (1 - rental$vacancy) * (1 - rental$non_tax_opex_share) / (fees$cap_rate + fees$property_tax_rate)
a$curves <- read_csv(file.path(out, "cut_curves.csv"), show_col_types = FALSE)
saved <- read_csv(file.path(out, "il_tract_parking.csv"),
                  col_types = cols(bg = "c", geoid = "c", county = "c", place_key = "c"))
if (any(saved$part != "outside") || isTRUE(a$include_removed_minimums))
  stop("Requires current-law outputs: set include_removed_minimums to false and run run_parking.R.", call. = FALSE)
d <- saved |> select(part, bg, geoid, county, region, place_key, in_chicago, area_group, type,
                     rent, be_rent, cost, rent_to_price, land_per_sqft, lot_sqft_per_unit,
                     noncar_pct, hh_per_sqmi, required, outside_share, units_here)
cache <- "data/cache/states/il"
dir.create(cache, recursive = TRUE, showWarnings = FALSE)
vehicles <- function(prefix) {
  inner_join(read_acs5("b25003", "17", prefix, cache), read_acs5("b25046", "17", prefix, cache), by = "GEO_ID") |>
    transmute(id = str_remove(GEO_ID, paste0("^", prefix)), all_hh = B25003_E001, renter_hh = B25003_E003,
              all_vehicles_per_hh = if_else(all_hh > 0, B25046_E001 / all_hh, NA_real_),
              renter_vehicles_per_hh = if_else(renter_hh > 0, B25046_E003 / renter_hh, NA_real_))
}
tract_veh <- vehicles("1400000US") |> rename(geoid = id)
county_veh <- vehicles("0500000US") |> rename(county = id) |>
  rename_with(\(x) paste0("county_", x), -county)
d <- d |> left_join(tract_veh, by = "geoid") |> left_join(county_veh, by = "county") |>
  mutate(all_vehicle_source = if_else(is.finite(all_vehicles_per_hh), "tract", "county fallback"),
         renter_vehicle_source = if_else(is.finite(renter_vehicles_per_hh), "tract", "county fallback"),
         all_vehicles_per_hh = coalesce(all_vehicles_per_hh, county_all_vehicles_per_hh),
         renter_vehicles_per_hh = coalesce(renter_vehicles_per_hh, county_renter_vehicles_per_hh),
         units = units_here)
if (any(!is.finite(d$all_vehicles_per_hh)) || any(!is.finite(d$renter_vehicles_per_hh)))
  stop("Unresolved ACS vehicle estimates; inspect tract/county coverage.", call. = FALSE)
fee <- yaml::read_yaml("prototypes/fees_il/assumptions.yml")
tod <- yaml::read_yaml("prototypes/tod_il/assumptions.yml")
bt <- build_times() |> mutate(type = recode(type, multi = "large"))
types <- names(a$building_types)
share <- \(w, k) map_dbl(ramp_shares_by_type(w, bt), k)[types]
cost_ramp <- unlist(fee$timing$cases[[fee$timing$central]])
density_ramp <- unlist(tod$extrapolation$ramp_cases[[tod$extrapolation$ramp_case]])
a$timing <- list(cost_permits = share(cost_ramp, "permit_share"), cost_finished = share(cost_ramp, "finished_share"),
                 density_permits = share(density_ramp, "permit_share"), density_finished = share(density_ramp, "finished_share"))
soft <- tod$rental$soft_cost_share_of_hard_and_fees
stock <- sum(read_csv("prototypes/cost_gap_il/output/il_tract_cost_gap.csv",
                      col_select = hu_2026, show_col_types = FALSE)$hu_2026, na.rm = TRUE)
run <- function(cohorts) {
  r <- run_parking(mutate(cohorts, units_here = units), a,
                   \(z) z$required * (1 - z$flat_cut), soft)
  ramp_parking(parking_feedback(r, a, stock, fee$feedback$demand), a) |>
    mutate(permits_5yr = cost_5yr + density_5yr,
           finished_5yr = cost_5yr * cost_done + density_5yr * density_done)
}
total <- \(r) r |> summarise(permits_5yr = sum(permits_5yr), finished_5yr = sum(finished_5yr),
                             cost_channel = sum(cost_5yr), density_channel = sum(density_5yr))
central <- run(parking_vehicle_cohorts(d, a, d$renter_vehicles_per_hh, 0.25, 0))
expected <- saved |> mutate(permits_5yr = cost_5yr + density_5yr,
                            finished_5yr = cost_5yr * cost_done + density_5yr * density_done) |> total()
if (max(abs(unlist(total(central)) - unlist(expected))) > 1e-6)
  stop("Reconstructed current-law result does not match the saved Illinois run; regenerate its inputs.", call. = FALSE)
grid <- crossing(basis = c("all", "renter"), cushion = c(0, 0.1, 0.25, 0.5), binding_share = c(0.34, 0.77)) |>
  mutate(case = sprintf("%s HH; cushion %.0f%%; constrained %.0f%%", basis, 100 * cushion, 100 * binding_share))
runs <- pmap(grid, function(basis, cushion, binding_share, case) {
  r <- run(parking_vehicle_cohorts(d, a, d[[paste0(basis, "_vehicles_per_hh")]], cushion, binding_share))
  list(total = total(r), places = r |> summarise(permits_5yr = sum(permits_5yr), finished_5yr = sum(finished_5yr),
                                                .by = c(place_key, area_group)),
       types = r |> summarise(permits_5yr = sum(permits_5yr), finished_5yr = sum(finished_5yr), .by = type))
})
results <- bind_rows(total(central) |> mutate(case = "Central"),
                     bind_cols(grid, map_dfr(runs, "total")))
write_csv(results, file.path(out, "vehicle_gap_sensitivity.csv"))
places <- map2_dfr(runs, grid$case, \(r, nm) mutate(r$places, case = nm, .before = 1))
write_csv(places, file.path(out, "vehicle_gap_by_place.csv"))
write_csv(map2_dfr(runs, grid$case, \(r, nm) mutate(r$types, case = nm, .before = 1)),
          file.path(out, "vehicle_gap_by_type.csv"))
eligible <- d |> filter(type == "large", noncar_pct <= 10, required > 0) |>
  mutate(homes_in_scope = units * outside_share,
         renter_gap_25 = pmax(0, required - 1.25 * renter_vehicles_per_hh))
areas <- eligible |> filter(homes_in_scope > 0) |>
  summarise(required = weighted.mean(required, homes_in_scope),
            all_vehicles_per_hh = weighted.mean(all_vehicles_per_hh, homes_in_scope),
            renter_vehicles_per_hh = weighted.mean(renter_vehicles_per_hh, homes_in_scope),
            renter_gap_25 = weighted.mean(renter_gap_25, homes_in_scope),
            homes_in_scope = sum(homes_in_scope), .by = area_group)
write_csv(areas, file.path(out, "vehicle_gap_areas.csv"))
coverage <- eligible |> summarise(homes_in_scope = sum(homes_in_scope),
                                  .by = c(all_vehicle_source, renter_vehicle_source))
write_csv(coverage, file.path(out, "vehicle_gap_coverage.csv"))
top <- places |> filter(case == "renter HH; cushion 25%; constrained 77%") |>
  summarise(permits_5yr = sum(permits_5yr), .by = place_key) |> arrange(desc(permits_5yr)) |> slice_head(n = 8) |>
  left_join(read_csv(file.path(out, "permits_by_place.csv"), col_types = cols(place_key = "c", county = "c")) |>
              select(place_key, place), by = "place_key")
lines <- c(
  "# Illinois: larger parking cuts based on household vehicles", "",
  "**Exploration only; the central model and app are unchanged.** Results are statewide additional net permits and finished homes over the same five-year current-law baseline as the native Illinois parking model.", "",
  "## Scope and mechanics", "",
  "Only buildings with 5+ homes in tracts with <=10% non-driver commute share receive the additional vehicle-gap cut. Buildings with 2-4 homes keep the existing curve; single-family homes keep their parking and have no response. Smaller apartment construction can change indirectly through shared statewide price feedback.",
  "Parking before reform is the native model's 1.25 x renter vehicles per household, so a renter-based target with a cushion of 25% or more equals or exceeds it and adds nothing. Keep the native model's local repeals, state-law exemption shares, tract economics, land prices, density gate, demolition shares and timing. Do not restore already-removed minimums. Reconstruct the central result from prepared inputs and require agreement with saved outputs before writing any sensitivities.",
  "Observed survey estimates: ACS 2020-2024 B25046 aggregate vehicles / B25003 occupied households, for all households and renters by tract. Use a labeled county fallback only where the tract mean is unavailable. This avoids treating the B25044 5+ category as exactly five, but neither mean isolates new apartments.",
  "Assumed target spaces = vehicles per household x (1 + cushion). Test cushions of 0%, 10%, 25% and 50%, and constrained-builder shares of 34% and 77%. These shares are illustrative ends from the existing car-dependent plan, not measurements for Illinois suburbs. Apply the larger of the vehicle-gap cut and existing curve cut to constrained builders; do not add them. Other builders keep the curve. Expand builder cohorts before nonlinear economics and clear statewide prices once. Dropped spaces retain the central 50%-of-cost value treatment.", "",
  "## Statewide results", "",
  "| Case | Net permits | Net finished |", "|---|---:|---:|",
  sprintf("| %s | %.0f | %.0f |", results$case, results$permits_5yr, results$finished_5yr), "",
  "## Vehicle comparison for eligible 5+ homes", "",
  "Means are weighted by projected homes outside the state-law footprint, with a remaining minimum (not a repeal) and <=10% non-driver share. These are not all households statewide.", "",
  "| Area | Homes in scope / 5 yr | Spaces before | All vehicles / HH | Renter vehicles / HH | Renter gap with 25% cushion |",
  "|---|---:|---:|---:|---:|---:|",
  sprintf("| %s | %.0f | %.2f | %.2f | %.2f | %.2f |", areas$area_group, areas$homes_in_scope, areas$required,
          areas$all_vehicles_per_hh, areas$renter_vehicles_per_hh, areas$renter_gap_25), "",
  "## Largest place contributions, renter 25% cushion / 77% constrained", "",
  "| Place | Net permits |", "|---|---:|",
  sprintf("| %s | %.0f |", top$place, top$permits_5yr), "",
  "## Limits and source read levels", "",
  "All-household means include detached owners; renter means include rented houses, older buildings, senior and student housing. Neither measures cars in new 5+ market-rate buildings. Means hide assigned-space constraints and peak visitor demand. No ACS margins of error are propagated; these scenarios are not confidence intervals. The list of places that have ended minimums may be incomplete, and mapped state-law exemptions do not establish legal eligibility.",
  "The ACS numeric tract/county extracts and existing repository model/assumption descriptions were inspected. The broader ACS methodology, questionnaire instructions and original studies supporting constrained-builder shares are not covered by this run. Municipal source read levels remain in states/PARKING_ORDINANCE_REREAD.md and docs/parking_sources.md. Census data are U.S. government works; no new dependency or external code is added.",
  "Next evidence needed: household microdata by building size, tenure, bedrooms and construction year, plus actual suburban project spaces required/provided and parking occupancy. Until then, keep this as unmeasured upside, not the headline.", "",
  "## Reproduce", "",
  "Run `Rscript prototypes/parking_il/explore_vehicle_gap.R` after the documented current-law parking rebuild. It reads `il_tract_parking.csv` and underlying national ACS files, and writes only `vehicle_gap_*` outputs. No headline or app inputs are overwritten."
)
write_lines(lines, file.path(out, "vehicle_gap_summary.md"))
print(results |> select(case, permits_5yr, finished_5yr), n = Inf)
print(areas)
