#!/usr/bin/env Rscript

suppressPackageStartupMessages(library(sf))
args <- commandArgs(trailingOnly = FALSE)
script_path <- normalizePath(sub("^--file=", "", grep("^--file=", args, value = TRUE)[1]), mustWork = TRUE)
root <- normalizePath(file.path(dirname(script_path), ".."), mustWork = TRUE)
snapshot <- "20261018"
out_dir <- file.path(root, paste0("processed_", snapshot))
dir.create(out_dir, showWarnings = FALSE, recursive = TRUE)

historical <- read.csv(file.path(root, "Additional_Dwelling_Unit_Preapproval_Applications_Historical_20261016.csv"), check.names = FALSE, stringsAsFactors = FALSE)
current <- read.csv(file.path(root, "Additional_Dwelling_Unit_Preapproval_Applications_Current_20261018.csv"), check.names = FALSE, stringsAsFactors = FALSE)
historical$date <- as.Date(historical$SUBMISSION_DATE, format = "%m/%d/%Y")
current$date <- as.Date(substr(current$submission_date, 1, 10))
map_dir <- file.path(root, "maps_20261016")
pilot <- st_read(file.path(map_dir, "adu_pilot_areas_20261016.geojson"), quiet = TRUE)
rs <- st_read(file.path(map_dir, "adu_allowed_rs_areas_20261016.geojson"), quiet = TRUE)
sf_use_s2(FALSE)

match_area <- function(data, areas, area_field, lon_field, lat_field) {
  lon <- suppressWarnings(as.numeric(data[[lon_field]]))
  lat <- suppressWarnings(as.numeric(data[[lat_field]]))
  ok <- is.finite(lon) & is.finite(lat) & lon >= -180 & lon <= 180 & lat >= -90 & lat <= 90
  out <- rep(NA_character_, nrow(data))
  if (any(ok)) {
    points <- st_as_sf(data[ok, , drop = FALSE], coords = c(lon_field, lat_field), crs = 4326, remove = FALSE)
    areas <- st_make_valid(st_transform(areas, 26916))
    hits <- st_intersects(st_transform(points, 26916), areas)
    found <- lengths(hits) > 0
    labels <- rep(NA_character_, length(hits))
    if (any(found)) labels[found] <- as.character(areas[[area_field]][vapply(hits[found], function(x) x[1], integer(1))])
    out[ok] <- labels
  }
  out
}

# Historical pilot records carry an ADU_ZONE value; the replacement feed has
# no such field, so its March 31 pre-expansion record is assigned by location.
pilot_names <- as.character(pilot$area)
old <- subset(historical, !is.na(date) & date >= as.Date("2021-05-01") & date < as.Date("2026-04-01"))
pilot_counts <- vapply(pilot_names, function(a) sum(old$ADU_ZONE == a, na.rm = TRUE), integer(1))
pre <- subset(current, !is.na(date) & date >= as.Date("2026-03-17") & date < as.Date("2026-04-01"))
pre$pilot_area <- match_area(pre, pilot, "area", "longitude", "latitude")
for (a in pilot_names) pilot_counts[a] <- pilot_counts[a] + sum(pre$pilot_area == a, na.rm = TRUE)
other_old <- sum(!old$ADU_ZONE %in% pilot_names, na.rm = TRUE)

expansion <- subset(current, !is.na(date) & date >= as.Date("2026-04-01"))
expansion$rs_zone <- match_area(expansion, rs, "ZONE", "longitude", "latitude")
zone_names <- as.character(rs$ZONE)
zone_names <- zone_names[order(as.integer(sub("^Zone ", "", zone_names)))]
zone_counts <- vapply(zone_names, function(z) sum(expansion$rs_zone == z, na.rm = TRUE), integer(1))

outside <- is.na(expansion$rs_zone)
has_xy <- is.finite(suppressWarnings(as.numeric(expansion$longitude))) & is.finite(suppressWarnings(as.numeric(expansion$latitude)))
zoning <- toupper(trimws(as.character(expansion$zoning)))
coverage <- rep(NA_character_, nrow(expansion))
coverage[outside & !has_xy] <- "No location / not classifiable"
coverage[outside & has_xy & grepl("^(RT|RM)(-|$)", zoning)] <- "RT/RM zoning outside RS areas"
coverage[outside & has_xy & grepl("^(B[1-3]|C[1-2])(-|$)", zoning)] <- "B1-B3/C1-C2 zoning outside RS areas"
coverage[outside & has_xy & grepl("^RS(-|$)", zoning)] <- "RS zoning outside mapped RS areas"
coverage[outside & has_xy & is.na(coverage)] <- "Other / unclassified zoning outside RS areas"
coverage_names <- c("RT/RM zoning outside RS areas", "B1-B3/C1-C2 zoning outside RS areas", "RS zoning outside mapped RS areas", "Other / unclassified zoning outside RS areas", "No location / not classifiable")
coverage_counts <- table(factor(coverage, levels = coverage_names))
end_date <- as.character(max(expansion$date, na.rm = TRUE))

rows <- rbind(
  data.frame(stage = "Original pilot", area = names(pilot_counts), start = "2021-05-01", end = "2026-03-31", applications = as.integer(pilot_counts), basis = "Historical ADU_ZONE; March 31 current record spatially assigned"),
  data.frame(stage = "Original pilot source coverage", area = "Other ADU_ZONE labels (No Restrictions / Restrictions 1 & 2)", start = "2021-05-01", end = "2026-03-31", applications = as.integer(other_old), basis = "Historical feed labels outside the five pilot-area values"),
  data.frame(stage = "2026 expansion: mapped RS areas", area = names(zone_counts), start = "2026-04-01", end = end_date, applications = as.integer(zone_counts), basis = "Property coordinates intersect final City RS-area polygon"),
  data.frame(stage = "2026 expansion: outside mapped RS areas", area = names(coverage_counts), start = "2026-04-01", end = end_date, applications = as.integer(coverage_counts), basis = "Reported zoning outside ten RS polygons, or no usable location")
)
write.csv(rows, file.path(out_dir, "applications_by_ordinance_area_20261018.csv"), row.names = FALSE, na = "")
cat("Wrote area counts. Historical/pre-expansion submissions:", nrow(old) + nrow(pre), "New-stage submissions:", nrow(expansion), "In ten RS areas:", sum(zone_counts), "\n")
