# =====================================================================================================
# compare_cook_zoning.R -- VALIDATION AUDIT: does inferring zoning from land-per-home match real suburban zoning maps?
# =====================================================================================================
# PURPOSE: outside Chicago the headline GUESSES each block's current density band from land per existing home (see infer() in
#   project_blocks_il.R). For six suburban Cook municipalities that publish zoning maps (listed in data/cook_zoning_sources.csv),
#   this overlays the real map and compares the inferred band to the mapped one, then reruns the gain calculation with mapped zoning.
# INPUTS: runs project_blocks_il.R in memory; data/cook_zoning_sources.csv (place, URL: OBSERVED public GIS services), data/cook_zoning_bands.csv
#   (ASSUMED/hand-coded: lot sq ft per home implied by each municipality's district codes; NA = excluded district);
#   zoning layers downloaded to data/raw/tod_cook/ (not in git); Census blocks; strict transit coverage.
# OUTPUTS: output/cook_zoning_overlap.csv, cook_zoning_coverage.csv; then cook_zoning_report.R writes cook_zoning_comparison.csv/.md etc.
# CHECK built in: every mapped place must be covered > 65% by the overlay (the 0.65 threshold is an ASSUMED quality bar).
# PIPELINE: NOT in scripts/rebuild.sh (audit). RUN: Rscript prototypes/tod_il/compare_cook_zoning.R   (after project_blocks_il.R)
# =====================================================================================================
# After the TOD block projection, from the repository root.
suppressPackageStartupMessages({library(tidyverse); library(sf)})
options(timeout = 240)
invisible(capture.output(source("prototypes/tod_il/project_blocks_il.R", local = TRUE)))
sources <- read_csv("prototypes/tod_il/data/cook_zoning_sources.csv", col_types = cols(.default = "c")) |> filter(place_key %in% c("02154","82075","70122","57875","54885","24582")) |> select(place_key, name, url)  # the six audited towns; wider set: compare_suburban_zoning.R
raw_dir <- "data/raw/tod_cook"
dir.create(raw_dir, recursive = TRUE, showWarnings = FALSE)
pl <- places |> select(block, place_key) |> semi_join(sources, by = "place_key")
area_data <- il |> inner_join(pl, by = "block")
cb <- st_read("/vsizip/data/raw/tiger/tl_2020_17_tabblock20.zip", quiet = TRUE) |>
  filter(GEOID20 %in% area_data$block) |> transmute(block = GEOID20) |> st_transform(CRS_M)
act <- st_read("prototypes/parking_demand/output/act_coverage_strict.geojson", quiet = TRUE) |>
  st_transform(CRS_M) |> st_make_valid() |> st_union()
cook <- groups[["Suburban Cook"]]
bands <- read_csv("prototypes/tod_il/data/cook_zoning_bands.csv", col_types = "cci")
stopifnot(!anyDuplicated(bands[c("place_key","code")]))
overlay <- function(place_key, name, url) {
  evanston <- place_key == "24582"
  file <- file.path(raw_dir, if (evanston) "evanston.geojson" else paste0(place_key, ".geojson"))
  field <- if (evanston) "ZONE_CODE" else "ZONED"
  if (!file.exists(file)) {
    download.file(paste0(url, "/query?where=1%3D1&outFields=", field, "&outSR=4326&f=geojson"),
                  paste0(file, ".part"), quiet = TRUE)
    stopifnot(file.rename(paste0(file, ".part"), file))
  }
  zone <- st_read(file, quiet = TRUE) |> st_transform(CRS_M) |> st_make_valid() |>
    select(code = all_of(field))
  stopifnot(nrow(zone) > 0, nrow(zone) < 2000)
  d <- filter(area_data, .data$place_key == .env$place_key)
  b <- filter(cb, block %in% d$block)
  # Dissolve each code and remove overlap before intersecting. Give priority
  # to excluded districts, then the more permissive eligible band.
  key <- filter(bands, .data$place_key == .env$place_key)
  stopifnot(all(key$code %in% zone$code))
  zone <- zone |> group_by(code) |> summarise() |>
    left_join(select(key, code, sf_home), by = "code") |>
    arrange(!is.na(sf_home), sf_home, code)
  st_agr(zone) <- "constant"
  zone <- st_difference(zone)
  st_agr(b) <- st_agr(zone) <- "constant"
  foot <- st_intersection(b, st_crop(act, st_bbox(b)))
  st_agr(foot) <- "constant"
  pieces <- st_intersection(foot, zone) |> mutate(area = as.numeric(st_area(geometry))) |>
    st_drop_geometry() |> filter(area > 0) |> summarise(area = sum(area), .by = c(block, code, sf_home))
  pieces
}
pieces <- pmap_dfr(sources, overlay) |> left_join(area_data, by = "block") |>
  mutate(mapped = sf_home, covered = sum(area), .by = block)
stopifnot(all(pieces$covered <= pieces$m2 + 1))
inferred <- infer(area_data)
pieces <- pieces |> left_join(select(inferred, block, inferred = sf_home), by = "block")
write_csv(pieces |> mutate(inferred = if_else(is.na(inferred), NA_character_, band_of(inferred)),
                           mapped = if_else(is.na(mapped), NA_character_, band_of(mapped))) |> summarise(acres = sum(area)/4046.86, .by = c(place_key, code, inferred, mapped)),
          file.path(OUT, "cook_zoning_overlap.csv"))
coverage <- area_data |> left_join(distinct(pieces, block, covered), by = "block") |>
  summarise(acres = sum(m2)/4046.86, covered = sum(covered, na.rm = TRUE)/4046.86,
            chicago_tract = sum(m2[old_city])/4046.86, .by = place_key)
print(coverage)
stopifnot(!any(area_data$in_chicago), nrow(coverage)==6, all(coverage$covered/coverage$acres > .65))
write_csv(coverage, file.path(OUT, "cook_zoning_coverage.csv"))
source("prototypes/tod_il/cook_zoning_report.R", local = TRUE)
