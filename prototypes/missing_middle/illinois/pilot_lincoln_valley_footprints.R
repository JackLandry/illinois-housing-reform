# EXPLORATORY -- overlays Kane County footprints and parcels for Lincoln Valley.
# Parcel-level data and the manual review queue stay in gitignored data/cache.
suppressPackageStartupMessages({
  library(tidyverse)
  library(sf)
  library(httr2)
})

source("prototypes/missing_middle/illinois/lincoln_valley_footprint_lib.R")

cache_dir <- "data/cache/missing_middle_collar"
out_dir <- "prototypes/missing_middle/illinois/output"
dir.create(cache_dir, recursive = TRUE, showWarnings = FALSE)
dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)

download_geojson <- function(url, params, path) {
  if (file.exists(path) && Sys.getenv("REFRESH") != "1") {
    return(invisible(NULL))
  }

  tmp <- tempfile(tmpdir = dirname(path), fileext = ".geojson")
  on.exit(unlink(tmp), add = TRUE)
  req <- do.call(req_url_query, c(list(request(url)), params))
  req |>
    req_timeout(240) |>
    req_retry(max_tries = 3) |>
    req_perform(path = tmp)
  stopifnot(file.size(tmp) > 100, file.rename(tmp, path))
}

parcel_url <- paste0(
  "https://gistech.countyofkane.org/arcgis/rest/services/",
  "KanePINList/MapServer/0/query"
)
parcel_geojson <- file.path(cache_dir, "lincoln_valley_parcels.geojson")
download_geojson(
  parcel_url,
  list(
    where = "UPPER(LegalDesc) LIKE '%LINCOLN VALLEY%'",
    outFields = "PIN,LegalDesc,SiteAddress,UseCode",
    returnGeometry = "true",
    outSR = "3435",
    f = "geojson"
  ),
  parcel_geojson
)
parcels <- st_read(parcel_geojson, quiet = TRUE) |>
  st_make_valid() |>
  st_transform(3435) |>
  mutate(PIN = as.character(PIN))
stopifnot(nrow(parcels) > 0, !anyDuplicated(parcels$PIN))

bbox <- st_bbox(parcels)
geometry <- jsonlite::toJSON(
  list(
    xmin = unname(bbox["xmin"]),
    ymin = unname(bbox["ymin"]),
    xmax = unname(bbox["xmax"]),
    ymax = unname(bbox["ymax"]),
    spatialReference = list(wkid = 3435)
  ),
  auto_unbox = TRUE,
  digits = 12
) |>
  as.character()

footprint_url <- paste0(
  "https://services1.arcgis.com/oRKmdBXD6EbdmVgJ/ArcGIS/rest/services/",
  "KaneCo_IL_BuildingFootprints/FeatureServer/0/query"
)
spatial_params <- list(
  where = "1=1",
  geometry = geometry,
  geometryType = "esriGeometryEnvelope",
  inSR = "3435",
  spatialRel = "esriSpatialRelIntersects"
)
count_request <- do.call(
  req_url_query,
  c(list(request(footprint_url)), spatial_params,
    list(returnCountOnly = "true", f = "json"))
)
footprint_count <- count_request |>
  req_timeout(240) |>
  req_retry(max_tries = 3) |>
  req_perform() |>
  resp_body_json(simplifyVector = TRUE) |>
  pluck("count")
stopifnot(footprint_count <= 2000)

footprint_geojson <- file.path(cache_dir, "lincoln_valley_footprints.geojson")
download_geojson(
  footprint_url,
  c(
    spatial_params,
    list(
      outFields = paste(
        "OBJECTID,FPId,Active,FirstYear,LastYear,ESRICarto,",
        "SourceData,Notes,Shape__Area"
      ),
      returnGeometry = "true",
      outSR = "3435",
      resultRecordCount = as.character(footprint_count),
      f = "geojson"
    )
  ),
  footprint_geojson
)
footprints <- st_read(footprint_geojson, quiet = TRUE) |>
  st_make_valid() |>
  st_transform(3435)
stopifnot(nrow(footprints) == footprint_count)

overlay <- lincoln_footprint_overlay(footprints, parcels)
residential <- overlay |>
  filter(Active == "Yes", ESRICarto == "General/Residential")
material_links <- residential |>
  filter(overlap_fraction >= 0.10)

