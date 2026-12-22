# Rolling historical Illinois BPS baseline backtest (inspired by Missing Units / Trolley)
# Uses Census BPS annual state files in data/raw/bps/state/ (no new downloads required).
# Run from repo root: Rscript prototypes/outcomes_il/backtest_baseline.R

suppressPackageStartupMessages({
  library(dplyr)
  library(purrr)
  library(readr)
  library(stringr)
  library(tibble)
})

bps_dir <- "data/raw/bps/state"
files <- list.files(bps_dir, pattern = "^st[0-9]{4}a\\.txt$", full.names = TRUE)
stopifnot(length(files) > 0)

read_il_bps <- function(path) {
  yr <- as.integer(str_match(basename(path), "st([0-9]{4})a\\.txt")[, 2])
  lines <- read_lines(path, progress = FALSE)
  # Match Illinois row (FIPS 17)
  il <- lines[str_detect(lines, ",Illinois,") | str_detect(lines, "^[0-9]+,17,")]
  if (length(il) == 0) return(NULL)
  parts <- str_split_1(il[1], ",") |> str_trim()
  # Columns: Date, FIPS, Region, Division, Name,
  #   1-unit (Bldgs, Units, Value) [6,7,8],
  #   2-unit (Bldgs, Units, Value) [9,10,11],
  #   3-4    (Bldgs, Units, Value) [12,13,14],
  #   5+     (Bldgs, Units, Value) [15,16,17]
  u1  <- suppressWarnings(as.numeric(parts[7]))
  u2  <- suppressWarnings(as.numeric(parts[10]))
  u34 <- suppressWarnings(as.numeric(parts[13]))
  u5p <- suppressWarnings(as.numeric(parts[16]))
  tibble(
    year = yr,
    units_1 = u1,
    units_2p = u2 + u34 + u5p,
    units_total = u1 + u2 + u34 + u5p
  )
}

bps <- map_dfr(files, read_il_bps) |>
  arrange(year) |>
  filter(!is.na(units_total))

cat(sprintf("Loaded %d annual Illinois BPS rows: %d to %d\n", nrow(bps), min(bps$year), max(bps$year)))
cat(sprintf("2021-2025 5-yr total check: %.0f (1-unit: %.0f, 2+: %.0f)\n",
            sum(bps$units_total[bps$year %in% 2021:2025]),
            sum(bps$units_1[bps$year %in% 2021:2025]),
            sum(bps$units_2p[bps$year %in% 2021:2025])))

backtest_series <- function(df, col, label, lookback = 5L, horizon = 5L, origin_min = 1984L, origin_max = 2020L) {
  vals <- df[[col]]
  yrs <- df$year
  tibble(origin = yrs) |>
    filter(origin >= origin_min, origin <= origin_max) |>
    mutate(
      forecast = map_dbl(origin, \(o) {
        idx <- yrs %in% seq(o - lookback + 1L, o)
        if (sum(idx) == lookback) mean(vals[idx]) * horizon else NA_real_
      }),
      actual = map_dbl(origin, \(o) {
        idx <- yrs %in% seq(o + 1L, o + horizon)
        if (sum(idx) == horizon) sum(vals[idx]) else NA_real_
      })
    ) |>
    filter(!is.na(forecast), !is.na(actual), forecast > 0) |>
    mutate(
      series = label,
      window = sprintf("%d-%d -> %d-%d", origin - lookback + 1L, origin, origin + 1L, origin + horizon),
      ratio = actual / forecast,
      pct_miss = (actual - forecast) / forecast,
      abs_pct_miss_vs_actual = abs(actual - forecast) / actual
    )
}

summarize_bt <- function(bt, subset_label) {
  bt |>
    summarise(
      period = subset_label,
      n_origins = n(),
      median_ratio = median(ratio),
      p10_ratio = unname(quantile(ratio, 0.10)),
      p90_ratio = unname(quantile(ratio, 0.90)),
      median_abs_pct_err = median(abs_pct_miss_vs_actual),
      .by = series
    )
}

