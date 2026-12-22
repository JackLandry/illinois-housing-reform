source("app/transit_commute.R")
# Called by export_app_data.R with the baseline model already fitted.
# Keep its coefficients, demolition rates and simulation draws fixed.
# Every result is run for three sizes of the Chicago effect (effect) and three shares of it carried over outside Chicago
# (carry), so the page can move both together, as project_blocks_il.R does for the tested range:
#   effect low = bottom of the 95% range, central, high = range$chicago_high times the gain (a judgment)
#   carry  half / same / more = range$outside_low, 1, range$outside_high times the Chicago effect (judgments)
transit_scenarios <- function(tod) {
  path <- "prototypes/parking_demand/output/act_cover_geoms.rds"
  blocks <- "data/raw/tiger/tl_2020_17_tabblock20.zip"
  cache <- file.path(tod$CACHE, "corridor_block_area.rds")
  base <- bind_rows(Chicago = tod$real, elsewhere = tod$rest, .id = "place")
  cached_rds(cache, c(path, blocks, tod$f, "app/transit_scenarios.R"), function() {
    area <- readRDS(path)$strict$rail_corridor |> st_make_valid()
    ids <- readRDS(tod$f)$block
    b <- st_read(paste0("/vsizip/", blocks), quiet = TRUE) |>
      filter(GEOID20 %in% ids) |> transmute(block = GEOID20, land = ALAND20) |>
      st_transform(st_crs(area))
    st_agr(b) <- "constant"
    inside <- lengths(st_within(b, area)) > 0
    bind_rows(b[inside, ], st_intersection(b[!inside, ], area)) |>
      mutate(kept = pmin(land, as.numeric(st_area(geometry)))) |>
      st_drop_geometry() |> summarise(kept = sum(kept), .by = block)
  })
  commute <- transit_commute()
  # Apportion activity in partially retained blocks by eligible land area.
  weights <- readRDS(tod$f) |> left_join(readRDS(cache), by = "block") |>
    transmute(block, fraction = pmin(1, coalesce(kept, 0) / m2))
  base <- base |> left_join(weights, by = "block") |> left_join(commute, by = "tract")
  stopifnot(!anyNA(base$fraction), any(base$riders > 0, na.rm = TRUE))

  # 2020 Census block population inside the transit footprint (area-weighted for partial blocks).
  pop_cache <- file.path(tod$CACHE, "tod_block_population.rds")
  cached_rds(pop_cache, c(path, blocks, tod$f, cache, "app/transit_scenarios.R"), function() {
    g <- readRDS(path)$strict
    hubs_area <- st_make_valid(g$with_bus_hubs)
    corr_area <- st_make_valid(g$rail_corridor)
    bt <- readRDS(tod$f)
    ca <- readRDS(cache)
    blocks_dbf <- st_read(paste0("/vsizip/", blocks),
      query = "SELECT GEOID20, ALAND20, HOUSING20, POP20 FROM tl_2020_17_tabblock20", quiet = TRUE) |>
      transmute(block = GEOID20, land20 = as.numeric(ALAND20), housing20 = as.numeric(HOUSING20),
                pop20 = as.numeric(POP20), tract = substr(GEOID20, 1, 11))
    total_pop <- sum(blocks_dbf$pop20, na.rm = TRUE)
    d_main <- bt |> left_join(ca, by = "block") |> left_join(select(blocks_dbf, block, pop20, tract), by = "block") |>
      transmute(block, tract, pop20,
                frac_include = if_else(land > 0, pmin(1, m2 / land), 0),
                frac_exclude = if_else(land > 0, pmin(1, coalesce(kept, 0) / land), 0))
    # Include zero-housing populated blocks (e.g., group quarters) absent from il_block_transit.rds.
    b_extra <- st_read(paste0("/vsizip/", blocks),
      query = "SELECT GEOID20, ALAND20, HOUSING20, POP20 FROM tl_2020_17_tabblock20 WHERE HOUSING20 = 0 AND POP20 > 0", quiet = TRUE) |>
      transmute(block = GEOID20, land = as.numeric(ALAND20), pop20 = as.numeric(POP20), tract = substr(GEOID20, 1, 11)) |>
      st_transform(st_crs(hubs_area))
    st_agr(b_extra) <- "constant"
    in_hubs <- st_intersects(b_extra, hubs_area, sparse = FALSE)[, 1]
    be_h <- b_extra[in_hubs, ]
    frac_area <- function(blks, poly) {
      if (nrow(blks) == 0) return(tibble(block = character(), kept = numeric()))
      inside <- lengths(st_within(blks, poly)) > 0
      kept_in <- blks[inside, ] |> mutate(kept = land) |> st_drop_geometry() |> select(block, kept)
      kept_edge <- if (any(!inside)) {
        st_intersection(blks[!inside, ], poly) |>
          mutate(kept = pmin(land, as.numeric(st_area(geometry)))) |>
          st_drop_geometry() |> summarise(kept = sum(kept), .by = block)
      } else tibble(block = character(), kept = numeric())
      bind_rows(kept_in, kept_edge) |> summarise(kept = sum(kept), .by = block)
    }
    be_h <- be_h |> st_drop_geometry() |>
      left_join(rename(frac_area(be_h, hubs_area), m2 = kept), by = "block") |>
      left_join(rename(frac_area(be_h, corr_area), kept = kept), by = "block") |>
      transmute(block, tract, pop20,
                frac_include = if_else(land > 0, pmin(1, coalesce(m2, 0) / land), 0),
                frac_exclude = if_else(land > 0, pmin(1, coalesce(kept, 0) / land), 0))
    list(total_pop = total_pop, blocks = bind_rows(d_main, be_h))
  })
  pop_data <- readRDS(pop_cache)
  pop_blocks <- pop_data$blocks |> left_join(commute, by = "tract")

  out <- named(c("include", "exclude"), function(hubs) {
    d <- base
    p <- pop_blocks
    if (hubs == "exclude") d$now <- d$now * d$fraction
    p_frac <- if (hubs == "include") p$frac_include else p$frac_exclude
    named(c("off", transit_thresholds), function(minimum) {
      if (minimum != "off") {
        d <- filter(d, commuters > 0, riders * 100 > as.numeric(minimum) * commuters)
        keep <- p$commuters > 0 & !is.na(p$commuters) & p$riders * 100 > as.numeric(minimum) * p$commuters
        pop_here <- sum(p$pop20[keep] * p_frac[keep], na.rm = TRUE)
      } else {
        pop_here <- sum(p$pop20 * p_frac, na.rm = TRUE)
      }
      cells <- summarise(d, now = sum(now), .by = c(place, band))
      chicago <- filter(cells, place == "Chicago"); elsewhere <- filter(cells, place == "elsewhere")
      k <- tod$ex$range; carries <- list(half = k$outside_low, same = 1, more = k$outside_high)
      estimate <- function(fn) {
        ch <- fn(chicago, tod$logr); el <- fn(elsewhere, tod$logr)
        ch_draws <- map_dbl(tod$draws, \(l) fn(chicago, l)); el_draws <- map_dbl(tod$draws, \(l) fn(elsewhere, l))
        list(low = map(carries, \(m) tod$rng(ch_draws + m * el_draws)[[1]]),
             central = map(carries, \(m) ch + m * el),
             high = map(carries, \(m) k$chicago_high * (ch + m * el)))
      }
      list(expectedAnyway = sum(cells$now),
        population = pop_here,
        cases = map(c(mid = tod$ex$moderate_target, high = tod$ex$strong_target), function(t) {
          list(gross = estimate(function(d, l) tod$extra(d, t, l)),
               net = named(tod$ex$demolition_cases, function(k) estimate(function(d, l) tod$extra_net(d, t, l, case = k))))
        }))
    })
  })
  attr(out, "populationTotal") <- pop_data$total_pop
  out
}
