# Targeted CCAO Assessed Values (uzyt-m557) check:
#   1. Before (2020) vs After (2025) valuations for 2021-2023 Chicago projects.
#   2. Selection on "leftover" RM/B/C/D single-family & 2-6 flat lots vs RS/RT lots (bldg_av / tot_av, land_fmv / lot_sf).
#
# Run from repo root: Rscript prototypes/tod_il/check_ccao_values.R
# AUDIT/EXPLORATORY: NOT in stage_transit of scripts/rebuild.sh; nothing downstream reads its output. Input: Cook County
#   Assessor Assessed Values (OBSERVED). It checks whether leftover lots differ from RS/RT lots (selection), informing the caveats in fit_lot_model.R.

suppressPackageStartupMessages({
  library(dplyr)
  library(readr)
  library(stringr)
  library(tidyr)
})

source("prototypes/tod_il/lot_lib.R")
CACHE <- "data/cache/tod_il"
OUT <- "prototypes/tod_il/output"
HOST <- "https://datacatalog.cookcountyil.gov/resource/uzyt-m557.csv"

proj <- read_csv(file.path(CACHE, "project_lots.csv"), col_types = cols(pin10 = col_character(), .default = col_guess()))
limits <- read_limits()
lots <- readRDS(file.path(CACHE, "chicago_lots.rds")) |>
  filter(near_transit, allowed > 0, !is.na(tract), use != "unknown", lot_sf >= 500) |>
  mutate(
    code = density_code(zone_2016),
    per_home = limits$lot_sf_per_home[match(code, limits$code)],
    allows_4plus = floor(lot_sf / per_home) >= 4
  )

# Sample 1: 2021-2023 projects (so 2020 is pre-construction and 2025 is post-construction)
proj_21_23 <- proj |> filter(year %in% 2021:2023) |> distinct(pin10, .keep_all = TRUE)

# Sample 2: Stratified sample of 2020 near-transit single-family / 2-6 flat lots (4+ allowed vs RS/RT)
set.seed(42)
sf_4plus <- lots |> filter(use %in% c("single-family", "2-6 flat"), allows_4plus, units_byright == 0) |> slice_sample(n = 800)
sf_rsrt  <- lots |> filter(use %in% c("single-family", "2-6 flat"), str_detect(code, "^R[ST]"), units_byright == 0) |> slice_sample(n = 800)

target_pins <- unique(c(proj_21_23$pin10, sf_4plus$pin10, sf_rsrt$pin10))
cat("Querying CCAO uzyt-m557 for", length(target_pins), "unique pin10s (years 2020 & 2025)...\n")

cache_file <- file.path(CACHE, "ccao_sample_av.csv")
if (!file.exists(cache_file)) {
  batches <- split(target_pins, ceiling(seq_along(target_pins) / 50))
  res_list <- vector("list", length(batches))
  for (i in seq_along(batches)) {
    cond_pins <- paste(sprintf("starts_with(pin,'%s')", batches[[i]]), collapse = " OR ")
    where_q <- sprintf("year IN ('2020','2025') AND (%s)", cond_pins)
    sel_q <- "pin,year,class,certified_bldg,certified_land,certified_tot,board_bldg,board_land,board_tot"
    url <- paste0(
      HOST, "?$select=", URLencode(sel_q, reserved = TRUE),
      "&$where=", URLencode(where_q, reserved = TRUE),
      "&$limit=50000"
    )
    res_list[[i]] <- read_csv(url, col_types = cols(pin = col_character(), year = col_integer(), class = col_character(), .default = col_double()), show_col_types = FALSE)
    if (i %% 10 == 0) cat("  batch", i, "of", length(batches), "\n")
  }
  av_raw <- bind_rows(res_list) |>
    mutate(pin10 = substr(pin, 1, 10))
  write_csv(av_raw, cache_file)
} else {
  av_raw <- read_csv(cache_file, col_types = cols(pin = col_character(), pin10 = col_character(), year = col_integer(), class = col_character(), .default = col_double()), show_col_types = FALSE)
}