# Full history (origins 1984-2020) and Trolley-comparable window (origins 2003-2020)
bt_full <- bind_rows(
  backtest_series(bps, "units_total", "Total", 5L, 5L, 1984L, 2020L),
  backtest_series(bps, "units_1",     "1-unit", 5L, 5L, 1984L, 2020L),
  backtest_series(bps, "units_2p",    "2+ units", 5L, 5L, 1984L, 2020L)
)
bt_recent <- bt_full |> filter(origin >= 2003L)

bt_lb4_recent <- bind_rows(
  backtest_series(bps, "units_total", "Total", 4L, 5L, 2003L, 2020L),
  backtest_series(bps, "units_1",     "1-unit", 4L, 5L, 2003L, 2020L),
  backtest_series(bps, "units_2p",    "2+ units", 4L, 5L, 2003L, 2020L)
)

summary_tbl <- bind_rows(
  summarize_bt(bt_full,   "Full 1984-2020 origins (5yr->5yr)"),
  summarize_bt(bt_recent, "2003-2020 origins (5yr->5yr)"),
  summarize_bt(bt_lb4_recent, "2003-2020 origins (4yr->5yr, Trolley)")
)

print(summary_tbl, n = Inf)

# Implied range on current 2021-2025 baseline (95,947 total; 51,403 1-unit; 44,544 2+ units)
curr <- tibble(series = c("Total", "1-unit", "2+ units"),
               baseline_5yr = c(sum(bps$units_total[bps$year %in% 2021:2025]),
                                sum(bps$units_1[bps$year %in% 2021:2025]),
                                sum(bps$units_2p[bps$year %in% 2021:2025])))

implied <- summary_tbl |>
  left_join(curr, by = "series") |>
  mutate(
    implied_p10 = round(baseline_5yr * p10_ratio),
    implied_p50 = round(baseline_5yr * median_ratio),
    implied_p90 = round(baseline_5yr * p90_ratio)
  ) |>
  select(period, series, baseline_5yr, p10_ratio, p90_ratio, median_abs_pct_err, implied_p10, implied_p50, implied_p90)

cat("\n--- Implied 5-year permit bands around 2021-2025 pace ---\n")
print(implied, n = Inf)

write_csv(bt_full, "prototypes/outcomes_il/output/bps_backtest_origins.csv")
write_csv(implied, "prototypes/outcomes_il/output/bps_backtest_summary.csv")

# The live forecast skips 2026. Compare like origins with and without that gap.
# The next origin's actuals cover years +2 through +6.
paired <- bt_full |>
  select(origin, series, forecast, actual) |>
  tidyr::pivot_wider(names_from = series, values_from = c(forecast, actual)) |>
  arrange(origin)
stopifnot(identical(paired$origin, 1984:2020),
          with(paired, all(actual_Total == `actual_1-unit` + `actual_2+ units`,
                           forecast_Total == `forecast_1-unit` + `forecast_2+ units`)))

score <- function(gap) {
  paired |>
    mutate(total = lead(actual_Total, gap), multi = lead(`actual_2+ units`, gap)) |>
    filter(origin <= 2019) |>
    transmute(origin, gap, forecast_Total, total, ratio = total / forecast_Total,
              error_pct = 100 * abs(total - forecast_Total) / total,
              predicted_share = 100 * `forecast_2+ units` / forecast_Total,
              observed_share = 100 * multi / total,
              mix_error_pp = abs(predicted_share - observed_share))
}
checks <- map_dfr(0:1, score) |>
  mutate(worse = error_pct > error_pct[gap == 0], .by = origin)
stopifnot(all(is.finite(checks$error_pct)), all(is.finite(checks$mix_error_pp)))
write_csv(checks, "prototypes/outcomes_il/output/bps_gap_mix.csv")
map_dfr(c(1984L, 2003L), function(first) {
  checks |>
    filter(origin >= first) |>
    summarise(first_origin = first, n = n(), median_error = median(error_pct),
              p10 = quantile(ratio, .1), p90 = quantile(ratio, .9),
              median_mix_pp = median(mix_error_pp),
              worse_than_no_gap = sum(worse),
              close_total = sum(error_pct <= 10),
              close_but_off_mix = sum(error_pct <= 10 & mix_error_pp >= 5),
              .by = gap)
}) |> print(width = Inf)
