# Pull SCAG 2024 single-family parcel polygons for the six SCAG counties (California training side only).
#
# Purpose: true lot boundaries to test the parcel-free Voronoi lot proxy (lot_features.py) and to build parcel-based
# lot features for California. Illinois predictions must NOT use parcels (challenge requirement); this file never
# feeds the Illinois side.
#
# Source: SCAG Local Data Exchange, Existing Land Use 2024 map services (public ArcGIS REST), one per county:
#   https://maps.scag.ca.gov/scaggis/rest/services/LDX/Existinglanduse_poly_<LA|OR|RV|SB|VN|IM>/MapServer/0
# Kept: parcels whose 2024 land use LU24 is single-family (1110-1113, 1150, as in tag_sf_scag.py), with PID24, APN24,
# CITY, ACRES, SLOPE, GEOID20 (block), MULTIPART, STACK, LU24, LU24_2ND, LU19 (2019 land use).
# Queries go in OBJECTID windows (WINDOW ids each); a window that hits the server's record cap is split in half.
# Each window is cached as gzipped GeoJSON, so the pull resumes after interruption.
#
# Out: data/raw/scag_parcels/<svc>/w<lo>.geojson.gz (raw windows)
#      data/raw/scag_parcels/scag_sf_parcels_<svc>.gpkg (EPSG:4326), one row per parcel polygon
#      one line per county appended to data/raw/_download_log.csv
#
# Run (repo root): Rscript prototypes/adu_uptake_ca/scag_parcels.R [LA OR RV SB VN IM]
suppressPackageStartupMessages({
  library(dplyr); library(purrr); library(readr); library(httr2); library(jsonlite); library(sf)
})
sf_use_s2(FALSE)  # parcels are stored as delivered; some have duplicate vertices that s2 rejects. Fix validity downstream.

BASE <- "https://maps.scag.ca.gov/scaggis/rest/services/LDX/Existinglanduse_poly_%s/MapServer/0/query"
SVCS <- c(LA = "06037", OR = "06059", RV = "06065", SB = "06071", VN = "06111", IM = "06025")
SF_CODES <- c("1110", "1111", "1112", "1113", "1150")
FIELDS <- "OBJECTID,PID24,APN24,CITY,ACRES,SLOPE,GEOID20,MULTIPART,STACK,LU24,LU24_2ND,LU19"
WINDOW <- 2500
WORKERS <- 4
OUT <- "data/raw/scag_parcels"
LOG <- "data/raw/_download_log.csv"

where_sf <- function(lo, hi) {
  sprintf("OBJECTID >= %d AND OBJECTID < %d AND LU24 IN (%s)", lo, hi, paste0("'", SF_CODES, "'", collapse = ","))
}

post <- function(svc, params) {
  request(sprintf(BASE, svc)) |>
    req_body_form(!!!params, f = "json") |>
    req_retry(max_tries = 6, backoff = \(i) 3 * i, is_transient = \(r) resp_status(r) >= 500, retry_on_failure = TRUE) |>
    req_options(http_version = 2L) |>  # HTTP/1.1: HTTP/2 framing errors in forked workers
    req_timeout(180) |>
    req_perform()
}

id_range <- function(svc) {
  stats <- toJSON(list(
    list(statisticType = "min", onStatisticField = "OBJECTID", outStatisticFieldName = "lo"),
    list(statisticType = "max", onStatisticField = "OBJECTID", outStatisticFieldName = "hi")), auto_unbox = TRUE)
  a <- post(svc, list(where = "1=1", outStatistics = stats)) |> resp_body_json()
  a$features[[1]]$attributes
}

MAX_RECORDS <- 2000  # server maxRecordCount