# Aggregate PINs to pin10 x year (using board_* fallback to certified_*; 10% ratio for Class 1/2/3, 25% for Class 5)
av_pin10 <- av_raw |>
  mutate(
    bldg = coalesce(board_bldg, certified_bldg, 0),
    land = coalesce(board_land, certified_land, 0),
    tot  = coalesce(board_tot, certified_tot, bldg + land),
    ratio = if_else(str_starts(class, "5"), 0.25, 0.10),
    fmv_tot  = tot / ratio,
    fmv_land = land / ratio,
    fmv_bldg = bldg / ratio
  ) |>
  summarise(
    class_20 = first(class),
    fmv_tot = sum(fmv_tot, na.rm = TRUE),
    fmv_land = sum(fmv_land, na.rm = TRUE),
    fmv_bldg = sum(fmv_bldg, na.rm = TRUE),
    bldg_share = sum(fmv_bldg, na.rm = TRUE) / pmax(sum(fmv_tot, na.rm = TRUE), 1),
    .by = c(pin10, year)
  )

# ---- 1. Before (2020) vs After (2025) construction valuations --------------------------------------
tod <- read_csv(file.path(OUT, "il_tract_tod_screen.csv"), col_types = cols(geoid = col_character(), .default = col_guess())) |>
  select(geoid, median_value_acs)

av_wide <- av_pin10 |>
  filter(pin10 %in% proj_21_23$pin10) |>
  pivot_wider(id_cols = pin10, names_from = year, values_from = c(fmv_tot, fmv_land, fmv_bldg, bldg_share, class_20)) |>
  inner_join(proj_21_23, by = "pin10") |>
  left_join(lots |> select(pin10, tract, lot_sf, use), by = "pin10") |>
  left_join(tod, by = c("tract" = "geoid")) |>
  filter(!is.na(fmv_tot_2020), !is.na(fmv_tot_2025), fmv_tot_2020 > 0) |>
  mutate(
    fmv_gain = fmv_tot_2025 - fmv_tot_2020,
    fmv_ratio_25_20 = fmv_tot_2025 / fmv_tot_2020,
    pre_vs_acs_med = fmv_tot_2020 / median_value_acs,
    size_grp = case_when(units == 1 ~ "1 unit", units %in% 2:3 ~ "2-3 units", units %in% 4:9 ~ "4-9 units", TRUE ~ "10+ units")
  )

ba_summary <- av_wide |>
  summarise(
    n = n(),
    med_pre_fmv_2020 = round(median(fmv_tot_2020, na.rm = TRUE)),
    med_post_fmv_2025 = round(median(fmv_tot_2025, na.rm = TRUE)),
    med_fmv_gain = round(median(fmv_gain, na.rm = TRUE)),
    med_pre_bldg_share = round(median(bldg_share_2020, na.rm = TRUE), 3),
    med_pre_vs_acs = round(median(pre_vs_acs_med, na.rm = TRUE), 2),
    .by = size_grp
  ) |>
  arrange(size_grp)

cat("\n=== 1. Before (2020) vs After (2025) Construction FMV (2021-2023 Projects) ===\n")
print(ba_summary)
write_csv(ba_summary, file.path(OUT, "ccao_before_after_summary.csv"))

# ---- 2. Selection on "leftover" RM/B/C/D lots vs RS/RT lots vs Redeveloped lots --------------------
av_2020 <- av_pin10 |> filter(year == 2020)

sel_df <- bind_rows(
  sf_4plus |> mutate(group = "Leftover 4+ zoned (SF/2-6)"),
  sf_rsrt  |> mutate(group = "RS/RT restricted (SF/2-6)"),
  lots |> filter(pin10 %in% proj_21_23$pin10, use %in% c("single-family", "2-6 flat"), allows_4plus) |>
    mutate(group = "Redeveloped 4+ zoned (SF/2-6)")
) |>
  inner_join(av_2020, by = "pin10") |>
  filter(fmv_tot > 0, lot_sf > 0) |>
  mutate(land_fmv_sqft = fmv_land / lot_sf)

sel_summary <- sel_df |>
  summarise(
    n = n(),
    med_fmv_tot = round(median(fmv_tot, na.rm = TRUE)),
    med_fmv_land = round(median(fmv_land, na.rm = TRUE)),
    med_bldg_share = round(median(bldg_share, na.rm = TRUE), 3),
    med_land_sqft = round(median(land_fmv_sqft, na.rm = TRUE), 2),
    .by = group
  )

cat("\n=== 2. Lot Selection (2020 CCAO Values): Leftover 4+ vs RS/RT vs Redeveloped ===\n")
print(sel_summary)
write_csv(sel_summary, file.path(OUT, "ccao_lot_selection_summary.csv"))
