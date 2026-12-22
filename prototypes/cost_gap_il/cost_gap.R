# =============================================================================
# cost_gap.R -- Illinois price-to-cost screen: where can the market build new homes?
# =============================================================================
# PURPOSE
#   For every 2020 census tract in Illinois, compare what a new single-family
#   house sells for (price P) with the minimum profitable production cost of
#   building it (MPPC), and classify the tract by R = P / MPPC:
#
#     R < 0.90          "below cost"   the market does not build new homes,
#                                      whatever the rules say
#     0.90 <= R <= 1.25 "near cost"    cost decides whether projects pencil out
#                                      (fee and parking cuts bite here)
#     R > 1.25          "constrained"  price far above cost, so regulation or
#                                      scarcity binds (zoning reform bites here)
#   (cut points are in assumptions.yml)
#
#   Question answered for the Handbook scenarios: in which parts of the state
#   could a fee or parking cut plausibly change what gets built, versus places
#   where demand is too weak or regulation, not cost, is the binding limit?
#   This is a SCREEN: it does not itself forecast permits.
#
# THREE PRICE TIERS (used in this order of preference, per tract)
#   1. "FHFA"    FHFA standardized value of a 2,000 sq ft, 15-year-old house on a
#                quarter-acre lot (Davis, Larson, Oliner & Shui), inflated 2015 ->
#                2024 with FHFA's tract house-price index and moved from 2010 to
#                2020 tracts by land-area overlap. Size-standardized, so it
#                compares cleanly with a cost per square foot.
#   2. "ACS new" ACS median value of homes built 2010 or later. Size unknown, so
#                it is compared with the cost of an average new Midwest home.
#   3. "ACS all" ACS median value of ALL owner-occupied homes, scaled to a
#                new-home equivalent by the median FHFA-to-ACS ratio in tracts
#                with both. Exists for nearly every tract in every state, so
#                this is the tier a data-poor state would rely on.
#
# INPUTS (all under data/raw/, fetched by scripts/download_data.py)
#   acs/acs5_2024_table_based/5YRData.zip   OBSERVED  ACS 2020-24 5-year tables
#       B25024 units in structure, B25034 year built, B25107 median value by
#       year built, B25077 median value, B25127 tenure x year built x structure.
#   fhfa_land/land-prices_2024_20_june.xlsx  ESTIMATED by FHFA researchers (a
#       model-based land and house value for each 2010 tract, in 2015 dollars).
#   fhfa_hpi/annual/hpi_at_tract.csv, hpi_at_county.xlsx   OBSERVED FHFA
#       house-price indexes, used only to inflate 2015 -> 2024 dollars.
#   tiger/tab20_tract20_tract10_natl.txt     OBSERVED Census 2020<->2010 tract
#       overlap areas (the crosswalk).
#   bls/qcew/2024_annual_singlefile.zip      OBSERVED BLS construction wages by
#       county (NAICS 23, private), used to scale labor cost.
#   addcount/2020 and 2026 Illinois files    OBSERVED Census Address Count
#       Lists (housing units by block); VALIDATION only.
#   bps/county/co2020a.txt ... co2024a.txt   OBSERVED Census permits by county;
#       VALIDATION only.
#   tiger/cb_2024_us_tract_500k.zip          OBSERVED tract outlines, for the map.
#   prototypes/cost_gap_il/assumptions.yml   ASSUMED / ESTIMATED numbers: house
#       size, new-home premium, cost per sq ft, margins, regime cut points.
#
# OUTPUTS (prototypes/cost_gap_il/output/)
#   il_tract_cost_gap.csv        one row per 2020 tract (read by tod_il,
#                                parking_il, fees_il, fee_proforma, ...).
#                                Numbers are rounded to 4 significant digits.
#   summary.md                   regime counts, validation tables
#   il_cost_gap_map.png, il_cost_gap_validation.png
#
# WHERE IT RUNS   scripts/rebuild.sh, stage "shared". Supports
#                 docs/ pages that cite the cost screen (see cost_gap_il/README.md).
# HOW TO RUN      Rscript prototypes/cost_gap_il/cost_gap.R   (from the repo root)
#                 Needs the `unzip` command-line tool (macOS and Linux have it).
#                 Takes a few minutes: the ACS archive is 12 GB and the QCEW file 500 MB.
# TESTS           Rscript scripts/test-r.R  (tests/test-cost-gap.R)
#
# (Ported from cost_gap.py with identical results; the Python version was removed.)
# =============================================================================

