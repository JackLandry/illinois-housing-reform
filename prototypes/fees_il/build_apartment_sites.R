# build_apartment_sites.R -- STEP 3 of stage_fees. Supports docs/fee_cut_elasticity_and_implementation.md and README.md.
# Inputs: parking_il/output/il_tract_parking.csv (E), tod_il/output/chicago_projects_2021_2025.csv (O/E), TIGER tracts (O).
# Output: data/cache/fees_il/apartment_sites.csv (geoid, units; E = estimated placement of permitted 2+ unit homes).
# Run: Rscript prototypes/fees_il/build_apartment_sites.R
# Where new buildings with 2+ homes get permitted, by census tract. These are the weights for apartment values and costs:
# rents differ a lot by neighborhood, and new apartments do not go up where today's renters live in the same proportions.
# Outside Chicago: each town's own 2021-2025 permits, placed among its tracts by the parking model (recent address growth).
# Chicago: the tracts of its permitted projects with 2+ units.
# Run from the repository root after parking_il/run_parking.R and tod_il/build_chicago_projects.R. Writes to data/cache.
suppressPackageStartupMessages(library(tidyverse))
cache <- "data/cache/fees_il"; dir.create(cache, recursive = TRUE, showWarnings = FALSE)

placed <- read_csv("prototypes/parking_il/output/il_tract_parking.csv", col_types = cols_only(part = "c", geoid = "c", type = "c", in_chicago = "l", units_here = "d")) |>
  filter(part == "outside", type != "one")   # "outside" holds every home once

tiger <- tempfile(); unzip("data/raw/tiger/tl_2024_17_tract.zip", exdir = tiger)
tracts <- sf::st_read(file.path(tiger, "tl_2024_17_tract.shp"), quiet = TRUE) |> select(geoid = GEOID)
projects <- read_csv("prototypes/tod_il/output/chicago_projects_2021_2025.csv", show_col_types = FALSE) |>
  filter(units >= 2, !is.na(latitude)) |>
  sf::st_as_sf(coords = c("longitude", "latitude"), crs = 4326) |> sf::st_transform(sf::st_crs(tracts)) |>
  sf::st_join(tracts, join = sf::st_nearest_feature) |> sf::st_drop_geometry() |>
  summarise(project_units = sum(units), .by = geoid)

chicago <- projects |> mutate(units = sum(placed$units_here[placed$in_chicago]) * project_units / sum(project_units)) |> select(geoid, units)
sites <- bind_rows(filter(placed, !in_chicago) |> select(geoid, units = units_here), chicago) |>
  summarise(units = sum(units), .by = geoid) |> filter(units > 0) |> arrange(geoid)
stopifnot(near(sum(sites$units), sum(placed$units_here)), !anyNA(sites$geoid))
write_csv(sites, file.path(cache, "apartment_sites.csv"))
cat("Apartment sites:", nrow(sites), "tracts,", round(sum(sites$units)), "permitted 2+ unit homes\n")
