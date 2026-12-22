# =====================================================================================================
# extract_cook_tract_tax.R -- derive Cook County tract effective property tax rates from PTAXSIM
# =====================================================================================================
# PURPOSE: gives the feasibility screen a local tax-rate estimate per Cook tract (see build_tod_screen.R and analyze_ptaxsim.R).
# METHOD: effective rate = ASSUMED 10% assessment level x state equalizer (eq_factor_final) x tax-code rate / 100, taken for each
#   Class 2/3 (residential / multifamily) parcel; the median across parcels in a tract is reported. The 0.10 level is the usual Cook
#   residential level; source not documented in this file.
# INPUT (OBSERVED): data/raw/cook_assessor/ptaxsim.db (PTAXSIM, 2025); TIGER 2020 block groups.
# OUTPUT: prototypes/tod_il/data/cook_ptaxsim_tract_tax_2025.csv (tract, n_pins, ptax_eff_tax_2025).
# PIPELINE: NOT in scripts/rebuild.sh (the CSV is committed). RUN from repo root: Rscript prototypes/tod_il/extract_cook_tract_tax.R
# =====================================================================================================
# Extract exact 2025 Cook County Class 2/3 non-homestead effective property tax rates by 2020 tract
# from ptaxsim.db -> prototypes/tod_il/data/cook_ptaxsim_tract_tax_2025.csv.
#
# Run from repo root: Rscript prototypes/tod_il/extract_cook_tract_tax.R

suppressPackageStartupMessages({
  library(DBI)
  library(RSQLite)
  library(sf)
  library(dplyr)
  library(readr)
  library(stringr)
})

dir.create("prototypes/tod_il/data", showWarnings = FALSE, recursive = TRUE)
con <- dbConnect(SQLite(), "data/raw/cook_assessor/ptaxsim.db")

eq <- dbGetQuery(con, "SELECT eq_factor_final FROM eq_factor WHERE year = 2025")$eq_factor_final[1]
tc <- dbGetQuery(con, "SELECT DISTINCT tax_code_num, tax_code_rate FROM tax_code WHERE year = 2025") |>
  mutate(eff_tax_2025 = 0.10 * eq * (tax_code_rate / 100))

pins <- dbGetQuery(con, "
  SELECT SUBSTR(pin, 1, 10) AS pin10, tax_code_num
  FROM pin
  WHERE year = 2025 AND (SUBSTR(class, 1, 1) IN ('2', '3'))
") |>
  distinct(pin10, .keep_all = TRUE) |>
  inner_join(tc |> select(tax_code_num, eff_tax_2025), by = "tax_code_num")

geo <- dbGetQuery(con, "
  SELECT pin10, longitude, latitude
  FROM pin_geometry
  WHERE year = (SELECT MAX(year) FROM pin_geometry)
    AND longitude IS NOT NULL AND latitude IS NOT NULL
") |>
  distinct(pin10, .keep_all = TRUE)

dbDisconnect(con)

cook_tracts <- st_read("/vsizip/data/raw/tiger/cb_2020_17_bg_500k.zip", quiet = TRUE) |>
  filter(COUNTYFP == "031") |>
  mutate(geoid = substr(GEOID, 1, 11)) |>
  group_by(geoid) |>
  summarise(geometry = st_union(geometry), .groups = "drop") |>
  st_transform(4326)

pts <- pins |>
  inner_join(geo, by = "pin10") |>
  st_as_sf(coords = c("longitude", "latitude"), crs = 4326)

tract_tax <- st_join(pts, cook_tracts, join = st_within, left = FALSE) |>
  st_drop_geometry() |>
  summarise(
    n_pins = n(),
    ptax_eff_tax_2025 = median(eff_tax_2025, na.rm = TRUE),
    .by = geoid
  ) |>
  arrange(geoid)

write_csv(tract_tax, "prototypes/tod_il/data/cook_ptaxsim_tract_tax_2025.csv")
cat("Wrote", nrow(tract_tax), "Cook tracts to prototypes/tod_il/data/cook_ptaxsim_tract_tax_2025.csv\n")
cat("Median Cook Class 2/3 eff tax rate:", round(100 * median(tract_tax$ptax_eff_tax_2025), 2), "%\n")
