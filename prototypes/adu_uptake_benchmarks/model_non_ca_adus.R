# Purpose: Screen permit records and estimate the observed ADU uptake benchmarks used to assemble the challenge training panel.
# Inputs: Observed city permit exports, ACS/TIGER and zoning data; estimated eligibility/exposure is derived from documented geographic and housing-stock rules.
# Outputs: Classified permit audit, city comparison reports and cached benchmark panels under output/ and data/cache/adu_benchmarks/.
# Pipeline: scripts/rebuild.sh adu stage, first model step after shared preparation.
# Supports: prototypes/adu_uptake_benchmarks/README.md and output/challenge_multilevel.md.
# Run: Rscript prototypes/adu_uptake_benchmarks/model_non_ca_adus.R from the repository root.
# From the repository root, run prepare_inputs.py first (see README.md), then
# Rscript prototypes/adu_uptake_benchmarks/model_non_ca_adus.R
suppressPackageStartupMessages({
  library(data.table)
  library(sf)
  library(tigris)
  library(sandwich)
  library(lmtest)
})
options(tigris_use_cache = TRUE)
sf_use_s2(FALSE)

source("prototypes/adu_uptake_benchmarks/benchmark_helpers.R")

# 1. Read source snapshots and define consistent tract/zone exposure across cities.
out_dir <- "prototypes/adu_uptake_benchmarks/output"
dir.create(out_dir, showWarnings = FALSE, recursive = TRUE)
cache <- "data/cache/adu_benchmarks"
if (!file.exists(file.path(cache, "chicago_pilot_counts.csv")) ||
    !file.exists(file.path(cache, "acs_mn_tracts_2024.csv")) ||
    !file.exists(file.path(cache, "acs_az_tracts_2024.csv"))) {
  stop("Run .venv/bin/python -I prototypes/adu_uptake_benchmarks/prepare_inputs.py first")
}
read_acs <- function(state) {
  fread(file.path(cache, sprintf("acs_%s_tracts_2024.csv", state)), colClasses = c(GEO_ID = "character"))
}
latest_raw <- function(dir, pat) {
  hits <- sort(list.files(dir, pattern = pat, full.names = TRUE), decreasing = TRUE)
  if (!length(hits)) stop("Missing raw file matching ", pat, " in ", dir)
  hits[1]
}
tract_zip <- "data/raw/tiger/cb_2024_us_tract_500k.zip"
tracts_all <- st_read(paste0("/vsizip/", normalizePath(tract_zip)), quiet = TRUE)

get_city_tracts <- function(state_abbr, state_fips, place_geoid) {
  pl <- places(state = state_abbr, cb = TRUE, year = 2023, progress_bar = FALSE)
  pl_target <- st_transform(pl[pl$GEOID == place_geoid, ], 5070)
  tr <- st_transform(tracts_all[tracts_all$STATEFP == state_fips, ], 5070)
  tr$area_tot <- as.numeric(st_area(tr))
  inter <- suppressWarnings(st_intersection(tr[, c("GEOID", "area_tot")], st_geometry(pl_target)))
  inter$area_in <- as.numeric(st_area(inter))
  frac_dt <- as.data.table(st_drop_geometry(inter))[, .(frac_in_city = pmin(pmax(sum(area_in) / first(area_tot), 0), 1)), by = GEOID]
  acs_tr <- read_acs(tolower(state_abbr))
  setnames(acs_tr, "GEO_ID", "GEOID")
  dt <- merge(acs_tr, frac_dt[frac_in_city >= 0.05], by = "GEOID")
  dt[, sf_homes_elig := sf_homes * frac_in_city]
  list(place_sf = pl_target, tracts_sf = tr[tr$GEOID %in% dt$GEOID, ], city_parts = inter[inter$GEOID %in% dt$GEOID, ], dt = dt)
}

ral_geo  <- get_city_tracts("NC", "37", "3755000")
dur_geo  <- get_city_tracts("NC", "37", "3719000")
pdx_geo  <- get_city_tracts("OR", "41", "4159000")
bnd_geo  <- get_city_tracts("OR", "41", "4105800")
sea_geo  <- get_city_tracts("WA", "53", "5363000")
mpls_geo <- get_city_tracts("MN", "27", "2743000")
tmp_geo  <- get_city_tracts("AZ", "04", "0473000")

# Shared tract-level residential zoning adjustment (Raleigh PD, Durham PDR exclusions)
adjust_zoning_share <- function(geo, zoning_sf, keep_mask, elig_mask) {
  z_res <- zoning_sf[keep_mask, ]
  z_res$is_sf_elig <- elig_mask[keep_mask]
  inter_z <- suppressWarnings(st_intersection(geo$city_parts[, "GEOID"], z_res[, "is_sf_elig"]))
  inter_z$a <- as.numeric(st_area(inter_z))
  z_tr <- as.data.table(st_drop_geometry(inter_z))[, .(
    area_elig = sum(a[is_sf_elig]),
    area_res = sum(a)
  ), by = GEOID]
  z_tr[, elig_share := ifelse(area_res > 0, area_elig / area_res, 0)]
  geo$dt <- merge(geo$dt, z_tr[, .(GEOID, elig_share)], by = "GEOID", all.x = TRUE)
  geo$dt[is.na(elig_share), elig_share := 0]
  geo$dt[, sf_homes_elig := sf_homes_elig * elig_share]
  geo
}

# Raleigh: adjust denominator by R-1..R-10 share of residential land per UDO Sec. 2.6.3
rz <- st_make_valid(st_transform(st_read("data/raw/adu_benchmarks/raleigh/raleigh_zoning.geojson", quiet = TRUE), 5070))
sf_elig_zones <- c("R-1", "R-2", "R-4", "R-6", "R-10")
all_res_zones <- c(sf_elig_zones, "PD", "MH", "AP", "CM")
ral_geo <- adjust_zoning_share(ral_geo, rz, rz$ZONE_TYPE %in% all_res_zones, rz$ZONE_TYPE %in% sf_elig_zones)

# Durham: exclude PDR (Planned Development Residential, 30.3% of res land) symmetrically with Raleigh PD
dz <- st_make_valid(st_transform(st_read("data/raw/adu_benchmarks/durham/durham_zoning.geojson", quiet = TRUE), 5070))
dz$is_std_res <- grepl("^(RR|RS-|RU-|RC)", dz$UDO_LABEL)
dz$is_pdr <- grepl("^PDR", dz$UDO_LABEL)
dur_geo <- adjust_zoning_share(dur_geo, dz, dz$is_std_res | dz$is_pdr, dz$is_std_res)

# Portland: restrict to single-dwelling zones (R2.5, R5, R7, R10, R20, RF) out of residential zones
pz <- st_make_valid(st_transform(st_read("data/raw/adu_benchmarks/portland/portland_zoning.geojson", quiet = TRUE), 5070))
pdx_sf_zones <- c("R2.5", "R5", "R7", "R10", "R20", "RF")
pdx_res_zones <- c(pdx_sf_zones, "RM1", "RM2", "RM3", "RM4", "RMP", "RX")
pdx_geo <- adjust_zoning_share(pdx_geo, pz, pz$ZONE %in% pdx_res_zones, pz$ZONE %in% pdx_sf_zones)

# 2. Single-family ADU permits by city
ral_raw <- fread("data/raw/adu_benchmarks/raleigh/raleigh_adu_permits.csv",
                 colClasses = list(character = c("pin", "permitnum", "adu_type")))
ral_sfd <- fread(latest_raw("data/raw/adu_benchmarks/raleigh", "^raleigh_new_sfd_permits_201901_.*\\.csv$"),
                 colClasses = list(character = c("pin", "permitnum", "adu_type")))
