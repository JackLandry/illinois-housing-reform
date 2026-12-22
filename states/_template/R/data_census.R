# Readers for national public Census files already downloaded by scripts/download_data.py (data/raw is not committed).
source_dir <- function() "data/raw"

# Reads one ACS 5-year table-based table for one geography level of one state, streaming from the national zip.
# prefix: "1400000US" tracts, "1600000US" places, "0500000US" counties.
read_acs5 <- function(table, fips, prefix, cache, root = ".", year = 2024) {
  f <- file.path(cache, sprintf("acs5_%d_%s_%s.rds", year, table, prefix))
  if (file.exists(f)) return(readRDS(f))
  zip <- file.path(root, "data/raw/acs/acs5_2024_table_based/5YRData.zip")
  member <- sprintf("data/prt01/prod/sumfile_new/output/%d/5YRData/acsdt5y%d-%s.dat", year, year, tolower(table))
  cmd <- sprintf("unzip -p '%s' %s | awk 'NR==1 || index($0, \"%s%s\")==1'", zip, member, prefix, fips)
  d <- data.table::fread(cmd = cmd, sep = "|", colClasses = list(character = "GEO_ID")) |> as_tibble()
  d <- d |> mutate(across(-GEO_ID, \(x) if_else(x < 0, NA_real_, as.numeric(x))))
  saveRDS(d, f)
  d
}

# Tract covariates used by the ADU model. Definitions copy prototypes/adu_uptake_ca/build_tract_panel.py::covariates.
acs_tract_covariates <- function(fips, cache, root = ".", prefix = "1400000US") {
  g <- \(t) read_acs5(t, fips, prefix, cache, root)
  tb <- list(g("b25024"), g("b25077"), g("b25064"), g("b25035"), g("b25003"), g("b25044"), g("b15003"), g("b01003")) |>
    reduce(full_join, by = "GEO_ID")
  tb |> transmute(
    GEO_ID = str_remove(GEO_ID, "^1400000US"),
    sf_homes = B25024_E002 + B25024_E003,
    share_sf_detached = B25024_E002 / B25024_E001,
    median_value = B25077_E001, median_rent = B25064_E001, median_yr_built = B25035_E001,
    owner_share = B25003_E002 / B25003_E001,
    share_no_vehicle = (B25044_E003 + B25044_E010) / B25044_E001,
    share_ba_plus = (B15003_E022 + B15003_E023 + B15003_E024 + B15003_E025) / B15003_E001,
    population = B01003_E001, log_value = log(B25077_E001))
}

read_acs5_counties <- function(fips, cache, root = ".") {
  g <- \(t) read_acs5(t, fips, "0500000US", cache, root)
  list(g("b25077"), g("b25064"), g("b25024"), g("b25001"), g("b25107"), g("b25111")) |>
    reduce(full_join, by = "GEO_ID") |>
    transmute(county = str_remove(GEO_ID, "^0500000US"), median_value = B25077_E001, median_rent = B25064_E001,
              sf_stock = B25024_E002 + B25024_E003, housing_units = B25001_E001,
              new_home_median = B25107_E002, new_home_moe = B25107_M002,
              new_rent = B25111_E002, new_rent_moe = B25111_M002)
}

# Building Permits Survey, annual files. Counts are units (a 5+ building counts every unit).
read_bps_state <- function(fips, years, root = ".") {
  map_dfr(years, \(y) {
    read_csv(file.path(root, sprintf("data/raw/bps/state/st%da.txt", y)), skip = 3, col_names = FALSE,
             col_types = cols(.default = "c"), show_col_types = FALSE) |>
      filter(X2 == fips) |>
      transmute(year = y, single = as.numeric(X7), multi = as.numeric(X10) + as.numeric(X13) + as.numeric(X16))
  })
}

read_bps_county <- function(fips, years, root = ".") {
  map_dfr(years, \(y) {
    read_csv(file.path(root, sprintf("data/raw/bps/county/co%da.txt", y)), skip = 3, col_names = FALSE,
             col_types = cols(.default = "c"), show_col_types = FALSE) |>
      filter(X2 == fips) |>
      transmute(year = y, county = paste0(X2, X3), name = str_trim(X6),
                single = as.numeric(X8), multi = as.numeric(X11) + as.numeric(X14) + as.numeric(X17))
  })
}

# Census Address Count Listing: housing units by block. Aggregated to tracts so splits and merges of blocks cancel.
read_acl_tracts <- function(path) {
  data.table::fread(path, sep = "|", colClasses = list(character = c("BLOCK_GEOID"))) |> as_tibble() |>
    filter(!is.na(BLOCK_GEOID), BLOCK_GEOID != "", BLOCK_GEOID != "TOTAL") |>
    mutate(tract = substr(BLOCK_GEOID, 1, 11)) |>
    summarise(units = sum(`TOTAL HOUSING UNITS`), .by = tract)
}

# Tract-level losses between two snapshots: only tracts that shrank count, so growth elsewhere cannot hide removals.
acl_losses <- function(from, to) {
  inner_join(from, to, by = "tract", suffix = c("_from", "_to")) |>
    summarise(losses = sum(pmax(0, units_from - units_to)), net_change = sum(units_to - units_from))
}
