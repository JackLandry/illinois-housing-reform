# Where does the Illinois People Over Parking Act apply? Rebuilt from GTFS peak frequency, statewide.
#
# Act (Public Act 104-457, Art. 5; see docs/illinois_parking_minimums_review.md): no local minimum parking within
#   - 1/2 mile of a "public transportation hub": a rail transit station, a ferry served by bus or rail,
#     or an intersection of two or more corridors, and
#   - 1/8 mile of a "public transportation corridor": a street where bus routes have a COMBINED interval of
#     15 minutes or less in the morning and afternoon peaks.
#
# Inputs: prototypes/transit_frequency_il/output (stop x route peak trips per hour, per-hour trips, Wed 2026-11-18),
#         the GTFS zips behind it (route shapes), ACS B25044 block-group households, and the RTA impact-area layer
#         (data/raw/rta_people_over_parking) for validation in the six RTA counties.
#
# Operationalisation (assumptions that move the answer; see README):
#   interval <= 15 min  <=>  >= 4 trips in at least one peak clock hour, AM 6-9 or PM 3-6, as in the RTA/NITA mapping.
#   A single route may qualify alone; routes qualify by combining only where the combined-only stops run >= 1 mile (NITA).
#   strict: combined trips of all bus routes at a stop in ONE direction.   loose: both directions added together.
#   Corridor = route shape kept within 400 m of qualifying stops, buffered 1/8 mile (stops buffered too).
#   Bus-bus hub = point where two qualifying lines of different routes cross at >= 30 degrees with qualifying stops on both routes within 150 m, buffered 1/2 mile.
#   Rail station = any station served by a rail-type route during the selected GTFS day, including Amtrak.
#   Ferry terminals are not modeled, even though qualifying terminals are hubs under the statute.
#
# POSITION: scripts/rebuild.sh -> stage_shared (third). Feeds parking_il/run_parking.R (il_bg_act_coverage.csv), tod_il, and the app map layer.
# OUTPUTS are ESTIMATED from OBSERVED GTFS schedules; the operationalisation choices above are ASSUMPTIONS from the statute's wording.
# Run from the repo root: Rscript prototypes/parking_demand/pop_act_coverage.R
suppressPackageStartupMessages({library(sf); library(tidyverse)})
source("prototypes/transit_frequency_il/gtfs_clean.R")
source("prototypes/parking_demand/transit_hub_lib.R")

# Constants. Distances in metres (EPSG:5070 is a US equal-area projection, so buffers are in metres).
TPH_MIN   <- 4                      # 15-minute combined interval
EIGHTH    <- 201.168                # 1/8 mile in metres
HALF      <- 804.672                # 1/2 mile in metres
CLIP_M    <- 400                    # keep route shape within this distance of a qualifying stop (operationalisation choice)
CRS_M     <- 5070
RTA_CNTY  <- c("17031", "17043", "17089", "17097", "17111", "17197")
IN  <- "prototypes/transit_frequency_il/output"
OUT <- "prototypes/parking_demand/output"
FEED_DIR <- tail(sort(list.dirs("data/raw/gtfs", recursive = FALSE)), 1)
dir.create(OUT, showWarnings = FALSE, recursive = TRUE)

srd <- read_csv(file.path(IN, "il_stop_route_peak.csv"), col_types = cols(.default = col_character(), am_tph = col_double(), pm_tph = col_double(), rail = col_logical())) |>
  mutate(dir = coalesce(direction_id, "NA"), across(starts_with("tph_h"), as.numeric))
stn <- read_csv(file.path(IN, "il_stop_peak.csv"), col_types = cols(.default = col_character(), lat = col_double(), lon = col_double(), rail = col_logical(), near_il = col_logical())) |>
  select(feed, station_id, lat, lon, rail, near_il)
service <- read_csv(file.path(IN, "il_stop_service.csv"),
                    col_types = cols(.default = col_character(), lat = col_double(), lon = col_double()))
feeds_used <- read_csv(file.path(IN, "feeds_used.csv"), col_types = cols(.default = col_character()))
if (!"amtrak" %in% feeds_used$agency || !any(service$feed == "amtrak" & service$route_type == "2")) {
  stop("Amtrak service is missing; download GTFS and rebuild transit_frequency_il first.")
}
pts <- \(d) st_as_sf(d, coords = c("lon", "lat"), crs = 4326, remove = FALSE) |> st_transform(CRS_M)

