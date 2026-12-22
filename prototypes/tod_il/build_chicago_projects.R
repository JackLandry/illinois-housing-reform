# =====================================================================================================
# build_chicago_projects.R -- Chicago new homes permitted 2021-2025, one row per PROJECT, with zoning pathway
# =====================================================================================================
# PURPOSE: the Chicago calibration needs "how many new homes were permitted, where, and did the builder need a
#   rezoning?". The city's permit file has repeat permits per building and (before 2024) no unit counts, so this
#   script reads units from permit text, merges repeat permits into one project, and labels the zoning pathway.
# INPUTS
#   data/raw/chicago_permits/new_construction_2017_2026.json   OBSERVED: city new-construction permits
#   data/raw/chicago_permits/zoning_2016_01.geojson, zoning_current.geojson   OBSERVED: zoning maps (Jan 2016, now)
#   prototypes/parking_demand/chicago_rail_permits/ (projects_2019_2026.csv, projects_2019_2023_text.csv,
#       manual_checks.R)                                       OBSERVED/hand-checked: near-rail project list that overrides text counts
#   prototypes/tod_il/data/chicago_bps_units.csv               OBSERVED: Census Building Permits Survey, for a sanity check
# OUTPUTS (prototypes/tod_il/output/)
#   chicago_projects_2021_2025.csv, chicago_units_vs_bps.csv (ratio to Census), chicago_text_rule_check.csv
# PIPELINE: 2nd script of stage_transit in scripts/rebuild.sh; feeds calibrate_chicago_tod.R, build_chicago_lots.R,
#   chicago_demolitions.R, calibrate/fit scripts. Functions are in chicago_units.R. Docs: README.md, docs/transit_policy_and_evidence.md.
# RUN: Rscript prototypes/tod_il/build_chicago_projects.R
#
# Homes:   2024-2025 use the city's unit field. 2021-2023 use permit text (chicago_units.R), with the hand-checked
#          near-rail project file taking priority for buildings of 10+ homes.
# Zoning:  each site's January 2016 class is the starting point. A project is
#            "by_right"     same class as 2016 and not in a Planned Development (may still include ZBA relief)
#            "city_rezoned" class changed by a city-initiated ordinance (numbered A... or MA...)
#            "rezoned"      class changed by any other ordinance, or flagged in the near-rail file
#            "pd"           in a Planned Development
#
# Run from repo root: Rscript prototypes/tod_il/build_chicago_projects.R
suppressPackageStartupMessages({library(sf); library(tidyverse); library(jsonlite)})
source("prototypes/tod_il/chicago_units.R")
OUT <- "prototypes/tod_il/output"; RAIL <- "prototypes/parking_demand/chicago_rail_permits"
CRS_M <- 26916   # NAD83 / UTM zone 16N (metres), so distances between permits can be measured in metres
source(file.path(RAIL, "manual_checks.R"))   # defines not_comparable and merged_into: hand-checked permits to exclude

# ---- 1. Read permits; assign a unit count -------------------------------------------------------------------------
# Permits from 2019 on are read (not just 2021-25) so repeat permits for a building first permitted earlier can be
# matched to it (apparent purpose; not documented by the author). Only 2021-2025 projects are kept at the end.
# Example: a 2022 permit saying "ERECT 24 DWELLING UNITS" -> units = 24 (text_units in chicago_units.R).
permits <- fromJSON("data/raw/chicago_permits/new_construction_2017_2026.json") |> as_tibble() |>
  mutate(permit = permit_, issued = as.Date(str_sub(issue_date, 1, 10)), year = year(issued),
         address = str_squish(paste(street_number, street_direction, street_name)),
         field = pmax(as.numeric(residential_unit_change), 0), text = text_units(work_description),
         across(c(latitude, longitude), as.numeric)) |>
  filter(between(year, 2019, 2025), !is.na(latitude), !is.na(longitude)) |>
  mutate(units = if_else(year >= 2024, field, text), source = if_else(year >= 2024, "city_field", "permit_text"))

# ---- 2. Merge repeat permits into projects; combine the three unit sources -----------------------------------------
# Units are the max across a project's permits (not the sum), so a foundation permit plus a full permit is one building.
dedupe <- function(d) {   # repeat permits for one project count once, at the first full permit
  xy <- st_as_sf(d, coords = c("longitude", "latitude"), crs = 4326) |> st_transform(CRS_M) |> st_coordinates()
  d |> mutate(g = link_projects(address, units, xy)) |> arrange(issued) |>
    summarise(across(c(permit, address, issued, year, latitude, longitude, source), first),
              units = max(units), n_permits = n(), .by = g) |> select(-g)
}

