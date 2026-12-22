# =====================================================================================================
# build_chicago_lots.R -- one row per Chicago lot: size, 2016 zoning, homes allowed, use in 2020, transit, homes built
# =====================================================================================================
# PURPOSE: builds the lot table used to measure how much by-right building depends on the density zoning allows
#   (fit_lot_model.R, fit_block_model.R). Each lot is attached to its January 2016 zoning (before the 2021-25 window,
#   so rezonings during the window do not contaminate it) and to the homes later permitted on it.
# INPUTS: data/raw/cook_parcels_2020/ (OBSERVED, from get_cook_parcels.R); zoning_2016_01.geojson (OBSERVED);
#   Census 2020 blocks tl_2020_17_tabblock20.zip (OBSERVED); prototypes/parking_demand/output/act_coverage_strict.geojson
#   and prototypes/transit_frequency_il/output/il_stop_peak.csv (derived from GTFS); output/chicago_projects_2021_2025.csv;
#   data/chicago_density_limits.csv (lot sq ft per home by zoning class, read from a third-party mirror of the code, not the official text).
# OUTPUTS: data/cache/tod_il/chicago_lots.rds and project_lots.csv (cache, not in git); console diagnostics only.
# PIPELINE: 4th script of stage_transit (after build_chicago_projects.R). Takes about 10 minutes.
# RUN: Rscript prototypes/tod_il/build_chicago_lots.R
# Worked example: a 3,125 sq ft RS-3 lot needing 2,500 sq ft per home allows max(1, floor(3125/2500)) = 1 home
#   (homes_allowed in lot_lib.R); a 5,000 sq ft RT4 lot (1,000 per home) allows 5.
#
# One row per Chicago lot as it stood in 2020: size, January 2016 zoning, homes allowed, building type, transit, and the
# homes permitted on it in 2021-2025.
#
# CALIBRATION ONLY. Cook parcels may be used to measure Chicago building rates; statewide predictions must not read this.
#
# Run from repo root: Rscript prototypes/tod_il/build_chicago_lots.R   (after get_cook_parcels.R and build_chicago_projects.R)
suppressPackageStartupMessages({library(sf); library(tidyverse)})
source("prototypes/tod_il/lot_lib.R")
RAW <- "data/raw/cook_parcels_2020"; OUT <- "prototypes/tod_il/output"; CACHE <- "data/cache/tod_il"
dir.create(CACHE, showWarnings = FALSE, recursive = TRUE)

# ---- lots ----------------------------------------------------------------------------------------------------------
# One row per 10-digit parcel number (pin10). A pin10 can have several polygons or condo units: keep the largest
# polygon and the most common use group. m2 is area in square metres (CRS_M is metric).
pages <- \(stem) list.files(RAW, paste0("^", stem, "_.*[a-z]$"), full.names = TRUE) |> str_subset("part$", negate = TRUE)
outline <- map(pages("outline"), \(f) st_read(f, quiet = TRUE) |> select(pin10, parceltype)) |> bind_rows() |>
  st_transform(CRS_M) |> st_make_valid() |> mutate(m2 = as.numeric(st_area(geometry))) |>
  filter(!is.na(pin10), m2 > 0) |> arrange(desc(m2)) |> distinct(pin10, .keep_all = TRUE)     # largest piece of a split lot
class20 <- map(pages("class"), \(f) read_csv(f, col_types = cols(.default = "c"))) |> bind_rows() |>
  mutate(use = use_group(class)) |> count(pin10, use) |> arrange(desc(n)) |>
  summarise(use = first(use), pins = sum(n), .by = pin10)
lots <- outline |> left_join(class20, by = "pin10") |> mutate(use = coalesce(use, "unknown"))
cat(sprintf("Lots: %s; matched to a 2020 class: %.1f%%\n", format(nrow(lots), big.mark = ","), 100 * mean(lots$use != "unknown")))