# ---- Illinois boundary and block groups ---------------------------------------------------------------------------
bg <- st_read("/vsizip/data/raw/tiger/cb_2020_17_bg_500k.zip", quiet = TRUE) |> st_transform(CRS_M) |> select(GEOID)
il <- st_union(bg)

# ---- rail hubs ------------------------------------------------------------------------------------------------------
rail_st <- transit_hubs(service, il, CRS_M, HALF)
cat("Rail stations:", nrow(rail_st), "\n")
rail_hub <- st_union(st_buffer(st_geometry(rail_st), HALF))

# ---- qualifying bus stops ---------------------------------------------------------------------------------------------
bus <- srd |> filter(!rail, route_type == "3")
PEAK_H <- paste0("tph_h", c(6, 7, 8, 15, 16, 17))   # NITA peaks: AM 6-9 and PM 3-6
MIN_OVERLAP_M <- 1609                                # NITA combines overlapping routes only over at least 1 mile
# A stop qualifies when (a) one route reaches 4 trips in some single peak hour, or (b) several routes together do AND the
# stops that qualify only through combining form a run of at least 1 mile (NITA's overlap rule, approximated on stops).
qual_stops <- function(variant) {
  keys <- if (variant == "strict") c("feed", "station_id", "dir") else c("feed", "station_id")
  hrs <- \(d) do.call(pmax, d[PEAK_H])
  single <- bus |> summarise(across(all_of(PEAK_H), sum), .by = all_of(c(keys, "route_id"))) |> filter(hrs(pick(everything())) >= TPH_MIN) |> distinct(across(all_of(keys)))
  comb <- bus |> summarise(across(all_of(PEAK_H), sum), .by = all_of(keys)) |> filter(hrs(pick(everything())) >= TPH_MIN)
  only <- comb |> anti_join(single, by = keys)
  op <- only |> distinct(feed, station_id) |> inner_join(distinct(stn, feed, station_id, lat, lon), by = c("feed", "station_id")) |> pts()
  keep <- tibble(feed = character(), station_id = character())
  if (nrow(op) > 0) {
    cl <- st_union(st_buffer(st_geometry(op), CLIP_M / 2)) |> st_cast("POLYGON", warn = FALSE)
    id <- map_int(st_intersects(op, cl), 1)
    ext <- map_dbl(seq_along(cl), \(i) { p <- st_coordinates(op[id == i, ]); sqrt(diff(range(p[, 1]))^2 + diff(range(p[, 2]))^2) })
    keep <- st_drop_geometry(op[ext[id] >= MIN_OVERLAP_M, c("feed", "station_id")])
  }
  cat(sprintf("%-6s single-route %d | combined-only %d of which kept (>=1 mile overlap) %d\n", variant,
              n_distinct(single$feed, single$station_id), n_distinct(only$feed, only$station_id), nrow(keep)))
  bind_rows(single, semi_join(only, keep, by = c("feed", "station_id"))) |> distinct()
}

# ---- route shapes for qualifying route-directions -------------------------------------------------------------------------
read_shapes <- function(feed) {
  f <- feeds_used |> filter(agency == feed)
  zip <- file.path(FEED_DIR, f$file)
  g <- read_gtfs(zip, c("trips", "shapes"))
  if (is.null(g$shapes) || is.null(g$trips) || !"shape_id" %in% names(g$trips)) return(NULL)
  tr <- g$trips |> mutate(dir = if ("direction_id" %in% names(g$trips)) coalesce(direction_id, "NA") else "NA") |>
    count(route_id, dir, shape_id) |> slice_max(n, by = c(route_id, dir), with_ties = FALSE)
  sh <- g$shapes |> mutate(across(c(shape_pt_lat, shape_pt_lon, shape_pt_sequence), as.numeric)) |>
    arrange(shape_id, shape_pt_sequence)
  shp <- sh |> filter(shape_id %in% tr$shape_id) |> group_split(shape_id)
  lines <- map(shp, \(s) st_linestring(cbind(s$shape_pt_lon, s$shape_pt_lat)))
  tibble(shape_id = map_chr(shp, \(s) s$shape_id[1])) |>
    mutate(geometry = st_sfc(lines, crs = 4326)) |> st_as_sf() |>
    inner_join(tr, by = "shape_id") |> mutate(feed = feed) |> select(feed, route_id, dir) |> st_transform(CRS_M)
}
feed_shapes <- map(set_names(unique(bus$feed)), possibly(read_shapes, NULL))
no_shapes <- names(feed_shapes)[map_lgl(feed_shapes, is.null)]
if (length(no_shapes)) cat("Feeds without usable shapes (stop buffers only):", paste(no_shapes, collapse = ", "), "\n")
all_shapes <- bind_rows(compact(feed_shapes))

