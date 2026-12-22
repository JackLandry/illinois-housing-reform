# =====================================================================================================
# chicago_demolitions.R -- how many homes does new building in Chicago replace? (gross vs net homes)
# =====================================================================================================
# PURPOSE: a new 6-flat on a lot that held a 3-flat adds 3 homes, not 6. Statewide scenarios therefore need the share
#   of new homes that replace demolished ones. This script links Chicago demolition permits to the new-construction
#   permits that replaced them and reports the share by density limit and by whether the lot had homes in 2020.
# INPUTS: city permit API (live, needs internet; OBSERVED; Socrata dataset ydr8-5enu, row counts verified against count(*));
#   output/chicago_projects_2021_2025.csv, il_tract_tod_screen.csv, chicago_tod_calibration.csv (this folder);
#   optional calibration-only caches data/cache/tod_il/chicago_lots.rds and project_lots.csv.
# OUTPUTS (output/): chicago_demolition_rates.csv, chicago_demolition_by_density.csv, chicago_demolition_cases.csv,
#   chicago_demolition_linkage.csv.
# PIPELINE: 5th script of stage_transit (needs internet). chicago_demolition_cases.csv is read by project_blocks_il.R and
#   extrapolate_tod_il.R (case chosen by `demolition_case` in assumptions.yml).
# RUN: Rscript prototypes/tod_il/chicago_demolitions.R
# Worked example: a demolition permit removing 3 homes at an address where one new 12-home permit follows within the
#   window -> that project's demolished_on_site = 3, net_units = 12 - 3 = 9. If it matches two projects (12 and 4 homes),
#   the 3 removed homes are split 12:4 -> 2.25 and 0.75.
# Limits: only demolitions with a recorded negative unit change (2024 onward) are counted; links are by address or
#   parcel number, so unlinked demolitions are treated as pure loss reported separately, not as replacements.
# =====================================================================================================
# Measure Chicago replacement demolitions by project size and transit/zoning context,
# so TOD, parking, and other statewide scenarios can adjust gross permits to net new units.
#
# Uses Chicago Building Permits (ydr8-5enu), where `residential_unit_change` is populated from 2024 onward.
# Verifies Socrata API row counts against `select=count(*)` before analysis.
#
# Run from repo root: Rscript prototypes/tod_il/chicago_demolitions.R
suppressPackageStartupMessages({
  library(tidyverse)
  library(jsonlite)
  library(sf)
})

OUT <- "prototypes/tod_il/output"
API <- "https://data.cityofchicago.org/resource/ydr8-5enu.json"
NEW_TYPE <- "PERMIT - NEW CONSTRUCTION"
DEMO_TYPE <- "PERMIT - WRECKING/DEMOLITION"
LINK_BEFORE_DAYS <- 365    # a demolition may follow its new permit by up to 1 year...
LINK_AFTER_DAYS <- 1095    # ...or precede it by up to 3 years. ASSUMED window; source not documented.
TRANSIT_TRACT_MIN_SHARE <- 0.10   # "in transit tract" = strict transit share >= 10%, same as assumptions.yml transit$min_tract_share

fetch_socrata <- function(where_sql, select_cols) {
  cnt_url <- paste0(API, "?$select=count(*)&$where=", URLencode(where_sql, reserved = TRUE))
  expected <- as.integer(fromJSON(cnt_url)$count[1])
  rows <- list()
  offset <- 0L
  repeat {
    page_url <- paste0(
      API,
      "?$select=", URLencode(select_cols, reserved = TRUE),
      "&$where=", URLencode(where_sql, reserved = TRUE),
      "&$order=permit_",
      "&$limit=50000&$offset=", offset
    )
    page <- fromJSON(page_url)
    if (length(page) == 0 || nrow(page) == 0) break
    rows[[length(rows) + 1L]] <- as_tibble(page)
    offset <- offset + nrow(page)
    if (nrow(page) < 50000L) break
  }
  df <- bind_rows(rows)
  if (nrow(df) != expected) {
    stop(sprintf("Row count mismatch: fetched %d, Socrata count(*) = %d", nrow(df), expected))
  }
  cat(sprintf("Verified Socrata row count: %d rows\n", nrow(df)))
  df
}

extract_pin10 <- function(text) {
  if (is.na(text) || !nzchar(text)) return(character(0))
  raw <- str_extract_all(text, "\\d{14}|\\d{2}-\\d{2}-\\d{3}-\\d{3}")[[1]]
  unique(substr(str_remove_all(raw, "-"), 1, 10))
}