footprint_lot_counts <- material_links |>
  distinct(footprint_id, PIN) |>
  count(footprint_id, name = "lot_count")
footprint_lot_summary <- footprint_lot_counts |>
  mutate(
    relation = case_when(
      lot_count == 1 ~ "Material overlap with one parcel",
      lot_count == 2 ~ "Material overlap with two parcels",
      .default = "Material overlap with three or more parcels"
    )
  ) |>
  count(relation, name = "n")

residential_per_parcel <- residential |>
  distinct(PIN, footprint_id) |>
  count(PIN, name = "residential_footprints")
main_candidates <- material_links |>
  arrange(desc(overlap_area_sqft)) |>
  distinct(PIN, .keep_all = TRUE) |>
  left_join(
    footprint_lot_counts |> rename(footprint_lots = lot_count),
    by = "footprint_id"
  ) |>
  select(
    PIN, SiteAddress, footprint_id, FirstYear, LastYear, ESRICarto, SourceData, Notes,
    footprint_area_sqft, overlap_area_sqft, overlap_fraction, footprint_lots
  )

review_queue <- parcels |>
  st_drop_geometry() |>
  left_join(main_candidates, by = c("PIN", "SiteAddress")) |>
  left_join(residential_per_parcel, by = "PIN") |>
  mutate(
    residential_footprints = coalesce(residential_footprints, 0L),
    review_status = if_else(
      is.na(footprint_id),
      "No material residential footprint link; imagery and parcel history unresolved",
      "Candidate only; verify building form, outbuildings, date and unit count"
    )
  )
write_csv(
  review_queue,
  file.path(cache_dir, "lincoln_valley_footprint_review.csv")
)

summary_rows <- bind_rows(
  tibble(
    metric = c(
      "Parcel polygons returned",
      "Footprint polygons in parcel bounding rectangle",
      "Residential footprint polygons in bounding rectangle",
      "Residential footprints with positive parcel overlap",
      "Residential parcels with a material footprint candidate",
      "Parcels without a material residential footprint candidate",
      "Residential parcels with multiple intersecting footprints",
      "Residential footprints with FirstYear populated",
      "Residential footprints with FirstYear missing",
      "Residential footprints with LastYear populated"
    ),
    category = "All",
    n = c(
      nrow(parcels),
      nrow(footprints),
      sum(footprints$Active == "Yes" & footprints$ESRICarto == "General/Residential", na.rm = TRUE),
      n_distinct(residential$footprint_id),
      n_distinct(main_candidates$PIN),
      nrow(parcels) - n_distinct(main_candidates$PIN),
      sum(residential_per_parcel$residential_footprints > 1),
      n_distinct(residential$footprint_id[!is.na(residential$FirstYear)]),
      n_distinct(residential$footprint_id[is.na(residential$FirstYear)]),
      n_distinct(residential$footprint_id[!is.na(residential$LastYear)])
    ),
    notes = c(
      "Current parcel layer; legal-description match.",
      "Bounding rectangle used to limit the county footprint query.",
      "County cartographic class; not independently verified as a dwelling.",
      "Intersections with positive area greater than one square foot.",
      "Largest material residential overlap selected per parcel as a review candidate.",
      "Not proof of a missing building; could reflect incomplete coverage or common land.",
      "Smaller structures may be garages or other outbuildings.",
      "FirstYear meaning is not documented in the service metadata.",
      "Year coverage is unresolved.",
      "LastYear meaning is not documented in the service metadata."
    )
  ),
  parcels |>
    st_drop_geometry() |>
    count(UseCode, name = "n") |>
    transmute(
      metric = "Parcel use code",
      category = coalesce(as.character(UseCode), "Unknown"),
      n,
      notes = "Kane County current parcel-layer attribute."
    ),
  footprint_lot_summary |>
    transmute(
      metric = "Residential footprint material parcel links",
      category = relation,
      n,
      notes = "Screening relation only; not a verified duplex or townhouse classification."
    ),
  residential |>
    distinct(footprint_id, FirstYear) |>
    mutate(category = coalesce(as.character(FirstYear), "Unknown")) |>
    count(category, name = "n") |>
    transmute(
      metric = "Residential footprint FirstYear field",
      category,
      n,
      notes = "Field meaning is unverified; not used as construction year."
    )
)
write_csv(summary_rows, file.path(out_dir, "pilot_lincoln_valley_footprints.csv"))

print(summary_rows)
