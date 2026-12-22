library(testthat)
library(dplyr)

source(
  if (file.exists("../collar_duplex_lib.R")) {
    "../collar_duplex_lib.R"
  } else {
    "prototypes/missing_middle/illinois/collar_duplex_lib.R"
  },
  local = TRUE
)
source(
  if (file.exists("../lincoln_valley_candidate_sales_lib.R")) {
    "../lincoln_valley_candidate_sales_lib.R"
  } else {
    "prototypes/missing_middle/illinois/lincoln_valley_candidate_sales_lib.R"
  },
  local = TRUE
)

test_that("sale links normalize PINs and retain one row per declaration", {
  screened_sales <- tibble(
    declaration_id = c("sale-22-a", "sale-23-a", "sale-23-b", "sale-21", "resale", "outside"),
    pin = c("00-001", "00002", "00003", "00004", "00005", "99999"),
    year = c(2022L, 2023L, 2023L, 2021L, 2023L, 2023L),
    new_construction = c(TRUE, TRUE, TRUE, TRUE, FALSE, TRUE)
  )
  parcel_pins <- tibble(pin = c("00001", "00002", "00003", "00004", "00005"))
  footprint_review <- tibble(
    pin = c("00001", "00002", "00003", "00004", "00005"),
    footprint_id = c("pair-a", "pair-a", "row-a", "pair-b", "pair-b"),
    footprint_lots = c(2L, 2L, 3L, 2L, 2L)
  )

  linked <- lincoln_valley_link_sales(screened_sales, parcel_pins, footprint_review)

  expect_equal(nrow(linked), 5L)
  expect_equal(anyDuplicated(linked$declaration_id), 0L)
  expect_false("outside" %in% linked$declaration_id)
  expect_equal(linked$pin[linked$declaration_id == "sale-22-a"], "00001")
})

test_that("two-parcel candidates are grouped by footprint and limited to 2022-23", {
  screened_sales <- tibble(
    declaration_id = c("sale-22-a", "sale-23-a", "sale-23-b", "sale-21", "resale"),
    pin = c("00001", "00002", "00003", "00004", "00005"),
    year = c(2022L, 2023L, 2023L, 2021L, 2023L),
    new_construction = c(TRUE, TRUE, TRUE, TRUE, FALSE)
  )
  parcel_pins <- tibble(pin = sprintf("%05d", 1:5))
  footprint_review <- tibble(
    pin = sprintf("%05d", 1:5),
    footprint_id = c("pair-a", "pair-a", "row-a", "pair-b", "pair-b"),
    footprint_lots = c(2L, 2L, 3L, 2L, 2L)
  )

  candidates <- lincoln_valley_link_sales(
    screened_sales,
    parcel_pins,
    footprint_review
  ) |>
    lincoln_valley_candidate_sales()

  expect_equal(candidates$declaration_id, c("sale-22-a", "sale-23-a"))
  expect_equal(candidates$footprint_id, c("pair-a", "pair-a"))
  expect_equal(candidates$candidate_transactions_on_footprint, c(2L, 2L))
})

test_that("sale joins reject duplicate declarations and parcel PINs", {
  screened_sales <- tibble(
    declaration_id = "sale-1",
    pin = "00001",
    year = 2023L,
    new_construction = TRUE
  )
  parcel_pins <- tibble(pin = "00001")
  footprint_review <- tibble(
    pin = "00001",
    footprint_id = "pair-a",
    footprint_lots = 2L
  )

  expect_error(
    lincoln_valley_link_sales(
      bind_rows(screened_sales, screened_sales),
      parcel_pins,
      footprint_review
    ),
    "duplicate declaration IDs"
  )
  expect_error(
    lincoln_valley_link_sales(
      screened_sales,
      bind_rows(parcel_pins, parcel_pins),
      footprint_review
    ),
    "Parcel PINs must be non-empty and unique"
  )
  expect_error(
    lincoln_valley_link_sales(
      screened_sales,
      parcel_pins,
      bind_rows(footprint_review, mutate(footprint_review, pin = "00-001"))
    ),
    "Footprint review PINs must be non-empty and unique"
  )
})
