cook_pin14 <- function(x) {
  pin <- stringr::str_remove_all(as.character(x), "[^0-9]")
  dplyr::if_else(stringr::str_detect(pin, "^[0-9]{14}$"), pin, NA_character_)
}

cook_pin_formatted <- function(x) {
  pin <- cook_pin14(x)
  dplyr::if_else(
    is.na(pin),
    NA_character_,
    paste0(
      substr(pin, 1, 2), "-", substr(pin, 3, 4), "-", substr(pin, 5, 7),
      "-", substr(pin, 8, 10), "-", substr(pin, 11, 14)
    )
  )
}

cook_property_group <- function(class) {
  dplyr::case_when(
    class == "211" ~ "2-6 residential apartments",
    class == "212" ~ "2-6 mixed-use apartments",
    class == "295" ~ "row or townhouse",
    class == "299" ~ "condominium",
    class == "210" ~ "older townhouse",
    class %in% c("202", "203", "204", "205", "206", "207", "208", "209",
                 "234", "278") ~ "single-residence assessment class",
    .default = "other or unknown"
  )
}

cook_market_area <- function(city) {
  city <- toupper(stringr::str_trim(as.character(city)))
  dplyr::case_when(
    city == "CHICAGO" ~ "Chicago",
    is.na(city) | city == "" ~ "City not reported",
    .default = "Suburban Cook"
  )
}

clean_cook_assessor <- function(x) {
  required <- c(
    "pin", "class", "year", "char_yrblt", "char_bldg_sf", "char_land_sf",
    "char_beds", "char_fbath", "char_hbath", "char_apts", "char_use",
    "char_type_resd", "char_gar1_area", "char_gar1_size", "char_gar1_att",
    "card", "pin_num_cards"
  )
  stopifnot(all(required %in% names(x)))

  x |>
    dplyr::transmute(
      pin = cook_pin14(pin),
      class = as.character(class),
      tax_year = suppressWarnings(as.integer(year)),
      year_built = suppressWarnings(as.integer(as.numeric(char_yrblt))),
      building_sf = suppressWarnings(as.numeric(char_bldg_sf)),
      land_sf = suppressWarnings(as.numeric(char_land_sf)),
      bedrooms = suppressWarnings(as.numeric(char_beds)),
      full_baths = suppressWarnings(as.numeric(char_fbath)),
      half_baths = suppressWarnings(as.numeric(char_hbath)),
      apartment_label = as.character(char_apts),
      assessor_use = as.character(char_use),
      residence_type = as.character(char_type_resd),
      garage_area = suppressWarnings(as.numeric(char_gar1_area)),
      garage_size = as.character(char_gar1_size),
      garage_attached = as.character(char_gar1_att),
      card = as.character(card),
      pin_card_count = suppressWarnings(as.integer(pin_num_cards))
    ) |>
    dplyr::filter(!is.na(pin)) |>
    dplyr::mutate(property_group = cook_property_group(class))
}

summarize_cook_assessor <- function(x) {
  x |>
    dplyr::summarise(
      records = dplyr::n(),
      distinct_pins = dplyr::n_distinct(pin),
      multi_card_pins = dplyr::n_distinct(pin[duplicated(pin) | duplicated(pin, fromLast = TRUE)]),
      .by = c(class, property_group, assessor_use, apartment_label)
    ) |>
    dplyr::arrange(class, assessor_use, apartment_label)
}

collapse_cook_assessor <- function(x) {
  x |>
    dplyr::summarise(
      card_records = dplyr::n(),
      card_count = dplyr::n_distinct(card),
      class = dplyr::if_else(dplyr::n_distinct(class) == 1, dplyr::first(class), NA_character_),
      property_group = dplyr::if_else(
        dplyr::n_distinct(class) == 1,
        cook_property_group(dplyr::first(class)),
        "multiple classes / review"
      ),
      year_built = dplyr::if_else(
        dplyr::n_distinct(year_built, na.rm = TRUE) == 1,
        dplyr::first(stats::na.omit(year_built), default = NA_integer_),
        NA_integer_
      ),
      building_sf = dplyr::if_else(card_records == 1, dplyr::first(building_sf), NA_real_),
      land_sf = dplyr::if_else(card_records == 1, dplyr::first(land_sf), NA_real_),
      bedrooms = dplyr::if_else(card_records == 1, dplyr::first(bedrooms), NA_real_),
      full_baths = dplyr::if_else(card_records == 1, dplyr::first(full_baths), NA_real_),
      half_baths = dplyr::if_else(card_records == 1, dplyr::first(half_baths), NA_real_),
      apartment_label = dplyr::if_else(
        dplyr::n_distinct(apartment_label, na.rm = TRUE) == 1,
        dplyr::first(stats::na.omit(apartment_label), default = NA_character_),
        NA_character_
      ),
      assessor_use = dplyr::if_else(
        dplyr::n_distinct(assessor_use, na.rm = TRUE) == 1,
        dplyr::first(stats::na.omit(assessor_use), default = NA_character_),
        NA_character_
      ),
      garage_area = dplyr::if_else(card_records == 1, dplyr::first(garage_area), NA_real_),
      garage_size = dplyr::if_else(card_records == 1, dplyr::first(garage_size), NA_character_),
      garage_attached = dplyr::if_else(
        card_records == 1,
        dplyr::first(garage_attached),
        NA_character_
      ),
      class_use_disagreement = dplyr::n_distinct(class) == 1 &&
        dplyr::first(class) %in% c("211", "212") &&
        any(assessor_use == "Single-Family", na.rm = TRUE),
      .by = pin
    )
}

