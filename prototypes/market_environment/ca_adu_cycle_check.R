# Do ADU permits move with the rest of the building market?
# California Housing Element Annual Progress Reports, Table A2 (HCD), 2018-2025.
# Exploratory check for docs/market_environment_plan.md. Statewide totals mix the
# market cycle with California's repeated ADU law changes, so the main test
# compares jurisdictions over the same years: state law changes hit them all at
# once, while local building markets moved by different amounts.
# INPUTS   data/raw/hcd_apr/tablea2.csv (OBSERVED, California HCD Annual Progress Reports). Not part of
#          the rebuild; exploratory support for the ADU-tracks-single-family assumption in assumptions.yml.
# OUTPUTS  output/ca_adu_vs_other_by_year.csv, output/ca_adu_elasticity_checks.csv.
# min_adu / min_non below: minimum ADU and other permits in the start year for a jurisdiction to enter the
# regression (drops tiny places whose log ratios are noise); the values 20/50 and 50/200 are analyst choices
# (source not documented).
# Run from the repository root: Rscript prototypes/market_environment/ca_adu_cycle_check.R
suppressMessages(library(tidyverse))

d <- read_csv("data/raw/hcd_apr/tablea2.csv",
              col_select = c(JURIS_NAME, YEAR, UNIT_CAT, starts_with("BP_"), -BP_ISSUE_DT1),
              show_col_types = FALSE, guess_max = 1e5) |>
  mutate(bp = rowSums(pick(starts_with("BP_")), na.rm = TRUE),
         is_adu = UNIT_CAT == "ADU")

statewide <- d |>
  group_by(year = YEAR) |>
  summarise(adu = sum(bp[is_adu]), non_adu = sum(bp[!is_adu]), .groups = "drop") |>
  mutate(adu_share = adu / (adu + non_adu))
write_csv(statewide, "prototypes/market_environment/output/ca_adu_vs_other_by_year.csv")
print(statewide)

juris <- d |>
  group_by(JURIS_NAME, year = YEAR) |>
  summarise(adu = sum(bp[is_adu]), non = sum(bp[!is_adu]), .groups = "drop")

# Elasticity of ADU permits to other permits across jurisdictions between two years
slope <- function(from, to, min_adu = 20, min_non = 50) {
  j <- juris |>
    filter(year %in% c(from, to)) |>
    pivot_wider(names_from = year, values_from = c(adu, non), values_fill = 0)
  # log-log regression: the slope is the elasticity (a 1% rise in other permits goes with an x% rise in ADU permits)
  names(j) <- c("juris", "adu_from", "adu_to", "non_from", "non_to")
  j <- j |> filter(adu_from >= min_adu, non_from >= min_non, adu_to > 0, non_to > 0)
  fit <- lm(log(adu_to / adu_from) ~ log(non_to / non_from), data = j)
  tibble(from, to, min_adu, min_non, jurisdictions = nrow(j),
         elasticity = coef(fit)[2], se = sqrt(diag(vcov(fit)))[2])
}

checks <- bind_rows(
  slope(2022, 2024),                      # main: rates rose sharply
  slope(2022, 2024, min_adu = 50, min_non = 200),
  slope(2022, 2025),
  slope(2021, 2023),
  slope(2019, 2021)                       # rates fell
)
write_csv(checks, "prototypes/market_environment/output/ca_adu_elasticity_checks.csv")
print(checks)
