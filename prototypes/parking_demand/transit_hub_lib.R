# Helper sourced by pop_act_coverage.R (tested in tests/test-transit-hubs.R). Returns the rail-type stations within `half_mile` metres of Illinois.
# GTFS route_type codes counted as rail: 0 tram/light rail, 1 subway/metro, 2 rail, 5 cable tram, 7 funicular, 12 monorail.
# Classify all-day GTFS stops for the parking-law footprint.
transit_hubs <- function(service, il, crs_m, half_mile) {
  rail_types <- c("0", "1", "2", "5", "7", "12")
  rail <- service |>
    dplyr::filter(route_type %in% rail_types) |>
    sf::st_as_sf(coords = c("lon", "lat"), crs = 4326, remove = FALSE) |>
    sf::st_transform(crs_m)
  rail <- rail[lengths(sf::st_is_within_distance(rail, il, dist = half_mile)) > 0, ] |>
    dplyr::distinct(feed, station_id, .keep_all = TRUE)
  rail
}

# Binary intersection keeps every route pair at a multi-route junction.
# Extract isolated points from mixed overlaps before splitting multipoints.
bus_crossings <- function(cl, stops, radius = 150) {
  xy <- sf::st_geometry(cl)
  g <- sf::st_intersection(xy, xy)
  idx <- attr(g, "idx")
  x <- sf::st_sf(i = idx[,1], j = idx[,2], geometry = g)
  x <- x[x$i < x$j & cl$key[x$i] != cl$key[x$j], ]
  x <- x[sf::st_geometry_type(x) %in% c("POINT","MULTIPOINT","GEOMETRYCOLLECTION"), ]
  if (any(sf::st_geometry_type(x) == "GEOMETRYCOLLECTION"))
    x <- sf::st_collection_extract(x, "POINT", warn = FALSE)
  x <- sf::st_cast(sf::st_cast(x, "MULTIPOINT", warn = FALSE), "POINT", warn = FALSE)
  coords <- lapply(xy, sf::st_coordinates)
  p <- sf::st_coordinates(x)
  angle <- vapply(seq_len(nrow(x)), function(k) {
    abs(sin(bearing_at(coords[[x$i[k]]], p[k,]) - bearing_at(coords[[x$j[k]]], p[k,])))
  }, numeric(1))
  x <- x[angle >= .5, ]
  near <- sf::st_intersects(sf::st_buffer(x, radius), stops)
  x$served <- vapply(seq_len(nrow(x)), function(k) {
    all(cl$key[c(x$i[k], x$j[k])] %in% stops$key[near[[k]]])
  }, logical(1))
  x
}
bearing_at <- function(coords, p, r = 100) {
  d <- sqrt((coords[, 1] - p[1])^2 + (coords[, 2] - p[2])^2); k <- which.min(d); n <- nrow(coords)
  lo <- max(c(1, which(d >= r & seq_len(n) < k))); hi <- min(c(n, which(d >= r & seq_len(n) > k)))
  atan2(coords[hi, 2] - coords[lo, 2], coords[hi, 1] - coords[lo, 1])
}