clean_cook_sales <- function(x) {
  required <- c(
    "declaration_id", "status", "date_recorded", "line_1_county", "line_1_city",
    "line_1_primary_pin", "line_2_total_parcels", "line_8_current_use",
    "line_8_current_number_of", "line_9_new_construction",
    "line_9_major_remodeling", "line_10b_sale_between_related",
    "line_10c_transfer_of_100", "line_10d_court_ordered_sale",
    "line_10e_sale_in_lieu_of", "line_10f_condemnation",
    "line_10g_short_sale", "line_10h_bank_reo", "line_10i_auction_sale",
    "line_10q_sale_leaseback", "line_13_net_consideration",
    "_203_a_line_8_fair_reflection"
  )
  stopifnot(all(required %in% names(x)))

  exception_fields <- c(
    "line_10b_sale_between_related", "line_10c_transfer_of_100",
    "line_10d_court_ordered_sale", "line_10e_sale_in_lieu_of",
    "line_10f_condemnation", "line_10g_short_sale", "line_10h_bank_reo",
    "line_10i_auction_sale", "line_10q_sale_leaseback"
  )
  x |>
    dplyr::transmute(
      declaration_id = as.character(declaration_id),
      filing_status = as.character(status),
      date_recorded = as.Date(substr(as.character(date_recorded), 1, 10)),
      year = as.integer(format(date_recorded, "%Y")),
      county = as.character(line_1_county),
      city = as.character(line_1_city),
      pin = cook_pin14(line_1_primary_pin),
      parcels = suppressWarnings(as.integer(line_2_total_parcels)),
      transfer_use = as.character(line_8_current_use),
      reported_units = suppressWarnings(as.numeric(line_8_current_number_of)),
      new_construction = tolower(as.character(line_9_new_construction)) == "true",
      major_remodel_reported = as.character(line_9_major_remodeling),
      major_remodel = tolower(as.character(line_9_major_remodeling)) == "true",
      price = suppressWarnings(as.numeric(line_13_net_consideration)),
      fair_reflection = as.character(`_203_a_line_8_fair_reflection`),
      dplyr::across(dplyr::all_of(exception_fields), as.character)
    ) |>
    dplyr::mutate(
      exception_flag = dplyr::if_any(
        dplyr::all_of(exception_fields),
        ~ dplyr::coalesce(tolower(.x) == "true", FALSE)
      ) | dplyr::coalesce(major_remodel, FALSE) |
        dplyr::coalesce(tolower(fair_reflection) == "false", FALSE),
      exception_fields_complete = dplyr::if_all(
        dplyr::all_of(exception_fields),
        ~ !is.na(.x) & tolower(.x) %in% c("true", "false")
      ) & !is.na(major_remodel_reported) &
        tolower(major_remodel_reported) %in% c("true", "false") &
        !is.na(fair_reflection),
      sale_screen = dplyr::case_when(
        is.na(price) | price <= 0 ~ "nonpositive or missing price",
        is.na(parcels) | parcels != 1L ~ "not a verified single-parcel filing",
        exception_flag ~ "reported exception",
        !exception_fields_complete ~ "exception fields incomplete",
        .default = "screened; not independently verified"
      )
    ) |>
    dplyr::filter(!is.na(declaration_id)) |>
    dplyr::distinct(declaration_id, .keep_all = TRUE)
}

link_cook_sales <- function(sales, assessor) {
  assessor_pin <- collapse_cook_assessor(assessor)
  stopifnot(!anyDuplicated(assessor_pin$pin), !anyDuplicated(sales$declaration_id))

  sales |>
    dplyr::left_join(assessor_pin, by = "pin", relationship = "many-to-one") |>
    dplyr::mutate(
      market_area = cook_market_area(city),
      build_year_match = !is.na(year_built) & year >= year_built & year <= year_built + 2L,
      multiunit_assessment = transfer_use %in% c("D", "E") |
        property_group %in% c("2-6 residential apartments", "2-6 mixed-use apartments"),
      verification_status = dplyr::case_when(
        is.na(class) ~ "no unique 2025 assessor class",
        multiunit_assessment ~ "multi-unit record; what sold unresolved",
        transfer_use == "B" & parcels == 1L ~ "individual-home candidate; form unverified",
        .default = "requires manual review"
      )
    )
}

summarize_cook_sales <- function(x) {
  x |>
    dplyr::summarise(
      filings = dplyr::n(),
      positive_price = sum(!is.na(price) & price > 0),
      single_parcel = sum(!is.na(parcels) & parcels == 1L),
      assessor_linked = sum(!is.na(class)),
      building_year_linked = sum(build_year_match, na.rm = TRUE),
      unresolved_form = sum(
        verification_status != "individual-home candidate; form unverified",
        na.rm = TRUE
      ),
      .by = c(market_area, year, transfer_use, new_construction, property_group,
              verification_status)
    ) |>
    dplyr::arrange(market_area, year, transfer_use, property_group,
                   verification_status)
}

screen_cook_inventory <- function(x) {
  x |>
    dplyr::summarise(
      filings = dplyr::n(),
      .by = c(year, transfer_use, reported_units, parcels, new_construction)
    ) |>
    dplyr::arrange(year, transfer_use, reported_units, parcels, new_construction)
}

cook_permit_keyword_pins <- function(x) {
  required <- c("pin", "work_description")
  stopifnot(all(required %in% names(x)))

  x |>
    dplyr::mutate(
      pin = cook_pin14(pin),
      description = stringr::str_to_upper(dplyr::coalesce(work_description, ""))
    ) |>
    dplyr::filter(
      !is.na(pin),
      stringr::str_detect(
        description,
        "DUPLEX|TWO[- ]?FAMILY|2[- ]?FAMILY|2 DU|TWO DU|2 UNIT"
      )
    ) |>
    dplyr::summarise(keyword_records = dplyr::n(), .by = pin)
}
