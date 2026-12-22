# Tract-level lot features from TRUE parcels (SCAG 2024 single-family parcels) and building footprints.
#
# The parcel twin of lot_features.py (Voronoi lots): same footprints, same feature definitions, real lot boundaries.
# Used only on the California side, to test whether the parcel-free proxy changes the model (Illinois predictions
# must not use parcels; see the no-parcels rule in docs/MODEL_AND_ASSUMPTIONS.md).
#
# Per parcel: buildings >= 8 m2 whose point-on-surface falls inside it. The largest is the house; any other building is
# accessory (garage, shed, existing ADU). Open area = parcel area (ACRES) - all footprint area, floored at 0.
# Parcels with no building are excluded from the features (vacant or footprint missed).
# _xp features drop parcels holding a geocoded 2018-2025 ADU permit, because the 2026 footprints include those ADUs.
#
# Columns (pc_ prefix, matching fp_ in lot_features.py): pc_n_house, pc_lot_med, pc_house_med, pc_open_med,
# pc_cov_mean, pc_share_acc, pc_share_open150, pc_share_open300, and _xp versions of the share columns.
#
# Needs: data/raw/scag_parcels/scag_sf_parcels_<svc>.gpkg (scag_parcels.R), data/raw/msfootprints, hcd_adu_rows_geo.csv
# Run (repo root): Rscript prototypes/adu_uptake_ca/parcel_lot_features.R [LA OR RV SB VN IM]
# Out: data/cache/parcel_features/<county fips>.csv
suppressPackageStartupMessages({library(dplyr); library(purrr); library(readr); library(stringr); library(sf)})
sf_use_s2(FALSE)

SVCS <- c(LA = "06037", OR = "06059", RV = "06065", SB = "06071", VN = "06111", IM = "06025")
COUNTY_NAMES <- c(LA = "Los Angeles", OR = "Orange", RV = "Riverside", SB = "San Bernardino", VN = "Ventura", IM = "Imperial")
FOOT <- "data/raw/msfootprints/UnitedStates"
OUT <- "data/cache/parcel_features"
CRS <- 3310
NOISE <- 8
OPEN <- c(150, 300)
ZOOM <- 9

quadkeys <- function(bb) {
  tile <- function(lon, lat) {
    n <- 2^ZOOM
    c(floor((lon + 180) / 360 * n), floor((1 - asinh(tan(lat * pi / 180)) / pi) / 2 * n))
  }
  qk <- function(x, y) paste(map_chr((ZOOM - 1):0, \(i) as.character(bitwAnd(bitwShiftR(y, i), 1) * 2 + bitwAnd(bitwShiftR(x, i), 1))), collapse = "")
  a <- tile(bb[["xmin"]], bb[["ymax"]]); b <- tile(bb[["xmax"]], bb[["ymin"]])
  tidyr::expand_grid(x = a[1]:b[1], y = a[2]:b[2]) |> pmap_chr(qk)
}

load_footprints <- function(bb) {
  files <- file.path(FOOT, paste0(quadkeys(bb), ".csv.gz"))
  files <- files[file.exists(files)]
  box <- st_as_sfc(bb)
  map(files, \(f) {
    x <- st_read(paste0("GeoJSONSeq:/vsigzip/", f), quiet = TRUE)
    x[lengths(st_intersects(x, box)) > 0, "geometry"]
  }) |> bind_rows() |> st_transform(CRS)
}

load_permits <- function(svc) {
  read_csv("data/cache/hcd_adu_rows_geo.csv", col_types = cols(.default = "c"),
           col_select = c(CNTY_NAME, LATITUDE, LONGITUDE, BP_ISSUE_DT1)) |>
    filter(str_to_title(CNTY_NAME) == COUNTY_NAMES[[svc]]) |>
    mutate(year = as.integer(str_sub(BP_ISSUE_DT1, 1, 4)), lat = as.numeric(LATITUDE), lon = as.numeric(LONGITUDE)) |>
    filter(between(year, 2018, 2025), !is.na(lat), !is.na(lon)) |>
    distinct(lat, lon) |>
    st_as_sf(coords = c("lon", "lat"), crs = 4326) |>
    st_transform(CRS)
}

tract_features <- function(lots) {
  share <- \(x, sfx) tibble("pc_share_acc{sfx}" := mean(x$n_acc > 0),
                            "pc_share_open{OPEN[1]}{sfx}" := mean(x$open >= OPEN[1]),
                            "pc_share_open{OPEN[2]}{sfx}" := mean(x$open >= OPEN[2]),
                            "pc_n_house{sfx}" := nrow(x))
  lots |>
    group_by(tract) |>
    group_modify(\(x, key) bind_cols(
      tibble(pc_lot_med = median(x$lot), pc_house_med = median(x$house), pc_open_med = median(x$open),
             pc_cov_mean = mean(pmin(x$built / x$lot, 1))),
      share(x, ""), share(filter(x, !permit), "_xp"))) |>
    ungroup()
}

run_county <- function(svc) {
  t0 <- Sys.time()
  parcels <- st_read(sprintf("data/raw/scag_parcels/scag_sf_parcels_%s.gpkg", svc), quiet = TRUE) |>
    select(PID24, GEOID20, ACRES) |>
    filter(ACRES > 0, !is.na(GEOID20)) |>
    st_transform(CRS) |>
    st_make_valid()
  bb <- st_bbox(st_transform(parcels, 4326))
  fp <- load_footprints(bb) |> mutate(area = as.numeric(st_area(geometry))) |> filter(area >= NOISE)
  message(sprintf("%s: %s parcels, %s footprints (%.1f min)", svc, format(nrow(parcels), big.mark = ","),
                  format(nrow(fp), big.mark = ","), as.numeric(difftime(Sys.time(), t0, units = "mins"))))

  on_parcel <- st_join(st_point_on_surface(fp), select(parcels, PID24), join = st_within, left = FALSE) |>
    st_drop_geometry() |>
    distinct(area, PID24, .keep_all = TRUE)  # guard against overlapping parcel slivers
  bldg <- on_parcel |>
    summarise(house = max(area), built = sum(area), n_acc = n() - 1L, .by = PID24)

  permit_pid <- st_join(load_permits(svc), select(parcels, PID24), join = st_within, left = FALSE)$PID24
  lots <- parcels |>
    st_drop_geometry() |>
    inner_join(bldg, by = "PID24") |>
    mutate(tract = str_sub(GEOID20, 1, 11), lot = ACRES * 4046.86, open = pmax(lot - built, 0),
           permit = PID24 %in% permit_pid) |>
    filter(str_sub(tract, 1, 5) == SVCS[[svc]])  # a few border parcels carry a block ID from the next county
  out <- tract_features(lots)
  message(sprintf("  %s: %s parcels with a building (%.0f%%), %d tracts, %s permitted parcels (%.1f min)", svc,
                  format(nrow(lots), big.mark = ","), 100 * nrow(lots) / nrow(parcels), nrow(out),
                  format(sum(lots$permit), big.mark = ","), as.numeric(difftime(Sys.time(), t0, units = "mins"))))
  write_csv(out, file.path(OUT, paste0(SVCS[[svc]], ".csv")))
}

dir.create(OUT, showWarnings = FALSE, recursive = TRUE)
args <- commandArgs(trailingOnly = TRUE)
svcs <- if (length(args)) toupper(args) else names(SVCS)
stopifnot(all(svcs %in% names(SVCS)))
walk(svcs, run_county)