where_clause <- sprintf(
  "issue_date>='2023-01-01' AND permit_type in ('%s','%s')",
  NEW_TYPE, DEMO_TYPE
)
cols <- "permit_,permit_type,issue_date,street_number,street_direction,street_name,residential_unit_change,pin_list,work_description,latitude,longitude"

raw <- fetch_socrata(where_clause, cols) |>
  mutate(
    date = as.Date(str_sub(issue_date, 1, 10)),
    year = year(date),
    units = suppressWarnings(as.numeric(residential_unit_change)),
    addr = str_squish(str_to_upper(paste(
      coalesce(street_number, ""),
      coalesce(street_direction, ""),
      coalesce(street_name, "")
    ))),
    latitude = suppressWarnings(as.numeric(latitude)),
    longitude = suppressWarnings(as.numeric(longitude))
  )

# New construction with positive unit change (2024+ has residential_unit_change; include 2023+ in case any populated)
new_df <- raw |>
  filter(permit_type == NEW_TYPE, !is.na(units), units > 0, year >= 2024) |>
  mutate(
    row_id = row_number(),
    pins = map(pin_list, extract_pin10),
    size_band = if_else(units >= 5, "5+ units", "1-4 units")
  )

# Demolitions in 2024+ with negative unit change
demo_df <- raw |>
  filter(permit_type == DEMO_TYPE, date >= as.Date("2024-01-01"), !is.na(units), units < 0) |>
  mutate(
    removed = -units,
    pins = map(pin_list, extract_pin10),
    emergency = str_detect(str_to_upper(coalesce(work_description, "")), "EMERG|EMRG")
  )

# Build lookup indices on new_df by address and pin10
addr_idx <- split(new_df$row_id, new_df$addr)
pin_tbl <- new_df |>
  select(row_id, pins) |>
  unnest(pins)
pin_idx <- split(pin_tbl$row_id, pin_tbl$pins)

# Link each demolition permit to matching new-construction permits within [-365, +1095] days
link_results <- pmap(
  list(demo_df$addr, demo_df$pins, demo_df$date),
  function(a, ps, d) {
    cand <- unique(c(
      addr_idx[[a]],
      unlist(pin_idx[intersect(ps, names(pin_idx))], use.names = FALSE)
    ))
    if (length(cand) == 0) return(integer(0))
    diff_days <- as.integer(new_df$date[cand] - d)
    cand[diff_days >= -LINK_BEFORE_DAYS & diff_days <= LINK_AFTER_DAYS]
  }
)

demo_df <- demo_df |>
  mutate(
    matched_new_ids = link_results,
    linked = lengths(matched_new_ids) > 0,
    linked_new_units = map_dbl(matched_new_ids, \(ids) sum(new_df$units[ids]))
  )

# Attribute each demolished unit on linked permits back to the matched new-construction projects
# (If a demolition links to multiple new permits, split demolished units proportionally to new units)
linked_pairs <- demo_df |>
  filter(linked) |>
  select(demo_permit = permit_, removed, matched_new_ids) |>
  unnest(matched_new_ids) |>
  mutate(new_units_i = new_df$units[matched_new_ids]) |>
  mutate(
    share = new_units_i / sum(new_units_i),
    removed_alloc = removed * share,
    .by = demo_permit
  ) |>
  summarise(demolished_on_site = sum(removed_alloc), .by = matched_new_ids)

new_df <- new_df |>
  left_join(linked_pairs, by = c("row_id" = "matched_new_ids")) |>
  mutate(
    demolished_on_site = coalesce(demolished_on_site, 0),
    net_units = units - demolished_on_site
  )

# Tag transit tracts and 2021-2025 project pathways if tod_il outputs exist
chi_proj_path <- file.path(OUT, "chicago_projects_2021_2025.csv")
tod_screen_path <- file.path(OUT, "il_tract_tod_screen.csv")
tracts_zip <- "data/raw/tiger/cb_2020_17_bg_500k.zip"
tracts_path <- paste0("/vsizip/", tracts_zip)

