# Illinois building-permit history (Census Building Permits Survey, annual state
# files, 1980-2025). Measures how far five-year building totals have swung
# around the 2021-25 average pace that the baseline uses. Exploratory: feeds the
# market-environment plan (docs/market_environment_plan.md).
# INPUTS   data/raw/bps/state/stYYYYa.txt (OBSERVED, Census BPS annual state files; columns by position:
#          X5 state name, X7 1-unit permits, X10 + X13 + X16 = 2+ unit permits, same layout assumed as outcomes.R).
# OUTPUTS  output/il_permits_by_year.csv, il_five_year_windows.csv, il_five_year_windows_by_type.csv (read by apply_market.R).
# WHERE    scripts/rebuild.sh stage "market", first step.
# Worked example: windows are rolling five-year sums (roll5). If 2021-25 permits were 100 and 2009-13 were 53,
# the 2009-13 ratio is 0.53 -- that ratio is the preset multiplier.
# Run from the repository root: Rscript prototypes/market_environment/il_permit_cycle.R
suppressMessages(library(tidyverse))

files <- list.files("data/raw/bps/state", pattern = "^st\\d{4}a\\.txt$", full.names = TRUE)

read_year <- function(f) {
  read_csv(f, skip = 3, col_names = FALSE, show_col_types = FALSE,
           col_types = cols(.default = "c")) |>
    filter(str_to_lower(str_trim(X5)) == "illinois") |>
    transmute(year = as.integer(str_sub(f, -9, -6)),
              units_1 = as.numeric(X7),
              units_2plus = as.numeric(X10) + as.numeric(X13) + as.numeric(X16))
}

il <- map(files, read_year) |> list_rbind() |>
  mutate(units = units_1 + units_2plus) |>
  arrange(year)

# Baseline pace = the 2021-25 average per year (the same five-year average the baseline uses).
baseline_pace <- sum(il$units[il$year %in% 2021:2025]) / 5

roll5 <- function(x) sapply(seq_along(x), \(i) if (i < 5) NA else sum(x[(i - 4):i]))
windows <- il |>
  mutate(five_year_total = roll5(units),
         window = paste0(year - 4, "-", year),
         ratio_to_baseline = five_year_total / (5 * baseline_pace)) |>
  filter(!is.na(five_year_total))

write_csv(il, "prototypes/market_environment/output/il_permits_by_year.csv")
write_csv(windows |> select(window, five_year_total, ratio_to_baseline),
          "prototypes/market_environment/output/il_five_year_windows.csv")

print(il, n = Inf)
cat("\nFive-year windows, ratio to the 2021-25 pace (95,947):\n")
windows |> filter(year >= 2010) |> select(window, five_year_total, ratio_to_baseline) |> print(n = Inf)
cat("\nSince 2010 (windows ending 2014-2025): min", round(min(windows$ratio_to_baseline[windows$year >= 2014]), 2),
    "max", round(max(windows$ratio_to_baseline[windows$year >= 2014]), 2), "\n")
cat("All windows (", min(windows$window), "to", max(windows$window), "): min", round(min(windows$ratio_to_baseline), 2),
    "max", round(max(windows$ratio_to_baseline), 2), "\n")
# Peak-to-trough single-year fall in the 2000s
cat("2005 units:", il$units[il$year == 2005], " 2011 units:", il$units[il$year == 2011], "\n")

# Same windows by building type, relative to each type's 2021-25 total
# (the five-year reference window provides the type-specific baseline)
by_type <- il |>
  mutate(sf5 = roll5(units_1), mf5 = roll5(units_2plus), window = paste0(year - 4, "-", year)) |>
  filter(!is.na(sf5)) |>
  mutate(sf_ratio = sf5 / sf5[window == "2021-2025"], mf_ratio = mf5 / mf5[window == "2021-2025"])
write_csv(by_type |> select(window, sf5, mf5, sf_ratio, mf_ratio),
          "prototypes/market_environment/output/il_five_year_windows_by_type.csv")
cat("\nBy type, ratio to 2021-25 (windows ending 2008 onward):\n")
by_type |> filter(year >= 2008) |> select(window, sf5, sf_ratio, mf5, mf_ratio) |> print(n = Inf)
