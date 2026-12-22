# subsidized_lib.R -- helpers for the EXPLORATORY subsidized-housing comparison (used with build_lihtc.R); not in stage_fees.
# Helpers for reading and standardizing Illinois non-LIHTC / multi-program subsidized housing datasets.
# Assumes prototypes/fees_il/lihtc_lib.R is already sourced.

normalize_text_key <- function(x) {
  x |>
    str_to_upper() |>
    str_replace_all("[^A-Z0-9]", "")
}

match_ihda_lihtc <- function(name, address, ihda_df) {
  name_keys <- normalize_text_key(ihda_df$development)
  addr_keys <- ihda_df |>
    filter(!is.na(address), !str_detect(str_to_upper(address), "^(TBD|N/A|TO BE DETERMINED)")) |>
    pull(address) |>
    normalize_text_key() |>
    str_sub(1, 10)
  addr_keys <- addr_keys[nzchar(addr_keys) & nchar(addr_keys) >= 5]

  q_name <- normalize_text_key(name)
  q_addr <- str_sub(normalize_text_key(address), 1, 10)
  (nzchar(q_name) & q_name %in% name_keys) | (nchar(q_addr) >= 5 & q_addr %in% addr_keys)
}

decode_epoch_ms_date <- function(x) {
  v <- suppressWarnings(as.numeric(x))
  as.Date(as.POSIXct(v / 1000, origin = "1970-01-01", tz = "UTC"))
}

# Parse one IHDA PSHDP approval PDF using word x/y coordinates from pdftools::pdf_data().
parse_pshdp_pdf <- function(path, round_label, round_year, min_y, x_breaks, col_names, anchor_col) {
  words <- pdftools::pdf_data(path)[[1]] |>
    filter(y >= min_y) |>
    mutate(col = col_names[findInterval(x, x_breaks)])

  # Identify row centers from the anchor column (Housing Type or PID), merging nearby wrapped lines.
  anchor_y <- words |>
    filter(col == anchor_col) |>
    arrange(y) |>
    pull(y)
  stopifnot(length(anchor_y) > 0)
  row_y <- anchor_y[c(TRUE, diff(anchor_y) > 15)]

  words |>
    mutate(row_id = map_int(y, \(yi) which.min(abs(row_y - yi)))) |>
    filter(abs(y - row_y[row_id]) <= 18) |>
    arrange(row_id, y, x) |>
    summarise(text = str_squish(paste(text, collapse = " ")), .by = c(row_id, col)) |>
    pivot_wider(names_from = col, values_from = text) |>
    mutate(round = round_label, round_year = as.integer(round_year))
}

read_ihda_pshdp <- function(raw_dir = "data/raw/subsidized_il/ihda_psh",
                            county_lookup = il_county_lookup(),
                            ihda_lihtc = NULL) {
  specs <- list(
    list(file = "PSHDP_2021_Approvals.pdf", round = "2021 (Round VIII)", year = 2021L,
         min_y = 68, breaks = c(0, 140, 210, 265, 330, 400, 480, 680),
         cols = c("development", "city", "county_raw", "housing_type", "population", "approved_pshd", "sponsor", "contact"),
         anchor = "development"),
    list(file = "PSHDP_2022_Round_IX_Approvals.pdf", round = "2022 (Round IX)", year = 2022L,
         min_y = 70, breaks = c(0, 42, 150, 205, 255, 295, 350, 420, 540),
         cols = c("pid", "development", "city", "county_raw", "housing_type", "population", "approved_pshd", "sponsor", "contact"),
         anchor = "pid"),
    list(file = "PSHDP_2023_Round_X_Approvals.pdf", round = "2023 (Round X)", year = 2023L,
         min_y = 88, breaks = c(0, 110, 132, 235, 275, 325, 365, 420, 505),
         cols = c("set_aside", "pid", "development", "city", "county_raw", "housing_type", "population", "sponsor", "contact"),
         anchor = "pid"),
    list(file = "PSHDP_2025_Round_XI_Approvals.pdf", round = "2025 (Round XI)", year = 2025L,
         min_y = 68, breaks = c(0, 42, 162, 215, 268, 300, 355, 425, 545),
         cols = c("pid", "development", "city", "county_raw", "housing_type", "population", "approved_pshd", "sponsor", "contact"),
         anchor = "pid"),
    list(file = "PSHDP_2026_Round_XII_Approvals.pdf", round = "2026 (Round XII)", year = 2026L,
         min_y = 128, breaks = c(0, 110, 250, 308, 375, 440, 650),
         cols = c("pid", "development", "city", "county_raw", "housing_type", "sponsor", "contact"),
         anchor = "pid")
  )

  # Anchor on county_raw/housing_type consistently where development wraps; check 2021 via city/housing_type if needed.
  out <- map(specs, \(s) {
    parse_pshdp_pdf(file.path(raw_dir, s$file), s$round, s$year, s$min_y, s$breaks, s$cols, s$anchor)
  }) |>
    list_rbind() |>
    mutate(
      pid = if ("pid" %in% names(pick(everything()))) str_trim(pid) else NA_character_,
      development = str_squish(development),
      city = str_squish(city),
      county_raw = str_squish(county_raw),
      housing_type = str_to_upper(str_squish(housing_type)),
      is_new_construction = str_detect(housing_type, "\\bNEW\\b"),
      population = if ("population" %in% names(pick(everything()))) str_to_upper(str_squish(population)) else NA_character_,
      approved_pshd_amt = suppressWarnings(as.numeric(str_remove_all(approved_pshd, "[^0-9.]"))),
      sponsor = str_squish(sponsor),
      county_key = normalize_county_key(county_raw)
    ) |>
    left_join(county_lookup, by = "county_key", relationship = "many-to-one")

  stopifnot(!anyNA(out$county_fips), !anyNA(out$housing_type))

  out <- out |>
    mutate(
      region = assign_il_region(county_fips, city),
      in_ihda_lihtc = if (!is.null(ihda_lihtc)) match_ihda_lihtc(development, NA_character_, ihda_lihtc) else NA
    ) |>
    select(round, round_year, pid, development, city, county_fips, county_name, region,
           housing_type, is_new_construction, population, approved_pshd_amt, sponsor, in_ihda_lihtc) |>
    arrange(round_year, region, development)
  out
}

