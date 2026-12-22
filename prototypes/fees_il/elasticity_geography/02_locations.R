# 02_locations.R -- OPTIONAL research step. Maps where today's baseline permits are placed (2020 tracts) back to the
#   2000 tracts of the Baum-Snow & Han calibration, for the tract elasticity model.
# Run from the repository root after parking_il/run_parking.R, tod_il/build_chicago_projects.R and fees_il/build_apartment_sites.R:
#   Rscript prototypes/fees_il/elasticity_geography/02_locations.R
# INPUTS  data/cache/fees_il/apartment_sites.csv (E, Chicago project locations O; elsewhere imputed), parking_il/output/il_tract_parking.csv (E),
#         tod_il/output/chicago_projects_2021_2025.csv (O), TIGER 2024 tracts (O), Census 2020<->2010 tract relationship (O, land area),
#         Census 2000<->2010 tract relationship file for Illinois (O, housing units; downloaded on first run to data/raw/tiger/il17trf.txt).
# OUTPUT  data/cache/fees_il/elasticity_geography/location_weights.csv (local only): county, type, source, tract (2000), share of the
#         county x type baseline, and `index` (local value relative to the county mean; used only by the value extension).
#         output/location_coverage.csv (public summary).
# METHOD  Current location -> 2010 tracts by land area (the only weights in the 2020<->2010 file) -> 2000 tracts by 2000 housing units
#         (the 2000<->2010 file). A permit that cannot be traced to a 2000 tract in its own county stays "unmatched" and gets the county rate.
suppressPackageStartupMessages(library(tidyverse))
root <- "prototypes/fees_il/elasticity_geography"; cache <- "data/cache/fees_il/elasticity_geography"
dir.create(cache, recursive = TRUE, showWarnings = FALSE)

# ---- 1. Current permit locations ----
placed <- read_csv("prototypes/parking_il/output/il_tract_parking.csv", col_types = cols_only(part = "c", geoid = "c", type = "c", in_chicago = "l", units_here = "d")) |>
  filter(part == "outside") |> mutate(county = substr(geoid, 1, 5))
tiger <- tempfile(); unzip("data/raw/tiger/tl_2024_17_tract.zip", exdir = tiger)
tr <- sf::st_read(file.path(tiger, "tl_2024_17_tract.shp"), quiet = TRUE) |> select(geoid = GEOID)
chicago_projects <- read_csv("prototypes/tod_il/output/chicago_projects_2021_2025.csv", show_col_types = FALSE) |> filter(!is.na(latitude)) |>
  sf::st_as_sf(coords = c("longitude", "latitude"), crs = 4326) |> sf::st_transform(sf::st_crs(tr)) |>
  sf::st_join(tr, join = sf::st_nearest_feature) |> sf::st_drop_geometry() |>
  mutate(type = if_else(units == 1, "single", "multi")) |> summarise(project_units = sum(units), .by = c(geoid, type))
# Observed: Chicago's own geocoded projects, scaled to the model's Chicago total. Imputed: municipal totals spread by recent growth.
chicago_total <- placed |> filter(in_chicago) |> mutate(type = if_else(type == "one", "single", "multi")) |> summarise(total = sum(units_here), .by = type)
observed <- chicago_projects |> left_join(chicago_total, by = "type") |>
  mutate(units = total * project_units / sum(project_units), .by = type) |> mutate(county = substr(geoid, 1, 5), source = "observed") |>
  select(county, type, source, geoid, units)
imputed <- placed |> filter(!in_chicago) |> mutate(type = if_else(type == "one", "single", "multi")) |>
  summarise(units = sum(units_here), .by = c(county, type, geoid)) |> mutate(source = "imputed") |> select(county, type, source, geoid, units)
current <- bind_rows(observed, imputed) |> filter(units > 0)
sites <- read_csv("data/cache/fees_il/apartment_sites.csv", col_types = "cd")
stopifnot(abs(sum(current$units[current$type == "multi"]) - sum(sites$units)) < 1e-6)   # same apartment placement as the production model

