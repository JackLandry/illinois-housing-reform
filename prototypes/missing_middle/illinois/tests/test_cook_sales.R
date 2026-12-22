library(testthat)
suppressPackageStartupMessages(library(tidyverse))
source(if (file.exists("../cook_sales_lib.R")) "../cook_sales_lib.R" else
  "prototypes/missing_middle/illinois/cook_sales_lib.R")

test_that("Cook PINs preserve leading zeroes and assessor classes stay distinct", {
  expect_equal(cook_pin14(c("01-02-003-004-0005", "bad")),
               c("01020030040005", NA_character_))
  expect_equal(cook_property_group(c("211", "212", "299", "203")),
               c("2-6 residential apartments", "2-6 mixed-use apartments",
                 "condominium", "single-residence assessment class"))
  expect_equal(cook_market_area(c("Chicago", " Oak Park ", NA_character_)),
               c("Chicago", "Suburban Cook", "City not reported"))
})

test_that("multiple assessment cards do not multiply a sale or imply unit area", {
  assessor <- tibble(
    pin = c("01020030040005", "01020030040005", "02020030040005"),
    class = c("211", "211", "203"), year = "2025",
    char_yrblt = "2023", char_bldg_sf = c("1800", "1800", "1600"),
    char_land_sf = c("3000", "3000", "5000"), char_beds = "3",
    char_fbath = "2", char_hbath = "0", char_apts = c("Two", "Two", "None"),
    char_use = c("Multi-Family", "Multi-Family", "Single-Family"),
    char_type_resd = "Two Story", char_gar1_area = "400",
    char_gar1_size = "2", char_gar1_att = "Attached", card = c("1", "2", "1"),
    pin_num_cards = c("2", "2", "1")
  ) |>
    clean_cook_assessor()
  collapsed <- collapse_cook_assessor(assessor)

  expect_equal(nrow(collapsed), 2)
  expect_true(is.na(collapsed$building_sf[collapsed$pin == "01020030040005"]))
  expect_equal(collapsed$building_sf[collapsed$pin == "02020030040005"], 1600)
})

test_that("transaction screens preserve ambiguity and link one filing once", {
  sales_raw <- tibble(
    declaration_id = c("sale-1", "sale-2", "sale-3"),
    status = "Recorded",
    date_recorded = "2024-06-01",
    line_1_county = "Cook",
    line_1_city = "Evanston",
    line_1_primary_pin = c("01-02-003-004-0005", "01-02-003-004-0005",
                           "02-02-003-004-0005"),
    line_2_total_parcels = c("1", "2", "1"),
    line_8_current_use = c("B", "D", "B"),
    line_8_current_number_of = c("1", "2", "1"),
    line_9_new_construction = "true",
    line_9_major_remodeling = "false",
    line_10b_sale_between_related = "false",
    line_10c_transfer_of_100 = "false",
    line_10d_court_ordered_sale = "false",
    line_10e_sale_in_lieu_of = "false",
    line_10f_condemnation = "false",
    line_10g_short_sale = "false",
    line_10h_bank_reo = "false",
    line_10i_auction_sale = "false",
    line_10q_sale_leaseback = "false",
    line_13_net_consideration = c("350000", "700000", "250000"),
    `_203_a_line_8_fair_reflection` = c("true", "true", NA_character_)
  )
  sales <- clean_cook_sales(sales_raw)
  assessor <- tibble(
    pin = c("01020030040005", "01020030040005", "02020030040005"),
    class = c("211", "211", "203"), year = "2025",
    char_yrblt = "2023", char_bldg_sf = c("1800", "1800", "1600"),
    char_land_sf = c("3000", "3000", "5000"), char_beds = "3",
    char_fbath = "2", char_hbath = "0", char_apts = c("Two", "Two", "None"),
    char_use = c("Multi-Family", "Multi-Family", "Single-Family"),
    char_type_resd = "Two Story", char_gar1_area = "400",
    char_gar1_size = "2", char_gar1_att = "Attached", card = c("1", "2", "1"),
    pin_num_cards = c("2", "2", "1")
  ) |>
    clean_cook_assessor()
  linked <- link_cook_sales(sales, assessor)

  expect_equal(nrow(linked), 3)
  expect_equal(linked$sale_screen, c(
    "screened; not independently verified",
    "not a verified single-parcel filing",
    "exception fields incomplete"
  ))
  expect_false(linked$exception_flag[3])
  expect_equal(linked$property_group[1], "2-6 residential apartments")
  expect_equal(linked$verification_status[1], "multi-unit record; what sold unresolved")
  expect_true(is.na(linked$building_sf[1]))
  expect_equal(nrow(clean_cook_sales(bind_rows(sales_raw, sales_raw))), 3)
})

test_that("review verification requires unit scope and a supporting reference", {
  review <- tibble(
    building_form = c("side-by-side duplex", "side-by-side duplex"),
    sold_scope = c("one dwelling", "whole building"),
    interior_area_scope = "one dwelling",
    evidence_reference = c("public permit card", "public permit card")
  )
  verified <- with(review, building_form == "side-by-side duplex" &
    sold_scope == "one dwelling" & interior_area_scope == "one dwelling" &
    !is.na(evidence_reference) & evidence_reference != "")
  expect_equal(verified, c(TRUE, FALSE))
})

test_that("permit wording produces leads, not verified building forms", {
  permits <- tibble(
    pin = c(
      "01-02-003-004-0005", "01020030040005",
      "02-02-003-004-0005", "bad"
    ),
    work_description = c(
      "NEW 2 DU APT BUILDING",
      "INTERIOR ALTERATIONS TO EXISTING DUPLEX",
      "4 UNIT BUILDING, DUPLEXED UP AND DOWN",
      "NEW 2 UNIT BUILDING"
    )
  )

  leads <- cook_permit_keyword_pins(permits) |> arrange(pin)

  expect_equal(leads$pin, c("01020030040005", "02020030040005"))
  expect_equal(leads$keyword_records, c(2L, 1L))
})