ral_nsf <- fread(latest_raw("data/raw/adu_benchmarks/raleigh", "^raleigh_non_sf_permits_201901_.*\\.csv$"),
                 colClasses = list(character = c("pin", "permitnum")))
ral_unscreened <- raleigh_permits(ral_raw, non_sf_export = ral_nsf)
ral <- raleigh_permits(ral_raw, sfd_export = ral_sfd, non_sf_export = ral_nsf, sfd_window_days = 365L)
ral_screen <- attr(ral, "screen")
ral_unscreened_sf <- st_transform(st_as_sf(ral_unscreened, coords = c("X", "Y"), crs = 4326), 5070)
ral_unscreened_z <- st_join(ral_unscreened_sf, rz[, "ZONE_TYPE"], left = FALSE)
ral_unscreened_j <- st_join(ral_unscreened_z[ral_unscreened_z$ZONE_TYPE %in% sf_elig_zones, ],
                            ral_geo$tracts_sf[, "GEOID"], left = FALSE)
ral_unscreened_j <- ral_unscreened_j[!duplicated(ral_unscreened_j$permitnum), ]
ral_sf <- st_transform(st_as_sf(ral, coords = c("X", "Y"), crs = 4326), 5070)
ral_j <- st_join(ral_sf, rz[, "ZONE_TYPE"], left = FALSE)
ral_j <- ral_j[ral_j$ZONE_TYPE %in% sf_elig_zones, ]
ral_j <- st_join(ral_j, ral_geo$tracts_sf[, "GEOID"], left = FALSE)
ral_j <- ral_j[!duplicated(ral_j$permitnum), ]
stopifnot(!anyDuplicated(ral_j$permitnum))
ral_dt <- as.data.table(st_drop_geometry(ral_j))[, .(adu_sf = .N), by = .(tract = GEOID, year = issueddate_yr)]

dur_raw <- fread(latest_raw("data/raw/adu_benchmarks/durham", "^durham_building_permits_200710_.*\\.csv$"),
                 colClasses = list(character = c("PARCEL_ID", "PIN", "PIN15", "PermitNum", "PID")))
dur_clean <- durham_permits(dur_raw, city_poly = dur_geo$place_sf, years = 2020:2025)
dur_sf <- st_transform(st_as_sf(dur_clean$data, coords = c("X", "Y"), crs = 4326), 5070)
dur_j <- st_join(dur_sf, dz[dz$is_std_res, "UDO_LABEL"], left = FALSE)
dur_j <- st_join(dur_j, dur_geo$tracts_sf[, "GEOID"], left = FALSE)
dur_j <- dur_j[!duplicated(dur_j$PermitNum), ]
stopifnot(!anyDuplicated(dur_j$PermitNum))
dur_dt <- as.data.table(st_drop_geometry(dur_j))[, .(adu_sf = .N), by = .(tract = GEOID, year = issue_yr)]

sd <- as.data.table(read.csv("data/raw/adu_benchmarks/seattle/seattle_dadu.csv", colClasses = c(GEOID20 = "character"), stringsAsFactors = FALSE))
sa <- as.data.table(read.csv("data/raw/adu_benchmarks/seattle/seattle_aadu.csv", colClasses = c(GEOID20 = "character"), stringsAsFactors = FALSE))
sea_sfd <- fread(latest_raw("data/raw/adu_benchmarks/seattle", "^seattle_new_sfd_permits_.*\\.csv$"),
                 colClasses = list(character = c("PRMT_NR", "RECORDNUMBER", "DEVSITE_ID", "GEOID20", "YEAR_ISSUED")))
sea_clean <- seattle_permits(sd, sa, sfd_export = sea_sfd, years = 2020:2025, sfd_window_days = 365L)
s_unscreened <- sea_clean$pre_screen[is_non_sf_host == FALSE & tract %in% sea_geo$dt$GEOID]
s_all <- sea_clean$data[tract %in% sea_geo$dt$GEOID]
sea_dt <- s_all[, .(adu_sf = .N), by = .(tract, year = Year.Issued)]

pdx <- as.data.table(read.csv("data/raw/adu_benchmarks/portland/portland_adu_permits.csv", stringsAsFactors = FALSE))
pdx_sfd <- fread(latest_raw("data/raw/adu_benchmarks/portland", "^portland_new_sfd_permits_199408_.*\\.csv$"),
                 colClasses = list(character = c("IS_ADU", "PROPGISID1", "PROPERTYRO", "PROPLOT", "FOLDERNUMB", "REV")))
pdx_unscreened <- portland_permits(pdx, years = 2018:2025)$data
pdx_clean <- portland_permits(pdx, sfd_export = pdx_sfd, years = 2018:2025, sfd_window_days = 365L)
pdx_unscreened_sf <- st_transform(st_as_sf(pdx_unscreened, coords = c("OR_STP_X", "OR_STP_Y"), crs = 2913), 5070)
pdx_unscreened_j <- st_join(st_join(pdx_unscreened_sf, pz[pz$ZONE %in% pdx_sf_zones, "ZONE"], left = FALSE),
                            pdx_geo$tracts_sf[, "GEOID"], left = FALSE)
pdx_unscreened_j <- pdx_unscreened_j[!duplicated(pdx_unscreened_j$APPLICATION), ]
pdx_sf <- st_transform(st_as_sf(pdx_clean$data, coords = c("OR_STP_X", "OR_STP_Y"), crs = 2913), 5070)
pdx_j <- st_join(st_join(pdx_sf, pz[pz$ZONE %in% pdx_sf_zones, "ZONE"], left = FALSE),
                 pdx_geo$tracts_sf[, "GEOID"], left = FALSE)
pdx_j <- pdx_j[!duplicated(pdx_j$APPLICATION), ]
stopifnot(!anyDuplicated(pdx_j$APPLICATION))
pdx_dt <- as.data.table(st_drop_geometry(pdx_j))[, .(adu_sf = .N), by = .(tract = GEOID, year = iss_yr)]

bnd_adu <- fread(latest_raw("data/raw/adu_benchmarks/bend", "^bend_adu_permits_.*\\.csv$"))
bnd_sfd <- fread(latest_raw("data/raw/adu_benchmarks/bend", "^bend_new_sfd_permits_201201_.*\\.csv$"))
bnd_nsf <- fread(latest_raw("data/raw/adu_benchmarks/bend", "^bend_non_sf_permits_201201_.*\\.csv$"))
bnd_clean <- bend_permits(bnd_adu, bnd_sfd, non_sf_export = bnd_nsf, city_poly = bnd_geo$place_sf, years = 2020:2024)
bnd_sf <- st_transform(st_as_sf(bnd_clean$data, coords = c("X", "Y"), crs = 4326), 5070)
bnd_j <- st_join(bnd_sf, bnd_geo$tracts_sf[, "GEOID"], left = FALSE)
stopifnot(!anyDuplicated(bnd_j$ApplicationNumber))
bnd_dt <- as.data.table(st_drop_geometry(bnd_j))[, .(adu_sf = .N), by = .(tract = GEOID, year = issue_yr)]

mpls_raw <- fread("data/raw/adu_benchmarks/minneapolis/minneapolis_adu_permits.csv",
                  colClasses = list(character = c("APN", "permitNumber")))
mpls_sfd <- fread(latest_raw("data/raw/adu_benchmarks/minneapolis", "^minneapolis_new_sfd_permits_.*\\.csv$"),
                  colClasses = list(character = c("APN", "permitNumber")))