suppressPackageStartupMessages({
  library(tidyverse)
  library(readxl)
  library(sf)
  library(patchwork)
})
options(readr.show_col_types = FALSE)

source("prototypes/cost_gap_il/cost_gap_lib.R")

# --- 0. Paths, constants and assumptions -----------------------------------------------
HERE <- "prototypes/cost_gap_il"
RAW <- "data/raw"
OUT <- file.path(HERE, "output")

ACS_ZIP <- file.path(RAW, "acs/acs5_2024_table_based/5YRData.zip")
ACS_MEMBER <- "data/prt01/prod/sumfile_new/output/2024/5YRData/acsdt5y2024-%s.dat"
FHFA_LAND <- file.path(RAW, "fhfa_land/land-prices_2024_20_june.xlsx")
FHFA_TRACT_HPI <- file.path(RAW, "fhfa_hpi/annual/hpi_at_tract.csv")
FHFA_COUNTY_HPI <- file.path(RAW, "fhfa_hpi/annual/hpi_at_county.xlsx")
TRACT_REL <- file.path(RAW, "tiger/tab20_tract20_tract10_natl.txt")
TRACT_SHP <- file.path(RAW, "tiger/cb_2024_us_tract_500k.zip")
QCEW <- file.path(RAW, "bls/qcew/2024_annual_singlefile.zip")
ADDCOUNT_START <- file.path(RAW, "addcount/2020/17_Illinois_AddressBlockCountList_062022.txt")
ADDCOUNT_END <- file.path(RAW, "addcount/2026/17_Illinois_AddressBlockCountList_072026.txt")
BPS_COUNTY <- file.path(RAW, "bps/county/co%sa.txt")

# FIPS codes of the 12 Midwest Census-region states (IL IN IA KS MI MN MO NE ND OH SD WI).
# The Midwest average construction wage is the reference that county wages are scaled against,
# matching the Midwest cost-per-sq-ft source in assumptions.yml.
MIDWEST_FIPS <- c("17", "18", "19", "20", "26", "27", "29", "31", "38", "39", "46", "55")
REGIMES <- c("below cost", "near cost", "constrained")
BPS_YEARS <- 2020:2024   # validation window for county permits (5 years)

# Price-to-cost bins used for the validation table and figures. Chosen by eye to be finer
# around the 0.90 and 1.25 cut points; they do not affect any estimate.
VALIDATION_BINS <- c(0, 0.6, 0.75, 0.9, 1.1, 1.25, 1.6, 2.0, Inf)
VALIDATION_LABELS <- c("<0.6", "0.6\u20130.75", "0.75\u20130.9", "0.9\u20131.1", "1.1\u20131.25",
                       "1.25\u20131.6", "1.6\u20132.0", ">2.0")
# Map bins and a blue-red diverging palette with a neutral gray midpoint. Cosmetic only.
BIN_EDGES <- c(0, 0.75, 0.90, 1.25, 1.60, Inf)
BIN_LABELS <- c("< 0.75  well below cost", "0.75\u20130.90  below cost", "0.90\u20131.25  near cost",
                "1.25\u20131.60  constrained", "> 1.60  highly constrained")
BIN_COLORS <- c("#e34948", "#f2a3a2", "#f0efec", "#86b6ef", "#256abf")
NO_DATA_LABEL <- "no price data"
# Cook plus the five collar counties (3-digit county FIPS) for the inset map.
CHICAGO_REGION_COUNTIES <- c("031", "043", "097", "089", "197", "111")
# Illinois East State Plane (EPSG:3435), a projection that keeps Illinois undistorted.
IL_PROJECTION <- 3435

A <- load_assumptions()
STATE <- A$state_fips

# --- 1. Data loaders ---------------------------------------------------------------------

