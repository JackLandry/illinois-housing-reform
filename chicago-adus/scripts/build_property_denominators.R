#!/usr/bin/env Rscript
# Purpose: Build ordinance-stage counts of properties that appear eligible for ADUs in principle.
# Inputs: Observed assessor parcels/buildings/condos, current and archived zoning, application links and ordinance stages; interpretation of assessor/zoning fields is a screening assumption.
# Outputs: property_eligibility_by_stage.csv and denominator audit summaries under processed_YYYYMMDD/.
# Pipeline: rebuild_inputs.sh build, final live step.
# Supports: chicago-adus/README.md and Chicago/Illinois ADU exposure inputs. Run: Rscript chicago-adus/scripts/build_property_denominators.R.

# Property-site denominators. Counts describe observable eligibility in
# principle, with owner, project, capacity, and physical constraints retained.
suppressPackageStartupMessages({
  library(sf)
  library(readr)
  library(dplyr)
  library(stringr)
  library(tidyr)
})

script_path <- normalizePath(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1]))
source(file.path(dirname(script_path), "analysis_paths.R"))
root <- analysis_root(script_path)
out <- analysis_output_dir(root)
source_dirs <- sort(list.dirs(root, recursive = FALSE, full.names = TRUE))
source_dirs <- source_dirs[grepl("/denominator_sources_[0-9]{8}$", source_dirs)]
src <- tail(source_dirs, 1)
stopifnot(length(src) == 1)
sf_use_s2(FALSE)

read_chars <- function(path) read_csv(path, col_types = cols(.default = col_character()), progress = FALSE)
num <- function(x) suppressWarnings(as.numeric(x))
min_known <- function(x) if (all(is.na(x))) NA_real_ else min(x, na.rm = TRUE)
max_known <- function(x) if (all(is.na(x))) NA_real_ else max(x, na.rm = TRUE)
median_known <- function(x) if (all(is.na(x))) NA_real_ else median(x, na.rm = TRUE)
collapse <- function(x) paste(sort(unique(x[!is.na(x) & nzchar(x)])), collapse = "; ")
truth <- function(x) str_to_lower(coalesce(x, "")) %in% c("true", "1", "yes")
sfh_codes <- c(as.character(202:209), "234", "278")
large_codes <- c("313", "314", "315", "391", "913", "914", "915", "991", "396", "397", "996", "997")
class_type <- function(code) case_when(
  code %in% sfh_codes ~ "Single-family",
  code == "211" ~ "Apartments 2–6",
  code %in% large_codes ~ "Apartments larger / other rental",
  code %in% c("299", "399", "959", "213") ~ "Condominium / cooperative",
  code %in% c("212", "236", "318", "418", "918") ~ "Mixed use",
  code %in% c("210", "295") ~ "Townhome / rowhouse",
  code %in% c("218", "219", "225", "297") ~ "Other residential",
  TRUE ~ NA_character_
)
housing_group <- function(type) case_when(
  type == "Single-family" ~ "Single-family",
  type %in% c("Apartments 2–6", "Apartments larger / other rental", "Condominium / cooperative") ~ "Multifamily",
  TRUE ~ type
)
normalize_zone <- function(x) str_replace(str_to_upper(str_squish(x)), "^([A-Z]+)-", "\\1")
zone_family <- function(x) case_when(
  str_detect(x, "^RS[123]$") ~ "RS",
  str_detect(x, "^(RT|RM)") ~ "RT/RM",
  str_detect(x, "^B[1-3](-|$)|^C[12](-|$)") ~ "B/C",
  is.na(x) ~ "Unmapped / ambiguous", TRUE ~ "Other zoning"
)