mpls_clean <- minneapolis_permits(mpls_raw, sfd_export = mpls_sfd, city_poly = mpls_geo$place_sf, years = 2022:2025, sfd_window_days = 365L)
mpls_sf <- st_transform(st_as_sf(mpls_clean$data, coords = c("Longitude", "Latitude"), crs = 4326), 5070)
mpls_j <- st_join(mpls_sf, mpls_geo$tracts_sf[, "GEOID"], left = FALSE)
stopifnot(!anyDuplicated(mpls_j$permitNumber))
mpls_dt <- as.data.table(st_drop_geometry(mpls_j))[, .(adu_sf = .N), by = .(tract = GEOID, year = issue_yr)]

# Tempe descriptive 2025 panel (excluded from modeling until more full years exist)
tmp_raw <- fread(latest_raw("data/raw/adu_benchmarks/tempe", "^tempe_adu_permits_.*\\.csv$"))
tmp_bp <- fread(latest_raw("data/raw/adu_benchmarks/tempe", "^tempe_building_permits_.*\\.csv$"))
tmp_clean <- tempe_permits(tmp_raw, sfd_export = tmp_bp, city_poly = tmp_geo$place_sf, years = 2025L, sfd_window_days = 365L)
tmp_sf <- st_transform(st_as_sf(tmp_clean$data, coords = c("X", "Y"), crs = 4326), 5070)
tmp_j <- st_join(tmp_sf, tmp_geo$tracts_sf[, "GEOID"], left = FALSE)
stopifnot(!anyDuplicated(tmp_j$PermitNum))
tmp_dt <- as.data.table(st_drop_geometry(tmp_j))[, .(adu_sf = .N), by = .(tract = GEOID, year = issue_yr)]

# Separately track ADUs constructed alongside a new single-family home in the same scope
join_tracts_and_zone <- function(dt, coords, crs_in, tracts_sf, id_col, zone_sf = NULL) {
  if (nrow(dt) == 0L) return(copy(dt)[, tract := character()])
  pts <- st_transform(st_as_sf(dt, coords = coords, crs = crs_in), 5070)
  if (!is.null(zone_sf)) pts <- st_filter(pts, zone_sf)
  pts <- st_join(pts, tracts_sf[, "GEOID"], left = FALSE)
  res <- as.data.table(st_drop_geometry(pts))
  res <- res[!duplicated(res[[id_col]])]
  setnames(res, "GEOID", "tract")
  res
}

ral_nh_j <- join_tracts_and_zone(attr(ral, "screen")$new_home_adus, c("X", "Y"), 4326, ral_geo$tracts_sf, "permitnum", rz[rz$ZONE_TYPE %in% sf_elig_zones, ])
dur_nh_j <- join_tracts_and_zone(dur_clean$new_home_adus, c("X", "Y"), 4326, dur_geo$tracts_sf, "PermitNum", dz[dz$is_std_res, ])
pdx_nh_j <- join_tracts_and_zone(pdx_clean$new_home_adus, c("OR_STP_X", "OR_STP_Y"), 2913, pdx_geo$tracts_sf, "APPLICATION", pz[pz$ZONE %in% pdx_sf_zones, ])
bnd_nh_j <- join_tracts_and_zone(bnd_clean$new_home_adus, c("X", "Y"), 4326, bnd_geo$tracts_sf, "ApplicationNumber")
sea_nh_j <- copy(sea_clean$new_home_adus[tract %in% sea_geo$dt$GEOID])
mpls_nh_j <- join_tracts_and_zone(mpls_clean$new_home_adus, c("Longitude", "Latitude"), 4326, mpls_geo$tracts_sf, "permitNumber")
tmp_nh_j <- join_tracts_and_zone(tmp_clean$new_home_adus, c("X", "Y"), 4326, tmp_geo$tracts_sf, "PermitNum")

format_classified <- function(dt, city_name, id_col, yr_col, date_col, site_col, category) {
  if (nrow(dt) == 0L) {
    return(data.table(city = character(), permit_id = character(), year = integer(), issue_date = as.Date(character()),
                      tract = character(), site_id = character(), adu_category = character(),
                      new_home_method = character(), sfd_diff_days = integer()))
  }
  data.table(
    city = city_name,
    permit_id = as.character(dt[[id_col]]),
    year = as.integer(dt[[yr_col]]),
    issue_date = as.Date(dt[[date_col]]),
    tract = as.character(dt$tract),
    site_id = if (site_col %in% names(dt)) as.character(dt[[site_col]]) else rep("", nrow(dt)),
    adu_category = category,
    new_home_method = if ("new_home_method" %in% names(dt)) as.character(dt$new_home_method) else rep("existing_home", nrow(dt)),
    sfd_diff_days = if ("sfd_diff_days" %in% names(dt)) as.integer(dt$sfd_diff_days) else rep(NA_integer_, nrow(dt))
  )
}

ral_ex_tbl  <- as.data.table(st_drop_geometry(ral_j))[, tract := GEOID]
dur_ex_tbl  <- as.data.table(st_drop_geometry(dur_j))[, tract := GEOID]
pdx_ex_tbl  <- as.data.table(st_drop_geometry(pdx_j))[, tract := GEOID]
bnd_ex_tbl  <- as.data.table(st_drop_geometry(bnd_j))[, tract := GEOID]
mpls_ex_tbl <- as.data.table(st_drop_geometry(mpls_j))[, tract := GEOID]
tmp_ex_tbl  <- as.data.table(st_drop_geometry(tmp_j))[, tract := GEOID]
sea_ex_tbl  <- copy(s_all)[, site_id := fifelse(nzchar(dev_key), dev_key, addr_key)]
sea_nh_tbl  <- copy(sea_nh_j)[, site_id := fifelse(nzchar(dev_key), dev_key, addr_key)]

classified_permits <- rbindlist(list(
  format_classified(ral_ex_tbl,  "Raleigh",     "permitnum",         "issueddate_yr", "adu_date",   "site_id", "existing_sf_adu"),
  format_classified(ral_nh_j,    "Raleigh",     "permitnum",         "issueddate_yr", "adu_date",   "site_id", "new_home_sf_adu"),
  format_classified(dur_ex_tbl,  "Durham",      "PermitNum",         "issue_yr",      "issue_date", "site_id", "existing_sf_adu"),
  format_classified(dur_nh_j,    "Durham",      "PermitNum",         "issue_yr",      "issue_date", "site_id", "new_home_sf_adu"),
  format_classified(pdx_ex_tbl,  "Portland",    "APPLICATION",       "iss_yr",        "adu_date",   "site_id", "existing_sf_adu"),
  format_classified(pdx_nh_j,    "Portland",    "APPLICATION",       "iss_yr",        "adu_date",   "site_id", "new_home_sf_adu"),
  format_classified(bnd_ex_tbl,  "Bend",        "ApplicationNumber", "issue_yr",      "issue_date", "site_id", "existing_sf_adu"),
  format_classified(bnd_nh_j,    "Bend",        "ApplicationNumber", "issue_yr",      "issue_date", "site_id", "new_home_sf_adu"),
  format_classified(sea_ex_tbl,  "Seattle",     "Permit.Number",     "Year.Issued",   "adu_date",   "site_id", "existing_sf_adu"),
  format_classified(sea_nh_tbl,  "Seattle",     "Permit.Number",     "Year.Issued",   "adu_date",   "site_id", "new_home_sf_adu"),
  format_classified(mpls_ex_tbl, "Minneapolis", "permitNumber",      "issue_yr",      "issue_date", "site_id", "existing_sf_adu"),
  format_classified(mpls_nh_j,   "Minneapolis", "permitNumber",      "issue_yr",      "issue_date", "site_id", "new_home_sf_adu"),
  format_classified(tmp_ex_tbl,  "Tempe",       "PermitNum",         "issue_yr",      "issue_date", "addr_key", "existing_sf_adu"),
  format_classified(tmp_nh_j,    "Tempe",       "PermitNum",         "issue_yr",      "issue_date", "addr_key", "new_home_sf_adu")
))