# One ACS 2024 5-year table, tracts of one state, as a tibble keyed by `geoid` (11 digits).
# The archive is a 12 GB zip, so `unzip -p` streams just one member to R and we keep only
# lines starting with the state's summary-level prefix "1400000US17" before parsing.
read_acs <- function(table, state = STATE) {
  member <- sprintf(ACS_MEMBER, tolower(table))
  lines <- system2("unzip", c("-p", shQuote(ACS_ZIP), shQuote(member)), stdout = TRUE)
  keep <- c(TRUE, startsWith(lines[-1], paste0("1400000US", state)))
  read_delim(I(lines[keep]), delim = "|", col_types = cols(.default = "c")) |>
    mutate(geoid = str_sub(GEO_ID, -11), .before = 1, GEO_ID = NULL) |>
    # as.numeric turns any non-numeric text into NA; the warning is expected.
    mutate(across(-geoid, \(x) suppressWarnings(as.numeric(x)))) |>
    # The Census encodes "not available" as large negative sentinels (e.g. -666666666).
    mutate(across(-geoid, \(x) if_else(x < 0, NA_real_, x)))
}

# FHFA land-price cross-section for 2010 tracts of one state (values in 2015 dollars).
# Columns: land_qacre = land value of a quarter acre; land_share = land share of house
# value; lot_sqft, interior_sqft = standardized lot and house size; value_std = value of
# the standardized house; value_asis = value as-is (unused here).
read_fhfa_land <- function(state_name = "Illinois") {
  read_excel(FHFA_LAND, sheet = "Cross-Section Census Tracts", skip = 1, col_types = "text") |>
    set_names(c("state", "county", "tract10", "land_qacre", "land_per_acre", "land_share",
               "lot_sqft", "interior_sqft", "value_std", "value_asis")) |>
    filter(state == state_name) |>
    mutate(
      geoid10 = sprintf("%011.0f", as.numeric(tract10)),   # 11-digit GEOID with leading zeros
      across(land_qacre:value_asis, as.numeric),
      # A few tracts report zero values, which mean "missing", not "free".
      across(land_qacre:value_asis, \(x) if_else(x <= 0, NA_real_, x))
    ) |>
    select(geoid10, land_qacre, land_per_acre, land_share, lot_sqft, interior_sqft, value_std, value_asis)
}

# Price-appreciation factor HPI(target year) / HPI(base year): by 2010 tract, and by county
# as a fallback where the tract index is missing.
# Worked example: HPI 150 in 2015 and 240 in 2024 gives 1.6, so a $200,000 2015 value
# becomes $320,000 in 2024 dollars.
hpi_ratio <- function(state_abbr = "IL", state_fips = STATE, base, target) {
  tract <- read_csv(FHFA_TRACT_HPI, col_types = cols(.default = "c"), na = c("", ".")) |>
    filter(state_abbr == !!state_abbr, year %in% c(base, target)) |>
    mutate(hpi = as.numeric(hpi)) |>
    select(tract, year, hpi) |>
    pivot_wider(names_from = year, values_from = hpi) |>
    transmute(geoid10 = tract, ratio = .data[[as.character(target)]] / .data[[as.character(base)]]) |>
    filter(!is.na(ratio))
  county <- read_excel(FHFA_COUNTY_HPI, skip = 5, col_types = "text") |>
    filter(startsWith(`FIPS code`, state_fips), Year %in% c(base, target)) |>
    mutate(HPI = suppressWarnings(as.numeric(HPI))) |>
    select(fips5 = `FIPS code`, Year, HPI) |>
    pivot_wider(names_from = Year, values_from = HPI) |>
    transmute(fips5, ratio = .data[[as.character(target)]] / .data[[as.character(base)]]) |>
    filter(!is.na(ratio))
  list(tract = tract, county = county)
}

# Average annual pay in private construction (NAICS 23) by county, plus the Midwest average.
# Pay = total annual wages / average employment. Suppressed cells show zero employment, so
# rows with employment <= 0 are dropped. agglvl_code 54 = state-level NAICS sector,
# 74 = county-level NAICS sector; own_code 5 = private ownership.
county_construction_wages <- function(state_fips = STATE) {
  cols <- cols_only(area_fips = "c", own_code = "c", industry_code = "c", agglvl_code = "c",
                    annual_avg_emplvl = "d", total_annual_wages = "d")
  # Read the 500 MB file in chunks and keep only construction rows, to bound memory.
  keep_rows <- function(chunk, pos) {
    chunk |> filter(industry_code == "23", own_code == "5", annual_avg_emplvl > 0)
  }
  q <- read_csv_chunked(unz(QCEW, "2024.annual.singlefile.csv"), DataFrameCallback$new(keep_rows),
                        chunk_size = 2e6, col_types = cols)
  states <- q |> filter(agglvl_code == "54", str_sub(area_fips, 1, 2) %in% MIDWEST_FIPS)
  midwest <- sum(states$total_annual_wages) / sum(states$annual_avg_emplvl)
  pay <- q |>
    filter(agglvl_code == "74", startsWith(area_fips, state_fips)) |>
    transmute(county = area_fips, pay = total_annual_wages / annual_avg_emplvl)
  list(pay = pay, midwest = midwest)
}