read_hud_home <- function(json_path = "data/raw/subsidized_il/hud/hud_home_il.json",
                          ihda_lihtc = NULL) {
  raw <- jsonlite::fromJSON(json_path, simplifyDataFrame = TRUE) |> as_tibble()
  raw |>
    transmute(
      id = as.character(ID),
      idis_activity_id = as.character(IDIS_ACTV_ID),
      grantee = str_squish(as.character(GRANTEE)),
      name = str_squish(as.character(NAME)),
      address = str_squish(as.character(ADDRESS)),
      city = str_squish(as.character(CITY)),
      zip = clean_zip5(ZIP),
      completed_date = as.Date(COMPLETED_DT, format = "%m/%d/%Y"),
      completed_year = as.integer(format(completed_date, "%Y")),
      total_units = as.numeric(TOTAL_UNITS),
      total_home_units = as.numeric(TOTAL_HOME_UNITS),
      total_home_fund = as.numeric(TOTAL_HOME_FUND),
      lat = as.numeric(LAT),
      lon = as.numeric(LON),
      in_ihda_lihtc = if (!is.null(ihda_lihtc)) match_ihda_lihtc(name, address, ihda_lihtc) else NA
    ) |>
    arrange(desc(completed_year), grantee, name)
}

classify_hud_mf_category <- function(program_type, has_assist, is_202_811, in_assisted) {
  p <- str_to_upper(coalesce(program_type, ""))
  case_when(
    in_assisted | has_assist == "Y" | is_202_811 == "Y" |
      str_detect(p, "202|811|SEC 8|HFDA/8|RAD|PRAC|PAC|LMSA|PD/8|515/8") ~ "Assisted (Sec 8/202/811/RAD)",
    str_detect(p, "542\\(C\\)|HFA RISK") ~ "HFA Risk Sharing (542c)",
    .default = "FHA-Insured Only (221d4/231/223f)"
  )
}