read_shape <- function(path) {
  if (grepl("\\.zip$", path)) path <- paste0("/vsizip/", normalizePath(path))
  result <- st_read(path, quiet = TRUE)
  st_make_valid(st_transform(result, 3435))
}
pilot <- read_shape(tail(sort(Sys.glob(file.path(src, "adu_pilot_areas_*.geojson"))), 1))
rs <- read_shape(file.path(src, "rs_areas_current.geojson"))
zoning_current <- read_shape(file.path(src, "zoning_current.geojson"))
zoning_2021 <- read_shape(file.path(src, "Zoning_asof_17DEC2021.zip"))
zoning_2020 <- read_shape(file.path(src, "Zoning_asof_29MAY2020.zip"))
zone_column <- function(x) {
  column <- names(x)[toupper(names(x)) == "ZONE_CLASS"]
  stopifnot(length(column) == 1)
  column
}

match_values <- function(points, polygons, field) {
  hits <- st_intersects(points, polygons)
  values <- lapply(hits, function(ids) sort(unique(as.character(polygons[[field]][ids]))))
  tibble(value = vapply(values, function(x) if (length(x) == 1) x else NA_character_, character(1)),
    n_distinct_values = lengths(values), all_values = vapply(values, paste, collapse = "; ", character(1)))
}
match_site_maps <- function(sites, zoning, label) {
  valid <- is.finite(sites$longitude) & is.finite(sites$latitude)
  points <- st_transform(st_as_sf(sites[valid, ], coords = c("longitude", "latitude"), crs = 4326), 3435)
  z <- match_values(points, zoning, zone_column(zoning))
  a <- match_values(points, pilot, "area")
  r <- match_values(points, rs, "ZONE")
  sites$zoning <- sites$pilot_area <- sites$rs_area <- NA_character_
  sites$zoning_matches <- sites$pilot_matches <- sites$rs_matches <- NA_integer_
  sites$zoning_all_values <- ""
  sites$zoning[valid] <- normalize_zone(z$value)
  sites$zoning_matches[valid] <- z$n_distinct_values
  sites$zoning_all_values[valid] <- z$all_values
  sites$pilot_area[valid] <- a$value
  sites$pilot_matches[valid] <- a$n_distinct_values
  sites$rs_area[valid] <- r$value
  sites$rs_matches[valid] <- r$n_distinct_values
  sites$rs_limit_markers <- as.character(rs$ADU_AREA[match(sites$rs_area, rs$ZONE)])
  sites$zoning_snapshot <- label
  sites$zoning_family <- zone_family(sites$zoning)
  sites
}

