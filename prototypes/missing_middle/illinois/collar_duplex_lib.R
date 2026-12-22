collar_pin_digits <- function(x) {
  stringr::str_remove_all(as.character(x), "[^0-9]")
}

# Strings in assessor legal descriptions that name a duplex subdivision or label.
# This is a lead only: it does not say which building on the parcel sold, or its form.
collar_duplex_label <- function(...) {
  text <- stringr::str_to_upper(paste(..., sep = " "))
  stringr::str_detect(text, "DUPLEX")
}

# Plat or subdivision name before the lot designation. Kane's text embeds an
# assessor neighborhood label after "SUBDIVISION:", which is not used as the name.
collar_development_name <- function(county, legal) {
  legal <- stringr::str_squish(stringr::str_to_upper(dplyr::coalesce(legal, "")))
  name <- dplyr::if_else(
    rep(county, length.out = length(legal)) == "Kane",
    stringr::str_trim(stringr::str_extract(legal, "^.*?(?=\\s*(?::|\\bLOT\\b))")),
    stringr::str_trim(legal)
  )
  name <- stringr::str_remove(name, "\\s+(UNIT|PHASE|PH|ADDN|ADDITION)\\s*[#0-9A-Z]*$")
  dplyr::if_else(is.na(name) | name == "", "UNNAMED", name)
}

collar_screen_sales <- function(x) {
  exception_cols <- c(
    "line_10b_sale_between_related", "line_10c_transfer_of_100",
    "line_10d_court_ordered_sale", "line_10e_sale_in_lieu_of",
    "line_10f_condemnation", "line_10g_short_sale", "line_10h_bank_reo",
    "line_10i_auction_sale", "line_10q_sale_leaseback"
  )
  x |>
    dplyr::transmute(
      declaration_id = as.character(declaration_id),
      county = line_1_county,
      city = line_1_city,
      pin = collar_pin_digits(line_1_primary_pin),
      year = as.integer(substr(date_recorded, 1, 4)),
      price = suppressWarnings(as.numeric(line_13_net_consideration)),
      parcels = suppressWarnings(as.integer(line_2_total_parcels)),
      transfer_use = line_8_current_use,
      new_construction = tolower(line_9_new_construction) == "true",
      exception_flag = dplyr::if_any(
        dplyr::all_of(exception_cols), ~ dplyr::coalesce(tolower(.x) == "true", FALSE)
      ) | dplyr::coalesce(tolower(line_9_major_remodeling) == "true", FALSE) |
        dplyr::coalesce(tolower(`_203_a_line_8_fair_reflection`) == "false", FALSE)
    ) |>
    dplyr::filter(
      transfer_use == "B", !is.na(price), price > 0, parcels == 1L, !exception_flag,
      year >= 2021, year <= 2025
    ) |>
    dplyr::distinct(declaration_id, .keep_all = TRUE)
}
