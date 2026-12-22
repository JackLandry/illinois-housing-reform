# STATUS: EXPLORATORY. Not run by scripts/rebuild.sh and nothing in the central model reads its outputs.
# Supports docs/parking_density_proxy.md. Inputs: output/il_tract_parking.csv (E, from run_parking.R), assumptions.yml (A), CMAP records (O). Outputs: output/density_proxy_*.csv. Constants below: density band breaks 500/1,000/2,000/4,000 hh per sq mi and the 0.5 plateau share of the "gradual" curves are illustrative sensitivities (source not documented; they are not estimates).
# Inputs are labelled O = observed, E = estimated by an earlier script, A = assumed.
# Explore tract density as a proxy for parking-constrained apartment sites.
# Run from the repo root, after run_parking.R and download_cmap.R:
#   Rscript prototypes/parking_il/density_proxy.R
# The gradual curves are sensitivities, not estimates of binding parking constraints.
suppressPackageStartupMessages({library(tidyverse); library(sf); library(yaml)})
source("prototypes/parking_il/parking_lib.R")

out <- "prototypes/parking_il/output"
a <- read_yaml("prototypes/parking_il/assumptions.yml")
source("prototypes/completion_timing/timing_lib.R")
bt <- mutate(build_times(), type = recode(type, multi = "large"))
timing <- read_yaml("prototypes/tod_il/assumptions.yml")$extrapolation
room_ramp <- map_dbl(ramp_shares_by_type(unlist(timing$ramp_cases[[timing$ramp_case]]), bt), "permit_share")
d <- read_csv(file.path(out, "il_tract_parking.csv"),
              col_types = cols(bg = "c", geoid = "c", county = "c", place_key = "c"),
              show_col_types = FALSE) |>
  filter(part == "outside", type != "one") |>
  mutate(homes = units_here * outside_share,
         dropped_spaces = homes * dropped,
         room_if_all = homes * if_else(ratio_after > ratio_before,
                                       density_gain(required, voluntary, lot_sqft_per_unit, a), 0))
stopifnot(nrow(d) > 0, !anyNA(d$hh_per_sqmi), !anyNA(d$room_if_all),
          all(d$hh_per_sqmi >= 0), all(d$homes >= 0))

band <- function(x) cut(x, breaks = c(-Inf, 500, 1000, 2000, 4000, Inf),
                        right = FALSE, labels = c("0-499", "500-999", "1,000-1,999",
                                                  "2,000-3,999", "4,000+"))
by_density <- d |>
  mutate(density_band = band(hh_per_sqmi)) |>
  summarise(homes = sum(homes), dropped_spaces = sum(dropped_spaces),
            cost_permits = sum(cost_5yr), room_permits = sum(density_5yr),
            .by = density_band) |>
  arrange(density_band) |>
  mutate(home_share = homes / sum(homes), dropped_share = dropped_spaces / sum(dropped_spaces))
write_csv(by_density, file.path(out, "density_proxy_bands.csv"))

# Illustrations: straight line from zero at density zero to half at
# 2,000 or 4,000, then remain at half.
shares <- list(
  current = \(x, type) if_else(x >= a$density_gain_min_hh_per_sqmi,
                                unname(map_dbl(a$building_types, "parking_limited_share")[type]), 0),
  gradual_2000 = \(x, type) 0.5 * pmin(x / 2000, 1),
  gradual_4000 = \(x, type) 0.5 * pmin(x / 4000, 1),
  no_room = \(x, type) rep(0, length(x))
)
scenarios <- imap_dfr(shares, \(share, name) {
  d |>
    mutate(room = room_if_all * share(hh_per_sqmi, type) * unname(room_ramp[type])) |>
    summarise(cost_permits = sum(cost_5yr), room_permits = sum(room),
              permits = sum(cost_5yr + room), completions = sum(cost_5yr * cost_done + room * density_done)) |>
    mutate(case = name, .before = 1)
})
stopifnot(isTRUE(all.equal(scenarios$room_permits[scenarios$case == "current"],
                           sum(d$density_5yr), tolerance = 1e-8)))
write_csv(scenarios, file.path(out, "density_proxy_scenarios.csv"))

