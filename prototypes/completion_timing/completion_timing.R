# Share of permits, issued evenly over five years, that are finished by the end of year five.
# Run from the repository root, after `python3 scripts/download_data.py census_timing chicago_permit_status`
# and `Rscript prototypes/completion_timing/chicago_ever_built.R`.
#
# =============================================================================
# completion_timing.R -- how long a permit takes to become a finished home, and how many ever do
# =============================================================================
# PURPOSE  Answers: "Of the extra permits a reform produces, how many are finished homes within five years?"
#   Two ingredients per building type: (1) months from permit to completion (ESTIMATED by the Census
#   Survey of Construction, Midwest; the Midwest stands in for Illinois), and (2) the share of permits ever
#   built (OBSERVED for Chicago permits 2016-20, from chicago_ever_built.R; Chicago stands in for Illinois).
# INPUTS   data/raw/census_timing/*.xlsx (authorization->start and start->completion months, Midwest);
#          data/raw/census_timing/{PERMIT1,COMPU1USA,PERMIT5,COMPU5MUSA}.csv (FRED; only for the former
#          national share kept as a low sensitivity); output/chicago_ever_built.csv.
# OUTPUTS  output/completion_rates.csv (read by timing_lib.R, outcomes.R, and the fee/parking/transit models),
#          output/summary.md.
# WHERE    scripts/rebuild.sh stage_shared, after chicago_ever_built.R. Supports docs/permit_to_completion_validation.md.
# Worked example: 17.2 months lag -> permits issued evenly over 60 months finish a share 1 - 17.2/60 = 71%;
# times 96.6% ever built = 69% of five years' permits finished by year five.
suppressPackageStartupMessages({library(dplyr); library(tidyr); library(readr); library(purrr); library(readxl)})
RAW <- "data/raw/census_timing"
OUT <- "prototypes/completion_timing/output"
# 1. Census lags. Years averaged: 2021-2025 (observed Census annual averages).
years <- 2021:2025   # same years as the permit mix in the parking and fee models

# Census annual averages for the Midwest. Columns: year, 1-unit total, three 1-unit subtypes,
# 2+ total, 2-4, 5-9, 10-19, 20+.
read_months <- \(file) read_excel(file.path(RAW, file), sheet = "Midwest", col_names = FALSE, .name_repair = "unique_quiet") |>
  select(year = 1, one = 2, multi = 6, small = 7) |>
  filter(year %in% as.character(years)) |>
  mutate(across(everything(), as.numeric)) |>
  distinct(year, .keep_all = TRUE) |>   # the workbook may repeat years in a second (seasonal) block
  pivot_longer(-year, names_to = "type", values_to = "months")

lags <- inner_join(read_months("avg_authtostart_cust.xlsx"), read_months("avg_starttocomp_cust.xlsx"),
                   by = c("year", "type"), suffix = c("_start", "_build")) |>
  # median across years: the 2-4 unit sample is small (35 months to build in 2022)
  summarise(months = median(months_start) + median(months_build), .by = type)

# 2. Former national share. National share of permitted homes that ever get finished: completions / permits, 2010-2024.
# Apartments take about two years, so completions are compared with permits two years earlier.
annual <- \(id) read_csv(file.path(RAW, paste0(id, ".csv")), show_col_types = FALSE) |>
  transmute(year = as.integer(format(observation_date, "%Y")), v = .data[[id]]) |>
  summarise(v = mean(v), .by = year)
# Years 2010-2024 and the two-year apartment lag are analyst choices (source not documented beyond this comment).
ratio <- \(permits, completions, lag) annual(permits) |> mutate(year = year + lag) |>
  inner_join(annual(completions), by = "year", suffix = c("_p", "_c")) |>
  filter(year %in% (2010 + lag):2024) |> summarise(r = sum(v_c) / sum(v_p)) |> pull(r)
