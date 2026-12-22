# Functions for the market-environment presets (docs/market_environment_plan.md).
# Pure functions: no file reading, so the tests can call them on small inputs (tests/test-market.R).
# Used by apply_market.R and check_fee_rerun.R. m_sf / m_mf are single-family and 2+ unit multipliers
# (OBSERVED ratios of five-year permit totals); using them to scale outcomes is an ASSUMPTION.

# Exact multipliers for each preset. A preset either names a five-year window, whose
# single-family and 2+ unit ratios to the reference window come from `windows`
# (il_five_year_windows_by_type.csv), or gives m_sf and m_mf directly.
preset_multipliers <- function(presets, windows) {
  purrr::map(presets, \(p) {
    if (!is.null(p$window)) {
      w <- dplyr::filter(windows, window == p$window)
      stopifnot(nrow(w) == 1)
      tibble::tibble(preset = p$name, window = p$window, m_sf = w$sf_ratio, m_mf = w$mf_ratio)
    } else {
      stopifnot(!is.null(p$m_sf), !is.null(p$m_mf))
      tibble::tibble(preset = p$name, window = NA_character_, m_sf = p$m_sf, m_mf = p$m_mf)
    }
  }) |> purrr::list_rbind()
}

# Baseline under a preset. `base` has one row per type ("single", "multi") with gross
# permits, cohort-based completions (all), and completions_new, the part from permits issued from
# the first projection year on. Only those follow the market: earlier permits are already in the
# pipeline and stay the same. Hold other components of stock growth fixed.
market_baseline <- function(base, m_sf, m_mf, stock_growth) {
  m <- c(single = m_sf, multi = m_mf)[base$type]
  gross <- sum(base$permits * m)
  m_all <- gross / sum(base$permits)
  change <- sum(base$completions_new * (m - 1))
  tibble::tibble(gross_permits = gross, completions = sum(base$completions) + change,
                 m_all = m_all, net_finished = stock_growth + change)
}

# Scale each reform's extra homes. `scenarios` holds the current-market outcome rows
# (outcomes_il/output/outcomes.csv). `weights` gives, per scenario, the single-family
# share of central net permits (w_permits) and of central net finished homes (w_finished).
# A range endpoint can have its own mix. Single-type reforms keep their central weights.
scale_scenarios <- function(scenarios, weights, m_sf, m_mf) {
  x <- dplyr::left_join(scenarios, weights, by = "scenario")
  blend <- function(w) {
    stopifnot(!anyNA(w))
    w * m_sf + (1 - w) * m_mf
  }
  for (unit in c("permits", "finished")) {
    w <- paste0("w_", unit)
    factor <- blend(x[[w]])
    x[[paste0("m_", unit)]] <- factor
    net <- paste0("net_", unit)
    x[[net]] <- x[[net]] * factor
    for (end in c("low", "high")) {
      key <- paste(unit, end, sep = "_")
      mix <- paste0("w_", key)
      x[[key]] <- x[[key]] * if (mix %in% names(x)) blend(x[[mix]]) else factor
      x[[mix]] <- NULL
    }
  }
  x
}
