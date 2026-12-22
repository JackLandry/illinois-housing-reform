# =====================================================================================================================
# calibrate_voluntary.R  --  how much parking did Chicago builders supply near rail when the city let them choose?
# =====================================================================================================================
# PURPOSE (plain English)
#   When a minimum disappears, builders still build some parking for tenants who own cars. Chicago has real projects
#   near rail, built under relaxed rules, where we can see how many spaces per unit builders chose. This script turns
#   that into a ratio k = spaces per unit / renter vehicles per household in the project's tract, by policy period.
#   Example (from voluntary_calibration.csv): the 40 projects of Jul 2022-Jul 2025 average 0.58 spaces per unit in tracts
#   where renters own 0.67 vehicles per household -> k = 0.58 / 0.67 = 0.86 (about 6 spaces per 7 renter vehicles).
#   run_parking.R uses k (via car_share() in parking_lib.R) ONLY (a) for Chicago buildings of 2+ homes inside the
#   state-law area in the existing-law line, and (b) as a test statewide. It is not the central statewide curve.
#
# INPUTS
#   prototypes/parking_demand/chicago_rail_permits/data/projects_2019_2026.csv  OBSERVED: Chicago permitted projects near
#                              rail with parking counts. Only path == "No change" (kept their zoning) rows with a
#                              known ratio are used; assessor-based counts and condos are dropped (see note below).
#   prototypes/parking_demand/output/il_tract_vehicles_tenure_structure.csv   OBSERVED (ACS estimate): renter vehicles per household.
#   prototypes/parking_demand/output/il_tract_vehicles_per_adult.csv          OBSERVED (ACS estimate): vehicles per adult.
#   data/raw/tiger/tl_2024_17_tract.zip                                       tract boundaries, to place each project.
#
# OUTPUTS (prototypes/parking_il/output/)
#   voluntary_calibration.csv  per policy period: projects, mean spaces per unit, mean renter vehicles per household,
#                              mean and max cars per adult, and k.
#   cars_per_adult_line.csv    straight-line fit of spaces per unit on cars per adult, central period (a check, not used in results).
#
# WHERE IT RUNS   scripts/rebuild.sh -> stage_parking (third). Supports docs/chicago_transit_parking_rebuild.md and
#                 docs/parking_model_explained.md. The central/low period names are set in assumptions.yml (`voluntary`).
# HOW TO RUN      Rscript prototypes/parking_il/calibrate_voluntary.R   (from the repo root)
#
# Cook assessor records must not feed Illinois predictions, so the one assessor count is dropped and assessor condo flags are ignored.
# =====================================================================================================================
suppressPackageStartupMessages({library(tidyverse); library(sf)})
OUT <- "prototypes/parking_il/output"; dir.create(OUT, showWarnings = FALSE)
# ---- 1. Attach tract vehicle ownership to each Chicago project (point-in-polygon on tract boundaries) ----
tracts <- st_read("/vsizip/data/raw/tiger/tl_2024_17_tract.zip", quiet = TRUE) |> select(geoid = GEOID)
veh <- read_csv("prototypes/parking_demand/output/il_tract_vehicles_tenure_structure.csv", col_types = cols(geoid = "c")) |>
  select(geoid, renter_veh_per_hh) |>
  left_join(read_csv("prototypes/parking_demand/output/il_tract_vehicles_per_adult.csv", col_types = cols(geoid = "c")) |> select(geoid, veh_per_adult), by = "geoid")
projects <- read_csv("prototypes/parking_demand/chicago_rail_permits/data/projects_2019_2026.csv", col_types = cols(permit = "c")) |>
  filter(path == "No change", !is.na(ratio), basis != "assessor", tenure != "Condo") |>
  st_as_sf(coords = c("longitude", "latitude"), crs = 4326) |> st_transform(st_crs(tracts)) |> st_join(tracts) |> st_drop_geometry() |>
  left_join(veh, by = "geoid") |> filter(!is.na(renter_veh_per_hh), !is.na(veh_per_adult))
# ---- 2. k by policy period: spaces per unit relative to renter vehicles ----
# `period` is a column of the project file naming the Chicago rule era (e.g. before Jul 2022; Jul 2022-Jul 2025; after Jul 2025).
# k can exceed 1 (builders supplied more than one space per renter vehicle) before the 2022 cut.
projects |> summarise(projects = n(), spaces_per_unit = mean(ratio), renter_veh_per_hh = mean(renter_veh_per_hh),
  max_veh_per_adult = max(veh_per_adult), veh_per_adult = mean(veh_per_adult), .by = period) |>
  mutate(k = spaces_per_unit / renter_veh_per_hh) |> write_csv(file.path(OUT, "voluntary_calibration.csv"))
print(read_csv(file.path(OUT, "voluntary_calibration.csv"), show_col_types = FALSE))

# ---- 3. Check: does cars per adult predict parking within Chicago? ----
# Straight line for the central period. Nothing downstream reads cars_per_adult_line.csv (the original comment said it was a check
# in run_parking.R, but run_parking.R does not read it); it is a diagnostic only.
m <- lm(ratio ~ veh_per_adult, filter(projects, period == "Jul 2022-Jul 2025")); ci <- confint(m)["veh_per_adult", ]
line <- tibble(projects = nobs(m), intercept = coef(m)[[1]], slope = coef(m)[[2]], slope_lo = ci[[1]], slope_hi = ci[[2]])
write_csv(line, file.path(OUT, "cars_per_adult_line.csv")); print(line)