stock <- list()
site_crosswalks <- list()
for (tax_year in c(2021L, 2026L)) {
  cat("Building property sites for tax year", tax_year, "\n")
  site_crosswalk <- read_chars(file.path(src, paste0("property_site_crosswalk_", tax_year, ".csv")))
  site_ids <- setNames(site_crosswalk$site_id, site_crosswalk$tax_pin10)
  site_crosswalks[[as.character(tax_year)]] <- site_ids
  cached_path <- file.path(out, paste0("property_sites_", tax_year, ".csv"))
  if (Sys.getenv("ADU_REUSE_PROPERTY_SITES") == "1" && file.exists(cached_path)) {
    stock[[as.character(tax_year)]] <- read_csv(cached_path, progress = FALSE,
      col_types = cols(.default = col_guess(), site_id = col_character(), tax_pin10s = col_character(),
        full_pins = col_character(), assessor_classes = col_character(), principal_building_pin = col_character()))
    cat("Reused prepared property sites for", tax_year, "\n")
    next
  }
  parcels <- read_chars(file.path(src, paste0("assessor_parcels_", tax_year, ".csv"))) |>
    mutate(source_pin10 = pin10, site_id = unname(site_ids[pin10]),
      type = class_type(class), housing_group = housing_group(type),
      longitude = num(lon), latitude = num(lat))
  stopifnot(!anyDuplicated(parcels$pin))
  residential <- parcels |> filter(!is.na(type))
  sites <- residential |> group_by(site_id) |>
    summarise(tax_year = tax_year, tax_pin10s = collapse(source_pin10), member_pin10_count = n_distinct(source_pin10),
      full_pins = collapse(pin), full_pin_count = n_distinct(pin),
      assessor_classes = collapse(class), detailed_types = collapse(type),
      group_count = n_distinct(housing_group), housing_group = if (n_distinct(housing_group) == 1) first(housing_group) else "Ambiguous residential type",
      longitude = median_known(longitude), latitude = median_known(latitude), .groups = "drop")

  cards <- read_chars(file.path(src, paste0("assessor_buildings_", tax_year, ".csv"))) |>
    filter(pin %in% residential$pin) |>
    mutate(site_id = unname(site_ids[substr(pin, 1, 10)]), card_number = num(card), built_year = num(char_yrblt),
      built_year = if_else(built_year >= 1600 & built_year <= tax_year, built_year, NA_real_),
      area = num(char_bldg_sf), declared_cards = num(pin_num_cards),
      units = case_when(char_apts == "One" ~ 1, char_apts == "Two" ~ 2,
        char_apts == "Three" ~ 3, char_apts == "Four" ~ 4,
        char_apts == "Five" ~ 5, char_apts == "Six" ~ 6,
        char_use == "Single-Family" & (is.na(char_apts) | char_apts == "None") ~ 1,
        TRUE ~ NA_real_)) |>
    distinct(pin, card, .keep_all = TRUE)
  card_summary <- cards |> group_by(site_id) |>
    summarise(observed_building_cards = n(), max_cards_on_one_pin = max_known(declared_cards),
      card_pin_count = n_distinct(pin),
      reported_lot_units = if (n_distinct(pin) == 1 && all(!is.na(units)) && isTRUE(n() == max_known(declared_cards))) sum(units) else NA_real_,
      .groups = "drop")
  principal <- cards |>
    arrange(site_id, desc(coalesce(area, -Inf)), card_number, pin) |>
    group_by(site_id) |> slice(1) |> ungroup() |>
    transmute(site_id, principal_year_built = built_year, principal_units = units,
      principal_building_pin = pin, principal_building_card = card,
      principal_selection = if_else(!is.na(area), "Largest recorded residential building by floor area", "Lowest card number; floor area missing"))
  condos <- read_chars(file.path(src, paste0("assessor_condos_", tax_year, ".csv"))) |>
    filter(pin %in% residential$pin) |>
    mutate(site_id = unname(site_ids[pin10]), built_year = num(char_yrblt), built_year = if_else(built_year >= 1600 & built_year <= tax_year, built_year, NA_real_),
      living = !truth(is_parking_space) & !truth(is_common_area),
      building_living_units = num(char_building_pins) - num(char_building_non_units)) |>
    group_by(site_id) |>
    summarise(condo_records = n(), living_condo_pins = sum(living),
      condo_year_built = min_known(built_year[living]),
      condo_unit_count = if (n_distinct(building_living_units[living & !is.na(building_living_units)]) == 1) first(building_living_units[living & !is.na(building_living_units)]) else NA_real_,
      .groups = "drop")
  commercial <- read_chars(file.path(src, "assessor_commercial_chicago.csv")) |>
    mutate(pin = str_remove_all(keypin, "[^0-9]"), site_id = unname(site_ids[substr(pin, 1, 10)]),
      valuation_year = num(year), built_year = num(yearbuilt),
      built_year = if_else(built_year >= 1600 & built_year <= tax_year, built_year, NA_real_)) |>
    filter(valuation_year <= tax_year, nchar(pin) == 14, site_id %in% sites$site_id) |>
    group_by(site_id) |> filter(valuation_year == max(valuation_year)) |>
    summarise(commercial_record_year = max(valuation_year),
      commercial_year_built = if (n_distinct(built_year[!is.na(built_year)]) == 1) min_known(built_year) else NA_real_,
      .groups = "drop")
  sites <- sites |>
    left_join(card_summary, by = "site_id") |> left_join(principal, by = "site_id") |>
    left_join(condos, by = "site_id") |> left_join(commercial, by = "site_id") |>
    mutate(nonliving_condo_only = detailed_types == "Condominium / cooperative" & !is.na(condo_records) & living_condo_pins == 0,
      year_built_source = case_when(!is.na(principal_year_built) ~ "Residential building card", !is.na(condo_year_built) ~ "Condominium building characteristics",
        !is.na(commercial_year_built) ~ paste("Commercial valuation", commercial_record_year), TRUE ~ "Unknown"),
      principal_year_built = coalesce(principal_year_built, condo_year_built, commercial_year_built),
      principal_units = coalesce(principal_units, condo_unit_count),
      multiple_building_cards = coalesce(max_cards_on_one_pin > 1, FALSE),
      broad_large_apartment_class = str_detect(detailed_types, fixed("Apartments larger"))) |>
    filter(!nonliving_condo_only)
  if (tax_year == 2021) {
    sites <- match_site_maps(sites, zoning_2021, "2021-12-17")
    coords_ok <- is.finite(sites$longitude) & is.finite(sites$latitude)
    points <- st_transform(st_as_sf(sites[coords_ok, ], coords = c("longitude", "latitude"), crs = 4326), 3435)
    sensitivity <- match_values(points, zoning_2020, zone_column(zoning_2020))
    sites$zoning_2020 <- NA_character_
    sites$zoning_2020[coords_ok] <- normalize_zone(sensitivity$value)
  } else {
    sites <- match_site_maps(sites, zoning_current, format(as.Date(str_extract(basename(src), "[0-9]{8}$"), "%Y%m%d")))
    sites$zoning_2020 <- NA_character_
  }
  write_csv(sites, file.path(out, paste0("property_sites_", tax_year, ".csv")), na = "")
  cat("Saved", nrow(sites), "residential sites; missing coordinates:", sum(!is.finite(sites$longitude) | !is.finite(sites$latitude)), "\n")
  stock[[as.character(tax_year)]] <- sites
  rm(parcels, residential, cards, card_summary, principal, condos, commercial)
  gc()
}

