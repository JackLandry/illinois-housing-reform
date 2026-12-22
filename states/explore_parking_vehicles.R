# Run from the repository root: Rscript states/explore_parking_vehicles.R in
# Requires the documented national downloads and the state's baseline stage.
args <- commandArgs(trailingOnly = TRUE)
if (length(args) != 1) stop("Usage: Rscript states/explore_parking_vehicles.R <abbr>", call. = FALSE)
for (f in c("config", "data_census", "cohorts", "timing", "baseline", "fees", "tod", "parking", "parking_vehicles"))
  source(file.path("states/_template/R", paste0(f, ".R")))
cfg <- load_state(args[1])
p <- parking_borrowed()
stock <- read_acs_state_units(cfg) |> filter(year == max(year)) |> pull(units)
d <- parking_inputs(cfg, b = p)
# Retain the old ordinance-based comparison for this exploratory diagnostic.
d <- d |> left_join(read_local_rules(cfg) |> select(place_key, spaces_per_unit), by = "place_key") |>
  mutate(required = coalesce(spaces_per_unit, unname(unlist(p$required_default)[type])))
if (any(!is.finite(d$all_vehicles_per_hh)) || any(!is.finite(d$renter_vehicles_per_hh)))
  stop("Missing household vehicle estimates; inspect ACS place/county coverage before proceeding.", call. = FALSE)
cv <- filter(p$curves, curve == "central")
diagnostic <- d |>
  mutate(curve_cut = parking_cut(noncar_pct, cv$max_cut, cv$steepness, cv$midpoint),
         renter_target_25 = renter_vehicles_per_hh * 1.25,
         all_target_25 = all_vehicles_per_hh * 1.25,
         renter_gap_25 = pmax(0, required - renter_target_25),
         all_gap_25 = pmax(0, required - all_target_25)) |>
  summarise(place = first(place), homes_5yr = sum(units), large_homes_5yr = sum(units[type == "large"]), noncar_pct = first(noncar_pct),
            required = weighted.mean(required, units), curve_cut = first(curve_cut),
            across(c(all_hh, renter_hh, all_vehicles_per_hh, renter_vehicles_per_hh,
                     all_vehicle_source, renter_vehicle_source, renter_target_25, all_target_25), first),
            renter_gap_25 = weighted.mean(renter_gap_25, units), all_gap_25 = weighted.mean(all_gap_25, units),
            .by = place_key) |> arrange(desc(homes_5yr))
write_csv(diagnostic, file.path(cfg$out, "parking_vehicle_places.csv"))

central <- parking_total(d, p, stock)
flat <- parking_total(d, p, stock, flat_cut = 0.1)
grid <- crossing(basis = c("all", "renter"), cushion = c(0, 0.1, 0.25, 0.5), binding_share = c(0.34, 0.77))
runs <- pmap(grid, function(basis, cushion, binding_share) {
  cohorts <- parking_vehicle_cohorts(d, p, d[[paste0(basis, "_vehicles_per_hh")]], cushion, binding_share)
  parking_total(cohorts, p, stock, flat_cut = cohorts$flat_cut)
})
sens <- bind_cols(grid, map_dfr(runs, parking_sum)) |>
  mutate(case = sprintf("%s HH; cushion %.0f%%; constrained %.0f%%", basis, 100 * cushion, 100 * binding_share), .before = 1)
reference <- bind_rows(parking_sum(central) |> mutate(case = "Central"),
                       parking_sum(flat) |> mutate(case = "Every place cuts parking 10%"))
write_csv(bind_rows(reference, sens), file.path(cfg$out, "parking_vehicle_sensitivity.csv"))
by_place <- map2_dfr(runs, sens$case, \(r, nm) r |>
  summarise(permits_5yr = sum(permits_5yr), finished_5yr = sum(finished_5yr), .by = place_key) |>
  mutate(case = nm, .before = 1))