if (file.exists(chi_proj_path) && file.exists(tod_screen_path) && file.exists(tracts_zip)) {
  tracts <- st_read(tracts_path, quiet = TRUE) |>
    filter(COUNTYFP == "031") |>
    mutate(geoid = substr(GEOID, 1, 11)) |>
    st_transform(5070) |>
    group_by(geoid) |>
    summarise(.groups = "drop")
  tod_tracts <- read_csv(tod_screen_path, col_types = cols(geoid = "c"), show_col_types = FALSE) |>
    select(geoid, transit_share_strict, has_transit)
  chi_proj <- read_csv(chi_proj_path, col_types = cols(permit = "c"), show_col_types = FALSE) |>
    select(permit, pathway)
  chi_cal <- read_csv(file.path(OUT, "chicago_tod_calibration.csv"), col_types = cols(geoid = "c"), show_col_types = FALSE) |>
    select(geoid, zoning_regime_2016, hu_2020)

  new_geo <- new_df |>
    filter(!is.na(latitude), !is.na(longitude)) |>
    st_as_sf(coords = c("longitude", "latitude"), crs = 4326) |>
    st_transform(5070) |>
    st_join(tracts, join = st_within) |>
    st_drop_geometry() |>
    select(row_id, geoid)

  new_df <- new_df |>
    left_join(new_geo, by = "row_id") |>
    left_join(tod_tracts, by = "geoid") |>
    left_join(chi_proj, by = c("permit_" = "permit")) |>
    left_join(chi_cal, by = "geoid") |>
    mutate(
      in_transit_tract = coalesce(transit_share_strict >= TRANSIT_TRACT_MIN_SHARE, FALSE),
      pathway = coalesce(pathway, "unmatched")
    )
} else {
  new_df <- new_df |> mutate(in_transit_tract = NA, pathway = NA_character_, zoning_regime_2016 = NA_character_, hu_2020 = NA_real_)
}

# Summaries
overall <- new_df |>
  summarise(
    group = "All new construction (2024+)",
    permits = n(),
    gross_units = sum(units),
    demolished_units = round(sum(demolished_on_site), 1),
    net_units = round(sum(net_units), 1),
    demo_share_of_gross = sum(demolished_on_site) / sum(units)
  )

by_size <- new_df |>
  summarise(
    permits = n(),
    gross_units = sum(units),
    demolished_units = round(sum(demolished_on_site), 1),
    net_units = round(sum(net_units), 1),
    demo_share_of_gross = sum(demolished_on_site) / sum(units),
    .by = size_band
  ) |>
  rename(group = size_band)

by_transit <- new_df |>
  filter(!is.na(in_transit_tract)) |>
  summarise(
    permits = n(),
    gross_units = sum(units),
    demolished_units = round(sum(demolished_on_site), 1),
    net_units = round(sum(net_units), 1),
    demo_share_of_gross = sum(demolished_on_site) / sum(units),
    .by = in_transit_tract
  ) |>
  mutate(group = if_else(in_transit_tract, "In transit tracts (>=10% strict)", "Outside transit tracts")) |>
  select(-in_transit_tract)

by_pathway <- new_df |>
  filter(!is.na(pathway), pathway != "unmatched") |>
  summarise(
    permits = n(),
    gross_units = sum(units),
    demolished_units = round(sum(demolished_on_site), 1),
    net_units = round(sum(net_units), 1),
    demo_share_of_gross = sum(demolished_on_site) / sum(units),
    .by = pathway
  ) |>
  mutate(group = paste0("2024-25 matched pathway: ", pathway)) |>
  select(-pathway)

by_transit_byright <- new_df |>
  filter(!is.na(in_transit_tract), pathway == "by_right") |>
  summarise(
    permits = n(),
    gross_units = sum(units),
    demolished_units = round(sum(demolished_on_site), 1),
    net_units = round(sum(net_units), 1),
    demo_share_of_gross = sum(demolished_on_site) / sum(units),
    .by = in_transit_tract
  ) |>
  mutate(group = if_else(in_transit_tract, "By-right in transit tracts", "By-right outside transit tracts")) |>
  select(-in_transit_tract)

by_regime_byright <- new_df |>
  filter(in_transit_tract, pathway == "by_right", !is.na(zoning_regime_2016)) |>
  summarise(
    permits = n(),
    gross_units = sum(units),
    demolished_units = round(sum(demolished_on_site), 1),
    net_units = round(sum(net_units), 1),
    demo_share_of_gross = sum(demolished_on_site) / sum(units),
    .by = zoning_regime_2016
  ) |>
  mutate(group = paste0("By-right in transit: ", zoning_regime_2016)) |>
  select(-zoning_regime_2016)

summary_tbl <- bind_rows(overall, by_size, by_transit, by_pathway, by_transit_byright, by_regime_byright)
write_csv(summary_tbl, file.path(OUT, "chicago_demolition_rates.csv"))

