# =====================================================================================================
# validate_suburban_cook.R -- VALIDATION AUDIT: compare predicted suburban Cook single-family activity with observed permits
# =====================================================================================================
# PURPOSE: the model transfers Chicago's building rates to suburban Cook. This checks the transfer against OBSERVED suburban
#   data: assessor new single-family homes (2021-2025), Census Building Permits Survey one-unit counts, and Chicago's mix of
#   one-unit vs multi-unit by-right projects (the ASSUMED bridge from "all homes" to "single homes").
# INPUTS: runs project_blocks_il.R in memory; output/chicago_projects_2021_2025.csv; prototypes/parking_il/output/permits_by_place.csv;
#   data/raw/tod_cook/ (get_suburban_cook.R); output/cook_zoning_scenarios.csv (compare_cook_zoning.R); TIGER 2020 blocks.
# OUTPUTS: output/cook_chicago_pathways.csv, cook_single_share.csv, cook_municipal_validation.csv; then sources cook_report.R.
# PIPELINE: NOT in scripts/rebuild.sh. Order: get_suburban_cook.R -> compare_cook_zoning.R -> this script.
# =====================================================================================================
# Run after get_suburban_cook.R and the normal statewide build. Reuse the
# production footprint, eligibility, rate model and demolition calculations.
suppressPackageStartupMessages({library(tidyverse); library(sf)})
invisible(capture.output(source("prototypes/tod_il/project_blocks_il.R", local = TRUE)))
raw_dir <- "data/raw/tod_cook"
pl <- places |> filter(str_starts(block, "17031")) |> select(block, place_key)
bps <- read_csv("prototypes/parking_il/output/permits_by_place.csv", col_types = cols(county = "c", place_key = "c")) |>
  filter(county == "17031", place_key != "14000") |> mutate(total = one + small + large)
act <- st_read("prototypes/parking_demand/output/act_coverage_strict.geojson", quiet = TRUE) |>
  st_transform(CRS_M) |> st_make_valid() |> st_union()
near <- function(x) lengths(st_intersects(st_as_sf(x, coords = c("lon","lat"), crs = 4326) |> st_transform(CRS_M), act)) > 0

# Estimate the single-unit component and describe alternate approval paths
# among Chicago projects on land initially zoned RS, within the same footprint.
projects <- read_csv(file.path(OUT, "chicago_projects_2021_2025.csv"), show_col_types = FALSE) |>
  filter(str_starts(zone_2016, "RS")) |> rename(lon = longitude, lat = latitude) |>
  filter(near(pick(lon, lat))) |>
  mutate(band = band_of(limits$lot_sf_per_home[match(density_code(zone_2016), limits$code)]))
mix <- projects |> filter(pathway == "by_right") |>
  summarise(single_share = sum(units == 1) / sum(units), .by = band)
paths <- projects |> summarise(projects = n(), homes = sum(units), .by = pathway)
write_csv(paths, file.path(OUT, "cook_chicago_pathways.csv"))
cook <- groups[["Suburban Cook"]] |> left_join(pl, by = "block") |> left_join(mix, by = "band") |>
  mutate(single = now * single_share)
stopifnot(!anyNA(cook$place_key), !anyNA(cook$single), !anyDuplicated(cook[c("block","band")]), !any(cook$place_key=="14000"))
write_csv(mix, file.path(OUT, "cook_single_share.csv"))


# The six-town overlay supplies the matched Evanston scenarios.
stopifnot(file.exists(file.path(OUT, "cook_zoning_scenarios.csv")))
cb <- st_read("/vsizip/data/raw/tiger/tl_2020_17_tabblock20.zip", quiet = TRUE) |>
  filter(COUNTYFP20 == "031") |> transmute(block = GEOID20) |> st_transform(CRS_M)
# Use 2020 polygons to avoid relying on the vintage of assessor block IDs.
sites <- read_csv(file.path(raw_dir, "sites.csv"), col_types = cols(pin = "c", census_block_geoid = "c")) |>
  filter(new_house, is.finite(lon), is.finite(lat))
permit_pins <- read_csv(file.path(raw_dir, "new_building_pins.csv"), col_types = cols(pin = "c", .default = col_skip()))
points <- st_as_sf(sites, coords = c("lon","lat"), crs = 4326) |> st_transform(CRS_M)
idx <- st_intersects(points, cb)
sites <- sites |> mutate(block = cb$block[map_int(idx, function(i) if(length(i)==1) i else NA_integer_)],
                          transit = lengths(st_intersects(points, act)) > 0,
                          eligible = transit & block %in% cook$block,
                          permit = pin %in% permit_pins$pin) |> left_join(pl, by = "block")
counts <- sites |> filter(!is.na(place_key), place_key != "14000") |>
  summarise(houses = n(), matched = sum(permit),
            eligible_matched = sum(permit & eligible), eligible = sum(eligible), .by = place_key)
pred <- cook |> filter(place_key != "14000") |>
  summarise(baseline = sum(now), single = sum(single), moderate = extra_net(pick(now, band), ok[1]),
            strong = extra_net(pick(now, band), ok[2]), .by = place_key)
towns <- full_join(counts, pred, by = "place_key") |> full_join(bps, by = "place_key") |>
  mutate(across(c(houses, eligible, matched, eligible_matched, baseline, single, moderate, strong), ~ replace_na(.x, 0)),
         scaled = one * eligible / na_if(houses, 0),
         scaled_matched = one * eligible_matched / na_if(matched, 0)) |> arrange(desc(single))
write_csv(towns, file.path(OUT, "cook_municipal_validation.csv"))
stopifnot(all(towns$eligible_matched <= pmin(towns$matched, towns$eligible)),
          all(towns$eligible <= towns$houses), !anyDuplicated(towns$place_key))
source("prototypes/tod_il/cook_report.R", local = TRUE)
