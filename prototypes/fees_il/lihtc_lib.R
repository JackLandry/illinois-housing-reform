# lihtc_lib.R -- helpers for the EXPLORATORY LIHTC comparison (build_lihtc.R); not part of stage_fees or the estimate.
# Helpers for reading, standardizing, and summarizing Illinois LIHTC developments.

COLLAR_COUNTIES <- c("17043", "17089", "17097", "17111", "17197")

normalize_county_key <- function(x) {
  x |>
    str_to_upper() |>
    str_remove_all("\\s+COUNTY.*$") |>
    str_remove_all("[^A-Z]")
}

il_county_lookup <- function(qcew_area_path = "data/docs/bls/qcew/area-titles-csv.csv") {
  read_csv(qcew_area_path, show_col_types = FALSE) |>
    filter(str_detect(area_fips, "^17[0-9]{3}$"), area_fips != "17000", area_fips <= "17203") |>
    transmute(
      county_fips = area_fips,
      county_name = str_remove(area_title, ",\\s*Illinois$"),
      county_key = normalize_county_key(county_name)
    )
}

assign_il_region <- function(county_fips, city) {
  is_chicago <- county_fips == "17031" & str_to_upper(str_trim(coalesce(city, ""))) == "CHICAGO"
  case_when(
    is_chicago ~ "Chicago",
    county_fips == "17031" ~ "Suburban Cook",
    county_fips %in% COLLAR_COUNTIES ~ "Collar",
    !is.na(county_fips) ~ "Other Illinois",
    .default = NA_character_
  )
}

classify_ihda_construction <- function(construction) {
  c_up <- str_to_upper(str_trim(coalesce(construction, "")))
  case_when(
    c_up == "NEW" ~ "new_only",
    str_detect(c_up, "\\bNEW\\b") ~ "new_and_other",
    c_up == "" | c_up == "N/A" ~ "unknown",
    .default = "rehab_or_acq"
  )
}

clean_zip5 <- function(x) {
  digits <- str_extract(str_trim(as.character(x)), "^[0-9]{5}")
  if_else(is.na(digits), NA_character_, digits)
}

normalize_street_key <- function(address, city) {
  addr <- str_to_upper(str_trim(coalesce(address, "")))
  cty <- str_to_upper(str_trim(coalesce(city, "")))
  invalid <- addr == "" | str_detect(addr, "^(TBD|N/A|TO BE DETERMINED)")
  if_else(invalid, NA_character_, paste(str_replace_all(addr, "[^A-Z0-9]", ""), str_replace_all(cty, "[^A-Z0-9]", ""), sep = "|"))
}

read_ihda_sheet <- function(path, credit_type) {
  raw <- readxl::read_excel(path, sheet = 1, skip = 1)
  alloc_col <- intersect(c("Annual Allocation", "Annual Allocation - Board Approved"), names(raw))
  stopifnot(length(alloc_col) == 1)
  raw |>
    transmute(
      credit_type = credit_type,
      development = str_squish(as.character(Development)),
      address = str_squish(as.character(Address)),
      city = str_squish(as.character(City)),
      zip = clean_zip5(Zip),
      county_raw = str_squish(as.character(County)),
      population = str_squish(as.character(Population)),
      construction = str_squish(as.character(Construction)),
      units = as.numeric(Units),
      annual_allocation = as.numeric(.data[[alloc_col]]),
      ppa_date = as.Date(`PPA Date`),
      application_date = as.Date(`Application Date`),
      initial_board_date = as.Date(`Initial Board Date`),
      current_board_date = as.Date(`Current Board Date`),
      closing_date = as.Date(`Closing Date`),
      project_status = str_squish(as.character(`Project Status`)),
      primary_sponsor = if ("Primary Sponsor" %in% names(raw)) str_squish(as.character(`Primary Sponsor`)) else NA_character_,
      sponsor_city = if ("Sponsor City" %in% names(raw)) str_squish(as.character(`Sponsor City`)) else NA_character_,
      sponsor_state = if ("State" %in% names(raw)) str_squish(as.character(State)) else NA_character_
    )
}

flag_twinned_addresses <- function(df, max_year_gap = 3L) {
  # Flag projects sharing a non-placeholder street address across 4% and 9% credits within max_year_gap.
  ref_yr <- coalesce(df$board_year, df$closing_year, df$ppa_year)
  df <- df |> mutate(.row_id = row_number(), .ref_yr = ref_yr, .addr_key = normalize_street_key(address, city))
  pairs <- df |>
    filter(!is.na(.addr_key)) |>
    inner_join(
      df |> filter(!is.na(.addr_key)) |> select(.addr_key, other_credit = credit_type, other_yr = .ref_yr, other_id = .row_id),
      by = ".addr_key",
      relationship = "many-to-many"
    ) |>
    filter(.row_id != other_id, credit_type != other_credit,
           is.na(.ref_yr) | is.na(other_yr) | abs(.ref_yr - other_yr) <= max_year_gap) |>
    distinct(.row_id) |>
    pull(.row_id)
  df |>
    mutate(same_address_other_credit = .row_id %in% pairs) |>
    select(-.row_id, -.ref_yr, -.addr_key)
}