# ---- corridors and bus-bus hubs for one variant ------------------------------------------------------------------------------
build_variant <- function(variant) {
  q <- qual_stops(variant)
  q_pts <- q |> distinct(feed, station_id) |> inner_join(distinct(stn, feed, station_id, lat, lon), by = c("feed", "station_id")) |> pts()
  # routes that serve a qualifying stop-direction (strict) or stop (loose)
  keys <- if (variant == "strict") c("feed", "station_id", "dir") else c("feed", "station_id")
  routes <- bus |> inner_join(q, by = keys) |> distinct(feed, route_id, dir)
  near_q <- st_union(st_buffer(st_geometry(q_pts), CLIP_M))
  lines <- all_shapes |> inner_join(routes, by = c("feed", "route_id", "dir"))
  cl <- suppressWarnings(st_intersection(lines, near_q))          # keeps attributes of intersecting rows
  cl <- cl[st_geometry_type(cl) %in% c("LINESTRING", "MULTILINESTRING"), c("feed", "route_id")] |>
    st_cast("MULTILINESTRING", warn = FALSE) |> st_cast("LINESTRING", warn = FALSE) |> mutate(key = paste(feed, route_id, sep = "/"))
  corridor <- st_union(c(st_buffer(st_geometry(cl), EIGHTH), st_buffer(st_geometry(q_pts), EIGHTH)))
  # bus-bus hubs: crossings of different routes at a real angle
  stops <- bus |> semi_join(q, by = keys) |> distinct(feed, station_id, route_id) |>
    inner_join(distinct(stn, feed, station_id, lat, lon), by = c("feed", "station_id")) |>
    mutate(key = paste(feed, route_id, sep = "/")) |> pts()
  crossings <- bus_crossings(cl, stops)
  hubs <- filter(crossings, served)
  cat("Angle-qualified route pair points:", nrow(crossings), "with stops on both routes within 150 m:", nrow(hubs), "\n")
  bus_hub <- st_union(st_buffer(st_geometry(hubs)[!duplicated(st_coordinates(hubs))], HALF))
  cat(sprintf("%-6s qualifying stops %d | corridor line pieces %d | bus-bus hub points %d\n", variant, nrow(q_pts), nrow(cl), nrow(hubs)))
  list(corridor = corridor, bus_hub = bus_hub, crossings = crossings)
}

# ---- coverage ---------------------------------------------------------------------------------------------------------------------------
# Build the nested TOD footprints without replacing any parking outputs.
tod_only <- "--tod-only" %in% commandArgs(trailingOnly = TRUE)
v <- build_variant("strict")
paths <- list(rail = rail_hub, hubs = st_union(rail_hub, v$bus_hub),
              full = st_union(st_union(rail_hub, v$corridor), v$bus_hub))
dir.create("data/cache/tod_il", recursive = TRUE, showWarnings = FALSE)
saveRDS(v$crossings, "data/cache/tod_il/bus_crossings.rds")
saveRDS(map(paths, function(x) st_intersection(x, il)), "data/cache/tod_il/transit_scopes.rds")
if (tod_only) quit(save = "no")
variants <- list(strict = v, loose = build_variant("loose"))
cover <- map(variants, \(v) list(
  rail_corridor = st_intersection(st_union(rail_hub, v$corridor), il),
  with_bus_hubs = st_intersection(st_union(st_union(rail_hub, v$corridor), v$bus_hub), il)))

saveRDS(cover, file.path(OUT, "act_cover_geoms.rds"))

