lincoln_footprint_overlay <- function(footprints, parcels, min_overlap_sqft = 1) {
  if (!inherits(footprints, "sf") || !inherits(parcels, "sf")) {
    stop("Footprints and parcels must both be sf objects.")
  }
  if (is.na(sf::st_crs(footprints)) || sf::st_crs(footprints) != sf::st_crs(parcels)) {
    stop("Footprints and parcels must use the same known coordinate reference system.")
  }
  if (sf::st_is_longlat(footprints)) {
    stop("Footprint overlap areas require a projected coordinate reference system.")
  }
  if (!isTRUE(sf::st_crs(footprints)$epsg == 3435)) {
    stop("Footprint overlap areas are reported in square feet; use EPSG:3435.")
  }

  footprint_area_sqft <- as.numeric(sf::st_area(footprints))
  candidates <- sf::st_intersects(footprints, parcels)
  pairs <- tibble::tibble(
    footprint_index = rep(seq_along(candidates), lengths(candidates)),
    parcel_index = unlist(candidates, use.names = FALSE)
  )
  if (nrow(pairs) == 0) {
    return(tibble::tibble(
      footprint_id = integer(),
      Active = character(),
      FirstYear = integer(),
      LastYear = integer(),
      ESRICarto = character(),
      SourceData = character(),
      Notes = character(),
      footprint_area_sqft = double(),
      PIN = character(),
      SiteAddress = character(),
      overlap_area_sqft = double(),
      overlap_fraction = double()
    ))
  }

  pairs |>
    dplyr::mutate(
      overlap_area_sqft = purrr::map2_dbl(
        footprint_index,
        parcel_index,
        \(i, j) {
          intersection <- sf::st_intersection(
            sf::st_geometry(footprints)[i],
            sf::st_geometry(parcels)[j]
          )
          sum(as.numeric(sf::st_area(intersection)))
        }
      ),
      footprint_id = footprints$OBJECTID[footprint_index],
      Active = footprints$Active[footprint_index],
      FirstYear = footprints$FirstYear[footprint_index],
      LastYear = footprints$LastYear[footprint_index],
      ESRICarto = footprints$ESRICarto[footprint_index],
      SourceData = footprints$SourceData[footprint_index],
      Notes = footprints$Notes[footprint_index],
      footprint_area_sqft = footprint_area_sqft[footprint_index],
      PIN = as.character(parcels$PIN[parcel_index]),
      SiteAddress = as.character(parcels$SiteAddress[parcel_index]),
      overlap_fraction = overlap_area_sqft / footprint_area_sqft
    ) |>
    dplyr::filter(overlap_area_sqft > min_overlap_sqft) |>
    dplyr::select(
      footprint_id, Active, FirstYear, LastYear, ESRICarto, SourceData, Notes,
      footprint_area_sqft, PIN, SiteAddress, overlap_area_sqft, overlap_fraction
    )
}