# Housing units by tract from a Census Address Count List (block-level file).
tract_housing_units <- function(path) {
  blocks <- read_delim(path, delim = "|", col_types = cols(.default = "c"))
  # The 2020 file names the column "TOTAL HOUSING UNITS", the 2026 file "TOTAL_HOUSING_UNITS".
  units_col <- names(blocks)[str_replace_all(names(blocks), "_", " ") |> str_to_upper() == "TOTAL HOUSING UNITS"]
  blocks |>
    transmute(geoid = str_sub(BLOCK_GEOID, 1, 11), units = as.numeric(.data[[units_col]])) |>
    group_by(geoid) |>
    summarise(units = sum(units), .groups = "drop")
}

# Total units permitted (BPS, imputed annual county files) summed over `years`, by county FIPS.
# In the BPS file, columns 8, 11, 14, 17 are the units permitted in 1-unit, 2-unit, 3-4 unit and
# 5+ unit buildings; the first three lines of each file are headers.
county_permits <- function(state_fips, years) {
  map(years, \(y) {
    read_csv(sprintf(BPS_COUNTY, y), skip = 3, col_names = FALSE, col_types = cols(.default = "c")) |>
      filter(X2 == state_fips) |>
      transmute(county = paste0(X2, X3), units = as.numeric(X8) + as.numeric(X11) + as.numeric(X14) + as.numeric(X17))
  }) |>
    list_rbind() |>
    group_by(county) |>
    summarise(permits = sum(units), .groups = "drop")
}