ral_nh_dt  <- ral_nh_j[,  .(adu_new_home = .N), by = .(tract, year = issueddate_yr)]
dur_nh_dt  <- dur_nh_j[,  .(adu_new_home = .N), by = .(tract, year = issue_yr)]
pdx_nh_dt  <- pdx_nh_j[,  .(adu_new_home = .N), by = .(tract, year = iss_yr)]
bnd_nh_dt  <- bnd_nh_j[,  .(adu_new_home = .N), by = .(tract, year = issue_yr)]
sea_nh_dt  <- sea_nh_j[,  .(adu_new_home = .N), by = .(tract, year = Year.Issued)]
mpls_nh_dt <- mpls_nh_j[, .(adu_new_home = .N), by = .(tract, year = issue_yr)]
tmp_nh_dt  <- tmp_nh_j[,  .(adu_new_home = .N), by = .(tract, year = issue_yr)]

il <- illinois_target(read_acs("il"))
pilot <- chicago_target(
  fread(file.path(cache, "chicago_pilot_counts.csv"), colClasses = c(tract = "character")),
  fread("data/cache/chicago_adu_tract_panel.csv", colClasses = c(tract = "character"))
)

build_panel <- function(dt, perm_dt, yrs, city_name, new_home_dt = NULL) {
  d <- copy(dt[sf_homes_elig >= 20])
  d[, log_value := log(median_value)]
  d <- d[complete.cases(d[, ..vars])]
  p <- merge(CJ(tract = d$GEOID, year = yrs), perm_dt, by = c("tract", "year"), all.x = TRUE)
  p[is.na(adu_sf), adu_sf := 0L]
  if (!is.null(new_home_dt)) {
    p <- merge(p, new_home_dt, by = c("tract", "year"), all.x = TRUE)
    p[is.na(adu_new_home), adu_new_home := 0L]
  } else {
    p[, adu_new_home := 0L]
  }
  p <- merge(p, d, by.x = "tract", by.y = "GEOID", all.x = TRUE)
  p[, `:=`(yr = factor(year), city = city_name)]
  p
}

summarize_pilot <- function(predict_fn, eval_pilot) {
  by_zone <- eval_pilot[, .(area, year, sf_homes_elig, observed)]
  by_zone[, predicted := predict_fn(eval_pilot, TRUE)]
  by_zone[, unclipped := predict_fn(eval_pilot, FALSE)]
  comp <- by_zone[, .(site_years = sum(sf_homes_elig), actual = sum(observed),
                      fitted = sum(predicted), open = sum(unclipped)), by = area]
  rbind(comp, comp[, .(area = "Combined", site_years = sum(site_years),
                       actual = sum(actual), fitted = sum(fitted), open = sum(open))])
}

# 2. Apply each city's observed permit screen and estimate its descriptive rate.
run_city <- function(name, p) {
  ann <- p[, .(permits = sum(adu_sf), sf = sum(sf_homes_elig)), by = year]
  ann[, per_1k_sf := 1000 * permits / sf]

  mu <- sapply(vars, function(v) mean(p[[v]]))
  sdv <- sapply(vars, function(v) sd(p[[v]]))
  for (v in vars) set(p, j = paste0("z_", v), value = (p[[v]] - mu[v]) / sdv[v])
  m <- glm(as.formula(paste("adu_sf ~ 0 + yr +", paste0("z_", vars, collapse = " + "), "+ offset(log(sf_homes_elig))")),
           data = p, family = poisson())
  ct <- coeftest(m, vcov = vcovCL(m, cluster = p$tract, type = "HC1"))
  predict_target <- function(target, clip = TRUE) project(m, p, target, mu, sdv, clip)

  has_2025 <- 2025 %in% p$year
  comp25 <- if (has_2025) summarize_pilot(predict_target, pilot) else NULL
  comp24 <- summarize_pilot(predict_target, pilot[year %in% 2022:2024])
  age <- age_out_of_sample(p[year == p$year[1]], pilot)

  list(name = name, panel = p, tracts = uniqueN(p$tract), sf_elig = ann$sf[1],
       permits = sum(p$adu_sf), ann = ann, ct = ct, age = age,
       comparison_22_25 = comp25, comparison_22_24 = comp24,
       rate_22_24 = p[year %in% 2022:2024, 1000 * sum(adu_sf) / sum(sf_homes_elig)],
       rate_22_25 = if (has_2025) p[year %in% 2022:2025, 1000 * sum(adu_sf) / sum(sf_homes_elig)] else NA_real_,
       rate_2025 = if (has_2025) ann[year == 2025]$per_1k_sf else NA_real_,
       il_clip = if (has_2025) sum(predict_target(il, TRUE)) else NA_real_,
       il_unclip = if (has_2025) sum(predict_target(il, FALSE)) else NA_real_)
}

run_pooled <- function(name, panel_list, yrs, eval_pilot) {
  p <- rbindlist(lapply(panel_list, function(x) x[year %in% yrs]), use.names = TRUE, fill = TRUE)
  city_levels <- names(panel_list)
  p[, `:=`(city = factor(city, levels = city_levels), yr = factor(year, levels = yrs))]
  mu <- sapply(vars, function(v) mean(p[[v]]))
  sdv <- sapply(vars, function(v) sd(p[[v]]))
  for (v in vars) set(p, j = paste0("z_", v), value = (p[[v]] - mu[v]) / sdv[v])
  m <- glm(as.formula(paste("adu_sf ~ 0 + city + yr +", paste0("z_", vars, collapse = " + "), "+ offset(log(sf_homes_elig))")),
           data = p, family = poisson())
  ct <- coeftest(m, vcov = vcovCL(m, cluster = paste(p$city, p$tract), type = "HC1"))
  age <- age_out_of_sample(p[year == yrs[1]], eval_pilot)
  by_city <- rbindlist(lapply(city_levels, function(cref) {
    s <- summarize_pilot(function(tgt, clip) project_pooled(m, p, tgt, mu, sdv, cref, clip), eval_pilot)
    s[, city_ref := cref]
    s
  }))
  list(name = name, years = yrs, tracts = uniqueN(p[, .(city, tract)]), ct = ct, age = age, by_city = by_city)
}

p_ral  <- build_panel(ral_geo$dt, ral_dt, 2021:2025, "Raleigh", ral_nh_dt)
p_dur  <- build_panel(dur_geo$dt, dur_dt, 2020:2025, "Durham", dur_nh_dt)
p_pdx  <- build_panel(pdx_geo$dt, pdx_dt, 2018:2025, "Portland", pdx_nh_dt)
p_bnd  <- build_panel(bnd_geo$dt, bnd_dt, 2020:2024, "Bend", bnd_nh_dt)
p_sea  <- build_panel(sea_geo$dt, sea_dt, 2020:2025, "Seattle", sea_nh_dt)
p_mpls <- build_panel(mpls_geo$dt, mpls_dt, 2022:2025, "Minneapolis", mpls_nh_dt)
p_tmp  <- build_panel(tmp_geo$dt, tmp_dt, 2025L, "Tempe", tmp_nh_dt)

# 3. Keep permit-level classified table restricted to modeled tracts
modeled_tracts <- list(
  Raleigh = unique(p_ral$tract), Durham = unique(p_dur$tract), Portland = unique(p_pdx$tract),
  Bend = unique(p_bnd$tract), Seattle = unique(p_sea$tract), Minneapolis = unique(p_mpls$tract),
  Tempe = unique(p_tmp$tract)
)
classified_permits <- classified_permits[mapply(function(c, t) t %in% modeled_tracts[[c]], city, tract)]
fwrite(classified_permits, file.path(out_dir, "sf_adu_permits_classified.csv"))

