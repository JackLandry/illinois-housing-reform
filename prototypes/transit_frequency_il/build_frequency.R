# Peak transit frequency for Illinois from current GTFS schedules, by stop and by census block group.
#
# Replaces EPA Smart Location Database v3 D4C (2020 GTFS, gaps outside Chicago) as the transit-density input; see
# docs/DEFERRED.md. Feeds come from scripts/download_data.py gtfs_il (agency URL + Mobility Database copy per agency).
#
# Method
#   - One reference weekday (REF). For each agency the candidate file running the most trips on REF is used. A feed
#     with no service on REF is stale: it is used at the nearest same-weekday date with typical service, and flagged.
#   - Cleaning (gtfs_clean.R): active services, frequencies.txt expansion, interpolation of untimed stops, drop-off-only
#     stops removed, platforms rolled up to parent stations.
#   - Windows: AM 6-9 am, PM 4-7 pm (the SLD D4C window). Trips per hour = distinct trips in the window / hours.
#   - Stop level: trips per hour per station x route x direction (the input for a "major transit stop" headway rule),
#     and per station across all routes.
#   - Block-group level, SLD-style D4C: distinct PM trips stopping within 1/4 mile (402 m) of the block-group boundary,
#     per hour. Computed on 2020 block groups (model geography) and 2010 block groups (SLD geography, for validation).
#     d4c_gtfs counts every trip in both directions. d4c_route_maxdir counts each route once at its busier direction;
#     it matches SLD D4C closely (median ratio ~1), so use it wherever SLD comparability matters.
#
# Run: Rscript prototypes/transit_frequency_il/build_frequency.R   (from the repo root)
# Out: prototypes/transit_frequency_il/output/ (CSV tables, summary.md), including all-day rail stops.
suppressPackageStartupMessages(library(sf))
source("prototypes/transit_frequency_il/gtfs_clean.R")

REF <- as.Date("2026-11-18")                       # a Wednesday, clear of Thanksgiving week
WINDOWS <- list(am = c(6, 9), pm = c(16, 19))      # hours after midnight
HRS <- map_dbl(WINDOWS, diff)
QTR_MILE <- 402.336                                # metres
GTFS_ROOT <- normalizePath("data/raw/gtfs", mustWork = TRUE)
feed_dir <- Sys.getenv("GTFS_DIR", unset = "")
if (!nzchar(feed_dir)) {
  candidates <- list.dirs(GTFS_ROOT, recursive = FALSE, full.names = TRUE)
  if (!length(candidates)) stop("No GTFS snapshots found under data/raw/gtfs.")
  feed_dir <- tail(sort(candidates), 1)
}
FEED_DIR <- normalizePath(feed_dir, mustWork = TRUE)
if (!startsWith(FEED_DIR, paste0(GTFS_ROOT, "/"))) {
  stop("GTFS_DIR must point to a dated snapshot under data/raw/gtfs.")
}
FEED_DIR_REL <- substring(FEED_DIR, nchar(GTFS_ROOT) + 2)
OUT <- "prototypes/transit_frequency_il/output"
dir.create(OUT, showWarnings = FALSE)
CRS_M <- 5070                                      # CONUS Albers, metres
RAIL <- c("0", "1", "2", "5", "7", "12")           # tram/light rail, subway, commuter rail, cable, funicular, monorail
# Counties with a fixed-route system but no usable public GTFS (NTD 2023 weblinks / Mobility Database, 2026-11-11)
NO_FEED <- character()

# ---- choose one file per agency -------------------------------------------------------------------------------
check_candidate <- function(f) {
  g <- read_gtfs(f, c("calendar", "calendar_dates", "trips"))
  p <- pick_date(g, REF); sr <- service_range(g)
  tibble(file = f, date = p$date, trips = as.integer(p$trips), stale = p$stale, svc_end = if (is.null(sr)) as.Date(NA) else sr[2])
}
cand <- tibble(file = list.files(FEED_DIR, "\\.zip$", full.names = TRUE)) |>
  mutate(agency = str_remove(basename(file), "__.*"), copy = str_remove_all(basename(file), "^[^_]+__|\\.zip$")) |>
  filter(agency != "chicagowatertaxi") # Ignore cached copies downloaded by earlier versions.
cand <- cand |> left_join(map(cand$file, check_candidate) |> list_rbind(), by = "file")
feeds <- cand |> filter(trips > 0) |> arrange(agency, stale, desc(date), desc(trips)) |> distinct(agency, .keep_all = TRUE)
dropped <- setdiff(cand$agency, feeds$agency)

