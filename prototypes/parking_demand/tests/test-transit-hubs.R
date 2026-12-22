library(testthat)
library(dplyr)
library(sf)

root <- if (file.exists("prototypes/parking_demand/transit_hub_lib.R")) "." else "../../.."
source(file.path(root, "prototypes/parking_demand/transit_hub_lib.R"))
source(file.path(root, "prototypes/transit_frequency_il/gtfs_clean.R"))

test_that("rail includes intercity stations but excludes ferries and distant stations", {
  service <- tibble::tribble(
    ~feed, ~station_id, ~stop_name, ~lat, ~lon, ~route_type,
    "amtrak", "rail", "Train", 41, -87, "2",
    "bus", "bus", "Bus", 41, -87.003, "3",
    "ferry", "near", "Near", 41, -87.0035, "4",
    "amtrak", "outside", "Outside", 41, -88, "2"
  )
  il <- st_as_sfc(st_bbox(c(xmin = -87.02, ymin = 40.99, xmax = -86.99, ymax = 41.01), crs = 4326)) |>
    st_transform(26916)
  hubs <- transit_hubs(service, il, 26916, 804.672)
  expect_equal(hubs$station_id, "rail")
})

test_that("stale long-running feeds choose a typical weekday near the reference", {
  g <- list(
    calendar = tibble::tibble(service_id = "1", start_date = "20200101", end_date = "20991231",
                              wednesday = "1"),
    calendar_dates = tibble::tibble(service_id = "1", date = "20261118", exception_type = "2"),
    trips = tibble::tibble(service_id = "1")
  )
  result <- pick_date(g, as.Date("2026-11-18"))
  expect_true(result$stale)
  expect_equal(abs(as.numeric(result$date - as.Date("2026-11-18"))), 7)
})

test_that("all-day station inventory retains drop-off-only stations", {
  g <- list(
    calendar = tibble::tibble(service_id = "1", start_date = "20260101", end_date = "20261231",
                              wednesday = "1"),
    calendar_dates = NULL,
    trips = tibble::tibble(service_id = "1", trip_id = "t", route_id = "r", direction_id = "0"),
    stop_times = tibble::tibble(trip_id = "t", stop_id = c("a", "b"), stop_sequence = c("1", "2"),
                                departure_time = c("10:00:00", "11:00:00"), pickup_type = c("0", "1")),
    stops = tibble::tibble(stop_id = c("a", "b")),
    frequencies = NULL
  )
  expect_equal(stop_events(g, as.Date("2026-11-18"))$station_id, "a")
  expect_equal(stop_events(g, as.Date("2026-11-18"), include_dropoff_only = TRUE)$station_id, c("a", "b"))
})

test_that("all crossings survive and each route needs its own nearby stop", {
  lines <- st_as_sf(data.frame(key = c("a","b","c"), wkt = c(
    "LINESTRING (-500 0, 1000 0)",
    "LINESTRING (0 -500, 0 500, 600 500, 600 -500)",
    "LINESTRING (-500 -500, 500 500)")), wkt = "wkt", crs = 26916)
  stops <- st_as_sf(data.frame(key = c("a","b","c","a","other"),
    x = c(0,0,0,600,600), y = c(0,100,0,0,0)), coords = c("x","y"), crs = 26916)
  x <- bus_crossings(lines, stops)
  expect_equal(sum(st_coordinates(x)[,1] == 0 & x$served), 3)
  ab <- x[x$i == 1 & x$j == 2, ]
  expect_equal(nrow(ab), 2)
  expect_equal(ab$served, st_coordinates(ab)[,1] == 0)
})