# Reuse these exact screened panels for held-out market tests.
saveRDS(list(Raleigh=p_ral, Durham=p_dur, Portland=p_pdx, Bend=p_bnd,
             Minneapolis=p_mpls, Chicago=pilot, Illinois=il, Seattle=p_sea),
        file.path(cache, "validation.rds"))

results <- list(
  Raleigh     = run_city("Raleigh, NC (R-1..R-10, 2021-2025)", p_ral),
  Durham      = run_city("Durham, NC (std. res., 2020-2025)", p_dur),
  Portland    = run_city("Portland, OR (2018-2025)", p_pdx),
  Bend        = run_city("Bend, OR (2020-2024)", p_bnd),
  Seattle     = run_city("Seattle, WA (NR/SF, 2020-2025)", p_sea),
  Minneapolis = run_city("Minneapolis, MN (2022-2025)", p_mpls)
)

pool_22_25 <- run_pooled(
  "Pooled single-ADU (Portland, Raleigh, Durham, Minneapolis; 2022-2025)",
  list(Portland = p_pdx, Raleigh = p_ral, Durham = p_dur, Minneapolis = p_mpls),
  2022:2025, pilot
)
pool_22_24 <- run_pooled(
  "Pooled single-ADU (Portland, Raleigh, Durham, Bend, Minneapolis; 2022-2024)",
  list(Portland = p_pdx, Raleigh = p_ral, Durham = p_dur, Bend = p_bnd, Minneapolis = p_mpls),
  2022:2024, pilot[year %in% 2022:2024]
)

# Helper formatting
fmt_na <- function(x, fmt = "%.3f") ifelse(is.na(x), "—", sprintf(fmt, x))
fmt_int_na <- function(x) ifelse(is.na(x), "—", format(round(x), big.mark = ","))

lines <- c(
  "# Non-California single-family ADU benchmarks", "",
  "Generated by `prototypes/adu_uptake_benchmarks/model_non_ca_adus.R`. See the [methods and inputs](../README.md).", "",
  "## Chicago North and Northwest pilot, 2022–2025", "",
  "Each model uses its own year effects and Chicago tract covariates and eligible site counts. Predictions are four-year totals across 60,436 site-years (36,180 North, 24,256 Northwest; 28 observed events). Bend is omitted from 2022–2025 because its single-ADU window ends in 2024 before the July 2025 two-ADU ordinance.", "",
  "| Training city | Pilot area | Site-years | Observed | Predicted | Predicted / observed | Unclipped |",
  "| --- | --- | ---: | ---: | ---: | ---: | ---: |"
)
for (city in c("Raleigh", "Durham", "Portland", "Seattle", "Minneapolis")) {
  x <- results[[city]]$comparison_22_25[match(c("North", "Northwest", "Combined"), area)]
  lines <- c(lines, x[, sprintf("| %s | %s | %s | %d | %.1f | %s | %.1f |", city, area,
                               format(site_years, big.mark = ","), actual, fitted,
                               ifelse(actual > 0, sprintf("%.2f×", fitted / actual), "—"), open)])
}

lines <- c(
  lines, "", "## Common-years Chicago comparison, 2022–2024", "",
  "Over 2022–2024 (45,327 site-years; 15 North and 8 Northwest observed events), all six modeling cities have observed year effects.", "",
  "| Training city | Pilot area | Site-years | Observed | Predicted | Predicted / observed | Unclipped |",
  "| --- | --- | ---: | ---: | ---: | ---: | ---: |"
)
for (city in names(results)) {
  x <- results[[city]]$comparison_22_24[match(c("North", "Northwest", "Combined"), area)]
  lines <- c(lines, x[, sprintf("| %s | %s | %s | %d | %.1f | %s | %.1f |", city, area,
                               format(site_years, big.mark = ","), actual, fitted,
                               ifelse(actual > 0, sprintf("%.2f×", fitted / actual), "—"), open)])
}

lines <- c(
  lines, "", "## Pooled single-ADU models vs. Portland on Chicago", "",
  "Pooled Poisson models include city and year fixed effects across the single-ADU cities (excluding Seattle). Predictions below evaluate Chicago North and Northwest at each city intercept using the pooled slopes and common year effects.", "",
  "### 2022–2025 pool (Portland, Raleigh, Durham, Minneapolis)", "",
  "| City intercept | North (obs 19) | Northwest (obs 9) | Combined (obs 28) | Predicted / observed | Unclipped |",
  "| --- | ---: | ---: | ---: | ---: | ---: |"
)
for (cref in c("Portland", "Raleigh", "Durham", "Minneapolis")) {
  x <- pool_22_25$by_city[city_ref == cref]
  lines <- c(lines, sprintf("| %s | %.1f | %.1f | %.1f | %.2f× | %.1f |",
                            cref, x[area == "North"]$fitted, x[area == "Northwest"]$fitted,
                            x[area == "Combined"]$fitted, x[area == "Combined"]$fitted / 28,
                            x[area == "Combined"]$open))
}

lines <- c(
  lines, "", "### 2022–2024 pool (adds Bend)", "",
  "| City intercept | North (obs 15) | Northwest (obs 8) | Combined (obs 23) | Predicted / observed | Unclipped |",
  "| --- | ---: | ---: | ---: | ---: | ---: |"
)
for (cref in c("Portland", "Raleigh", "Durham", "Bend", "Minneapolis")) {
  x <- pool_22_24$by_city[city_ref == cref]
  lines <- c(lines, sprintf("| %s | %.1f | %.1f | %.1f | %.2f× | %.1f |",
                            cref, x[area == "North"]$fitted, x[area == "Northwest"]$fitted,
                            x[area == "Combined"]$fitted, x[area == "Combined"]$fitted / 23,
                            x[area == "Combined"]$open))
}

lines <- c(
  lines, "", "## Source rates, housing-age coverage, and gross Illinois permits per year", "",
  sprintf("Rates are per 1,000 estimated single-family homes per year. Chicago observed %.3f per 1,000 eligible site-years in 2022–2025 (%.3f in 2022–2024). Illinois uses %s homes and the 2025 year effect, before any baseline subtraction.",
          pilot[, 1000 * sum(observed) / sum(sf_homes_elig)],
          pilot[year %in% 2022:2024, 1000 * sum(observed) / sum(sf_homes_elig)],
          format(sum(il$sf_homes), big.mark = ",")), "",
  "| City (window) | Tracts | SF homes | Permits | Full window | 2022–24 | 2022–25 | 2025 | IL clipped | IL unclipped |",
  "| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |"
)
for (r in results) {
  lines <- c(lines, sprintf("| %s | %d | %s | %s | %.3f | %.3f | %s | %s | %s | %s |",
                            r$name, r$tracts, format(round(r$sf_elig), big.mark = ","),
                            format(r$permits, big.mark = ","), mean(r$ann$per_1k_sf), r$rate_22_24,
                            fmt_na(r$rate_22_25), fmt_na(r$rate_2025),
                            fmt_int_na(r$il_clip), fmt_int_na(r$il_unclip)))
}