read_hud_mf <- function(raw_dir = "data/raw/subsidized_il/hud",
                        county_lookup = il_county_lookup(),
                        ihda_lihtc = NULL) {
  ast <- jsonlite::fromJSON(file.path(raw_dir, "hud_mf_assisted_il.json"), simplifyDataFrame = TRUE) |> as_tibble()
  ins <- jsonlite::fromJSON(file.path(raw_dir, "hud_mf_insured_il.json"), simplifyDataFrame = TRUE) |> as_tibble()
  pip <- jsonlite::fromJSON(file.path(raw_dir, "hud_mf_pipeline_il.json"), simplifyDataFrame = TRUE) |> as_tibble()

  extract_core <- function(df, src) {
    df |>
      transmute(
        property_id = as.character(PROPERTY_ID),
        source = src,
        property_name = str_squish(as.character(PROPERTY_NAME_TEXT)),
        address = str_squish(as.character(STD_ADDR)),
        city = str_squish(as.character(STD_CITY)),
        zip = clean_zip5(STD_ZIP5),
        county_fips = if_else(!is.na(CNTY2KX) & nzchar(str_trim(CNTY2KX)),
                              paste0("17", str_pad(str_trim(CNTY2KX), 3, pad = "0")), NA_character_),
        county_raw = str_squish(as.character(CNTY_NM2KX)),
        total_units = as.numeric(TOTAL_UNIT_COUNT),
        assisted_units = as.numeric(TOTAL_ASSISTED_UNIT_COUNT),
        program_type = str_squish(as.character(PROGRAM_TYPE1)),
        primary_financing_type = str_squish(as.character(PRIMARY_FINANCING_TYPE)),
        initial_endorsement_date = decode_epoch_ms_date(INITIAL_ENDORSEMENT_DATE),
        occupancy_date = decode_epoch_ms_date(OCCUPANCY_DATE),
        is_202_811 = as.character(IS_202_811_IND),
        has_active_assistance = as.character(HAS_ACTIVE_ASSISTANCE_IND),
        is_sec8_nc = as.character(IS_SEC8_OTHR_NW_CNSTRCTION_IND)
      )
  }

  combined <- bind_rows(
    extract_core(ast, "assisted"),
    extract_core(ins, "insured")
  ) |>
    mutate(in_assisted = source == "assisted") |>
    group_by(property_id) |>
    summarise(
      in_assisted = any(in_assisted),
      in_insured = any(source == "insured"),
      property_name = first(na.omit(property_name)),
      address = first(na.omit(address)),
      city = first(na.omit(city)),
      zip = first(na.omit(zip)),
      county_fips = first(na.omit(county_fips)),
      county_raw = first(na.omit(county_raw)),
      total_units = max(total_units, na.rm = TRUE),
      assisted_units = max(assisted_units, na.rm = TRUE),
      program_type = first(na.omit(program_type)),
      primary_financing_type = first(na.omit(primary_financing_type)),
      initial_endorsement_date = suppressWarnings(min(initial_endorsement_date, na.rm = TRUE)),
      occupancy_date = suppressWarnings(min(occupancy_date, na.rm = TRUE)),
      is_202_811 = first(na.omit(is_202_811)),
      has_active_assistance = first(na.omit(has_active_assistance)),
      is_sec8_nc = first(na.omit(is_sec8_nc)),
      .groups = "drop"
    ) |>
    mutate(
      total_units = if_else(is.infinite(total_units), NA_real_, total_units),
      assisted_units = if_else(is.infinite(assisted_units), NA_real_, assisted_units),
      initial_endorsement_date = if_else(is.infinite(initial_endorsement_date), as.Date(NA), initial_endorsement_date),
      occupancy_date = if_else(is.infinite(occupancy_date), as.Date(NA), occupancy_date)
    )

  pip_clean <- pip |>
    transmute(
      property_id = as.character(Property_ID),
      pip_name = str_squish(as.character(Property_Name)),
      pip_address = str_squish(as.character(Address)),
      pip_city = str_squish(as.character(City)),
      pip_zip = clean_zip5(Zip_Code),
      pip_county = str_squish(as.character(County)),
      pip_units = as.numeric(Total_Units),
      pip_assisted = as.numeric(Assisted_Units),
      in_pipeline = Production_Pipeline_Y_N == "Y",
      pipeline_status = str_squish(as.character(Project_Status)),
      pipeline_activity = str_squish(as.character(Activity)),
      pipeline_soa = str_squish(as.character(SOA_Category)),
      pipeline_lihtc = as.character(LIHTC_Y_N),
      pipeline_202_811 = as.character(F202_811_Y_N),
      pipeline_sec8 = as.character(Section_8_Y_N)
    ) |>
    distinct(property_id, .keep_all = TRUE)

  merged <- full_join(combined, pip_clean, by = "property_id") |>
    mutate(
      in_assisted = coalesce(in_assisted, FALSE),
      in_insured = coalesce(in_insured, FALSE),
      in_pipeline = coalesce(in_pipeline, FALSE),
      property_name = coalesce(property_name, pip_name),
      address = coalesce(address, pip_address),
      city = coalesce(city, pip_city),
      zip = coalesce(zip, pip_zip),
      total_units = if_else(coalesce(total_units, 0) > 0, total_units, pip_units),
      assisted_units = if_else(coalesce(assisted_units, 0) > 0, assisted_units, pip_assisted),
      county_key = normalize_county_key(coalesce(county_raw, pip_county))
    ) |>
    left_join(select(county_lookup, fips_lk = county_fips, county_name, county_key),
              by = "county_key", relationship = "many-to-one") |>
    mutate(
      county_fips = coalesce(county_fips, fips_lk),
      region = assign_il_region(county_fips, city),
      occupancy_year = as.integer(format(occupancy_date, "%Y")),
      initial_endorsement_year = as.integer(format(initial_endorsement_date, "%Y")),
      subsidy_category = classify_hud_mf_category(coalesce(program_type, pipeline_soa),
                                                  has_active_assistance,
                                                  coalesce(is_202_811, pipeline_202_811),
                                                  in_assisted),
      is_new_construction_program = str_detect(str_to_upper(coalesce(program_type, "")), "\\bNC\\b|221\\(D\\)\\(4\\)") |
        coalesce(pipeline_activity, "") == "New Construction" |
        coalesce(is_sec8_nc, "") == "Y",
      in_ihda_lihtc = if (!is.null(ihda_lihtc)) match_ihda_lihtc(property_name, address, ihda_lihtc) else NA
    ) |>
    select(property_id, property_name, address, city, zip, county_fips, county_name, region,
           subsidy_category, program_type, primary_financing_type, total_units, assisted_units,
           occupancy_date, occupancy_year, initial_endorsement_date, initial_endorsement_year,
           in_assisted, in_insured, in_pipeline, pipeline_status, pipeline_activity, pipeline_soa,
           is_new_construction_program, in_ihda_lihtc) |>
    arrange(desc(in_pipeline), desc(coalesce(occupancy_year, initial_endorsement_year)), property_name)
  merged
}

