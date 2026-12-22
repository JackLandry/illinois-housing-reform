# GTFS reading and cleaning helpers for prototypes/transit_frequency_il/build_frequency.R.
#
# A feed is read straight from its zip (members found by base name, so nested folders work), every column as
# character with whitespace trimmed. The cleaning turns one service date into a table of stop events:
#   1. Active service on the date: calendar.txt weekday flag within its date range, plus calendar_dates.txt
#      additions (exception_type 1) and removals (2).
#   2. Frequency-based trips (frequencies.txt) are expanded into one trip per headway, shifting the template times.
#   3. Stops with no scheduled time (non-timepoints) are filled by linear interpolation within the trip, on
#      shape_dist_traveled when the trip has it for every stop and on stop order otherwise.
#   4. Drop-off-only stops are normally removed; the all-day station inventory retains them.
#      Platforms are rolled up to their parent station.
suppressPackageStartupMessages({library(dplyr); library(tidyr); library(readr); library(purrr); library(stringr)})

gtfs_members <- function(zip) {
  m <- unzip(zip, list = TRUE)$Name
  m <- m[!str_detect(m, "^__MACOSX/")]
  set_names(m, basename(m))
}

read_member <- function(zip, name, members = gtfs_members(zip)) {
  if (!name %in% names(members)) return(NULL)
  d <- read_csv(unz(zip, members[[name]]), col_types = cols(.default = col_character()), trim_ws = TRUE,
                name_repair = str_trim, progress = FALSE, show_col_types = FALSE)
  if (!nrow(d)) return(NULL)
  mutate(d, across(everything(), str_trim))
}

read_gtfs <- function(zip, tables = c("calendar", "calendar_dates", "trips", "routes", "stops", "frequencies", "stop_times")) {
  members <- gtfs_members(zip)
  set_names(map(tables, \(t) read_member(zip, paste0(t, ".txt"), members)), tables)
}

to_sec <- function(x) {
  p <- str_split_fixed(x, ":", 3)
  suppressWarnings(as.numeric(p[, 1]) * 3600 + as.numeric(p[, 2]) * 60 + as.numeric(p[, 3]))
}

col_or <- function(d, col, default = "") if (col %in% names(d)) d[[col]] else rep(default, nrow(d))

active_services <- function(g, date) {
  d <- format(date, "%Y%m%d"); wd <- tolower(weekdays(date))
  on <- character(0)
  if (!is.null(g$calendar) && wd %in% names(g$calendar))
    on <- g$calendar |> filter(start_date <= d, end_date >= d, .data[[wd]] == "1") |> pull(service_id)
  if (!is.null(g$calendar_dates)) {
    cd <- filter(g$calendar_dates, date == d)
    on <- union(setdiff(on, cd$service_id[cd$exception_type == "2"]), cd$service_id[cd$exception_type == "1"])
  }
  on
}

trips_on <- function(g, date) if (is.null(g$trips)) 0L else sum(g$trips$service_id %in% active_services(g, date))

# Dates the feed has any service, from calendar ranges and calendar_dates additions.
service_range <- function(g) {
  added <- if (is.null(g$calendar_dates)) character(0) else g$calendar_dates$date[g$calendar_dates$exception_type == "1"]
  r <- c(g$calendar$start_date, g$calendar$end_date, added)
  r <- as.Date(r[!is.na(r) & nzchar(r)], "%Y%m%d")
  if (!length(r)) NULL else range(r)
}

# The date to use for one feed: the reference date if it has service there; otherwise the same weekday in the feed's
# range nearest the reference date carrying at least 90% of that weekday's peak trip count (skips holidays and breaks).
pick_date <- function(g, ref) {
  n <- trips_on(g, ref)
  if (n > 0) return(list(date = ref, trips = n, stale = FALSE))
  r <- service_range(g)
  none <- list(date = as.Date(NA), trips = 0L, stale = TRUE)
  if (is.null(r)) return(none)
  days <- seq(r[1], r[2], by = "day")
  days <- days[weekdays(days) == weekdays(ref)]
  days <- head(days[order(abs(as.numeric(days - ref)))], 160)
  cnt <- map_int(days, \(d) trips_on(g, d))
  if (!any(cnt > 0)) return(none)
  ok <- which(cnt >= 0.9 * max(cnt))
  i <- ok[which.min(abs(as.numeric(days[ok] - ref)))]
  list(date = days[i], trips = cnt[i], stale = TRUE)
}