# --- 2. Build the tract table ---------------------------------------------------------------
build <- function(a) {
  # 2a. FHFA tier: standardized value in 2015$ -> 2024$, then 2010 tracts -> 2020 tracts.
  land <- read_fhfa_land("Illinois")
  hpi <- hpi_ratio("IL", STATE, a$fhfa_base_year, a$price_year)
  # Inflation factor per 2010 tract: tract index if available, else the county's, else the
  # median county factor (statewide typical appreciation) for counties with no FHFA index.
  state_median <- median(hpi$county$ratio)
  land <- land |>
    mutate(county5 = str_sub(geoid10, 1, 5)) |>
    left_join(hpi$tract |> rename(infl_tract = ratio), by = "geoid10") |>
    left_join(hpi$county |> rename(infl_county = ratio), by = join_by(county5 == fips5)) |>
    mutate(infl = coalesce(infl_tract, infl_county, state_median),
           value_std_2024 = value_std * infl,
           land_qacre_2024 = land_qacre * infl)

  rel <- read_delim(TRACT_REL, delim = "|", col_types = cols(.default = "c"),
                    locale = locale(encoding = "UTF-8")) |>
    transmute(geoid20 = GEOID_TRACT_20, geoid10 = GEOID_TRACT_10,
              area_part = as.numeric(AREALAND_PART), area20 = as.numeric(AREALAND_TRACT_20)) |>
    filter(startsWith(geoid20, STATE))
  fhfa <- area_crosswalk(rel, land,
                         c("value_std_2024", "land_qacre_2024", "land_share", "interior_sqft", "lot_sqft"),
                         a$crosswalk$min_coverage)

  # 2b. ACS 2024 5-year tables (one row per 2020 tract).
  b24 <- read_acs("B25024")    # units in structure
  b34 <- read_acs("B25034")    # year structure built
  b107 <- read_acs("B25107")   # median value by year built
  b77 <- read_acs("B25077")    # median value
  b127 <- read_acs("B25127")   # tenure x year built x units in structure

  # Column layout of B25127 (occupied homes by tenure x year built x units in structure):
  # each of six year-built periods takes 7 rows. Owners' first period starts at row 003 and
  # renters' at 046, and the "1 unit" line is the second row of a period, so E004 = owners,
  # built 2020+, one unit; E011 = owners, built 2000-2019, one unit; E047 and E054 are the
  # renter equivalents. The six periods are 2020+, 2000-19, 1980-99, 1960-79, 1940-59 and
  # 1939 or earlier (same layout as prototypes/parking_il/build_new_homes.R and
  # docs/DATA_PROVENANCE.md; the full table shell was not re-read for this script).
  # "Single-family" here therefore means the 1-unit line (detached or attached).
  sf_stock_cols <- sprintf("B25127_E%03d", c(seq(4, 39, by = 7), seq(47, 82, by = 7)))
  sf_2020plus_cols <- sprintf("B25127_E%03d", c(4, 47))
  sf_2000_19_cols <- sprintf("B25127_E%03d", c(11, 54))
  # rowSums(na.rm = TRUE) treats a missing cell as 0, as the original pandas sum() did.
  row_sum <- \(d, cols) rowSums(d[cols], na.rm = TRUE)

  df <- tibble(geoid = b24$geoid) |>
    left_join(tibble(geoid = b24$geoid, hu_acs = b24$B25024_E001, sf_detached = b24$B25024_E002), by = "geoid") |>
    left_join(b34 |> transmute(geoid,
                               n20 = B25034_E002, n10 = B25034_E003, n_all = B25034_E001,
                               share_built_2020plus = B25034_E002 / B25034_E001,
                               share_built_2010plus = (B25034_E002 + B25034_E003) / B25034_E001),
              by = "geoid") |>
    left_join(b107 |> transmute(geoid, v20 = B25107_E002, v10 = B25107_E003), by = "geoid") |>
    left_join(b77 |> transmute(geoid, median_value_acs = B25077_E001), by = "geoid") |>
    left_join(b127 |> transmute(geoid,
                                sf_stock = row_sum(pick(everything()), sf_stock_cols),
                                sf_2020plus = row_sum(pick(everything()), sf_2020plus_cols),
                                sf_2000_19 = row_sum(pick(everything()), sf_2000_19_cols)),
              by = "geoid") |>
    mutate(
      # ACS-tier price = median value of homes built 2010+, weighting the 2020+ and 2010-19
      # medians by how many homes of each vintage exist. A vintage with no reported median
      # gets weight 0. Worked example: median $300k over 40 homes (2020+) and $250k over
      # 60 homes (2010-19) gives (300*40 + 250*60) / 100 = $270k.
      w20 = if_else(is.na(v20), 0, n20), w10 = if_else(is.na(v10), 0, n10),
      value_new_acs = (coalesce(v20, 0) * w20 + coalesce(v10, 0) * w10) / na_if(w20 + w10, 0),
      share_sf_built_2020plus = sf_2020plus / na_if(sf_stock, 0),
      share_sf_built_2000_19 = sf_2000_19 / na_if(sf_stock, 0)
    ) |>
    select(geoid, hu_acs, sf_detached, share_built_2020plus, share_built_2010plus, value_new_acs,
           median_value_acs, sf_stock, share_sf_built_2020plus, share_sf_built_2000_19) |>
    left_join(fhfa |> rename(geoid = geoid20), by = "geoid")

  # 2c. Local cost: scale hard cost by county construction wages (missing county -> Midwest average).
  wages <- county_construction_wages(STATE)
  df <- df |>
    mutate(county = str_sub(geoid, 1, 5)) |>
    left_join(wages$pay, by = "county") |>
    mutate(labor_factor = labor_factor(coalesce(pay, wages$midwest), wages$midwest, a$cost$labor_share)) |>
    select(-pay)

  # 2d. Price-to-cost ratios.
  h <- a$house
  df <- df |>
    mutate(
      mppc_std = mppc(h$sqft, a, labor_factor),
      # Tier 1: FHFA value of a 15-year-old standard house, lifted by the new-home premium.
      R_fhfa = value_std_2024 * (1 + h$new_vs_age15_premium) / mppc_std,
      # Tier 2: ACS median value of new homes over the cost of an average-size new Midwest home.
      R_acs = value_new_acs / mppc(h$acs_fallback_sqft, a, labor_factor)
    )
  # Tier 3: scale the all-homes median value to a new-home equivalent. The scale k is the
  # median across tracts with an FHFA value of (FHFA-implied new-home price / ACS median value);
  # it comes out near 1.62 (the "scaled by 1.62" in the README).
  acs_all_scale <- median(df$R_fhfa * df$mppc_std / df$median_value_acs, na.rm = TRUE)
  df <- df |>
    mutate(
      R_acs_all = median_value_acs * acs_all_scale / mppc_std,
      # coalesce() takes the first non-missing value: FHFA, else ACS new, else ACS all.
      R = coalesce(R_fhfa, R_acs, R_acs_all),
      price_source = case_when(!is.na(R_fhfa) ~ "FHFA", !is.na(R_acs) ~ "ACS new",
                               !is.na(R_acs_all) ~ "ACS all", TRUE ~ "none"),
      regime = classify_regime(R, a)
    )

  # 2e. Illustrative fee scenario: the same cost cut (Handbook benchmark: 50% of $50,000)
  # everywhere. Same three tiers, with MPPC recomputed after the cut.
  cut <- a$scenario_fee$fee_cut_per_unit
  df <- df |>
    mutate(
      R_fee = coalesce(
        value_std_2024 * (1 + h$new_vs_age15_premium) / mppc(h$sqft, a, labor_factor, cut),
        value_new_acs / mppc(h$acs_fallback_sqft, a, labor_factor, cut),
        median_value_acs * acs_all_scale / mppc(h$sqft, a, labor_factor, cut)
      ),
      regime_fee = classify_regime(R_fee, a)
    )

  # 2f. Observed construction, for validation only (never feeds back into R).
  hu0 <- tract_housing_units(ADDCOUNT_START) |> rename(hu_2020 = units)
  hu1 <- tract_housing_units(ADDCOUNT_END) |> rename(hu_2026 = units)
  df <- df |>
    left_join(hu0, by = "geoid") |>
    left_join(hu1, by = "geoid") |>
    mutate(hu_growth_2020_26 = (hu_2026 - hu_2020) / na_if(hu_2020, 0))

  attr(df, "acs_all_scale") <- acs_all_scale
  df
}

