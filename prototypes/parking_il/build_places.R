# =====================================================================================================================
# build_places.R  --  homes permitted in each Illinois municipality, by building size, 2021-2025
# =====================================================================================================================
# PURPOSE (plain English)
#   The parking model needs to know how many new homes each city or town permitted, split into houses (1 unit),
#   small buildings (2-4 units) and apartment buildings (5+ units). Those five years of permits stand in for the
#   next five years (assumption `building_years` in assumptions.yml). This script counts them from the Census
#   Bureau's Building Permits Survey (BPS).
#
# INPUTS
#   data/raw/bps/master_data_set/BPS_Compiled_File_*.zip   OBSERVED. Census BPS compiled file, annual place records.
#                                                          Includes Census's own estimates for places that did not report.
#   prototypes/parking_il/assumptions.yml (building_years) ASSUMED: which years stand in for the future (2021-2025).
#
# OUTPUTS
#   prototypes/parking_il/output/permits_by_place.csv   one row per place_key: permits `one`, `small` (2-4), `large` (5+).
#                                                       Read by run_parking.R and test_placement*.R.
#   data/cache/il_bps_places_2021_2025.csv              one row per permit office outside Chicago with 5+ unit and total
#                                                       permits and population. Read by summarize_municipal_minimums.R,
#                                                       fees_il/build_lihtc.R and new_construction_values_il/costs.R.
#
# WHERE IT RUNS   scripts/rebuild.sh -> stage_parking (first script). Supports docs/parking_model_explained.md (step 1).
# HOW TO RUN      From the repo root: Rscript prototypes/parking_il/build_places.R
#                 (needs the BPS file: python scripts/download_data.py bps; reads a 3.6 GB file inside a zip, a few minutes)
#
# KEY TERM  place_key = the 5-digit Census place code for incorporated places; "county" + the 5-digit county FIPS for
#           everything outside them (unincorporated areas, townships and census-designated places have no permit
#           office of their own, so their permits are pooled by county).
# =====================================================================================================================
suppressPackageStartupMessages(library(tidyverse))
OUT <- "prototypes/parking_il/output"
dir.create(OUT, recursive = TRUE, showWarnings = FALSE)  # not in git; absent on a clean checkout
years <- yaml::read_yaml("prototypes/parking_il/assumptions.yml")$building_years

# ---- 1. Read Illinois place-level annual permit records ----
# Census Building Permits Survey, compiled file, annual place records (include the Census Bureau's estimates for missing reports).
# Census renames the file at each update (BPS_Compiled_File_YYYYMM.zip), so read the newest one downloaded.
# The zip is streamed through `unzip -p` and awk keeps only the header and "Illinois" lines, so R never loads the full 3.6 GB.
bps_zip <- tail(sort(Sys.glob("data/raw/bps/master_data_set/BPS_Compiled_File_*.zip")), 1)
if (!length(bps_zip)) stop("No compiled BPS file; run: python scripts/download_data.py bps", call. = FALSE)
message("Compiled BPS file: ", basename(bps_zip))
records <- read_csv(pipe(paste0("unzip -p ", shQuote(bps_zip), " | LC_ALL=C awk 'NR==1 || /Illinois/'")),
                    col_types = cols(.default = "c"), progress = FALSE) |>
  filter(STATE_NAME == "Illinois", LOCATION_TYPE == "Place", PERIOD == "Annual", YEAR %in% years)
# ---- 2. Permits by place and building size (the model's three building types) ----
# FIPS place codes 99990 and 00000 mean "not in any incorporated place", so those rows become "county<FIPS>".
# Units are summed over the five years. Example: a town with 30, 10 and 20 units in 5+ buildings in three years
# and nothing else gets large = 60.
permits <- records |>
  mutate(county = paste0("17", COUNTY_CODE), place_key = if_else(FIPS_PLACE_CODE %in% c("99990", "00000"), paste0("county", county), FIPS_PLACE_CODE),
         across(starts_with("UNITS_"), as.numeric)) |>
  summarise(place = first(PLACE_NAME), one = sum(UNITS_1_UNIT), small = sum(UNITS_2_UNITS + UNITS_3_4_UNITS), large = sum(UNITS_5_UNITS), .by = c(place_key, county))

write_csv(permits, file.path(OUT, "permits_by_place.csv"))

# ---- 3. Place table with 5+ unit totals and population (a sampling frame for other scripts) ----
# Place table read by the fee model (fees_il/build_lihtc.R), the cost check
# (new_construction_values_il/costs.R) and the parking-minimum sampling frame
# (summarize_municipal_minimums.R): one row per permit office outside Chicago,
# with 2021-2025 totals. Population is the largest yearly figure Census reports.
# Chicago and the county "Unincorporated Area" rows are left out.
stopifnot(identical(as.integer(years), 2021:2025))  # the file name states the years
dir.create("data/cache", recursive = TRUE, showWarnings = FALSE)
places <- records |>
  filter(PLACE_NAME != "Chicago", !str_detect(PLACE_NAME, "Unincorporated Area$")) |>
  mutate(across(c(UNITS_5_UNITS, TOTAL_UNITS, POP), as.numeric), county = COUNTY_NAME) |>
  summarise(pop = max(POP), units_5plus_21_25 = sum(UNITS_5_UNITS), units_total_21_25 = sum(TOTAL_UNITS),
            n_years = n_distinct(YEAR), .by = c(FIPS_PLACE_CODE, PLACE_NAME, county)) |>
  relocate(county, .before = n_years)
write_csv(places, "data/cache/il_bps_places_2021_2025.csv")
print(summarise(permits, across(c(one, small, large), sum)))