expand_frequencies <- function(st, fr) {
  if (is.null(fr)) return(st)
  fr <- fr |> filter(trip_id %in% st$trip_id) |>
    mutate(s = to_sec(start_time), e = to_sec(end_time), h = as.numeric(headway_secs)) |> filter(h > 0)
  if (!nrow(fr)) return(st)
  starts <- fr |> mutate(start = pmap(list(s, e, h), \(s, e, h) seq(s, e - 1, by = h))) |>
    unnest(start) |> group_by(trip_id) |> mutate(k = row_number()) |> ungroup() |> select(trip_id, start, k)
  inst <- st |> filter(trip_id %in% starts$trip_id) |>
    group_by(trip_id) |> mutate(t0 = min(t, na.rm = TRUE)) |> ungroup() |>
    inner_join(starts, by = "trip_id", relationship = "many-to-many") |>
    mutate(t = t - t0 + start, trip_id = paste0(trip_id, "#", k)) |> select(-t0, -start, -k)
  bind_rows(filter(st, !trip_id %in% starts$trip_id), inst)
}

interp_trip <- function(t, x) if (sum(!is.na(t)) >= 2) approx(x, t, xout = x, rule = 2, ties = "ordered")$y else t

interpolate_times <- function(st) {
  if (!"shape_dist_traveled" %in% names(st)) st$shape_dist_traveled <- NA_character_
  st <- st |>
    mutate(seq_n = as.numeric(stop_sequence), dist = suppressWarnings(as.numeric(shape_dist_traveled)),
           interpolated = is.na(t)) |>
    arrange(trip_id, seq_n)
  gap <- unique(st$trip_id[st$interpolated])                 # only trips with untimed stops need the grouped step
  if (!length(gap)) return(select(st, -seq_n, -dist))
  fixed <- st |> filter(trip_id %in% gap) |> group_by(trip_id) |>
    mutate(x = if (anyNA(dist)) as.numeric(row_number()) else dist, t = interp_trip(t, x)) |>
    ungroup() |> select(-x)
  bind_rows(filter(st, !trip_id %in% gap), fixed) |> select(-seq_n, -dist)
}

# Stop events for one feed on one date: trip, route, direction, station-level stop, seconds after midnight.
stop_events <- function(g, date, include_dropoff_only = FALSE) {
  tr <- g$trips |> filter(service_id %in% active_services(g, date))
  tr <- tibble(base_trip = tr$trip_id, route_id = tr$route_id, direction_id = coalesce(col_or(tr, "direction_id"), ""))
  st <- g$stop_times |> filter(trip_id %in% tr$base_trip)
  dep <- col_or(st, "departure_time", NA_character_); arr <- col_or(st, "arrival_time", NA_character_)
  st$t <- to_sec(if_else(!is.na(dep) & nzchar(dep), dep, arr))
  st$pickup_type <- col_or(st, "pickup_type")
  st <- st |>
    select(any_of(c("trip_id", "stop_id", "stop_sequence", "t", "pickup_type", "shape_dist_traveled"))) |>
    expand_frequencies(g$frequencies) |>
    interpolate_times() |>
    filter(include_dropoff_only | is.na(pickup_type) | pickup_type != "1") |>
    mutate(base_trip = str_remove(trip_id, "#[0-9]+$")) |>
    inner_join(tr, by = "base_trip")
  parent <- tibble(stop_id = g$stops$stop_id, parent = coalesce(col_or(g$stops, "parent_station"), ""))
  st |>
    left_join(parent, by = "stop_id") |>
    mutate(station_id = if_else(is.na(parent) | parent == "", stop_id, parent)) |>
    select(trip_id, route_id, direction_id, station_id, t, interpolated, pickup_type)
}
