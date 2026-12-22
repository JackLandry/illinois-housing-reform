# =====================================================================================================
# get_suburban_cook.R -- download public Cook County assessor/permit extracts for the suburban validation
# =====================================================================================================
# PURPOSE: fetches the site-level data that validate_suburban_cook.R needs: new-building permit parcel numbers (2021-2025), 2026
#   parcel locations, and the Evanston zoning layer. Download only; no modeling.
# INPUTS (OBSERVED, live): Cook County Open Data 6yjf-dfxs (permits) and nj4t-kc8j (parcel locations); Evanston ArcGIS zoning layer;
#   data/raw/cook_assessor/cook_residential_characteristics_2026.csv (local file; single-family homes built 2021-2025).
# OUTPUTS: data/raw/tod_cook/ files, sites.csv (not in git). Re-runs skip files already downloaded. Queries are batched 200 parcels at a time.
# PIPELINE: NOT in scripts/rebuild.sh. RUN: Rscript prototypes/tod_il/get_suburban_cook.R
# =====================================================================================================
# Public assessor extracts for validation only. No applicant or address fields.
suppressPackageStartupMessages(library(tidyverse))
options(timeout = 180)
raw_dir <- "data/raw/tod_cook"
dir.create(raw_dir, recursive = TRUE, showWarnings = FALSE)
fetch <- function(url, path) {
  if (!file.exists(path)) {
    tmp <- paste0(path, ".part")
    download.file(url, tmp, quiet = TRUE)
    stopifnot(file.rename(tmp, path))
  }
}
fetch(paste0("https://maps.cityofevanston.org/arcgis/rest/services/OpenData/",
  "ArcGISOpenData2Administrative/MapServer/11/query?where=1%3D1&outFields=ZONE_CODE&outSR=4326&f=geojson"),
  file.path(raw_dir, "evanston.geojson"))
query <- function(id, fields, where, name) {
  path <- file.path(raw_dir, name)
  url <- paste0("https://datacatalog.cookcountyil.gov/resource/", id,
                ".csv?$select=", URLencode(fields, reserved = TRUE),
                "&$where=", URLencode(where, reserved = TRUE), "&$limit=50000&$order=pin")
  fetch(url, path)
  x <- read_csv(path, col_types = cols(.default = "c"))
  stopifnot(nrow(x) < 50000)
  x
}
new_houses <- read_csv("data/raw/cook_assessor/cook_residential_characteristics_2026.csv",
  col_types = cols(pin = "c", char_yrblt = "d", char_use = "c", .default = col_skip())) |>
  filter(between(char_yrblt, 2021, 2025), char_use == "Single-Family") |> distinct(pin)
permits <- query("6yjf-dfxs", "pin",
  "date_issued between '2021-01-01' and '2025-12-31' AND improvement_code_1='NEW BUILDING'",
  "new_building_pins.csv")
pins <- sort(unique(permits$pin[!is.na(permits$pin)]))
batches <- function(x) split(x, ceiling(seq_along(x)/200))
chunks <- c(batches(pins), batches(sort(setdiff(new_houses$pin, pins))))
locations <- map_dfr(chunks, function(p) {
  query("nj4t-kc8j", "pin,census_block_geoid,lat,lon",
        sprintf("year='2026' AND pin in ('%s')", paste(p, collapse = "','")),
        paste0("locations_", digest::digest(p), ".csv"))
})
stopifnot(!anyDuplicated(locations$pin))
write_csv(left_join(locations, mutate(new_houses, new_house = TRUE), by = "pin") |>
            mutate(new_house = coalesce(new_house, FALSE)), file.path(raw_dir, "sites.csv"))
