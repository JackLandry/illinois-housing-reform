# ACS baseline inputs for the portable parking model. The vehicle-gap cohorts below remain exploratory.
read_parking_vehicles <- function(fips, cache, root = ".") {
  rd <- function(prefix) {
    hh <- read_acs5("b25003", fips, prefix, cache, root)
    veh <- read_acs5("b25046", fips, prefix, cache, root)
    inner_join(hh, veh, by = "GEO_ID") |>
      transmute(place_key = if (prefix == "1600000US") str_sub(GEO_ID, -5) else paste0("county", str_sub(GEO_ID, -5)),
                all_hh = B25003_E001, renter_hh = B25003_E003,
                all_vehicles_per_hh = if_else(all_hh > 0, B25046_E001 / all_hh, NA_real_),
                renter_vehicles_per_hh = if_else(renter_hh > 0, B25046_E003 / renter_hh, NA_real_))
  }
  bind_rows(rd("1600000US"), rd("0500000US"))
}

parking_vehicle_inputs <- function(d, veh) {
  county <- veh |> filter(str_starts(place_key, "county")) |>
    rename(county_key = place_key) |> rename_with(\(x) paste0("county_", x), -county_key)
  d |> mutate(county_key = paste0("county", county)) |>
    left_join(veh, by = "place_key") |> left_join(county, by = "county_key") |>
    mutate(
      all_vehicle_source = case_when(is.finite(all_vehicles_per_hh) ~ if_else(str_starts(place_key, "county"), "county", "place"),
                                    is.finite(county_all_vehicles_per_hh) ~ "county fallback", TRUE ~ "missing"),
      renter_vehicle_source = case_when(is.finite(renter_vehicles_per_hh) ~ if_else(str_starts(place_key, "county"), "county", "place"),
                                       is.finite(county_renter_vehicles_per_hh) ~ "county fallback", TRUE ~ "missing"),
      all_hh = if_else(is.finite(all_vehicles_per_hh), all_hh, county_all_hh),
      renter_hh = if_else(is.finite(renter_vehicles_per_hh), renter_hh, county_renter_hh),
      all_vehicles_per_hh = coalesce(all_vehicles_per_hh, county_all_vehicles_per_hh),
      renter_vehicles_per_hh = coalesce(renter_vehicles_per_hh, county_renter_vehicles_per_hh)) |>
    select(-starts_with("county_"))
}

# The vehicle gap replaces, rather than adds to, the existing cut for constrained builders.
# Others retain the existing curve. Expand cohorts before economics and shared price feedback.
parking_vehicle_cohorts <- function(d, p, vehicles, cushion, binding_share, noncar_max = 10) {
  if (length(vehicles) != nrow(d) || any(!is.finite(vehicles)) || any(vehicles < 0))
    stop("Vehicle estimates must be finite, nonnegative and present for every model row.", call. = FALSE)
  if (length(cushion) != 1 || !is.finite(cushion) || cushion < 0 ||
      length(binding_share) != 1 || !is.finite(binding_share) || binding_share < 0 || binding_share > 1)
    stop("Use a nonnegative cushion and a binding share between zero and one.", call. = FALSE)
  cv <- filter(p$curves, curve == "central")
  current <- if_else(d$type == "one", 0,
                     parking_cut(d$noncar_pct, cv$max_cut, cv$steepness, cv$midpoint))
  target <- vehicles * (1 + cushion)
  gap_cut <- if_else(d$required > 0, pmax(0, 1 - target / pmax(d$required, .Machine$double.eps)), 0)
  chosen <- if_else(d$type == "large" & d$noncar_pct <= noncar_max, pmax(current, gap_cut), current)
  bind_rows(
    d |> mutate(units = units * binding_share, flat_cut = chosen, cohort = "constrained"),
    d |> mutate(units = units * (1 - binding_share), flat_cut = current, cohort = "other"))
}