# ---- stop events ------------------------------------------------------------------------------------------------
in_window <- function(e, w) e |> filter(t >= WINDOWS[[w]][1] * 3600, t < WINDOWS[[w]][2] * 3600) |> mutate(window = w)
read_feed <- function(agency, file, date, copy) {
  g <- read_gtfs(file)
  all_events <- stop_events(g, date, include_dropoff_only = TRUE) |> mutate(feed = agency)
  service <- all_events |> distinct(feed, station_id, route_id)
  e <- all_events |> filter(is.na(pickup_type) | pickup_type != "1")
  win <- map(names(WINDOWS), \(w) in_window(e, w)) |> list_rbind()
  hourly <- e |> filter((t >= 6 * 3600 & t < 9 * 3600) | (t >= 15 * 3600 & t < 19 * 3600))   # NITA peaks: AM 6-9, PM 3-6; PM 6-7 kept for the SLD window
  routes <- tibble(feed = agency, route_id = g$routes$route_id, route_short_name = col_or(g$routes, "route_short_name"),
                   route_long_name = col_or(g$routes, "route_long_name"), route_type = g$routes$route_type)
  stops <- tibble(feed = agency, station_id = g$stops$stop_id, stop_name = g$stops$stop_name,
                  lat = as.numeric(g$stops$stop_lat), lon = as.numeric(g$stops$stop_lon))
  stats <- tibble(agency, day_trips = n_distinct(e$trip_id), pm_trips = n_distinct(win$trip_id[win$window == "pm"]),
                  interp_share = round(mean(e$interpolated), 3))
  cat(sprintf("%-11s %-12s %s trips=%6d pm=%5d interpolated=%.2f\n", agency, copy, format(date), stats$day_trips, stats$pm_trips, stats$interp_share))
  list(ev = win, hourly = hourly, service = service, routes = routes, stops = stops, stats = stats)
}
parts <- pmap(select(feeds, agency, file, date, copy), read_feed)
routes <- map(parts, "routes") |> list_rbind()
stops <- map(parts, "stops") |> list_rbind()
service <- map(parts, "service") |> list_rbind() |>
  inner_join(select(routes, feed, route_id, route_type), by = c("feed", "route_id")) |>
  inner_join(stops, by = c("feed", "station_id")) |>
  filter(route_type %in% RAIL, !is.na(lat), !is.na(lon)) |>
  distinct(feed, station_id, stop_name, lat, lon, route_type)
feeds <- feeds |> left_join(map(parts, "stats") |> list_rbind(), by = "agency")
sha256_file <- function(path) {
  con <- file(path, "rb")
  on.exit(close(con))
  as.character(openssl::sha256(con))
}
feeds <- feeds |> mutate(sha256 = map_chr(file, sha256_file))
hourly <- map(parts, "hourly") |> list_rbind() |>
  inner_join(select(routes, feed, route_id, route_type), by = c("feed", "route_id")) |>
  filter(route_type != "4") |> select(-route_type)
ev <- map(parts, "ev") |> list_rbind() |> left_join(select(routes, feed, route_id, route_type), by = c("feed", "route_id")) |>
  filter(route_type != "4")
rm(parts)

# ---- stop level -------------------------------------------------------------------------------------------------
srd <- ev |>
  distinct(feed, station_id, route_id, direction_id, window, trip_id) |>
  count(feed, station_id, route_id, direction_id, window, name = "trips") |>
  mutate(tph = trips / HRS[window]) |>
  select(-trips) |>
  pivot_wider(names_from = window, values_from = tph, values_fill = 0, names_glue = "{window}_tph") |>
  left_join(routes, by = c("feed", "route_id")) |>
  mutate(rail = route_type %in% RAIL) |>
  left_join(
    # Trips per clock hour (tph_h6 = 6-7 am, ..., tph_h18 = 6-7 pm; hours 6-8 and 15-18 are kept). The People Over Parking Act mapping (NITA) asks
    # whether ANY single peak hour reaches a 15-minute interval, so window averages are not enough.
    hourly |> mutate(hour = floor(t / 3600)) |> distinct(feed, station_id, route_id, direction_id, hour, trip_id) |>
      count(feed, station_id, route_id, direction_id, hour) |>
      pivot_wider(names_from = hour, values_from = n, values_fill = 0, names_prefix = "tph_h"),
    by = c("feed", "station_id", "route_id", "direction_id")) |>
  mutate(across(starts_with("tph_h"), \(x) coalesce(x, 0))) |>
  relocate(feed, route_id, route_short_name, route_long_name, route_type, station_id, direction_id)

stn <- ev |>
  distinct(feed, station_id, window, trip_id) |>
  count(feed, station_id, window, name = "trips") |>
  mutate(tph = trips / HRS[window]) |>
  select(-trips) |>
  pivot_wider(names_from = window, values_from = tph, values_fill = 0, names_glue = "{window}_tph_all") |>
  left_join(srd |> summarise(am_tph_best = max(am_tph), pm_tph_best = max(pm_tph), n_routes = n_distinct(route_id),
                             rail = any(rail), .by = c(feed, station_id)), by = c("feed", "station_id")) |>
  inner_join(stops, by = c("feed", "station_id")) |>
  filter(!is.na(lat), !is.na(lon))