# --- 3. Summary tables (summary.md) ------------------------------------------------------
fmt_int <- \(x) formatC(round(x), format = "d", big.mark = ",")
fmt_pct <- \(x, digits = 1) sprintf(paste0("%.", digits, "f%%"), 100 * x)
md_row <- \(...) paste0("| ", paste(c(...), collapse = " | "), " |")

# Share across tracts, weighted by single-family stock; tracts with a missing share are
# left out of the denominator as well as the numerator.
weighted_share <- function(share, stock) sum(share * stock, na.rm = TRUE) / sum(stock[!is.na(share)])
# Interval label as pandas prints it, e.g. "(0.6, 0.75]".
bin_label <- \(lo, hi) paste0("(", format(lo, nsmall = 1), ", ", if (is.infinite(hi)) "inf" else format(hi, nsmall = 1), "]")

summarize_results <- function(df, a) {
  sf <- replace_na(df$sf_detached, 0)
  df$sf <- sf
  out <- c("# Illinois cost-gap prototype: summary", "")
  src <- df |> count(price_source, sort = TRUE, name = "n")
  out <- c(out, paste0("Tracts: ", fmt_int(nrow(df)), ". Price source: ",
                       paste(src$price_source, fmt_int(src$n), collapse = ", ")), "")

  out <- c(out, "## Regimes (share of detached single-family homes)", "",
           md_row("Regime", "Tracts", "Detached SF homes", "Share of SF homes"), "|---|---|---|---|")
  for (r in c(REGIMES, "no data")) {
    m <- df$regime == r
    out <- c(out, md_row(r, fmt_int(sum(m)), fmt_int(sum(sf[m])), fmt_pct(sum(sf[m]) / sum(sf))))
  }

  out <- c(out, "", "## Validation: observed construction by price-to-cost ratio", "",
           paste("Single-family shares are from ACS 2020-24 B25127 (1-unit detached or attached, owner + renter),",
                 "aggregated across tracts in each bin. Address Count growth is total units, Jun-2022 snapshot",
                 "(2020 vintage) to Jul-2026; it also picks up address-list updates, so read it as a rough check."), "",
           md_row("R bin", "Tracts", "SF homes", "SF built 2020+", "SF built 2000-19",
                  "All units: Address Count growth 2020-26"), "|---|---|---|---|---|---|")
  # cut() assigns each R to a bin (lo, hi]; empty bins are skipped (the summary only lists observed bins).
  by_bin <- df |> filter(!is.na(R)) |> mutate(bin = cut(R, VALIDATION_BINS, labels = FALSE)) |> group_split(bin)
  for (g in by_bin) {
    b <- g$bin[1]
    out <- c(out, md_row(bin_label(VALIDATION_BINS[b], VALIDATION_BINS[b + 1]), fmt_int(nrow(g)),
                         fmt_int(sum(g$sf_stock)),
                         fmt_pct(weighted_share(g$share_sf_built_2020plus, g$sf_stock), 2),
                         fmt_pct(weighted_share(g$share_sf_built_2000_19, g$sf_stock), 1),
                         fmt_pct((sum(g$hu_2026, na.rm = TRUE) - sum(g$hu_2020, na.rm = TRUE)) / sum(g$hu_2020, na.rm = TRUE), 2)))
  }

  out <- c(out, "", "## Fallback check: do the ACS-only tiers agree with the FHFA tier?", "",
           paste0("ACS-all scale factor (new-home value / all-homes median, median over tracts with both): ",
                  sprintf("%.2f", attr(df, "acs_all_scale")), "."), "",
           md_row("Tier", "Tracts with FHFA too", "Correlation of log R", "Same regime"), "|---|---|---|---|")
  for (tier in list(c("R_acs", "ACS new (median value, built 2010+)"), c("R_acs_all", "ACS all (median value, scaled)"))) {
    both <- df |> select(R_fhfa, other = all_of(tier[1])) |> drop_na()
    rho <- cor(log(both$R_fhfa), log(both$other))
    agree <- mean(classify_regime(both$R_fhfa, a) == classify_regime(both$other, a))
    out <- c(out, md_row(tier[2], fmt_int(nrow(both)), sprintf("%.2f", rho), sprintf("%.0f%%", 100 * agree)))
  }
  out <- c(out, "")

  # County check: county R is the single-family-weighted mean of tract log R (the 1e-9 keeps
  # the weights positive for tracts with no detached homes), compared by rank with permits.
  county_r <- df |>
    filter(!is.na(R)) |>
    group_by(county) |>
    summarise(R = exp(weighted.mean(log(R), sf + 1e-9)), .groups = "drop")
  county_units <- df |> group_by(county) |> summarise(units = sum(hu_acs, na.rm = TRUE), .groups = "drop")
  cty <- county_permits(a$state_fips, BPS_YEARS) |>
    inner_join(county_units, by = "county") |>
    # permits per 1,000 existing units per year (5-year window)
    mutate(rate = permits / units * 1000 / length(BPS_YEARS)) |>
    inner_join(county_r, by = "county") |>
    drop_na(R, rate)
  rho_c <- cor(cty$R, cty$rate, method = "spearman")
  out <- c(out, "## County check: permits vs. price-to-cost", "",
           paste0("Counties: ", nrow(cty), ". Spearman rank correlation, county R vs. permits per 1,000 units per year ",
                  "(BPS 2020-24): ", sprintf("%.2f", rho_c), "."), "")

  cut <- a$scenario_fee$fee_cut_per_unit
  out <- c(out, paste0("## Illustrative fee cut ($", formatC(cut, format = "d", big.mark = ","), " per unit, same everywhere)"), "",
           md_row("From \\ To", REGIMES), "|---|---|---|---|")
  for (r in REGIMES) {
    cells <- map_chr(REGIMES, \(c) fmt_int(sum(sf[df$regime == r & df$regime_fee == c], na.rm = TRUE)))
    out <- c(out, md_row(r, cells))
  }
  out <- c(out, "", paste("Cells are detached single-family homes in tracts that start in the row regime and end in the",
                          "column regime. Off-diagonal cells are where a $25k cost cut changes what the market can build."), "")
  paste(out, collapse = "\n")
}