write_csv(by_place, file.path(cfg$out, "parking_vehicle_by_place.csv"))
row <- \(x) sprintf("| %s | %.0f | %.0f |", x$case, x$permits_5yr, x$finished_5yr)
car <- diagnostic |> filter(noncar_pct <= 10, large_homes_5yr > 0) |> arrange(desc(large_homes_5yr))
top <- car |> slice_head(n = 12)
lines <- c(
  sprintf("# %s: household vehicles and larger parking cuts", cfg$state_name), "",
  "**Exploration, not a revised headline.** The additional vehicle-based cut applies only to buildings with 5+ homes. Buildings with 2-4 homes retain the existing commute curve; single-family homes do not respond. All results are statewide net additional permits or finished homes over five years relative to the same baseline, with existing economics, demolition, response ramps and statewide price feedback unchanged.", "",
  "## Observed inputs and assumed decisions", "",
  "- **Observed survey estimates:** ACS 2020-2024 B25046 aggregate vehicles available / B25003 occupied households, separately for all households and renters. This avoids counting the B25044 open-ended 5+ category as exactly five. These are vehicles available, not necessarily owned cars, and not a census of actual parking demand.",
  "- **Geography:** use the place estimate, or an explicitly labeled county fallback. BPS unincorporated rows use whole-county ACS estimates, including incorporated places. Household counts are population estimates, not the number of survey respondents.",
  "- **Assumed target:** vehicles per household x (1 + cushion). Test 0%, 10%, 25% and 50% for visitors, vacancies, household mismatch and other reasons to supply more spaces than the mean. A percentage cushion is illustrative, not measured.",
  "- **Assumed constrained share:** 34% and 77% are illustrative ends from the existing car-dependent plan, not suburban measurements. Apply the larger of the existing curve cut and the vehicle-gap cut to these builders, not their sum. Other builders keep the existing curve. Run separate cohorts before costs and shared price feedback, rather than putting their average parking into the nonlinear model.",
  "- **Scope:** only buildings with 5+ homes in places with non-driver commute share <=10% (the commute threshold is assumed) can gain the additional vehicle-gap cut. Smaller buildings and more walkable places retain their existing treatment. Places already at zero minimum cannot gain a vehicle-gap cut. Houses remain outside the response. Smaller buildings can still be affected indirectly by shared statewide price feedback.",
  "- **No additional value assumption:** dropped spaces still retain the central 50%-of-cost value treatment; do not also assume these spaces have no tenant value. Land costs and the density gate stay fixed, isolating the larger-cut question.", "",
  "## Comparison", "",
  "| Case | Net permits | Net finished |", "|---|---:|---:|",
  row(reference), row(sens), "",
  "## Largest car-dependent places", "",
  "| Place | Homes in 5+ buildings / 5 yr | Minimum | All vehicles / HH | Renter vehicles / HH | Existing cut % | Renter gap, 25% cushion |",
  "|---|---:|---:|---:|---:|---:|---:|",
  sprintf("| %s | %.0f | %.2f | %.2f | %.2f | %.1f | %.2f |", top$place, top$large_homes_5yr, top$required,
          top$all_vehicles_per_hh, top$renter_vehicles_per_hh, 100 * top$curve_cut, top$renter_gap_25), "",
  "## What this cannot establish", "",
  "All-household means include detached-house owners and can overstate apartment demand; renter means include rented houses and older, senior and student housing and can understate new market-rate apartment demand. Neither is a true new-apartment rate. Means also hide household distributions, assigned-space constraints and peak visitor demand. No ACS margins of error or sampling uncertainty are propagated; the scenario grid is not a confidence interval. New homes and lower parking costs could themselves change vehicle ownership.", "",
  "The next refinement is household microdata by building size, tenure, bedrooms and construction year, with sample-size diagnostics; PUMAs cannot be treated as municipalities. Even that would not identify which builders are constrained. Compare spaces required and actually provided in suburban project records, plus parking occupancy, before promoting any result to the headline.", "",
  "## Reproduction and source read levels", "",
  sprintf("Run `Rscript states/explore_parking_vehicles.R %s` after the state's baseline and documented national downloads. Outputs: `parking_vehicle_places.csv` (includes coverage labels and estimated households), `parking_vehicle_sensitivity.csv`, `parking_vehicle_by_place.csv` and this note. No central outputs or app inputs are overwritten.", cfg$state_abbr), "",
  "Source read: the complete B25046 estimate-field labels for total/owner/renter and the local B25003/B25046 place/county numeric extracts were inspected. Metadata: https://api.census.gov/data/2024/acs/acs5/groups/B25046.json and https://api.census.gov/data/2024/acs/acs5/groups/B25003.json. Public Census data are U.S. government works; no external code or new dependency was added. Municipal-code read levels remain those in `states/PARKING_ORDINANCE_REREAD.md`. Binding-share evidence was read only through the existing repository plan, not the original studies for this run."
)
write_lines(lines, file.path(cfg$out, "parking_vehicle_summary.md"))
print(bind_rows(reference, sens) |> select(case, permits_5yr, finished_5yr), n = Inf)
