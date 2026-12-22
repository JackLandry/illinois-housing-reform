library(testthat)
library(sf)
library(dplyr)
source(
  if (file.exists("../lincoln_valley_footprint_lib.R")) {
    "../lincoln_valley_footprint_lib.R"
  } else {
    "prototypes/missing_middle/illinois/lincoln_valley_footprint_lib.R"
  },
  local = TRUE
)

test_that("footprint links require positive parcel overlap and use square feet", {
  parcels <- st_sf(
    PIN = c("parcel-a", "parcel-b"),
    SiteAddress = c("address-a", "address-b"),
    geometry = st_sfc(
      st_polygon(list(rbind(c(0, 0), c(10, 0), c(10, 10), c(0, 10), c(0, 0)))),
      st_polygon(list(rbind(c(10, 0), c(20, 0), c(20, 10), c(10, 10), c(10, 0)))),
      crs = 3435
    )
  )
  footprints <- st_sf(
    OBJECTID = c(1L, 2L),
    Active = "Yes",
    FirstYear = 2020L,
    LastYear = NA_integer_,
    ESRICarto = "General/Residential",
    SourceData = NA_character_,
    Notes = NA_character_,
    geometry = st_sfc(
      st_polygon(list(rbind(c(7, 2), c(13, 2), c(13, 8), c(7, 8), c(7, 2)))),
      st_polygon(list(rbind(c(2, 2), c(10, 2), c(10, 8), c(2, 8), c(2, 2)))),
      crs = 3435
    )
  )

  links <- lincoln_footprint_overlay(footprints, parcels)

  expect_equal(
    links |> filter(footprint_id == 1) |> arrange(PIN) |> pull(overlap_area_sqft),
    c(18, 18)
  )
  expect_equal(
    links |> filter(footprint_id == 2) |> pull(PIN),
    "parcel-a"
  )
})

test_that("overlay rejects geographic coordinates for area comparisons", {
  parcels <- st_sf(
    PIN = "parcel-a",
    SiteAddress = "address-a",
    geometry = st_sfc(
      st_polygon(list(rbind(c(0, 0), c(1, 0), c(1, 1), c(0, 1), c(0, 0)))),
      crs = 4326
    )
  )
  footprints <- parcels |>
    dplyr::mutate(
      OBJECTID = 1L,
      Active = "Yes",
      FirstYear = 2020L,
      LastYear = NA_integer_,
      ESRICarto = "General/Residential",
      SourceData = NA_character_,
      Notes = NA_character_
    )

  expect_error(
    lincoln_footprint_overlay(footprints, parcels),
    "projected coordinate reference system"
  )
})

test_that("overlap areas require the county's projected square-foot CRS", {
  parcels <- st_sf(
    PIN = "parcel-a",
    SiteAddress = "address-a",
    geometry = st_sfc(
      st_polygon(list(rbind(c(0, 0), c(1, 0), c(1, 1), c(0, 1), c(0, 0)))),
      crs = 3857
    )
  )
  footprints <- parcels |>
    dplyr::mutate(
      OBJECTID = 1L,
      Active = "Yes",
      FirstYear = 2020L,
      LastYear = NA_integer_,
      ESRICarto = "General/Residential",
      SourceData = NA_character_,
      Notes = NA_character_
    )

  expect_error(
    lincoln_footprint_overlay(footprints, parcels),
    "use EPSG:3435"
  )
})
