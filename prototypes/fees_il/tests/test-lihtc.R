library(testthat)
library(tidyverse)

source(if (file.exists("../lihtc_lib.R")) "../lihtc_lib.R" else "prototypes/fees_il/lihtc_lib.R")

test_that("county normalization and regional assignment handle Illinois variants", {
  expect_equal(normalize_county_key(c("LA SALLE", "LaSalle County", "De Witt", "St. Clair")),
               c("LASALLE", "LASALLE", "DEWITT", "STCLAIR"))

  expect_equal(
    assign_il_region(c("17031", "17031", "17031", "17043", "17019"),
                     c("Chicago", "CHICAGO ", "Oak Park", "Naperville", "Urbana")),
    c("Chicago", "Chicago", "Suburban Cook", "Collar", "Other Illinois")
  )
})

test_that("construction classification separates new builds from rehab and acquisition", {
  expect_equal(
    classify_ihda_construction(c("NEW", "NEW, REHAB", "ACQUISITION, REHAB, NEW", "REHAB", "SUBST REHAB", "N/A", NA)),
    c("new_only", "new_and_other", "new_and_other", "rehab_or_acq", "rehab_or_acq", "unknown", "unknown")
  )
})

test_that("twinned-address flag detects 4%/9% pairs at the same street address without flagging TBD", {
  df <- tibble(
    credit_type = c("4%", "9%", "4%", "9%", "4%", "9%"),
    address = c("3959 N. Lincoln Ave", "3959 N. Lincoln Ave.", "100 Main St", "100 Main St", "TBD", "TBD"),
    city = c("Chicago", "Chicago", "Peoria", "Peoria", "Springfield", "Springfield"),
    board_year = c(2024L, 2026L, 2005L, 2024L, 2024L, 2024L),
    closing_year = NA_integer_,
    ppa_year = NA_integer_
  )
  flagged <- flag_twinned_addresses(df, max_year_gap = 3L)
  expect_equal(flagged$same_address_other_credit, c(TRUE, TRUE, FALSE, FALSE, FALSE, FALSE))
})

test_that("HUD year decoder turns 8888 and 9999 sentinel codes into NA", {
  expect_equal(decode_hud_year(c("2020", "8888", "9999", "", NA)), c(2020L, NA_integer_, NA_integer_, NA_integer_, NA_integer_))
})

test_that("cleaned IL LIHTC CSVs exist and pass basic integrity invariants when present", {
  ihda_path <- if (file.exists("../data/il_lihtc_ihda.csv")) "../data/il_lihtc_ihda.csv" else "prototypes/fees_il/data/il_lihtc_ihda.csv"
  hud_path <- if (file.exists("../data/il_lihtc_hud.csv")) "../data/il_lihtc_hud.csv" else "prototypes/fees_il/data/il_lihtc_hud.csv"
  skip_if_not(file.exists(ihda_path) && file.exists(hud_path))

  ihda <- read_csv(ihda_path, show_col_types = FALSE)
  expect_gt(nrow(ihda), 1300)
  expect_false(anyNA(ihda$county_fips))
  expect_false(anyNA(ihda$region))
  expect_true(all(ihda$units > 0))
  expect_setequal(unique(ihda$credit_type), c("4%", "9%"))

  hud <- read_csv(hud_path, show_col_types = FALSE)
  expect_gt(nrow(hud), 1400)
  expect_true(all(hud$allocating_agency %in% c("IHDA", "Chicago DOH", "Other")))
  expect_false(any(hud$yr_pis %in% c(8888, 9999), na.rm = TRUE))
})