# ---- zoning, transit, Census geography at a point inside each lot ------------------------------------------------------
# st_point_on_surface gives a point guaranteed to lie inside the lot (a centroid can fall outside odd shapes).
# at(): value of the nearest polygon's column, but NA if that polygon is farther than max_m = 30 m (ASSUMED tolerance
# for slivers between map layers; source not documented). near_transit = inside the strict People-Over-Parking
# coverage polygon; rail_m = metres to the nearest rail stop.
pt <- st_point_on_surface(st_geometry(lots))
at <- function(z, col, max_m = 30) { i <- st_nearest_feature(pt, z); d <- as.numeric(st_distance(pt, st_geometry(z)[i], by_element = TRUE)); if_else(d <= max_m, z[[col]][i], NA) }
z16 <- st_read("data/raw/chicago_permits/zoning_2016_01.geojson", quiet = TRUE) |> rename_with(tolower, -geometry) |> st_transform(CRS_M) |> st_make_valid()
block <- st_read("/vsizip/data/raw/tiger/tl_2020_17_tabblock20.zip", quiet = TRUE) |> filter(COUNTYFP20 == "031") |> st_transform(CRS_M)
act <- st_read("prototypes/parking_demand/output/act_coverage_strict.geojson", quiet = TRUE) |> st_transform(CRS_M) |> st_make_valid() |> st_union()
rail <- read_csv("prototypes/transit_frequency_il/output/il_stop_peak.csv", show_col_types = FALSE) |> filter(rail, near_il) |>
  st_as_sf(coords = c("lon", "lat"), crs = 4326) |> st_transform(CRS_M)

lots <- lots |> mutate(zone_2016 = at(z16, "zone_class"), block = at(block, "GEOID20"), tract = str_sub(block, 1, 11),
                       near_transit = lengths(st_intersects(pt, act)) > 0,
                       rail_m = as.numeric(st_distance(pt, st_geometry(rail)[st_nearest_feature(pt, rail)], by_element = TRUE)),
                       lot_sf = m2 * SF_PER_M2)
limits <- read_limits()
lots <- lots |> mutate(zone_group = case_when(str_detect(zone_2016, "^PD") ~ "pd", is.na(density_code(zone_2016)) ~ "no homes", .default = str_extract(density_code(zone_2016), "^[A-Z]+")),
                       allowed = homes_allowed(zone_2016, lot_sf, limits),
                       far = limits$far[match(density_code(zone_2016), limits$code)])

# ---- projects -> lots ---------------------------------------------------------------------------------------------------
# Each project is assigned to the nearest lot; only matches within 30 m are counted (same ASSUMED tolerance), and the
# gap distribution printed below shows how many were that close. Homes are summed per lot, split by-right vs all.
proj <- read_csv(file.path(OUT, "chicago_projects_2021_2025.csv"), col_types = cols(permit = "c"), show_col_types = FALSE) |>
  st_as_sf(coords = c("longitude", "latitude"), crs = 4326) |> st_transform(CRS_M)
i <- st_nearest_feature(proj, lots)
proj <- proj |> mutate(pin10 = lots$pin10[i], gap_m = as.numeric(st_distance(geometry, st_geometry(lots)[i], by_element = TRUE)))
cat("Distance from permit point to its lot (m):\n"); print(quantile(proj$gap_m, c(.5, .9, .95, .99, 1)))
proj |> st_drop_geometry() |> select(permit, pin10, gap_m, units, pathway, year) |> write_csv(file.path(CACHE, "project_lots.csv"))
on_lot <- proj |> st_drop_geometry() |> filter(gap_m <= 30) |>
  summarise(units_byright = sum(units[pathway == "by_right"]), units_all = sum(units), projects = n(), .by = pin10)
lots <- lots |> left_join(on_lot, by = "pin10") |> mutate(across(c(units_byright, units_all, projects), \(x) coalesce(x, 0)))
lots |> st_drop_geometry() |> as_tibble() |> saveRDS(file.path(CACHE, "chicago_lots.rds"))
cat(sprintf("Homes placed on lots: %d of %d\n", sum(lots$units_all), sum(proj$units)))
print(lots |> st_drop_geometry() |> summarise(lots = n(), acres = sum(lot_sf) / 43560, median_sf = median(lot_sf), allowed = sum(allowed), units_byright = sum(units_byright), units_all = sum(units_all), .by = zone_group) |> arrange(desc(acres)))
print(lots |> st_drop_geometry() |> count(use, sort = TRUE))
