# Shared response-timing helpers for transit, parking and fees.
#
# Each model estimates a full yearly pace of extra permits. A ramp says what share of that pace builders reach in
# each of years 1-5. Permits arrive evenly within each year and are finished a fixed build time later (Census Midwest
# averages by building type, completion_timing.R); only the share ever built (Chicago permits 2016-2020) is finished.
#
# Worked example, a 2+ unit building (17.2 months to finish, 96.6% ever built), full pace from day one:
# permits issued by month 60 - 17.2 = 42.8 are finished in time, so 42.8 / 60 x 96.6% = 69% of five years' permits.
#
# Source this file; it needs purrr and tibble (both in the tidyverse).

# Used by: transit, parking and fee models (ramp_shares_by_type) and outcomes.R. Inputs: completion_rates.csv
# (ESTIMATED Midwest months; OBSERVED Chicago ever-built share). Assumed: permits arrive evenly within a year;
# 60 = months in the five-year window; step = 0.01 month grid for the numerical sum (accuracy only).
# Tests: no dedicated test file for this helper (a gap).
BUILD_TIMES <- "prototypes/completion_timing/output/completion_rates.csv"

# One row per building type: months from permit to finish and the share ever built.
build_times <- function(path = BUILD_TIMES) {
  readr::read_csv(path, show_col_types = FALSE)[, c("type", "months", "ever_completed")]
}

# Year by year for one ramp `w` (five shares of the full yearly pace) and one building type.
# permits: share of one full year's permits issued that year. finished: share of one full year's permits finished that year.
ramp_by_year <- function(w, months, ever, step = 0.01) {
  stopifnot(length(w) == 5, all(w >= 0), months >= 0, between_01(ever))
  s <- seq(step / 2, 60, by = step)                          # issue month (midpoints)
  rate <- w[ceiling(s / 12)] / 12 * step                     # share of one full year's permits issued in this slice
  done <- ceiling((s + months) / 12)                         # year the permit's homes are finished
  tibble::tibble(year = 1:5, permits = w, finished = purrr::map_dbl(1:5, \(t) sum(rate[done == t]) * ever))
}

# Five-year totals as shares of what full pace from day one would permit over five years.
# permit_share: permits issued by year five. finished_share: homes finished by year five.
ramp_shares <- function(w, months, ever) {
  y <- ramp_by_year(w, months, ever)
  c(permit_share = sum(y$permits) / 5, finished_share = sum(y$finished) / 5)
}

# Shares for every building type in `bt` (from build_times()), as a named list of vectors keyed by type.
ramp_shares_by_type <- function(w, bt = build_times()) {
  purrr::set_names(purrr::map(seq_len(nrow(bt)), \(i) ramp_shares(w, bt$months[i], bt$ever_completed[i])), bt$type)
}

# Mayer and Somerville (2000): permits respond over the current and next five quarters. Read as the pace rising evenly
# to full over six quarters, the yearly averages are 1/6..4/6 -> 42%, then 5/6, 1, 1, 1 -> 96%, then full.
even_rise <- function(quarters) {
  pace <- pmin(seq_len(20) / quarters, 1)
  purrr::map_dbl(1:5, \(y) mean(pace[(4 * y - 3):(4 * y)]))
}

between_01 <- function(x) all(x >= 0 & x <= 1)