# ---- block groups -----------------------------------------------------------------------------------------------
pts <- st_as_sf(stn, coords = c("lon", "lat"), crs = 4326, remove = FALSE) |> st_transform(CRS_M)
read_bg <- function(path) {
  b <- st_read(paste0("/vsizip/", path), quiet = TRUE)
  b$GEOID <- if ("GEOID" %in% names(b)) b$GEOID else str_remove(b$GEO_ID, "^1500000US")
  st_transform(b["GEOID"], CRS_M)
}
per_bg <- function(trips, pair) trips |> inner_join(pair, by = c("feed", "station_id"), relationship = "many-to-many")
bg_measures <- function(bg) {
  pair <- st_join(pts[c("feed", "station_id")], st_buffer(bg, QTR_MILE), join = st_intersects, left = FALSE) |>
    st_drop_geometry() |> distinct(feed, station_id, GEOID)
  pm <- ev |> filter(window == "pm") |> distinct(feed, station_id, trip_id, route_id, direction_id)
  am <- ev |> filter(window == "am") |> distinct(feed, station_id, trip_id)
  d4c <- per_bg(pm, pair) |> distinct(GEOID, feed, trip_id) |> count(GEOID, name = "n") |>
    transmute(GEOID, d4c_gtfs = n / HRS[["pm"]])
  # SLD-style variant: each route counted once, at its busier direction (SLD v3 sums route frequencies)
  maxdir <- per_bg(pm, pair) |> distinct(GEOID, feed, route_id, direction_id, trip_id) |>
    count(GEOID, feed, route_id, direction_id) |>
    summarise(n = max(n), .by = c(GEOID, feed, route_id)) |>
    summarise(d4c_route_maxdir = sum(n) / HRS[["pm"]], .by = GEOID)
  am_ph <- per_bg(am, pair) |> distinct(GEOID, feed, trip_id) |> count(GEOID, name = "n") |>
    transmute(GEOID, am_trips_ph = n / HRS[["am"]])
  near <- pair |> inner_join(stn, by = c("feed", "station_id")) |>
    summarise(n_stops_qtr = n(), best_route_pm_tph = max(pm_tph_best), best_route_am_tph = max(am_tph_best),
              rail_qtr = any(rail), feeds = paste(sort(unique(feed)), collapse = ";"), .by = GEOID)
  tibble(GEOID = bg$GEOID) |>
    left_join(d4c, by = "GEOID") |> left_join(maxdir, by = "GEOID") |> left_join(am_ph, by = "GEOID") |>
    left_join(near, by = "GEOID") |>
    mutate(across(c(d4c_gtfs, d4c_route_maxdir, am_trips_ph, n_stops_qtr, best_route_pm_tph, best_route_am_tph), \(x) coalesce(x, 0)),
           rail_qtr = coalesce(rail_qtr, FALSE), feeds = coalesce(feeds, ""),
           county = str_sub(GEOID, 1, 5), no_feed_county = county %in% names(NO_FEED))
}
bg20_sf <- read_bg("data/raw/tiger/cb_2020_17_bg_500k.zip")
bg20 <- bg_measures(bg20_sf)
bg10 <- bg_measures(read_bg("data/raw/tiger/gz_2010_17_150_00_500k.zip"))
near_il <- st_join(pts[c("feed", "station_id")], st_buffer(bg20_sf, QTR_MILE), left = FALSE) |>
  st_drop_geometry() |> distinct(feed, station_id) |> mutate(near_il = TRUE)
stn <- stn |> left_join(near_il, by = c("feed", "station_id")) |> mutate(near_il = coalesce(near_il, FALSE))

# ---- compare with SLD D4C on 2010 block groups ------------------------------------------------------------------
sld <- read_csv("data/raw/sld/EPA_SmartLocationDatabase_V3_Jan_2021_Final.csv",
                col_select = c(STATEFP, COUNTYFP, TRACTCE, BLKGRPCE, TotPop, D4C), col_types = cols(.default = col_character()),
                progress = FALSE) |>
  filter(as.integer(STATEFP) == 17) |>
  transmute(GEOID = sprintf("%02d%03d%06d%01d", as.integer(STATEFP), as.integer(COUNTYFP), as.integer(TRACTCE), as.integer(BLKGRPCE)),
            TotPop = as.numeric(TotPop), D4C = as.numeric(D4C))
cmp <- sld |> inner_join(bg10, by = "GEOID") |> mutate(sld_class = if_else(D4C > 0, "sld_served", "sld_missing"))

