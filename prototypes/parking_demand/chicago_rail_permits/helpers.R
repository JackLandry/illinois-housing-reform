# Shared paths, station distance and permit-text parsing. Sourced by the numbered scripts; run those from the repo root.
suppressPackageStartupMessages({library(tidyverse); library(sf)})
DIR  <- "prototypes/parking_demand/chicago_rail_permits"
DATA <- file.path(DIR, "data")       # compact extracts, kept in the repo; everything after 00 reads only from here
HALF <- 804.672                      # metres
CRS_M <- 26916

add_rail <- function(p) {            # p: longitude, latitude; returns sf with dist_m and rail
  stations <- c("cta_stations", "metra_stations") |>
    map(\(f) st_read(file.path(DATA, paste0(f, ".geojson")), quiet = TRUE) |> st_zm() |> st_transform(CRS_M) |>
          transmute(rail = if_else(f == "cta_stations", "CTA", "Metra"))) |> bind_rows()
  p <- st_as_sf(p, coords = c("longitude", "latitude"), crs = 4326, remove = FALSE) |> st_transform(CRS_M)
  near <- st_nearest_feature(p, stations)
  mutate(p, dist_m = as.numeric(st_distance(geometry, st_geometry(stations)[near], by_element = TRUE)), rail = stations$rail[near])
}

# ---- text parsing ----------------------------------------------------------------------------------------------
UNIT <- "(?:D\\.?\\s?U\\b|UNITS?\\b|APARTMENTS?\\b|DWELLINGS?\\b|CONDO)"
parse_units <- function(w) {
  w |> str_remove_all("\\b(?:EFFICIENCY|RETAIL|COMMERCIAL) UNITS?") |>
    str_extract_all(paste0("\\b\\d{1,3}(?=\\)?[\\s-]*(?:[A-Z/&,]+[\\s-]+){0,3}", UNIT, ")")) |>
    map_dbl(\(x) if (length(x)) max(as.numeric(x)) else NA_real_)
}
# Sums separate car counts ("24 exterior parking spaces, 11 interior parking spaces"); bicycle counts are removed first.
parse_parking <- function(w) {
  w |> str_remove_all("\\d+[\\s-]*(?:\\w+[\\s-]+){0,2}(?:BIKES?|BICYCLES?)(?:[\\s-]*(?:PARKING|SPACES?|STALLS?|RACKS?|SPOTS?))*") |>
    str_extract_all(paste0(
      "\\b\\d{1,3}(?=\\)?[\\s-]*(?:[A-Z]+[\\s-]+){0,3}(?:PARKING|CARS?\\b|VEHICLES?|AUTO)|",          # 24 exterior parking / 17-car
      "[\\s-]+(?:PRIVATE )?(?:SPACE|STALL)S?\\b[\\w\\s]{0,12}(?:PARKING|GARAGE))|",                     # 44 space parking garage
      "(?<=(?:GARAGE|PARKING) \\()\\d{1,3}(?= SPACES)|(?<=GARAGE WITH )\\d{1,3}(?= SPACES)")) |>
    map_dbl(\(x) if (length(x)) sum(as.numeric(unique(x))) else NA_real_)
}