apply_rules <- function(sites, stage, year) {
  stage1 <- stage == "Pilot"
  sites <- sites |> mutate(stage = stage, policy_year = year,
    owner_lot_units = coalesce(reported_lot_units, if_else(member_pin10_count == 1, condo_unit_count, NA_real_)),
    area = if (stage1) coalesce(pilot_area, "Outside pilot areas") else case_when(
      !is.na(rs_area) ~ rs_area,
      zoning_family == "RT/RM" ~ "Outside RS areas: RT/RM",
      zoning_family == "B/C" ~ "Outside RS areas: B/C",
      TRUE ~ "Outside mapped eligibility"),
    area_conflict = if (stage1) coalesce(pilot_matches > 1, FALSE) else coalesce(rs_matches > 1, FALSE),
    zoning_geography_allowed = if (stage1) !is.na(pilot_area) & (zoning %in% c("RS2", "RS3") | zoning_family == "RT/RM") else
      (zoning_family == "RS" & !is.na(rs_area)) | zoning_family %in% c("RT/RM", "B/C"),
    conversion_age_pass = !is.na(principal_year_built) & principal_year_built <= year-20,
    conversion_age_unknown = is.na(principal_year_built),
    coach_unit_rule_pass = if (stage1) !is.na(principal_units) & principal_units <= 4 else TRUE,
    coach_unit_rule_unknown = if (stage1) is.na(principal_units) & !broad_large_apartment_class else FALSE,
    some_route_passes_observed_building_rules = conversion_age_pass | coach_unit_rule_pass,
    some_route_building_rules_unknown = !some_route_passes_observed_building_rules & (conversion_age_unknown | coach_unit_rule_unknown),
    eligible_in_principle = zoning_geography_allowed & !area_conflict & (some_route_passes_observed_building_rules | some_route_building_rules_unknown),
    owner_condition_applies = if (stage1) pilot_area %in% c("West", "South", "Southeast") & !is.na(owner_lot_units) & owner_lot_units <= 3 else
      zoning_family == "RS" & coalesce(str_detect(rs_limit_markers, "\\b2\\b"), FALSE) & housing_group == "Single-family",
    owner_condition_unknown = if (stage1) pilot_area %in% c("West", "South", "Southeast") & is.na(owner_lot_units) & !broad_large_apartment_class & (is.na(principal_units) | principal_units <= 3) else FALSE,
    annual_cap_applies = if (stage1) pilot_area %in% c("West", "South", "Southeast") else
      zoning_family == "RS" & coalesce(str_detect(rs_limit_markers, "\\b1\\b"), FALSE),
    admin_adjustment_applies = if (stage1) FALSE else zoning_family == "RS" & coalesce(str_detect(rs_limit_markers, "\\b3\\b"), FALSE),
    b_c_project_condition = !stage1 & zoning_family == "B/C")
  sites
}
pilot_stock <- apply_rules(stock[["2021"]], "Pilot", 2021)
expanded_stock <- apply_rules(stock[["2026"]], "Expansion", 2026)
all_sites <- bind_rows(pilot_stock, expanded_stock)
write_csv(all_sites, file.path(out, "property_eligibility_by_stage.csv"), na = "")