# CMAP is a coverage and geography check, not a binding-constraint label.
# Count all non-senior 20+ home new-construction components from 2015-2025;
# missing parking and missing geocodes remain visible in the denominator.
p <- read_csv("data/raw/cmap_ndd/ndd_components.csv", show_col_types = FALSE) |>
  filter(landuse_id == "Multi family", action_id == "New construction",
         units >= 20, between(start_year, 2015, 2025), Municipality != "Chicago") |>
  mutate(senior = coalesce(agetarget, "No") == "Yes" |
           str_detect(str_to_lower(paste(Development, component)), "senior|independent living")) |>
  filter(!senior) |>
  mutate(record = row_number())
locatable <- p |> filter(!is.na(lon), !is.na(lat), between(lon, -92, -87), between(lat, 36, 43))
pts <- st_as_sf(locatable, coords = c("lon", "lat"), crs = 4326) |> st_transform(26916)
tracts <- st_read("/vsizip/data/raw/tiger/tl_2024_17_tract.zip", quiet = TRUE) |>
  select(geoid = GEOID) |> st_transform(26916)
law <- st_read("data/raw/rta_people_over_parking/impact_area.geojson", quiet = TRUE) |>
  st_transform(26916) |> st_make_valid() |> st_union()
matches <- st_within(pts, tracts)
geo <- tibble(record = pts$record,
              geoid = map_chr(matches, \(m) if (length(m) == 1) tracts$geoid[m] else NA_character_),
              near_transit = lengths(st_intersects(pts, law)) > 0)
tract_density <- d |> distinct(geoid, hh_per_sqmi)
stopifnot(!anyDuplicated(tract_density$geoid))
p <- p |> left_join(geo, by = "record") |> left_join(tract_density, by = "geoid") |>
  mutate(parking_known = !is.na(parkingspaces) & parkingspaces > 0,
         density_band = band(hh_per_sqmi))
project_coverage <- p |>
  mutate(group = case_when(is.na(near_transit) ~ "Location unavailable",
                           near_transit ~ "Inside state-law area",
                           TRUE ~ "Outside state-law area")) |>
  summarise(components = n(), homes = sum(units), parking_known = sum(parking_known),
            density_known = sum(!is.na(hh_per_sqmi)), .by = group)
project_density <- p |>
  filter(!is.na(near_transit), !near_transit, !is.na(density_band)) |>
  summarise(components = n(), homes = sum(units), parking_known = sum(parking_known),
            .by = density_band) |>
  arrange(density_band)
write_csv(project_coverage, file.path(out, "density_proxy_cmap_coverage.csv"))
write_csv(project_density, file.path(out, "density_proxy_cmap_bands.csv"))

cat("\nEstimated current-law apartment permits by tract density:\n")
print(as.data.frame(by_density), row.names = FALSE)
cat("\nIllustrative density sensitivities (net permits and completions):\n")
print(as.data.frame(scenarios), row.names = FALSE)
cat("\nCMAP sample coverage:\n")
print(as.data.frame(project_coverage), row.names = FALSE)
cat("\nCMAP outside the state-law area, by density:\n")
print(as.data.frame(project_density), row.names = FALSE)

# Reproduce the baseline multiplier using raw ACS estimates before tract imputation.
vehicles <- read_csv("prototypes/parking_demand/output/il_tract_vehicles_tenure_structure.csv",
                     col_types = cols(geoid = "c"), show_col_types = FALSE) |>
  select(geoid, renter_veh_per_hh)
rentals <- p |> filter(rental == "Yes", parking_known, !is.na(near_transit)) |>
  left_join(vehicles, by = "geoid") |> filter(is.finite(renter_veh_per_hh))
calibration <- bind_rows(all = rentals, completed = filter(rentals, development_status == "Complete"), .id = "sample") |>
  summarise(records = n(), homes = sum(units), spaces = sum(parkingspaces),
            implied_vehicles = sum(units * renter_veh_per_hh),
            spaces_per_home = spaces / homes, multiplier = spaces / implied_vehicles,
            correlation = cor(parkingspaces / units, renter_veh_per_hh), .by = c(sample, near_transit))
write_csv(calibration, file.path(out, "cmap_vehicle_calibration.csv"))