rail <- read_csv(file.path(RAIL, "data/projects_2019_2026.csv"), col_types = cols(permit = "c"), show_col_types = FALSE)
rail_permits <- c(read_csv(file.path(RAIL, "data/projects_2019_2023_text.csv"), col_types = cols(all_permits = "c"), show_col_types = FALSE)$all_permits |>
                    str_split(" ") |> unlist(), rail$permit, not_comparable$permit, merged_into$permit)
rail_old <- rail |> filter(issued < as.Date("2024-01-01")) |>
  transmute(permit, address, issued, year = year(issued), latitude, longitude, source = "rail_project_file", units, n_permits = 1L)

text_old <- permits |> filter(year < 2024, units > 0, !permit %in% rail_permits, !address %in% rail_old$address) |> dedupe()
# A building first permitted in full before 2024 must not be counted again in the city-field years.
new <- permits |> filter(year >= 2024, units > 0)
counted <- bind_rows(rail_old, text_old) |> filter(units >= 10)
new <- new |> filter(!(units >= 10 & address %in% counted$address))

projects <- bind_rows(rail_old, text_old, mutate(select(new, permit, address, issued, year, latitude, longitude, source, units), n_permits = 1L)) |>
  filter(year %in% 2021:2025) |> arrange(issued)

# ---- zoning pathway ----------------------------------------------------------------------------------------------
# Each project point takes the zoning polygon nearest to it (st_nearest_feature) in both maps. "changed" means the
# class differs between 2016 and now AND the ordinance came before the permit (or its date is unknown), so a change
# made after the building was permitted does not count as the builder having needed a rezoning.
# city_ordinance: ordinance numbers beginning A or MA are city-initiated (as noted in the header); the rule is a
# pattern assumption, source not documented beyond this script.
read_zoning <- \(path) st_read(path, quiet = TRUE) |> st_transform(CRS_M) |> st_make_valid()
zone_at <- function(pts, z) z[st_nearest_feature(pts, z), ] |> st_drop_geometry()
pts <- st_as_sf(projects, coords = c("longitude", "latitude"), crs = 4326) |> st_transform(CRS_M)
z16 <- zone_at(pts, read_zoning("data/raw/chicago_permits/zoning_2016_01.geojson") |> rename_with(tolower, -geometry))
now <- zone_at(pts, read_zoning("data/raw/chicago_permits/zoning_current.geojson") |> rename_with(tolower, -geometry))

projects <- projects |>
  mutate(zone_2016 = z16$zone_class, zone_now = now$zone_class,
         ord_date = as.Date(str_sub(as.character(now$ordinance_1), 1, 10)),
         city_ordinance = str_detect(coalesce(now$ordinance, ""), "^M?A"),
         changed = zone_2016 != zone_now & (is.na(ord_date) | ord_date <= issued),
         rail_flag = permit %in% rail$permit[rail$zoning_change],
         pathway = case_when(str_detect(zone_2016, "^PD") | (str_detect(zone_now, "^PD") & changed) ~ "pd",
                             changed & city_ordinance ~ "city_rezoned",
                             changed | rail_flag ~ "rezoned", .default = "by_right")) |>
  select(-rail_flag, -changed)
write_csv(projects, file.path(OUT, "chicago_projects_2021_2025.csv"))

# ---- checks ------------------------------------------------------------------------------------------------------
# Compare our yearly totals with the Census Building Permits Survey for Chicago (ratio near 1 = good coverage), and
# confirm the text-reading rule reproduces the city's own unit field in 2024-25, when both exist.
bps <- read_csv("prototypes/tod_il/data/chicago_bps_units.csv", show_col_types = FALSE, comment = "#")
check <- projects |> summarise(units_5plus = sum(units[units >= 5]), units = sum(units), .by = year) |>
  left_join(bps, by = "year") |> mutate(ratio = units / bps_units, ratio_5plus = units_5plus / bps_units_5plus) |> arrange(year)
write_csv(check, file.path(OUT, "chicago_units_vs_bps.csv"))
# Same text rule and de-duplication on years where the city field gives the answer.
rule <- permits |> filter(year >= 2024) |> mutate(units = text) |> filter(units > 0) |> dedupe() |> summarise(text_rule = sum(units), text_5plus = sum(units[units >= 5]), .by = year) |>
  left_join(permits |> filter(year >= 2024) |> summarise(city_field = sum(field), field_5plus = sum(field[field >= 5]), .by = year), by = "year")
write_csv(rule, file.path(OUT, "chicago_text_rule_check.csv"))
print(as.data.frame(check)); print(as.data.frame(rule))
print(projects |> summarise(n = n(), units = sum(units), .by = c(source, pathway)) |> arrange(source, desc(units)), n = 30)
