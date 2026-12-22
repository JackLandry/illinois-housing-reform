lincoln_valley_link_sales <- function(screened_sales, parcel_pins, footprint_review) {
  require_columns <- function(data, columns, label) {
    missing <- setdiff(columns, names(data))
    if (length(missing) > 0) {
      stop(
        label, " is missing required columns: ",
        paste(missing, collapse = ", "),
        call. = FALSE
      )
    }
  }

  require_columns(
    screened_sales,
    c("declaration_id", "pin", "year", "new_construction"),
    "Screened sales"
  )
  require_columns(parcel_pins, "pin", "Parcel list")
  require_columns(footprint_review, c("pin", "footprint_id", "footprint_lots"), "Footprint review")

  screened_sales <- screened_sales |>
    dplyr::mutate(pin = collar_pin_digits(pin))
  parcel_pins <- parcel_pins |>
    dplyr::mutate(pin = collar_pin_digits(pin)) |>
    dplyr::select(pin)
  footprint_review <- footprint_review |>
    dplyr::mutate(pin = collar_pin_digits(pin))

  if (anyNA(screened_sales$declaration_id) || any(screened_sales$declaration_id == "")) {
    stop("Screened sales must have a declaration ID on every row.", call. = FALSE)
  }
  if (anyDuplicated(screened_sales$declaration_id)) {
    stop("Screened sales contain duplicate declaration IDs.", call. = FALSE)
  }
  if (anyNA(parcel_pins$pin) || any(parcel_pins$pin == "") || anyDuplicated(parcel_pins$pin)) {
    stop("Parcel PINs must be non-empty and unique after normalization.", call. = FALSE)
  }
  if (anyNA(footprint_review$pin) || any(footprint_review$pin == "") ||
      anyDuplicated(footprint_review$pin)) {
    stop("Footprint review PINs must be non-empty and unique after normalization.", call. = FALSE)
  }

  linked_sales <- screened_sales |>
    dplyr::inner_join(parcel_pins, by = "pin") |>
    dplyr::left_join(footprint_review, by = "pin")

  if (anyDuplicated(linked_sales$declaration_id)) {
    stop("The parcel and footprint joins duplicated a sale declaration.", call. = FALSE)
  }

  linked_sales
}

lincoln_valley_candidate_sales <- function(linked_sales) {
  required <- c(
    "declaration_id", "year", "new_construction", "footprint_id", "footprint_lots"
  )
  missing <- setdiff(required, names(linked_sales))
  if (length(missing) > 0) {
    stop(
      "Linked sales are missing required columns: ",
      paste(missing, collapse = ", "),
      call. = FALSE
    )
  }
  if (anyDuplicated(linked_sales$declaration_id)) {
    stop("Linked sales contain duplicate declaration IDs.", call. = FALSE)
  }

  linked_sales |>
    dplyr::filter(
      new_construction %in% TRUE,
      year %in% c(2022L, 2023L),
      !is.na(footprint_id),
      footprint_lots == 2L
    ) |>
    dplyr::group_by(footprint_id) |>
    dplyr::arrange(year, declaration_id, .by_group = TRUE) |>
    dplyr::mutate(candidate_transactions_on_footprint = dplyr::n()) |>
    dplyr::ungroup() |>
    dplyr::arrange(footprint_id, year, declaration_id)
}