# ---- write ------------------------------------------------------------------------------------------------------
feeds |> transmute(agency, copy, file = basename(file),
                   feed_path = file.path("data/raw/gtfs", FEED_DIR_REL, basename(file)),
                   sha256, reference_date = REF, date_used = date, stale, svc_end,
                   day_trips, pm_trips, interp_share) |>
  write_csv(file.path(OUT, "feeds_used.csv"))
write_csv(arrange(srd, feed, station_id, route_id, direction_id), file.path(OUT, "il_stop_route_peak.csv"))
write_csv(arrange(stn, feed, station_id), file.path(OUT, "il_stop_peak.csv"))
write_csv(arrange(service, feed, station_id, route_type), file.path(OUT, "il_stop_service.csv"))
write_csv(arrange(bg20, GEOID), file.path(OUT, "il_bg2020_transit.csv"))
write_csv(arrange(cmp, GEOID), file.path(OUT, "il_bg2010_transit_vs_sld.csv"))

# ---- summary.md -------------------------------------------------------------------------------------------------
md_table <- function(d) {
  fmt <- \(x) if (is.numeric(x)) format(round(x, 2), big.mark = ",", trim = TRUE) else as.character(x)
  d <- mutate(d, across(everything(), fmt))
  c(paste("|", paste(names(d), collapse = " | "), "|"), paste("|", paste(rep("---", ncol(d)), collapse = " | "), "|"),
    pmap_chr(d, \(...) paste("|", paste(c(...), collapse = " | "), "|")))
}
both <- filter(cmp, D4C > 0, d4c_gtfs > 0)
val_row <- function(label, v) {
  r <- both[[v]] / both$D4C
  tibble(measure = label, log_correlation = cor(log(both$D4C), log(pmax(both[[v]], 0.01))),
         median_ratio = median(r), p25_ratio = quantile(r, .25), p75_ratio = quantile(r, .75))
}
val <- bind_rows(val_row("d4c_gtfs (all trips, both directions)", "d4c_gtfs"),
                 val_row("d4c_route_maxdir (each route once, busier direction)", "d4c_route_maxdir"))
pop <- sum(cmp$TotPop)
n_fmt <- \(x) format(x, big.mark = ","); pct <- \(x) sprintf("%.0f%%", 100 * x / pop)
cov <- tibble(
  measure = c("Block groups with PM-peak service within 1/4 mile", "Share of residents in those block groups",
              "Residents where SLD D4C is missing but GTFS finds service",
              "Share of residents in block groups within 1/4 mile of a route running 4+ trips/hour (PM, one direction)",
              "Share of residents in block groups within 1/4 mile of a rail stop"),
  sld = c(n_fmt(sum(cmp$D4C > 0)), pct(sum(cmp$TotPop[cmp$D4C > 0])), "", "", ""),
  gtfs = c(n_fmt(sum(cmp$d4c_gtfs > 0)), pct(sum(cmp$TotPop[cmp$d4c_gtfs > 0])),
           n_fmt(sum(cmp$TotPop[cmp$D4C <= 0 & cmp$d4c_gtfs > 0])),
           pct(sum(cmp$TotPop[cmp$best_route_pm_tph >= 4])), pct(sum(cmp$TotPop[cmp$rail_qtr]))))
fu <- feeds |> transmute(agency, copy, file = basename(file), sha256,
                         date_used = format(date), stale, day_trips, pm_trips,
                         interpolated_share = interp_share)
writeLines(c(
  "# Illinois peak transit frequency from GTFS", "",
  sprintf("Generated by `build_frequency.R` from feeds in `data/raw/gtfs/%s`. Reference weekday: %s (%s). Windows: AM %d-%d, PM %d-%d.",
          FEED_DIR_REL, format(REF), weekdays(REF), WINDOWS$am[1], WINDOWS$am[2], WINDOWS$pm[1], WINDOWS$pm[2]), "",
  "## Feeds used", "", md_table(fu), "",
  sprintf("Stale feeds (no service on the reference date, used at their nearest typical %s): %s.", weekdays(REF),
          paste(feeds$agency[feeds$stale], collapse = ", ")),
  sprintf("Agencies with no file carrying service: %s. Counties with a fixed-route system but no public feed: %s.",
          if (length(dropped)) paste(dropped, collapse = ", ") else "none", paste(NO_FEED, collapse = "; ")), "",
  "## Validation against EPA SLD v3 D4C (2010 block groups where both are positive)", "",
  sprintf("%s block groups. SLD D4C uses 2020-era GTFS, so differences mix definition and real service change.", n_fmt(nrow(both))), "",
  md_table(val), "",
  "## Coverage (2010 block groups, SLD population)", "", md_table(cov), ""), file.path(OUT, "summary.md"))
cat("written to", OUT, "\n")