summarize_pool <- function(data) data |> mutate(.eligible_row = eligible_in_principle) |>
  summarise(residential_property_sites = n(),
    allowed_zoning_geography = sum(zoning_geography_allowed),
    eligible_in_principle = sum(.eligible_row),
    observed_building_rules_pass = sum(.eligible_row & some_route_passes_observed_building_rules),
    building_rule_information_unknown = sum(.eligible_row & some_route_building_rules_unknown),
    owner_occupancy_condition_applies = sum(.eligible_row & owner_condition_applies),
    owner_occupancy_condition_unknown = sum(.eligible_row & owner_condition_unknown),
    annual_cap_applies = sum(.eligible_row & annual_cap_applies),
    administrative_adjustment_applies = sum(.eligible_row & admin_adjustment_applies),
    b_c_project_conditions_apply = sum(.eligible_row & b_c_project_condition),
    conversion_known_age_pass = sum(.eligible_row & conversion_age_pass),
    conversion_age_unknown = sum(.eligible_row & conversion_age_unknown),
    coach_unit_rule_pass = sum(.eligible_row & coach_unit_rule_pass),
    properties_with_multiple_buildings = sum(.eligible_row & multiple_building_cards), .groups = "drop")
denominators <- all_sites |> group_by(stage, tax_year, zoning_snapshot, area, housing_group) |> summarize_pool()
stopifnot(all(denominators$observed_building_rules_pass + denominators$building_rule_information_unknown == denominators$eligible_in_principle),
  all(denominators$owner_occupancy_condition_applies <= denominators$eligible_in_principle),
  all(denominators$annual_cap_applies <= denominators$eligible_in_principle))
write_csv(denominators, file.path(out, "eligible_property_denominators.csv"), na = "")
by_zoning <- all_sites |> group_by(stage, tax_year, area, zoning_family, housing_group) |> summarize_pool()
write_csv(by_zoning, file.path(out, "eligible_property_denominators_by_zoning.csv"), na = "")
detail <- all_sites |> filter(eligible_in_principle) |> count(stage, tax_year, area, housing_group, detailed_types, name = "property_sites")
write_csv(detail, file.path(out, "eligible_property_denominators_detail.csv"), na = "")

# The same first-year property stock under the last pre-pilot zoning snapshot
# makes the temporal zoning approximation explicit and measurable.
sensitivity <- stock[["2021"]] |> mutate(zoning = zoning_2020, zoning_family = zone_family(zoning), zoning_snapshot = "2020-05-29") |>
  apply_rules("Pilot", 2021) |>
  group_by(stage, tax_year, zoning_snapshot, area, housing_group) |> summarize_pool()