# --- 4. Figures ------------------------------------------------------------------------------
plot_map <- function(df, path) {
  tracts <- st_read(paste0("/vsizip/", normalizePath(TRACT_SHP)), quiet = TRUE) |>
    filter(STATEFP == STATE) |>
    left_join(df |> select(GEOID = geoid, R), by = "GEOID") |>
    st_transform(IL_PROJECTION) |>
    mutate(bin = factor(cut(R, BIN_EDGES, labels = FALSE), levels = 1:5, labels = BIN_LABELS),
           # Tracts with no R get their own light-gray "no price data" level.
           bin = fct_na_value_to_level(bin, level = NO_DATA_LABEL))
  region <- tracts |> filter(COUNTYFP %in% CHICAGO_REGION_COUNTIES)
  # County outlines keep the gray "near cost" tracts distinct from the page background.
  county_lines <- \(d) d |> group_by(COUNTYFP) |> summarise(geometry = st_union(geometry), .groups = "drop") |> st_boundary()

  panel <- function(d, title) {
    ggplot(d) +
      geom_sf(aes(fill = bin), color = "#fcfcfb", linewidth = 0.1) +
      geom_sf(data = county_lines(d), color = "#8a8985", linewidth = 0.3, fill = NA) +
      scale_fill_manual(values = c(set_names(BIN_COLORS, BIN_LABELS), set_names("#d9d8d2", NO_DATA_LABEL)), drop = FALSE,
                        name = "New-home price \u00f7 minimum profitable production cost (R)") +
      labs(title = title) + theme_void() + theme(plot.title = element_text(size = 11, hjust = 0))
  }
  p <- (panel(tracts, "Illinois") + panel(region, "Chicago region (Cook, DuPage, Lake, Kane, Will, McHenry)")) +
    plot_layout(widths = c(1, 1.25), guides = "collect") +
    plot_annotation(title = "Where can the market build? Price-to-cost ratio by census tract, 2024",
                    theme = theme(plot.background = element_rect(fill = "#fcfcfb", color = NA))) &
    theme(legend.position = "bottom", legend.title.position = "top", legend.text = element_text(size = 8))
  ggsave(path, p, width = 13, height = 9, dpi = 160, bg = "#fcfcfb")
}

