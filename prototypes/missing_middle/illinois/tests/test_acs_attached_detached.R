library(testthat)
source(
  if (file.exists("../acs_attached_detached_lib.R")) {
    "../acs_attached_detached_lib.R"
  } else {
    "prototypes/missing_middle/illinois/acs_attached_detached_lib.R"
  },
  local = TRUE
)

test_that("ACS PUMA codes retain leading zeros and map to the planned groups", {
  expect_equal(
    puma_reporting_group(c("03151", "03118", "04307", "08904", "09300",
                           "09705", "11102", "19705", "00100")),
    c("Chicago", "Suburban Cook", "DuPage",
      rep("Kane, Kendall, Lake, McHenry and Will", 5),
      "Rest of Illinois")
  )
  expect_equal(puma_reporting_group("3151"), "Chicago")
  expect_identical(puma_reporting_group(NA_character_), NA_character_)
})