national <- c(one = ratio("PERMIT1", "COMPU1USA", 0), multi = ratio("PERMIT5", "COMPU5MUSA", 2))
national["small"] <- national["multi"]   # no separate national completion series for 2-4 units

# 3. Share ever built, used: Chicago permits issued 2016-2020 followed to their current status, counting homes
# (chicago_ever_built.R). Low = built only where the city recorded it; high = expired permits counted as built.
chicago <- read_csv(file.path(OUT, "chicago_ever_built.csv"), show_col_types = FALSE)
ever <- with(chicago, setNames(built_low, size)); ever_high <- with(chicago, setNames(built_high, size))

# 4. Combine. 60 = months in the five-year window. With permits spread evenly over 60 months and lag L < 60, the finished share is 1 - L/60.
rates <- lags |> mutate(finished_if_all_built = 1 - months / 60, ever_completed = ever[type],
                        ever_completed_high = ever_high[type], ever_national = national[type],
                        completion_ratio = finished_if_all_built * ever_completed,
                        completion_ratio_national = finished_if_all_built * ever_national) |>
  arrange(match(type, c("one", "small", "multi")))
write_csv(rates, file.path(OUT, "completion_rates.csv"))

label <- c(one = "Single-family homes (1 unit)", small = "2-4 units", multi = "All buildings with 2+ units (used for 5+)")
pct <- \(x) paste0(round(100 * x), "%")
writeLines(c(
  "# Share of permits finished within five years", "",
  "| Building | Months, permit to completion | Finished by year five if all get built | Ever built (Chicago) | **Used** | Ever built (national, former) | Former share |",
  "|---|---:|---:|---:|---:|---:|---:|",
  sprintf("| %s | %.1f | %s | %s | **%s** | %s | %s |", label[rates$type], rates$months, pct(rates$finished_if_all_built),
          pct(rates$ever_completed), pct(rates$completion_ratio), pct(rates$ever_national), pct(rates$completion_ratio_national)), "",
  "- **Months (estimated by Census):** Survey of Construction, Midwest, authorization to start plus start to completion, median of the annual averages for 2021-2025.",
  "- **Formula:** permits arrive evenly over 60 months, so the share finished is 1 - months / 60. It applies because lags are well under 60 months.",
  sprintf("- **Ever built (observed, Chicago):** Chicago new-construction permits issued 2016-2020, linked into projects and followed to their status in December 2026. Homes count as built if a permit for the site is complete or occupancy was approved; homes on permits that expired before the final inspection count as not built. Counting them as built instead gives %s, %s and %s. See [the Chicago estimate](chicago_ever_built.md).",
          pct(ever_high[["one"]]), pct(ever_high[["small"]]), pct(ever_high[["multi"]])),
  "- **Ever built (former, national):** completions divided by permits, 2010-2024, from FRED; apartments lagged two years. A ratio of totals, not individual permits, and completions include homes built where no permit is needed. Kept as a low sensitivity.",
  "- **Chicago stands in for Illinois.** Chicago issues the full building permit late, close to construction, which may explain why more of its permits are built than nationally. Its 5+ homes are mostly in buildings of 50 or more, where 99% were built; 5-49 unit buildings were 87-89%.",
  "- **Limits:** build times are Midwest, not Illinois. The 2-4 unit sample is small and noisy. Census averages cover buildings that were finished. The 2+ unit timing includes 2-4 unit buildings.",
  "- **Sources read:** the Census average tables for the Midwest, the FRED series and the Chicago permit records (status and milestone fields; the portal says status is not available for all permit types). The survey's methodology page was not read.",
  "", "Reproduce: `python3 scripts/download_data.py census_timing chicago_permit_status`, then `Rscript prototypes/completion_timing/chicago_ever_built.R` and `Rscript prototypes/completion_timing/completion_timing.R`."),
  file.path(OUT, "summary.md"))
print(as.data.frame(rates), digits = 3)
