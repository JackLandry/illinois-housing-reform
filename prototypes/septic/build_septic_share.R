# STATUS: EXPLORATORY side test for the California ADU model (prototypes/adu_uptake_ca). Not in scripts/rebuild.sh; nothing in the
# Illinois parking model reads it. Its only consumer is test_septic_in_ca_model.R. Rationale: homes on septic may be less able to add an ADU.
# Observed: NHGIS 1990 counts (a survey/census tabulation). Estimated: areal interpolation to 2020 tracts (counts are split in proportion to
# overlapping area, which assumes housing is spread evenly inside a 1990 tract; this is the main weakness).
# Worked example: a 1990 tract with 100 septic of 400 homes, 30% of its area inside a 2020 tract, contributes 30 septic of 120 homes.
# Build a 2020-tract septic share from NHGIS 1990 STF3 table NH24 (Sewage Disposal, housing units).
# 1990 tract counts are allocated to 2020 tracts by area overlap (areal interpolation), then
# septic_share = septic / (public sewer + septic + other), for CA and IL.
# Inputs : data/raw/nhgis_1990_sewage/ex/{nhgis0028_csv,shp}  (NHGIS extract 28; not redistributable)
#          data/raw/tiger/cb_2024_us_tract_500k.zip           (2020-vintage tracts)
# Output : data/cache/tract_septic_1990.csv
suppressPackageStartupMessages({library(tidyverse); library(sf)})
sf_use_s2(FALSE)
root <- "data/raw/nhgis_1990_sewage/ex"

tab <- read_csv(list.files(file.path(root, "nhgis0028_csv"), "tract\\.csv$", full.names = TRUE),
                show_col_types = FALSE) |>
  transmute(GISJOIN, sewer = EX6001, septic = EX6002, other = EX6003)

t90 <- st_read(file.path(root, "shp/US_tract_1990_conflated.shp"), quiet = TRUE) |>
  inner_join(tab, by = "GISJOIN") |>
  st_transform(5070) |> st_make_valid()

tmp <- tempfile(); dir.create(tmp)
unzip("data/raw/tiger/cb_2024_us_tract_500k.zip", exdir = tmp)
t20 <- st_read(list.files(tmp, "\\.shp$", full.names = TRUE), quiet = TRUE) |>
  filter(STATEFP %in% c("06", "17")) |>
  select(GEOID) |> st_transform(5070) |> st_make_valid()

t90 <- t90 |> mutate(a90 = as.numeric(st_area(geometry)))
ix <- st_intersection(t90 |> select(GISJOIN, a90, sewer, septic, other), t20) |>
  mutate(w = as.numeric(st_area(geometry)) / a90) |>
  st_drop_geometry()

out <- ix |>
  mutate(sewer = sewer * w, septic = septic * w, other = other * w) |>
  group_by(tract = GEOID) |>
  summarise(across(c(sewer, septic, other), sum), .groups = "drop") |>
  mutate(hu_1990 = sewer + septic + other,
         septic_share_1990 = if_else(hu_1990 > 0, septic / hu_1990, NA_real_))

write_csv(out, "data/cache/tract_septic_1990.csv")
out |> mutate(state = str_sub(tract, 1, 2)) |> group_by(state) |>
  summarise(tracts = n(), no_1990_hu = sum(hu_1990 < 1),
            septic_hu_share = sum(septic) / sum(hu_1990),
            tracts_over_10pct = sum(septic_share_1990 > .1, na.rm = TRUE)) |> print()