read_usda_rd <- function(json_path = "data/raw/subsidized_il/hud/hud_usda_rd_il.json",
                         county_lookup = il_county_lookup(),
                         ihda_lihtc = NULL) {
  raw <- jsonlite::fromJSON(json_path, simplifyDataFrame = TRUE) |> as_tibble()
  raw |>
    transmute(
      project_name = str_squish(as.character(PROJECT_NAME)),
      address = str_squish(coalesce(as.character(STD_ADDR), as.character(PRJ_ADDRESS_LINE1))),
      city = str_squish(coalesce(as.character(STD_CITY), as.character(PRJ_ADDRESS_CITY))),
      zip = clean_zip5(coalesce(STD_ZIP5, PRJ_ADDRESS_ZIP)),
      county_fips = if_else(!is.na(CNTY2KX) & nzchar(str_trim(CNTY2KX)),
                            paste0("17", str_pad(str_trim(CNTY2KX), 3, pad = "0")), NA_character_),
      rental_designation = str_squish(as.character(RENTAL_DESIGNATION)),
      effective_date = as.Date(EFFECTIVE_DATE, format = "%Y%m%d"),
      effective_year = as.integer(format(effective_date, "%Y")),
      total_units = as.integer(TOTAL_UNITS),
      ra_units = as.integer(RA_UNITS),
      hud_units = as.integer(HUD_UNITS),
      lat = as.numeric(LAT),
      lon = as.numeric(LON)
    ) |>
    left_join(select(county_lookup, county_fips, county_name), by = "county_fips", relationship = "many-to-one") |>
    mutate(
      region = assign_il_region(county_fips, city),
      in_ihda_lihtc = if (!is.null(ihda_lihtc)) match_ihda_lihtc(project_name, address, ihda_lihtc) else NA
    )
}

read_chicago_doh <- function(json_path = "data/raw/subsidized_il/chicago/chicago_affordable_rental.json",
                             ihda_lihtc = NULL) {
  raw <- jsonlite::fromJSON(json_path, simplifyDataFrame = TRUE) |> as_tibble()
  raw |>
    transmute(
      property_name = str_squish(as.character(property_name)),
      property_type = str_squish(as.character(property_type)),
      is_aro = str_to_upper(property_type) == "ARO",
      address = str_squish(as.character(address)),
      zip = clean_zip5(zip_code),
      community_area = str_squish(as.character(community_area)),
      community_area_number = as.integer(community_area_number),
      units = as.integer(units),
      management_company = str_squish(as.character(management_company)),
      lat = as.numeric(latitude),
      lon = as.numeric(longitude),
      in_ihda_lihtc = if (!is.null(ihda_lihtc)) match_ihda_lihtc(property_name, address, ihda_lihtc) else NA
    )
}
