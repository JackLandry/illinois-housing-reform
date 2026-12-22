# STATUS: EXPLORATORY. Not run by scripts/rebuild.sh and nothing in the central model reads its outputs.
# Supports docs/parking_model_explained.md (placement step). Inputs: output of build_places.R / build_new_homes.R / calibrate_curve.R (E), il_bg_act_coverage.csv (E). Outputs: output/placement_check_chicago.csv, placement_check_elsewhere.csv.
# Inputs are labelled O = observed, E = estimated by an earlier script, A = assumed.
# Which evidence best locates new homes inside a municipality? Two checks against homes actually permitted in 2021-2025:
#   1. Chicago: project locations, by tract. 2. Everywhere else: municipal totals, predicted from their county's total.
# Score = share of homes put in the right tract (or municipality). It also compares the two things the parking model uses:
# the share of homes outside the state-law area and the share of commuters there who do not drive.
# Run from the repo root, after build_places.R, build_new_homes.R and calibrate_curve.R: Rscript prototypes/parking_il/test_placement.R
suppressPackageStartupMessages({library(tidyverse); library(sf)})
source("prototypes/parking_il/parking_lib.R")
OUT <- "prototypes/parking_il/output"
g <- read_csv(file.path(OUT, "block_group_place_homes.csv"), col_types = cols(bg = "c", geoid = "c", county = "c", place_key = "c"))
size <- read_csv(file.path(OUT, "tract_homes_by_size.csv"), col_types = cols(geoid = "c"))
cover <- read_csv("prototypes/parking_demand/output/il_bg_act_coverage.csv", col_types = cols(GEOID = "c")) |> select(bg = GEOID, inside = strict_with_bus_hubs)
drive <- read_csv(file.path(OUT, "il_tract_noncar_commute.csv"), col_types = cols(geoid = "c")) |> select(geoid, noncar_pct)
d <- g |> left_join(cover, by = "bg") |> left_join(drive, by = "geoid") |> mutate(inside = coalesce(inside, 0)) |> placement_evidence(size)
methods <- unique(d$method); types <- c("one", "small", "large")

# ---- 1. Chicago ----
bgs <- st_read("/vsizip/data/raw/tiger/cb_2020_17_bg_500k.zip", quiet = TRUE) |> select(bg = GEOID)
real <- read_csv("prototypes/tod_il/output/chicago_projects_2021_2025.csv", show_col_types = FALSE) |>
  st_as_sf(coords = c("longitude", "latitude"), crs = 4326) |> st_transform(st_crs(bgs)) |> st_join(bgs, join = st_nearest_feature) |> st_drop_geometry() |>
  mutate(type = case_when(units == 1 ~ "one", units < 5 ~ "small", .default = "large"), geoid = str_sub(bg, 1, 11))
real_bg <- real |> left_join(cover, by = "bg") |> left_join(drive, by = "geoid") |>
  summarise(homes = sum(units), projects = n(), outside_law = weighted.mean(1 - coalesce(inside, 0), units), noncar = weighted.mean(noncar_pct, units, na.rm = TRUE), .by = type)
chicago <- d |> filter(place_key == "14000") |> mutate(p = weight / sum(weight), .by = c(method, type))
score <- function(p, q) sum(pmin(p, q))
right <- chicago |> summarise(p = sum(p), .by = c(method, type, geoid)) |>
  full_join(real |> summarise(q = sum(units), .by = c(type, geoid)) |> mutate(q = q / sum(q), .by = type) |> crossing(method = methods), by = c("method", "type", "geoid")) |>
  mutate(across(c(p, q), \(x) coalesce(x, 0))) |> summarise(right_tract = score(p, q), .by = c(method, type))
chi <- chicago |> summarise(outside_law = sum(p * (1 - inside)), noncar = sum(p * noncar_pct, na.rm = TRUE), .by = c(method, type)) |>
  left_join(right, by = c("method", "type")) |> bind_rows(transmute(real_bg, method = "ACTUAL", type, outside_law, noncar, right_tract = 1)) |> arrange(type, method)
write_csv(chi, file.path(OUT, "placement_check_chicago.csv"))

# ---- 2. Elsewhere: spread each county's total over its municipalities, compare with what each permitted ----
permits <- read_csv(file.path(OUT, "permits_by_place.csv"), col_types = cols(place_key = "c", county = "c")) |> filter(place_key != "14000")
home <- permits |> summarise(county = first(county), .by = place_key)                     # a city in two counties reports in one
elsewhere <- g |> filter(place_key != "14000") |> placement_evidence(size, "county") |> summarise(weight = sum(weight), .by = c(method, type, place_key)) |> inner_join(home, by = "place_key") |>
  left_join(permits |> pivot_longer(all_of(types), names_to = "type", values_to = "actual") |> summarise(actual = sum(actual), .by = c(place_key, type)), by = c("place_key", "type")) |>
  mutate(total = sum(actual), guess = if (sum(weight) > 0) total * weight / sum(weight) else 0, .by = c(method, type, county)) |>
  summarise(right_place = sum(pmin(guess, actual)) / sum(actual), .by = c(method, type)) |> arrange(type, method)
write_csv(elsewhere, file.path(OUT, "placement_check_elsewhere.csv"))
print(as.data.frame(real_bg)); print(as.data.frame(chi)); print(as.data.frame(elsewhere))