# 4. Report screening checks and alternative fits; these do not alter the final challenge estimate.
pdx_pre_j <- st_join(
  st_join(st_transform(st_as_sf(pdx_clean$pre_screen[is_non_sf_host == FALSE], coords = c("OR_STP_X", "OR_STP_Y"), crs = 2913), 5070),
          pz[pz$ZONE %in% pdx_sf_zones, "ZONE"], left = FALSE),
  pdx_geo$tracts_sf[, "GEOID"], left = FALSE
)
pdx_pre_j <- pdx_pre_j[!duplicated(pdx_pre_j$APPLICATION), ]
ral_pre_z <- st_join(
  st_transform(st_as_sf(ral_screen$pre_screen[is_non_sf_host == FALSE & is_non_construction == FALSE], coords = c("X", "Y"), crs = 4326), 5070),
  rz[, "ZONE_TYPE"], left = FALSE
)
ral_pre_j <- st_join(ral_pre_z[ral_pre_z$ZONE_TYPE %in% sf_elig_zones, ], ral_geo$tracts_sf[, "GEOID"], left = FALSE)
ral_pre_j <- ral_pre_j[!duplicated(ral_pre_j$permitnum), ]
screen_comp <- data.table(
  city = c("Portland (2018–2025)", "Raleigh (2021–2025)", "Seattle (2020–2025)"),
  sf_elig = c(results$Portland$sf_elig, results$Raleigh$sf_elig, results$Seattle$sf_elig),
  years_n = c(8, 5, 6),
  unscreened_n = c(nrow(pdx_unscreened_j), nrow(ral_unscreened_j), nrow(s_unscreened)),
  existing_n = c(results$Portland$permits, results$Raleigh$permits, results$Seattle$permits),
  new_house_180 = c(
    sum(pdx_pre_j$is_new_primary_180),
    sum(ral_pre_j$is_new_primary_180),
    sum(s_unscreened$is_new_primary_180)
  )
)
screen_comp[, `:=`(
  new_house_n = unscreened_n - existing_n,
  pct_new_house = 100 * (unscreened_n - existing_n) / unscreened_n,
  rate_before = 1000 * unscreened_n / (sf_elig * years_n),
  rate_after = 1000 * existing_n / (sf_elig * years_n)
)]
screen_comp[, rate_change_pct := 100 * (rate_after - rate_before) / rate_before]

nh_summary <- classified_permits[, .(
  existing_sf = sum(adu_category == "existing_sf_adu"),
  new_home_sf = sum(adu_category == "new_home_sf_adu"),
  same_permit = sum(new_home_method == "same_permit_sfd"),
  match_180d = sum(new_home_method == "parcel_match_180d"),
  match_365d = sum(new_home_method == "parcel_match_365d"),
  desc_only = sum(new_home_method == "description_new_sfr")
), by = city]
nh_summary[, `:=`(total_sf = existing_sf + new_home_sf)]
nh_summary[, new_home_share := 100 * new_home_sf / total_sf]

lines <- c(
  lines, "", "### Effect of removing new-house ADUs (±365 days)", "",
  "Tagging ADUs paired with a new single-family house permit (±365 days or same permit) separates existing-home uptake from new-construction ADUs in Portland, Raleigh, and Seattle (Durham, Bend, Minneapolis, and Tempe also mark new-house SF ADUs separately below).", "",
  "| City (window) | Unscreened ADUs | New-house ADUs (±365d) | Existing-home ADUs | Share new-house | Rate before | Rate after | Change |",
  "| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |",
  screen_comp[, sprintf("| %s | %s | %s | %s | %.1f%% | %.3f | %.3f | %.1f%% |",
                        city, format(unscreened_n, big.mark = ","), format(new_house_n, big.mark = ","),
                        format(existing_n, big.mark = ","), pct_new_house, rate_before, rate_after, rate_change_pct)],
  "", "### ADUs constructed alongside new single-family homes (all cities, marked separately)", "",
  "Every qualifying single-family ADU in modeled tracts is exported in `sf_adu_permits_classified.csv` and tracked in `validation.rds` (`adu_new_home` alongside `adu_sf`).", "",
  "| City | Existing-home SF ADUs | New-home SF ADUs | Same-permit | Parcel/addr ≤180d | Parcel/addr 181–365d | Desc-only | New-home share |",
  "| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |",
  nh_summary[, sprintf("| %s | %s | %s | %d | %d | %d | %d | %.1f%% |",
                       city, format(existing_sf, big.mark = ","), format(new_home_sf, big.mark = ","),
                       same_permit, match_180d, match_365d, desc_only, new_home_share)],
  "", "### Chicago housing-age coverage vs. training samples", "",
  "| Training sample | Median year built (min–max) | 1st pct | Chicago site-years < min | Chicago site-years < 1st pct |",
  "| --- | --- | ---: | ---: | ---: |"
)
for (nm in names(results)) {
  a <- results[[nm]]$age
  lines <- c(lines, sprintf("| %s | %.0f–%.0f | %.0f | %.1f%% | %.1f%% |",
                            nm, a$min_train, a$max_train, a$p01_train, a$pct_below_min, a$pct_below_p01))
}
lines <- c(lines, sprintf("| Pooled 2022–2025 (4 single-ADU cities) | %.0f–%.0f | %.0f | %.1f%% | %.1f%% |",
                          pool_22_25$age$min_train, pool_22_25$age$max_train, pool_22_25$age$p01_train,
                          pool_22_25$age$pct_below_min, pool_22_25$age$pct_below_p01))

# City audits, exclusions, and descriptive comparisons
dc_2025 <- dur_clean$all_candidates[issue_yr %in% 2020:2025 & is_issued == TRUE]
dur_std_res_total <- nrow(unique(st_drop_geometry(st_join(dur_sf, dz[dz$is_std_res, "UDO_LABEL"], left = FALSE)), by = "PermitNum"))
dur_pdr_total <- nrow(unique(st_drop_geometry(st_join(dur_sf, dz[dz$is_pdr, "UDO_LABEL"], left = FALSE)), by = "PermitNum"))
dur_modeled <- sum(p_dur$adu_sf)
dur_unmatched <- dur_std_res_total - dur_modeled
bnd_modeled <- sum(p_bnd$adu_sf)
bnd_unmatched <- nrow(bnd_clean$data) - bnd_modeled
mpls_22_25 <- mpls_clean$all_candidates[issue_yr %in% 2022:2025]
tmp_2025 <- tmp_clean$all_candidates[issue_yr == 2025 & is_removed == FALSE & is_issued == TRUE]

# Annual rates table across all modeling cities + Tempe 2025
ann_all <- rbindlist(c(
  lapply(names(results), function(nm) data.table(city = nm, results[[nm]]$ann)),
  list(data.table(city = "Tempe (SF zones)", year = 2025L, permits = sum(p_tmp$adu_sf),
                  sf = sum(p_tmp$sf_homes_elig), per_1k_sf = 1000 * sum(p_tmp$adu_sf) / sum(p_tmp$sf_homes_elig)))
))