plot_validation <- function(df, path) {
  d <- df |>
    filter(!is.na(R)) |>
    mutate(bin = cut(R, VALIDATION_BINS, labels = VALIDATION_LABELS)) |>
    group_by(bin, .drop = FALSE) |>
    summarise(`Single-family homes built 2020 or later (%)` = 100 * weighted_share(share_sf_built_2020plus, sf_stock),
              `Single-family homes built 2000 to 2019 (%)` = 100 * weighted_share(share_sf_built_2000_19, sf_stock),
              .groups = "drop") |>
    pivot_longer(-bin, names_to = "metric", values_to = "pct") |>
    mutate(metric = factor(metric, levels = unique(metric)))
  # Bars take the colour of the map bin containing the middle of their R range (open top bin capped at 3).
  mids <- (head(VALIDATION_BINS, -1) + pmin(tail(VALIDATION_BINS, -1), 3)) / 2
  bar_colors <- set_names(BIN_COLORS[findInterval(mids, BIN_EDGES)], VALIDATION_LABELS)
  g <- ggplot(d, aes(bin, pct, fill = bin)) +
    geom_col(color = "#52514e", linewidth = 0.2, width = 0.7, show.legend = FALSE) +
    geom_text(aes(label = if_else(as.integer(metric) == 1, sprintf("%.2f", pct), sprintf("%.0f", pct))), vjust = -0.3, size = 2.8, color = "#52514e", na.rm = TRUE) +
    scale_fill_manual(values = bar_colors) +
    facet_wrap(vars(metric), scales = "free_y") +
    labs(title = "Do tracts the model calls 'below cost' actually build fewer single-family homes?",
         x = "Price-to-cost ratio R (shading matches map)", y = NULL) +
    theme_minimal(base_size = 10) +
    theme(plot.background = element_rect(fill = "#fcfcfb", color = NA), strip.text = element_text(hjust = 0, size = 10),
          panel.grid.major.x = element_blank(), plot.title.position = "plot")
  ggsave(path, g, width = 12, height = 4.2, dpi = 160, bg = "#fcfcfb")
}

# --- 5. Run ------------------------------------------------------------------------------------
main <- function() {
  dir.create(OUT, showWarnings = FALSE, recursive = TRUE)
  df <- build(A)

  # Keep 4 significant digits (the format the committed CSV has always had); NA becomes empty.
  df |>
    rename(GEO_ID = geoid) |>
    mutate(across(where(is.double), \(x) signif(x, 4))) |>
    write_csv(file.path(OUT, "il_tract_cost_gap.csv"), na = "")

  summary_text <- summarize_results(df, A)
  writeLines(summary_text, file.path(OUT, "summary.md"), sep = "")
  plot_map(df, file.path(OUT, "il_cost_gap_map.png"))
  plot_validation(df, file.path(OUT, "il_cost_gap_validation.png"))
  cat(summary_text, "\n")
}

main()