# Fetch one OBJECTID window as a list of GeoJSON features; split in half if the server hit its record cap.
fetch_window <- function(svc, lo, hi) {
  r <- request(sprintf(BASE, svc)) |>
    req_body_form(where = where_sf(lo, hi), outFields = FIELDS, returnGeometry = "true", outSR = "4326",
                  geometryPrecision = "7", f = "geojson") |>
    req_retry(max_tries = 6, backoff = \(i) 3 * i, is_transient = \(r) resp_status(r) >= 500, retry_on_failure = TRUE) |>
    req_options(http_version = 2L) |>  # HTTP/1.1: HTTP/2 framing errors in forked workers
    req_timeout(300) |>
    req_perform() |>
    resp_body_string() |>
    fromJSON(simplifyVector = FALSE)
  if (!is.null(r$error)) stop(sprintf("%s window %d: %s", svc, lo, r$error$message))
  capped <- isTRUE(r$exceededTransferLimit) || isTRUE(r$properties$exceededTransferLimit) ||
    length(r$features) >= MAX_RECORDS
  if (capped) {
    if (hi - lo <= 1) stop(sprintf("%s window %d cannot be split", svc, lo))
    mid <- lo + (hi - lo) %/% 2
    return(c(fetch_window(svc, lo, mid), fetch_window(svc, mid, hi)))
  }
  r$features
}

pull_window <- function(svc, lo) {
  path <- file.path(OUT, svc, sprintf("w%08d.geojson.gz", lo))
  if (file.exists(path)) return(path)
  feats <- fetch_window(svc, lo, lo + WINDOW)
  txt <- toJSON(list(type = "FeatureCollection", features = feats), auto_unbox = TRUE, digits = NA, null = "null")
  tmp <- paste0(path, ".part")
  con <- gzfile(tmp, "w"); writeLines(txt, con); close(con)
  file.rename(tmp, path)
  path
}

pull_county <- function(svc) {
  dir.create(file.path(OUT, svc), recursive = TRUE, showWarnings = FALSE)
  rng <- id_range(svc)
  starts <- seq(rng$lo, rng$hi, by = WINDOW)
  message(sprintf("%s (%s): OBJECTID %d-%d, %d windows", svc, SVCS[[svc]], rng$lo, rng$hi, length(starts)))
  t0 <- Sys.time()
  paths <- parallel::mclapply(starts, \(lo) tryCatch(pull_window(svc, lo), error = \(e) conditionMessage(e)),
                              mc.cores = WORKERS)
  bad <- keep(paths, \(p) !file.exists(p))
  if (length(bad)) stop(sprintf("%s: %d windows failed, e.g. %s (rerun to resume)", svc, length(bad), bad[[1]]))
  message(sprintf("  fetched in %.1f min; combining", as.numeric(difftime(Sys.time(), t0, units = "mins"))))

  parcels <- map(unlist(paths), \(p) {
    x <- st_read(paste0("/vsigzip/", p), quiet = TRUE)
    if (nrow(x)) x |> mutate(across(any_of(c("PID24", "APN24", "GEOID20", "LU24", "LU24_2ND", "LU19", "CITY")), as.character)) else NULL
  }) |> compact() |> bind_rows() |>
    distinct(OBJECTID, .keep_all = TRUE) |>
    mutate(county_fips = SVCS[[svc]])
  gpkg <- file.path(OUT, sprintf("scag_sf_parcels_%s.gpkg", svc))
  st_write(parcels, gpkg, delete_dsn = TRUE, quiet = TRUE)
  bytes <- sum(file.size(unlist(paths)))
  write_csv(tibble(url = sprintf(BASE, svc), path = gpkg, bytes = bytes,
                   downloaded_utc = format(Sys.time(), "%Y-%m-%dT%H:%M:%S+00:00", tz = "UTC")),
            LOG, append = TRUE)
  message(sprintf("  %s: %s single-family parcels -> %s", svc, format(nrow(parcels), big.mark = ","), gpkg))
  invisible(gpkg)
}

args <- commandArgs(trailingOnly = TRUE)
svcs <- if (length(args)) toupper(args) else names(SVCS)
stopifnot(all(svcs %in% names(SVCS)))
walk(svcs, pull_county)