lines <- c(
  lines, "", "### Annual permits and rates per 1,000 eligible homes", "",
  "| City | Year | Eligible SF homes | Permits | Per 1,000 SF homes |",
  "| --- | ---: | ---: | ---: | ---: |",
  ann_all[, sprintf("| %s | %d | %s | %s | %.3f |", city, year,
                    format(round(sf), big.mark = ","), format(permits, big.mark = ","), per_1k_sf)],
  "", "## City permit audits, exclusions, and descriptive comparisons", "",
  sprintf("- **Portland (2018–2025):** Restricted to single-dwelling zones (`R2.5`, `R5`, `R7`, `R10`, `R20`, `RF`), excluded %d `-REV-` revisions, %d non-SF/townhouse/duplex permits, and %d parcel-duplicate permits (`TAXLOT_STATE_ID`), recovered %d locations from unique tax-lot matches, and omitted %d original permits without reliable coordinates. Of %s located existing-SF-candidate permits (%s in single-dwelling modeled tracts), excluded %d new-house ADUs within ±365 days of a new SFD permit on the same taxlot (%d within ±180 days; %d on the SFD permit itself; %d in single-dwelling modeled tracts, leaving %s existing-home SF ADUs).",
          pdx_clean$revisions, pdx_clean$non_sf_excluded, pdx_clean$dup_site_excluded, pdx_clean$recovered, pdx_clean$unresolved,
          format(nrow(pdx_unscreened), big.mark = ","), format(nrow(pdx_unscreened_j), big.mark = ","),
          pdx_clean$new_house_excluded_365, pdx_clean$new_house_excluded_180, pdx_clean$same_permit_excluded,
          screen_comp[1, new_house_n], format(results$Portland$permits, big.mark = ",")),
  sprintf("- **Raleigh (2021–2025):** From %d in-city first-ADU SF permits (%d in `R-1..R-10` modeled tracts; after excluding %d non-SF/duplex/townhome host permits, %d non-construction repair permit, and %d duplicate-`pin` permits), excluded %d paired with a new SFD permit on the same `pin` within ±365 days (%d within ±180 days; %d in `R-1..R-10` modeled tracts, leaving %d existing-home SF ADUs).",
          nrow(ral_unscreened), nrow(ral_unscreened_j),
          ral_screen$non_sf_excluded, ral_screen$non_construction_excluded, ral_screen$dup_site_excluded,
          ral_screen$excluded_365, ral_screen$excluded_180,
          screen_comp[2, new_house_n], results$Raleigh$permits),
  sprintf("- **Seattle (2020–2025):** Excluded %d non-SF/two-family/townhouse/multifamily records from `NR`/`SF` zones. From %s remaining `NR`/`SF` ADU records in modeled tracts (%s total before tract filter), excluded %s paired with a new detached SFD permit on the same `DevSite_ID`/address or matching new-SFR description within ±365 days (%s within ±180 days; %s sharing a `PRMT_NR`), leaving %s existing-home ADUs.",
          sea_clean$non_sf_excluded,
          format(nrow(s_unscreened), big.mark = ","), format(nrow(sea_clean$pre_screen[is_non_sf_host == FALSE]), big.mark = ","),
          format(screen_comp[3, new_house_n], big.mark = ","),
          format(screen_comp[3, new_house_180], big.mark = ","),
          format(sum(s_unscreened$same_permit_sfd), big.mark = ","),
          format(results$Seattle$permits, big.mark = ",")),
  sprintf("- **Durham (2020–2025):** From %s issued ADU-related records (combining `BLD_Type = Accessory Dwelling`, `PROJECT_TYPE` ADU tags, and description matches), excluded %d negated/ambiguous mentions, %d non-construction/solar/deck/contractor-change records, %d co-occurring with new primary single-family homes (±180 days; %d within ±90 days), %d on non-single-family hosts (duplex/townhome/`Unit C`/multi-unit), %d missing coordinates, %d outside city limits, and %d duplicate parcel permits, leaving %d qualifying first-ADU permits. Matching Raleigh's `PD` adjustment, excluding `PDR` (`Planned Development Residential`, `30.3%%` of residential land under site-specific plans/HOAs, yielding %d ADUs; plus %d in commercial `CG`/`CN`) leaves %d permits in standard residential districts (`RR`, `RS-*`, `RU-*`, `RC`; %d matched to the 60 modeled tracts and %d dropped in tracts lacking ACS `median_value` or <5%% city area). Qualifying city permits include %d conversions and %d legalizations.",
          format(nrow(dc_2025), big.mark = ","),
          dc_2025[is_negated == TRUE, .N],
          dc_2025[is_negated == FALSE & is_non_construction == TRUE, .N],
          dc_2025[is_negated == FALSE & is_non_construction == FALSE & is_new_primary == TRUE, .N],
          dc_2025[is_negated == FALSE & is_non_construction == FALSE & is_new_primary_90 == TRUE, .N],
          dc_2025[is_negated == FALSE & is_non_construction == FALSE & is_new_primary == FALSE & is_non_sf_host == TRUE, .N],
          dc_2025[is_negated == FALSE & is_non_construction == FALSE & is_new_primary == FALSE & is_non_sf_host == FALSE & has_xy == FALSE, .N],
          dc_2025[is_negated == FALSE & is_non_construction == FALSE & is_new_primary == FALSE & is_non_sf_host == FALSE & has_xy == TRUE & in_city == FALSE, .N],
          dc_2025[base_ok == TRUE & dup_site == TRUE, .N],
          nrow(dur_clean$data), dur_pdr_total, nrow(dur_clean$data) - dur_std_res_total - dur_pdr_total,
          dur_std_res_total, dur_modeled, dur_unmatched,
          dur_clean$data[is_conversion == TRUE, .N], dur_clean$data[is_legalization == TRUE, .N]),
  sprintf("  - *Durham EHC Oct 1, 2019–Oct 1, 2023 reconciliation:* `BLD_Type = Accessory Dwelling` or `PROJECT_TYPE` ADU tags yield %d issued records (%d inside city limits). Adding description matches yields %d non-negated issued records (%d inside city limits); excluding non-construction, new-primary co-builds, non-SF hosts, out-of-city/unlocated records, and parcel duplicates leaves %d qualifying standalone existing-SF permits. The December 2023 EHC Final Report (read, pp. 1–8) counts 232 ADU permits (20 in full-year 2019, 30 in 2020, 62 in 2021, 49 in 2022, 71 through Oct 1, 2023; 95 EHC-enabled) across city and county while explicitly excluding ADUs permitted with new SFD construction; our 2023 match to Oct 1 (72 excl. new-SFD/duplex same-permit builds) aligns closely, while 2019–2022 differences reflect Jan–Sep 2019 permits and pre-2023 `Single Family House`/`Accessory Structure` records whose public `MapServer` descriptions omitted \"ADU.\"",
          dur_clean$ehc_reconciliation$prelim_type_or_tag_all,
          dur_clean$ehc_reconciliation$prelim_type_or_tag_in_city,
          dur_clean$ehc_reconciliation$combined_non_neg_all,
          dur_clean$ehc_reconciliation$combined_non_neg_in_city,
          dur_clean$ehc_reconciliation$standalone_sf_qualifying_in_city),
  sprintf("- **Bend (2020–2024):** Starting from %d initial `UseDesc = Accessory Dwelling Unit` new-construction records in 2020–2024, %d had issued/closed/finaled status; %d remained after the ±180-day `TAXLOT` new-SFD screen (%d after ±90 days, with the 6 extra matches in 91–180 days all confirmed as concurrent SFD+ADU builds). Including manufactured/tiny-home ADUs and qualifying additions while excluding non-ADU/reissue/duplicate-`TAXLOT` records yields %d qualifying permits (%d matched to modeled tracts; %d dropped in a tract with <5%% city area), including %d conversions and %d legalizations. The 2025 window (%d pre-July 18, %d post-July 18 qualifying builds) is kept separate because Ordinance No. NS-2532 (adopted June 18, 2025; read, pp. 1–40) legalized two ADUs per lot (800 sq ft max for the first, 500 sq ft max for the second, with no parking requirement and a sewer-capacity test) while excluding middle-housing land divisions and cottage developments.",
          bnd_clean$screen$initial_new_adu_2020_2024,
          bnd_clean$screen$issued_new_adu_2020_2024,
          bnd_clean$screen$remain_after_180d,
          bnd_clean$screen$remain_after_90d,
          nrow(bnd_clean$data), bnd_modeled, bnd_unmatched,
          bnd_clean$data[is_conversion == TRUE, .N], bnd_clean$data[is_legalization == TRUE, .N],
          bnd_clean$screen$pre_ns2532_2025, bnd_clean$screen$post_ns2532_2025),
  sprintf("- **Minneapolis (2022–2025):** From %d local candidates in 2022–2025 (out of 553 total since 2016), removed %d trade permits (`Plumbing`/`Mechanical`), %d commercial/adult-daycare records, %d expired/cancelled permits, %d negated mentions (`not an ADU`), %d repairs/re-roofs/non-unit edits, %d new-primary SFD builds with ADU, %d duplex/townhome/multifamily host records, and %d prior-parcel duplicate (`APN`), leaving %d qualifying existing-SF permits (all %d matched to tracts; %d internal basement/interior conversions, %d detached/attached-addition units, and %d legalizations). Live `CCS_Permits` checks of `Res` `Conversion` (`35` rows) and `occupancyType = Accessory` (`37` rows) since 2022 confirmed zero untagged ADUs outside the 553-row extract. Across `2016–2025` under the same rules, qualifying ADUs fell from `26, 22, 25, 18` in `2017–2020` to `9, 10, 7, 10, 8` in `2021–2025` (matching Metropolitan Council benchmarks of `12` in 2022 and `8` in 2023 via search summary), with internal conversions dropping from `11–12/yr` (`2017–2019`) to `1–3/yr` (`2022–2025`) as Minneapolis kept owner-occupancy and deed-covenant rules on internal ADUs even after dropping owner-occupancy for detached/attached ADUs in March 2021.",
          nrow(mpls_22_25),
          mpls_22_25[is_trade == TRUE, .N],
          mpls_22_25[is_trade == FALSE & is_commercial_daycare == TRUE, .N],
          mpls_22_25[is_trade == FALSE & is_commercial_daycare == FALSE & is_issued == FALSE, .N],
          mpls_22_25[is_trade == FALSE & is_commercial_daycare == FALSE & is_issued == TRUE & is_negated == TRUE, .N],
          mpls_22_25[is_trade == FALSE & is_commercial_daycare == FALSE & is_issued == TRUE & is_negated == FALSE & is_repair_or_nonunit == TRUE, .N],
          mpls_22_25[is_trade == FALSE & is_commercial_daycare == FALSE & is_issued == TRUE & is_negated == FALSE & is_repair_or_nonunit == FALSE & is_new_primary == TRUE, .N],
          mpls_22_25[is_trade == FALSE & is_commercial_daycare == FALSE & is_issued == TRUE & is_negated == FALSE & is_repair_or_nonunit == FALSE & is_new_primary == FALSE & is_duplex_host == TRUE, .N],
          mpls_22_25[parcel_claimed == TRUE & dup_site == TRUE, .N],
          nrow(mpls_clean$data), nrow(mpls_j),
          mpls_clean$data[is_internal == TRUE, .N], mpls_clean$data[is_internal == FALSE, .N],
          mpls_clean$data[is_legalization == TRUE, .N]),
  sprintf("- **Tempe, AZ (2025 descriptive comparison only):** Only one complete calendar year (2025) is available so far (plus 56 issued/completed records through December 2026). Among %d issued, non-removed 2025 records, %d are non-ADU/reconstruct/renewals, %d are new primary homes with ADU, %d is in `R-2` (`BP251279` at `936 E WEBER DR`, an existing single-family carport conversion eligible under AZ HB 2720 in `R-2`), %d is a second/RE permit, %d have blank zoning (`5` located inside Tempe), and %d lack coordinates, leaving %d located `R1-*`/`AG` first-ADU permits (%d conversions) across %s ACS SF homes (%.3f per 1,000; or %d including blank-zone/unlocated SF-zone records = %.3f per 1,000, and note `20.0%%` of Tempe's ACS SF stock is 1-unit attached).",
          nrow(tmp_2025),
          tmp_2025[is_non_adu == TRUE, .N],
          tmp_2025[is_non_adu == FALSE & is_new_primary == TRUE, .N],
          tmp_2025[is_non_adu == FALSE & is_new_primary == FALSE & is_mf_or_test_zone == TRUE, .N],
          tmp_2025[base_ok == TRUE & is_second_adu == TRUE, .N],
          tmp_2025[base_ok == TRUE & is_second_adu == FALSE & is_zone_missing == TRUE, .N],
          tmp_2025[base_ok == TRUE & is_second_adu == FALSE & is_sf_zone == TRUE & has_xy == FALSE, .N],
          sum(p_tmp$adu_sf), tmp_clean$data[is_conversion == TRUE, .N],
          format(round(sum(p_tmp$sf_homes_elig)), big.mark = ","), 1000 * sum(p_tmp$adu_sf) / sum(p_tmp$sf_homes_elig),
          tmp_2025[qualifies_incl_unlocated_or_blank_zone == TRUE, .N],
          1000 * tmp_2025[qualifies_incl_unlocated_or_blank_zone == TRUE, .N] / sum(p_tmp$sf_homes_elig)),
  "- **Evanston, IL (2021–2026 YTD descriptive / pending FOIA):** Accela portal General Search lacks CSV/bulk export and work-description keyword search, and permit detail pages (`CapDetail.aspx`) are gated by Cloudflare bot verification. Under Evanston Zoning Code Section 6-4-6-10, ADUs are permitted citywide in residential districts `R1–R6` with no minimum lot size or owner-occupancy requirement; transit proximity (`TODArea`) only waives the 1-space parking mandate, and `41` of `49` parcel-matched `2021–2026` YTD permits sit outside `TODArea` (`R1`: `20`, `R3`: `14`, `R4a`: `6`, `R5`: `5`, `R2`: `3`, `R4`: `1`). Across `2021–2026` YTD (through Dec 15, 2026), `DETACHED ADU` (`62` rows: `33` issued/completed, `8` expired, `8` in review/pending, `13` `TMP` drafts) and `INTERIOR ADU` (`39` rows: `17` issued/completed, `9` in review/pending, `13` `TMP` drafts) total **50** issued/completed ADUs (`7, 3, 10, 14, 11` in `2021–2025`, plus `5` in `2026` YTD). Joining pre-ADU `2020` Cook County Assessor classes (`ptaxsim.db`) shows that of the `45` issued/completed permits in `2021–2025` (`100%` matched), only **28** (`21` Detached, `7` Interior) were on pre-existing single-family parcels (`class 202–210, 234, 278`), while **16** (`8` Detached, `8` Interior) were built on existing `class 211` (`2–6`-flat) properties and **1** (`25INTA-0578`) on `class 315` (`531 Hinman Ave`). Thus Evanston's single-family-only `2021–2025` rate is **0.439** per 1,000 ACS SF homes/year (**0.553** per 1,000 of Evanston's `10,121` Cook 2020 SF parcels), compared with **0.705** when dividing all `45` ADUs across `12,758` ACS SF homes; a `2021–2026` FOIA request is prepared at `data/raw/adu_benchmarks/evanston/evanston_records_request_20261215.md`."
)

for (r in results) {
  lines <- c(lines, "", paste("##", r$name), "",
             "| Covariate (1 SD) | Coef | Robust SE | p-value |",
             "| --- | ---: | ---: | ---: |")
  idx <- grepl("^z_", rownames(r$ct))
  for (nm in rownames(r$ct)[idx]) {
    lines <- c(lines, sprintf("| %s | %.3f | %.3f | %.4f |", nm, r$ct[nm, 1], r$ct[nm, 2], r$ct[nm, 4]))
  }
}

for (pool in list(pool_22_25, pool_22_24)) {
  lines <- c(lines, "", paste("##", pool$name), "",
             "| Term | Coef | Robust SE | p-value |",
             "| --- | ---: | ---: | ---: |")
  for (nm in rownames(pool$ct)) {
    lines <- c(lines, sprintf("| %s | %.3f | %.3f | %.4f |", nm, pool$ct[nm, 1], pool$ct[nm, 2], pool$ct[nm, 4]))
  }
}

writeLines(lines, file.path(out_dir, "non_ca_adu_summary.md"))
cat(paste(lines, collapse = "\n"), "\n")
