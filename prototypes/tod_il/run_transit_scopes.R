# =====================================================================================================
# run_transit_scopes.R -- how much of the headline comes from rail vs bus-crossing vs bus-corridor transit land?
# =====================================================================================================
# PURPOSE: the transit footprint is a union of three nested pieces: rail (1/2 mile), + bus-route crossings, + frequent bus
#   corridors (1/8 mile). This reruns the headline projection with each footprint by giving every block a weight (the
#   fraction of its land inside the footprint) and scaling the homes expected now by it.
# INPUTS: runs project_blocks_il.R in memory (so all its objects are reused: groups, draws, extra_net, ...);
#   data/cache/tod_il/transit_scopes.rds (written by prototypes/parking_demand/pop_act_coverage.R --tod-only);
#   prototypes/parking_demand/output/act_cover_geoms.rds; Census blocks. All OBSERVED/derived from GTFS.
# OUTPUTS: data/cache/tod_il/scope_weights.rds (cache); output/transit_scopes.csv; then write_transit_scopes.R writes
#   transit_scope_timing.csv and transit_scopes.md.
# PIPELINE: NOT in stage_transit of scripts/rebuild.sh (optional extra; run after project_blocks_il.R).
# CHECK built in: the "full" scope must reproduce the headline project_blocks_il.R numbers exactly (stopifnot below).
# RUN: Rscript prototypes/parking_demand/pop_act_coverage.R --tod-only ; Rscript prototypes/tod_il/run_transit_scopes.R
# =====================================================================================================
# Run after Rscript prototypes/parking_demand/pop_act_coverage.R --tod-only
invisible(capture.output(source("prototypes/tod_il/project_blocks_il.R", local = TRUE)))
scopes_path <- file.path(CACHE, "transit_scopes.rds")
scopes <- readRDS(scopes_path)
reference <- readRDS("prototypes/parking_demand/output/act_cover_geoms.rds")$strict$with_bus_hubs
stopifnot("Rebuild GTFS coverage and the block projection together" =
            identical(st_as_binary(scopes$full), st_as_binary(reference)))
blocks_path <- "data/raw/tiger/tl_2020_17_tabblock20.zip"
cache <- file.path(CACHE, "scope_weights.rds")
cached_rds(cache, c(scopes_path, blocks_path, f), function() {
  # Match the full model's coordinate system, land cap and block definition.
  base <- readRDS(f) |> filter(m2 > 50)
  b <- st_read(paste0("/vsizip/", blocks_path), quiet = TRUE) |>
    filter(GEOID20 %in% base$block) |> transmute(block = GEOID20) |> st_transform(CRS_M)
  st_agr(b) <- "constant"
  fraction <- function(poly) {
    area <- st_transform(poly, CRS_M) |> st_make_valid()
    inside <- lengths(st_within(b, area)) > 0
    cut <- !inside & lengths(st_intersects(b, area)) > 0
    parts <- st_intersection(b[cut, ], area) |> mutate(kept = as.numeric(st_area(geometry))) |>
      st_drop_geometry() |> summarise(kept = sum(kept), .by = block)
    base |> left_join(parts, by = "block") |>
      transmute(block, frac = if_else(block %in% b$block[inside], 1, pmin(1, coalesce(kept,0)/m2)))
  }
  rail <- fraction(scopes$rail)
  hubs <- fraction(scopes$hubs)
  stopifnot(identical(rail$block,hubs$block), all(rail$frac <= hubs$frac + .001))
  transmute(rail, block, rail = frac, hubs = pmax(frac, hubs$frac), full = 1)
})
w <- readRDS(cache)
base <- bind_rows(groups, .id = "region") |> left_join(w, by = "block")
stopifnot(!anyNA(base$rail), !anyNA(base$hubs))
# This optional comparison reports full-pace net gains relative to gross permits.
base5 <- 5 * ex$baseline_permits_per_year
est <- map_dfr(c("rail","hubs","full"), function(scope) {
  cells <- base |> summarise(now = sum(now * .data[[scope]]), .by = band)
  map_dfr(ok, function(t) {
    bounds <- rng(map_dbl(draws, function(l) extra_net(cells,t,l)))
    tibble(scope, target = t, gross = extra(cells,t), net = extra_net(cells,t),
           low = bounds[1], high = bounds[2], pct = 100*net/base5)
  })
})
stopifnot(all(near(est$net[est$scope=="full"], c(h$net_permits,s$net_permits))))
write_csv(est,file.path(OUT,"transit_scopes.csv"))
print(est)
source("prototypes/tod_il/write_transit_scopes.R", local = TRUE)