# By the density limit and 2020 use of the lot (calibration only: uses the Cook lot file from build_chicago_lots.R).
# Demolitions need matching to the limit a project was built under, because house-for-house replacement is common
# under low limits. Writes shares by group, never lot records.
lots_path <- "data/cache/tod_il/chicago_lots.rds"
link_path <- "data/cache/tod_il/project_lots.csv"
if (file.exists(lots_path) && file.exists(link_path)) {
  source("prototypes/tod_il/lot_lib.R")
  limits <- read_limits()
  lots <- readRDS(lots_path) |>
    transmute(pin10, near_transit, use,
              residential_zone = str_detect(zone_2016, "^R"),
              per_home = limits$lot_sf_per_home[match(density_code(zone_2016), limits$code)])
  by_lot <- new_df |>
    filter(pathway == "by_right") |>
    inner_join(read_csv(link_path, col_types = cols(permit = "c", pin10 = "c"), show_col_types = FALSE) |>
                 filter(gap_m <= 30) |> select(permit, pin10), by = c("permit_" = "permit")) |>
    inner_join(lots, by = "pin10") |>
    filter(near_transit, !is.na(per_home)) |>
    mutate(band = case_when(per_home >= 5000 ~ "5,000+", per_home >= 2500 ~ "2,500", per_home >= 1000 ~ "1,000-1,350",
                            per_home >= 400 ~ "400-700", .default = "300 or less"),
           had_homes = use %in% c("single-family", "2-6 flat", "apartments", "condo"))
  demo_by <- \(d, sample) d |>
    summarise(sample = sample, permits = n(), gross_units = sum(units), demolished_units = round(sum(demolished_on_site), 1),
              demo_share_of_gross = sum(demolished_on_site) / sum(units), .by = band)
  band_tbl <- bind_rows(
    demo_by(by_lot, "all lots"),
    demo_by(filter(by_lot, residential_zone), "residential zones"),
    demo_by(filter(by_lot, had_homes), "lots with homes in 2020"),
    demo_by(filter(by_lot, had_homes, residential_zone), "lots with homes in 2020, residential zones"))
  write_csv(band_tbl, file.path(OUT, "chicago_demolition_by_density.csv"))

  # Demolition shares for the statewide models: share today, and share for the same kind of lots under the new limit.
  #   fixed_mix  : (central) keep today's split between lots with and without homes; take each type's share at the new limit.
  #                Apartment land has more empty and commercial lots, so its raw share is too low for upzoned house lots.
  #   as_observed: raw shares at each limit, with no adjustment (fewest demolitions).
  #   homes_only : every project replaces existing homes, as in a built-out suburb (most demolitions).
  share_of <- \(d) sum(d$demolished_on_site) / sum(d$units)
  cases_for <- function(now_lots, new_lots, model, current, target) {
    w <- sum(now_lots$units[now_lots$had_homes]) / sum(now_lots$units)
    tibble(model, current, target, case = c("fixed_mix", "as_observed", "homes_only"),
           share_now = c(share_of(now_lots), share_of(now_lots), share_of(filter(now_lots, had_homes))),
           share_new = c(w * share_of(filter(new_lots, had_homes)) + (1 - w) * share_of(filter(new_lots, !had_homes)),
                         share_of(new_lots), share_of(filter(new_lots, had_homes))))
  }
  tract_lots <- by_lot |> filter(in_transit_tract)
  # Only 8 projects sit in the densest band, so it borrows the 400-700 shares.
  cases <- bind_rows(
    expand_grid(current = c("5,000+", "2,500", "1,000-1,350"), target = c("1,000-1,350", "400-700", "300 or less")) |>
      filter(current != target) |>
      pmap(\(current, target) cases_for(filter(by_lot, band == current),
                                        filter(by_lot, band == if (target == "300 or less") "400-700" else target), "block", current, target)) |>
      bind_rows(),
    cases_for(filter(tract_lots, zoning_regime_2016 == "rs_rt_restricted"), filter(tract_lots, zoning_regime_2016 == "byright_mf_high"),
              "tract", "rs_rt_restricted", "byright_mf_high"))
  write_csv(cases, file.path(OUT, "chicago_demolition_cases.csv"))
  cat("\n--- Demolitions by density limit (by-right, near transit) ---\n")
  print(as.data.frame(band_tbl), digits = 3)
  print(as.data.frame(cases), digits = 3)
}

# Also report unlinked demolitions (pure loss) for baseline context
demo_summary <- demo_df |>
  summarise(
    permits = n(),
    units_removed = sum(removed),
    emergency_share = mean(emergency),
    .by = linked
  )
write_csv(demo_summary, file.path(OUT, "chicago_demolition_linkage.csv"))

cat("\n--- New construction: gross vs. linked demolitions (2024+) ---\n")
print(as.data.frame(summary_tbl), digits = 4)
cat("\n--- Demolition permits: linked vs. unlinked (2024+) ---\n")
print(as.data.frame(demo_summary), digits = 4)