# ---- 2. Value index (extension only): tract value relative to the permit-weighted county mean ----
a <- yaml::read_yaml("prototypes/fees_il/assumptions.yml")
pro <- yaml::read_yaml("prototypes/fee_proforma/assumptions.yml"); rent <- yaml::read_yaml("prototypes/tod_il/assumptions.yml")$rental
houses <- read_csv("prototypes/cost_gap_il/output/il_tract_cost_gap.csv", col_types = cols_only(GEO_ID = "c", R = "d", mppc_std = "d")) |> transmute(geoid = GEO_ID, type = "single", value = R * mppc_std)
rentals <- read_csv("prototypes/tod_il/output/il_tract_tod_screen.csv", col_types = cols_only(geoid = "c", est_new_rent = "d", eff_tax_rate = "d")) |>
  transmute(geoid, type = "multi", value = est_new_rent * 12 * (1 - rent$vacancy) * (1 - rent$non_tax_opex_share) / (a$cap_rate + eff_tax_rate))
values <- bind_rows(houses, rentals) |> filter(is.finite(value), value > 0)
current <- current |> left_join(values, by = c("geoid", "type")) |>
  mutate(index = value / weighted.mean(value[!is.na(value)], units[!is.na(value)]), index = coalesce(index, 1), .by = c(county, type))

# ---- 3. Crosswalk 2020 -> 2010 -> 2000 ----
x2010 <- read_delim("data/raw/tiger/tab20_tract20_tract10_natl.txt", delim = "|", col_types = cols(.default = "c"), show_col_types = FALSE) |>
  filter(startsWith(GEOID_TRACT_20, "17"), startsWith(GEOID_TRACT_10, "17")) |>
  transmute(t20 = GEOID_TRACT_20, t10 = GEOID_TRACT_10, land = as.numeric(AREALAND_PART), water = as.numeric(AREAWATER_PART)) |>
  mutate(w = if (sum(land) > 0) land / sum(land) else if (sum(water) > 0) water / sum(water) else NA_real_, .by = t20) |> filter(is.finite(w), w > 0)
trf <- "data/raw/tiger/il17trf.txt"
if (!file.exists(trf)) download.file("https://www2.census.gov/geo/docs/maps-data/data/rel/trf_txt/il17trf.txt", trf, mode = "wb")
x2000 <- read_csv(trf, col_names = FALSE, col_types = cols(.default = "c"), show_col_types = FALSE) |>
  transmute(t00 = X4, t10 = X13, hu = as.numeric(X28), land = as.numeric(X19)) |>
  mutate(w = if (sum(hu) > 0) hu / sum(hu) else if (sum(land) > 0) land / sum(land) else NA_real_, .by = t10) |> filter(is.finite(w), w > 0)
stopifnot(nrow(x2010) > 3000, nrow(x2000) > 3000)
pairs <- inner_join(x2010, x2000, by = "t10", suffix = c("_20", "_00"), relationship = "many-to-many") |>
  summarise(w = sum(w_20 * w_00), .by = c(t20, t00)) |> rename(geoid = t20, tract = t00)
located <- current |> inner_join(pairs, by = "geoid", relationship = "many-to-many") |>
  mutate(units = units * w, county_of_tract = substr(tract, 1, 5)) |> filter(county_of_tract == county)
weights <- located |> summarise(units_located = sum(units), index = weighted.mean(index, units), .by = c(county, type, source, tract)) |>
  left_join(summarise(current, total = sum(units), .by = c(county, type)), by = c("county", "type")) |>
  mutate(share = units_located / total) |> select(county, type, source, tract, share, index) |> arrange(county, type, source, tract)
stopifnot(all(weights$share > 0), all(summarise(weights, s = sum(share), .by = c(county, type))$s <= 1 + 1e-9))
write_csv(weights, file.path(cache, "location_weights.csv"))
coverage <- current |> summarise(units = sum(units), .by = c(type, source)) |>
  left_join(summarise(located, traced = sum(units), .by = c(type, source)), by = c("type", "source")) |>
  mutate(traced = coalesce(traced, 0), traced_share = traced / units, unmatched_share = 1 - traced_share)
write_csv(coverage, file.path(root, "output", "location_coverage.csv"))
print(coverage)