# ---- households by block group -------------------------------------------------------------------------------------------------
zip_path <- "data/raw/acs/acs5_2024_table_based/5YRData.zip"
hh <- read_delim(pipe(glue::glue("unzip -p '{zip_path}' 'data/prt01/prod/sumfile_new/output/2024/5YRData/acsdt5y2024-b25044.dat'")),
                 delim = "|", col_types = cols(.default = col_character()), progress = FALSE) |>
  filter(str_starts(GEO_ID, "1500000US17")) |>
  transmute(GEOID = str_remove(GEO_ID, "^1500000US"), hh = as.numeric(B25044_E001), renter_hh = as.numeric(B25044_E009))
bg <- bg |> left_join(hh, by = "GEOID") |> mutate(across(c(hh, renter_hh), \(x) coalesce(x, 0)), county = str_sub(GEOID, 1, 5),
                                                  region = if_else(county %in% RTA_CNTY, "RTA six counties", "Downstate"))
# Share of each block group's area inside a geometry (uniform-density assumption for households)
share_in <- function(geom) {
  g <- st_sf(geometry = st_make_valid(st_union(geom)))
  i <- suppressWarnings(st_intersection(bg["GEOID"], g)) |> mutate(a = as.numeric(st_area(geometry))) |> st_drop_geometry() |>
    summarise(a = sum(a), .by = GEOID)
  tibble(GEOID = bg$GEOID, tot = as.numeric(st_area(bg))) |> left_join(i, by = "GEOID") |> mutate(s = coalesce(a, 0) / tot) |> pull(s)
}
rta_imp <- st_read("data/raw/rta_people_over_parking/impact_area.geojson", quiet = TRUE) |> st_transform(CRS_M) |> st_geometry() |> st_make_valid()

bg_out <- bg |> st_drop_geometry() |> select(GEOID, county, region, hh, renter_hh)
bg_out$rta_map <- share_in(rta_imp)
for (v in names(cover)) for (k in names(cover[[v]])) bg_out[[paste(v, k, sep = "_")]] <- share_in(cover[[v]][[k]])
write_csv(bg_out, file.path(OUT, "il_bg_act_coverage.csv"))
cols <- names(bg_out)[str_detect(names(bg_out), "^(rta_map|strict|loose)")]

summ <- bg_out |>
  pivot_longer(all_of(cols), names_to = "version", values_to = "share") |>
  summarise(households = sum(hh * share), hh_share = sum(hh * share) / sum(hh),
            renter_hh_share = sum(renter_hh * share) / sum(renter_hh), .by = c(version, region)) |>
  arrange(region, version)
write_csv(summ, file.path(OUT, "act_coverage_summary.csv"))
print(summ, n = 30)

# ---- validation against the RTA map in the six RTA counties ----------------------------------------------------------------------
dom <- bg |> filter(region == "RTA six counties") |> st_union() |> st_make_valid()
rta_dom <- st_make_valid(st_intersection(rta_imp, dom))
val <- map_dfr(names(cover), \(v) map_dfr(names(cover[[v]]), \(k) {
  mine <- st_make_valid(st_intersection(st_make_valid(cover[[v]][[k]]), dom))
  inter <- sum(as.numeric(st_area(st_intersection(mine, rta_dom))))
  a_m <- sum(as.numeric(st_area(mine))); a_r <- sum(as.numeric(st_area(rta_dom)))
  tibble(version = paste(v, k, sep = "_"), mine_km2 = a_m / 1e6, rta_km2 = a_r / 1e6,
         iou = inter / (a_m + a_r - inter), share_of_rta_covered = inter / a_r, share_of_mine_in_rta = inter / a_m,
         hh_corr = cor(bg_out$rta_map[bg_out$region == "RTA six counties"], bg_out[[paste(v, k, sep = "_")]][bg_out$region == "RTA six counties"]))
}))
write_csv(val, file.path(OUT, "act_coverage_validation_vs_rta.csv"))
print(val, width = Inf)

# ---- geometry for mapping ------------------------------------------------------------------------------------------------------------------
walk(names(cover), \(v) st_write(st_sf(variant = v, geometry = st_transform(st_sfc(st_union(cover[[v]]$with_bus_hubs)), 4326)),
                                 file.path(OUT, paste0("act_coverage_", v, ".geojson")), delete_dsn = TRUE, quiet = TRUE))
cat("done\n")
