# Baseline: current-law, current-market permits and net homes finished over a five-year window.
# Mirrors prototypes/outcomes_il/outcomes.R. Gross permits are the average of the BPS years in cfg$bps_years times 5.
run_baseline <- function(cfg) {
  root <- cfg$root; YEARS <- 5; start <- cfg$window_start
  tm <- cfg$borrowed$timing   # BORROWED-FROM-ILLINOIS (build times Midwest, share ever built Chicago)
  timing <- tibble(type = c("single", "multi"), months = c(tm$one$months, tm$multi$months),
                   ever_completed = c(tm$one$ever_completed, tm$multi$ever_completed))
  bps <- read_bps_state(cfg$state_fips, cfg$bps_years, root)
  base <- bps |> summarise(single = mean(single), multi = mean(multi)) |>
    pivot_longer(everything(), names_to = "type", values_to = "annual") |> mutate(permits = annual * YEARS)
  last <- bps |> filter(year == max(year)) |> pivot_longer(c(single, multi), names_to = "type", values_to = "permits")
  cohorts <- bind_rows(
    last |> transmute(type, permits, permit_year = max(cfg$bps_years) - start + 1),
    crossing(base |> transmute(type, permits = annual), permit_year = 0:YEARS)) |>
    left_join(timing, by = "type")
  res <- cohort_completions(cohorts, YEARS)
  base$completions <- map_dbl(base$type, \(t) sum(res$completions[res$type == t]))

  acs <- read_acs_state_units(cfg)
  stopifnot(nrow(acs) == length(cfg$acs1_years), nrow(acs) >= 2,
            all(diff(acs$year) == 1), all(is.finite(acs$units)))
  acs_net <- mean(diff(acs$units))
  out <- tibble(gross_permits = sum(base$permits), completions = sum(base$completions),
                net_finished = YEARS * acs_net)
  list(baseline = out, by_type = base, cohorts = res, bps = bps,
       acs_net = acs_net, acs = acs, timing = timing)
}

# ACS 1-year B25001 state housing units for the config's years (observed; controlled to Census population estimates).
read_acs_state_units <- function(cfg) {
  map_dfr(cfg$acs1_years, \(y) {
    f <- file.path(cfg$root, sprintf("data/raw/acs1_b25001/acsdt1y%d-b25001.dat", y))
    read_delim(f, delim = "|", show_col_types = FALSE, col_types = cols(GEO_ID = "c")) |>
      filter(GEO_ID == paste0("0400000US", cfg$state_fips)) |> transmute(year = y, units = B25001_E001)
  })
}