write_csv(sensitivity, file.path(out, "eligible_property_denominators_2020_zoning_sensitivity.csv"), na = "")
common_stock <- apply_rules(stock[["2026"]], "Pilot", 2026) |>
  group_by(stage, tax_year, zoning_snapshot, area, housing_group) |> summarize_pool()
write_csv(common_stock, file.path(out, "pilot_footprint_current_stock_sensitivity.csv"), na = "")

# Link application numerators to the same site/type definition as denominators.
apps <- read_chars(file.path(out, "application_housing_types.csv")) |>
  mutate(application_date = as.Date(submission_date),
    stage = if_else(application_date < as.Date("2026-04-01"), "Pilot", "Expansion"),
    candidate_pin10s = vapply(str_split(coalesce(assessor_pins, ""), ";\\s*"), function(p) collapse(substr(p[nzchar(p)], 1, 10)), character(1)),
    approved = status == "Issued" | str_detect(status, "^Pre-Certified"))
apps$site_id <- vapply(seq_len(nrow(apps)), function(i) {
  year <- if (apps$stage[i] == "Pilot") "2021" else "2026"
  candidates <- unname(site_crosswalks[[year]][str_split(apps$candidate_pin10s[i], ";\\s*")[[1]]])
  candidates <- unique(candidates[!is.na(candidates)])
  # A supporting side lot or parking parcel at the same address is not a
  # second residential property. Retain a unique residential candidate only.
  candidates <- candidates[candidates %in% stock[[year]]$site_id]
  if (length(candidates) == 1) candidates else NA_character_
}, character(1))
apps <- apps |> left_join(all_sites |>
    select(stage, site_id, stock_housing_group = housing_group, denominator_area = area, eligible_in_principle),
    by = c("stage", "site_id"), relationship = "many-to-one")
write_csv(apps, file.path(out, "denominator_application_crosswalk.csv"), na = "")
numerators <- apps |> filter(!is.na(site_id), eligible_in_principle) |>
  group_by(stage, area = denominator_area, housing_group = stock_housing_group) |>
  summarise(application_records = n(), unique_application_sites = n_distinct(site_id),
    approved_application_sites = n_distinct(site_id[approved]),
    permit_linked_sites = n_distinct(site_id[truth(assumed_constructed)]),
    assumed_constructed_adu_units = sum(num(assumed_constructed_units_counted), na.rm = TRUE), .groups = "drop")
rates <- denominators |> left_join(numerators, by = c("stage", "area", "housing_group")) |>
  mutate(across(c(application_records, unique_application_sites, approved_application_sites, permit_linked_sites, assumed_constructed_adu_units), ~coalesce(.x, 0L)),
    application_sites_per_1000_properties = if_else(eligible_in_principle > 0, 1000*unique_application_sites/eligible_in_principle, NA_real_),
    approved_sites_per_1000_properties = if_else(eligible_in_principle > 0, 1000*approved_application_sites/eligible_in_principle, NA_real_))
write_csv(rates, file.path(out, "applications_per_eligible_property.csv"), na = "")
coverage <- apps |> mutate(match_coverage = case_when(
  is.na(site_id) ~ "No unique property-site link",
  is.na(stock_housing_group) ~ "Site absent from stage residential stock / type unavailable",
  !eligible_in_principle ~ "Linked site outside denominator screening", TRUE ~ "Included in matched numerator")) |>
  count(stage, match_coverage, name = "application_records")
write_csv(coverage, file.path(out, "denominator_application_coverage.csv"), na = "")
cat("Primary denominators:\n")
print(denominators |> filter(eligible_in_principle > 0, housing_group %in% c("Single-family", "Multifamily")) |>
  select(stage, area, housing_group, eligible_in_principle, owner_occupancy_condition_applies), n = 50)
cat("Application numerator coverage:\n")
print(coverage, n = 20)