read_ihda_lihtc <- function(raw_dir = "data/raw/lihtc/ihda", county_lookup = il_county_lookup()) {
  hst <- bind_rows(
    read_ihda_sheet(file.path(raw_dir, "IHDA_4PCT_HST_20261013.xlsx"), "4%"),
    read_ihda_sheet(file.path(raw_dir, "IHDA_9PCT_HST_20261013.xlsx"), "9%")
  ) |>
    select(-primary_sponsor, -sponsor_city, -sponsor_state)

  # Sponsor fields exist only in the 2021-2026 5-year spreadsheets.
  sponsors <- bind_rows(
    read_ihda_sheet(file.path(raw_dir, "IHDA_4PCT_5YR_20261013.xlsx"), "4%"),
    read_ihda_sheet(file.path(raw_dir, "IHDA_9PCT_5YR_20261013.xlsx"), "9%")
  ) |>
    select(credit_type, development, address, primary_sponsor, sponsor_city, sponsor_state) |>
    distinct(credit_type, development, address, .keep_all = TRUE)

  out <- hst |>
    left_join(sponsors, by = c("credit_type", "development", "address"), relationship = "many-to-one") |>
    mutate(county_key = normalize_county_key(county_raw)) |>
    left_join(county_lookup, by = "county_key", relationship = "many-to-one")

  stopifnot(!anyNA(out$county_fips), all(is.finite(out$units)), all(out$units > 0))

  out |>
    mutate(
      region = assign_il_region(county_fips, city),
      construction_group = classify_ihda_construction(construction),
      is_new_construction = construction_group %in% c("new_only", "new_and_other"),
      board_year = as.integer(format(coalesce(initial_board_date, current_board_date), "%Y")),
      closing_year = as.integer(format(closing_date, "%Y")),
      ppa_year = as.integer(format(ppa_date, "%Y"))
    ) |>
    select(-county_key) |>
    flag_twinned_addresses() |>
    arrange(desc(coalesce(board_year, closing_year, ppa_year)), credit_type, development)
}

decode_hud_year <- function(x) {
  yr <- suppressWarnings(as.integer(str_trim(as.character(x))))
  if_else(is.na(yr) | yr %in% c(8888L, 9999L), NA_integer_, yr)
}

read_hud_lihtc <- function(json_path = "data/raw/lihtc/hud/hud_lihtc_il.json",
                           county_lookup = il_county_lookup()) {
  raw <- jsonlite::fromJSON(json_path, simplifyDataFrame = TRUE) |> as_tibble()
  raw |>
    transmute(
      hud_id = as.character(HUD_ID),
      state_id = as.character(STATE_ID),
      allocating_agency = case_when(
        str_starts(hud_id, "ILA") ~ "IHDA",
        str_starts(hud_id, "ILB") ~ "Chicago DOH",
        .default = "Other"
      ),
      project = str_squish(as.character(PROJECT)),
      address = str_squish(as.character(PROJ_ADD)),
      city = str_squish(as.character(PROJ_CTY)),
      zip = clean_zip5(PROJ_ZIP),
      county_fips = if_else(!is.na(CNTY2KX) & nzchar(str_trim(CNTY2KX)),
                            paste0("17", str_pad(str_trim(CNTY2KX), 3, pad = "0")),
                            NA_character_),
      tract_geoid = if_else(!is.na(county_fips) & !is.na(TRACT2KX) & nzchar(str_trim(TRACT2KX)),
                            paste0(county_fips, str_pad(str_trim(TRACT2KX), 6, pad = "0")),
                            NA_character_),
      yr_alloc = decode_hud_year(YR_ALLOC),
      yr_pis = decode_hud_year(YR_PIS),
      n_units = as.integer(N_UNITS),
      li_units = as.integer(LI_UNITS),
      type_code = as.character(TYPE),
      construction_type = case_when(
        TYPE == "1" ~ "New construction",
        TYPE == "2" ~ "Acquisition and Rehab",
        TYPE == "3" ~ "Both new construction and A/R",
        .default = NA_character_
      ),
      credit_code = as.character(CREDIT),
      credit_type = case_when(
        CREDIT == "1" ~ "4% (30% PV)",
        CREDIT == "2" ~ "9% (70% PV)",
        CREDIT == "3" ~ "Both",
        CREDIT == "4" ~ "TCEP / other",
        .default = NA_character_
      ),
      non_profit = as.character(NON_PROF),
      qct = as.character(QCT),
      dda = as.character(DDA),
      geocode_level = as.character(LVL2KX),
      lat = as.numeric(LAT),
      lon = as.numeric(LON)
    ) |>
    left_join(select(county_lookup, county_fips, county_name), by = "county_fips", relationship = "many-to-one") |>
    mutate(region = assign_il_region(county_fips, city))
}
