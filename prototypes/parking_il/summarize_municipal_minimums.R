# STATUS: EXPLORATORY. Not run by scripts/rebuild.sh and nothing in the central model reads its outputs.
# Supports docs/illinois_parking_minimums_review.md. Inputs: data/cache/il_bps_places_2021_2025.csv (O, from build_places.R), il_municipal_parking_minimums.csv (O). Outputs: output/municipal_minimums_joined.csv, municipal_minimums_summary.csv (the source of the "44 places / 64.4% of 5+ unit permits" figures).
# Inputs are labelled O = observed, E = estimated by an earlier script, A = assumed.
# Summarize pre-statewide-law (pre-2026-06-01) apartment parking minimums for Illinois municipalities outside Chicago.
# Run from the repo root:
#   Rscript prototypes/parking_il/summarize_municipal_minimums.R

suppressPackageStartupMessages(library(tidyverse))

bps_path <- "data/cache/il_bps_places_2021_2025.csv"
mins_path <- "prototypes/parking_il/il_municipal_parking_minimums.csv"
out_dir <- "prototypes/parking_il/output"

bps <- read_csv(
  bps_path,
  col_types = cols(FIPS_PLACE_CODE = col_integer(), .default = col_guess()),
  show_col_types = FALSE
) |>
  mutate(fips_place = sprintf("%05d", FIPS_PLACE_CODE))

mins <- read_csv(
  mins_path,
  col_types = cols(fips_place = col_character(), .default = col_guess()),
  show_col_types = FALSE
)

joined <- mins |>
  left_join(
    bps |> select(fips_place, bps_place_name = PLACE_NAME, pop, units_5plus_21_25, units_total_21_25),
    by = "fips_place"
  )

write_csv(joined, file.path(out_dir, "municipal_minimums_joined.csv"))

total_5plus_outside_chi <- sum(bps$units_5plus_21_25, na.rm = TRUE)
total_pop_outside_chi <- sum(bps$pop, na.rm = TRUE)

has_num <- joined |> filter(!is.na(rep_spaces_per_unit))
verified_only <- joined |> filter(status == "verified_ratio", !is.na(rep_spaces_per_unit))
no_outlier <- has_num |> filter(municipality != "Fox Lake")
champaign_zero <- has_num |>
  mutate(rep_spaces_per_unit = if_else(municipality == "Champaign", 0, rep_spaces_per_unit))

summarise_set <- function(df, label) {
  df |>
    summarise(
      sample = label,
      n_municipalities = n(),
      permits_5plus_21_25 = sum(units_5plus_21_25, na.rm = TRUE),
      share_of_5plus_pct = 100 * permits_5plus_21_25 / total_5plus_outside_chi,
      pop_total = sum(pop, na.rm = TRUE),
      unweighted_mean = mean(rep_spaces_per_unit),
      unweighted_median = median(rep_spaces_per_unit),
      pop_weighted_mean = weighted.mean(rep_spaces_per_unit, pop),
      permit_weighted_mean = weighted.mean(rep_spaces_per_unit, pmax(units_5plus_21_25, 0)),
      min_val = min(rep_spaces_per_unit),
      max_val = max(rep_spaces_per_unit)
    )
}

overall_tbl <- bind_rows(
  summarise_set(has_num, "All with numeric ratio (verified + partial)"),
  summarise_set(verified_only, "Verified ratios only"),
  summarise_set(no_outlier, "Excluding Fox Lake (3.5 outlier)"),
  summarise_set(champaign_zero, "Champaign coded at 0 (core/campus districts)"),
  summarise_set(champaign_zero |> filter(municipality != "Fox Lake"), "Champaign=0 & excl. Fox Lake")
)

by_area_tbl <- has_num |>
  summarise(
    n_municipalities = n(),
    permits_5plus_21_25 = sum(units_5plus_21_25, na.rm = TRUE),
    pop_total = sum(pop, na.rm = TRUE),
    unweighted_mean = mean(rep_spaces_per_unit),
    unweighted_median = median(rep_spaces_per_unit),
    pop_weighted_mean = weighted.mean(rep_spaces_per_unit, pop),
    permit_weighted_mean = weighted.mean(rep_spaces_per_unit, pmax(units_5plus_21_25, 0)),
    .by = area_group
  ) |>
  arrange(area_group)

summary_out <- bind_rows(
  overall_tbl |> mutate(area_group = "All outside Chicago", .before = 1),
  by_area_tbl |> mutate(sample = "All with numeric ratio (verified + partial)", .before = 1)
)
write_csv(summary_out, file.path(out_dir, "municipal_minimums_summary.csv"))

cat("Total Illinois places outside Chicago in BPS:", nrow(bps), "\n")
cat("Total 5+ unit permits (2021-2025) outside Chicago:", total_5plus_outside_chi, "\n")
cat("Municipalities tracked in sample:", nrow(joined), "\n")
cat("With numeric pre-state-law ratio:", nrow(has_num),
    sprintf("(%.1f%% of 5+ unit permits)\n", 100 * sum(has_num$units_5plus_21_25, na.rm = TRUE) / total_5plus_outside_chi))
cat("\n--- Overall summaries ---\n")
print(as.data.frame(mutate(overall_tbl, across(where(is.double), \(x) round(x, 3)))))
cat("\n--- By area_group ---\n")
print(as.data.frame(mutate(by_area_tbl, across(where(is.double), \(x) round(x, 3)))))
