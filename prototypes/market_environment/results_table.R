# Shared results table: every baseline and reform result under the four historical building markets.
# Method and reasons: docs/market_environment_plan.md. Reform effects come from apply_market.R (market_presets.csv).
#
# INPUTS   output/market_presets.csv (ESTIMATED; apply_market.R), output/il_five_year_windows_by_type.csv (OBSERVED),
#          outcomes_il/output/baseline_cohorts.csv (ESTIMATED baseline cohorts),
#          annual_reforms.R reads response schedules, completion rates, ADU paths, fee weights, parking channel
#          counts and the Missing Middle annual stock series. See the market README for the allocation rules.
#          missing_middle/statewide/output/policy_range.csv (ESTIMATED two-, four- and six-home Missing Middle cases).
# OUTPUTS  output/results_table.csv  one row per market, reform, setting, case and period (annual rows and five-year totals)
#          output/comparison_tables.md  the baseline table and the net-permit and net-home comparison tables
# WHERE    scripts/rebuild.sh stage "market", after apply_market.R. Tests: tests/test-market.R.
#
# Full precision is kept in the CSV. Rounding happens only when the markdown tables are written.
# Every reform is compared with current law in the SAME market, so percentages use that market's baseline.
# Reforms overlap, so their effects are never added together.
# Missing Middle cases scale by m_sf (single-family multiplier), the assumption stated in assumptions.yml.
# Run from the repository root: Rscript prototypes/market_environment/results_table.R
suppressPackageStartupMessages(library(tidyverse))
root <- "prototypes/market_environment"
out <- file.path(root, "output")
YEARS <- 2027:2031

mp <- read_csv(file.path(out, "market_presets.csv"), show_col_types = FALSE)
markets <- distinct(mp, market = preset, window, m_sf, m_mf)
base_tot <- mp |> filter(scenario == "Baseline") |>
  transmute(market = preset, base_finished = net_finished)

spec <- c(
  "ADUs" = "Pooled ADU model; two-year ramp, municipal variation (prototypes/adu_uptake_benchmarks)",
  "Transit-oriented density (4-5 stories)" = "Block model, four-to-five stories, Chicago response and transfer (prototypes/tod_il)",
  "Parking reduction" = "Parking minimums removed where binding; weak to strong regional fee responses (prototypes/parking_il)",
  "Development fees ($25,000 cut)" = "Fee cut $50,000 to $25,000 with price feedback (prototypes/fees_il)",
  "Missing Middle (up to six homes)" = "Chicago activity scaled by local profitability (prototypes/missing_middle/statewide)")
mult_note <- c("ADUs" = "m_sf", "Transit-oriented density (4-5 stories)" = "m_mf", "Parking reduction" = "m_mf",
               "Development fees ($25,000 cut)" = "blend of m_sf and m_mf by single-family share", "Missing Middle (up to six homes)" = "m_sf")

# ---- Reform totals: central, low and high for each benchmark reform ----------------------------
benchmark <- mp |> filter(scenario != "Baseline") |>
  select(market = preset, reform = scenario, central_p = net_permits, central_f = net_finished,
         low_p = permits_low, high_p = permits_high, low_f = finished_low, high_f = finished_high) |>
  pivot_longer(-c(market, reform), names_to = c("case", ".value"), names_sep = "_") |>
  mutate(case = recode(case, central = "central", low = "low", high = "high"),
         setting = if_else(reform == "Missing Middle (up to six homes)", "Up to six homes", "Benchmark"),
         sensitivity = "Model's own range") |>
  rename(additional_net_permits = p, additional_net_finished = f)

# Missing Middle with a lower limit on building size (Handbook policy variants), scaled by m_sf.
mm_cases <- read_csv("prototypes/missing_middle/statewide/output/policy_range.csv", show_col_types = FALSE) |>
  filter(max_units %in% c(2, 4)) |>
  transmute(setting = c("2" = "Up to two homes", "4" = "Up to four homes")[as.character(max_units)],
            case = endpoint, mm_p = net_permit_change, mm_f = net_finished_change) |>
  crossing(markets |> select(market, m_sf)) |>
  transmute(market, reform = "Missing Middle (up to six homes)", setting, case,
            sensitivity = if_else(setting == "Up to two homes", "Builder uptake (25% to 75%)", "Construction premium (26% to 0%)"),
            additional_net_permits = mm_p * m_sf, additional_net_finished = mm_f * m_sf)

totals <- bind_rows(benchmark, mm_cases) |>
  left_join(markets, by = "market") |> left_join(base_tot, by = "market") |>
  transmute(market, window, reform, setting, case, sensitivity, period = "total", year = "2027-2031",
            baseline_net_finished = base_finished,
            additional_net_permits, additional_net_finished,
            reform_net_finished = base_finished + additional_net_finished,
            pct_net_finished = additional_net_finished / base_finished,
            scaling = unname(mult_note[reform]), source = unname(spec[reform]))

# ---- Baseline by year -------------------------------------------------------------------------------
cohorts <- read_csv("prototypes/outcomes_il/output/baseline_cohorts.csv", show_col_types = FALSE)
annual_trend <- base_tot$base_finished[base_tot$market == "Current"] / length(YEARS)
annual <- markets |> pmap(\(market, window, m_sf, m_mf) {
  m <- c(single = m_sf, multi = m_mf)
  cohorts |>
    filter((completion_year + 2026) %in% YEARS) |>
    summarise(net_f = annual_trend + sum(completions * (m[type] - 1) * (permit_year > 0)), .by = completion_year) |>
    mutate(market, window, year = as.character(2026 + completion_year))
}) |> list_rbind() |>
  left_join(base_tot, by = "market") |>
  transmute(market, window, reform = "Baseline (current law)", setting = "Current law", case = "central",
            sensitivity = "None", period = "year", year,
            baseline_net_finished = net_f,
            additional_net_permits = 0, additional_net_finished = 0,
            reform_net_finished = net_f, pct_net_finished = 0,
            scaling = "m_sf and m_mf by building type", source = "ACS trend and baseline cohorts (prototypes/outcomes_il)")

baseline_total <- annual |> summarise(across(c(baseline_net_finished), sum), .by = c(market, window)) |>
  transmute(market, window, reform = "Baseline (current law)", setting = "Current law", case = "central",
            sensitivity = "None", period = "total", year = "2027-2031",
            baseline_net_finished, additional_net_permits = 0, additional_net_finished = 0,
            reform_net_finished = baseline_net_finished,
            pct_net_finished = 0, scaling = "m_sf and m_mf by building type",
            source = "ACS trend and baseline cohorts (prototypes/outcomes_il)")

# Annual baseline rows must add up to the five-year baseline used in every comparison.
check <- left_join(baseline_total, base_tot, by = "market")
stopifnot(
          all(abs(check$baseline_net_finished - check$base_finished) < 1e-6))

source(file.path(root, "annual_reforms.R"))
reform_years <- annual_reforms(totals, annual, YEARS)
res <- bind_rows(baseline_total, annual, totals, reform_years) |>
  mutate(market = factor(market, markets$market)) |> arrange(market, reform, setting, period, case, year) |>
  mutate(market = as.character(market))
# Do not publish a partial export when an input model is missing a year or a case.
stopifnot(nrow(reform_years) == length(YEARS) * nrow(totals),
          !anyDuplicated(res[c("market", "reform", "setting", "case", "year")]),
          all(is.finite(as.matrix(select(res, where(is.numeric))))))
write_csv(res, file.path(out, "results_table.csv"))

# ---- Display tables (markdown) -----------------------------------------------------------------
n <- \(x) format(round(x), big.mark = ",", trim = TRUE)
r <- \(x) { to <- case_when(abs(x) < 100 ~ 1, abs(x) < 1000 ~ 10, TRUE ~ 100); format(round(x / to) * to, big.mark = ",", trim = TRUE) }
p <- \(x) ifelse(abs(x) < 0.01, sprintf("%.2f%%", 100 * x), sprintf("%.1f%%", 100 * x))
mk <- markets$market
hdr <- c(paste0("| | ", paste(mk, collapse = " | "), " |"), paste0("|---|", strrep("---:|", length(mk))))
bench <- res |> filter(period == "total", reform != "Baseline (current law)",
                       setting %in% c("Benchmark", "Up to six homes"))
reforms <- names(spec)
cell <- \(rf, mkt, col, fmt) fmt(bench[[col]][bench$reform == rf & bench$market == mkt & bench$case == "central"])
rng <- \(rf, mkt, lo, hi) paste(r(bench[[lo]][bench$reform == rf & bench$market == mkt & bench$case == "low"]), "to",
                              r(bench[[hi]][bench$reform == rf & bench$market == mkt & bench$case == "high"]))
table_for <- \(add, pct) c(hdr, map_chr(reforms, \(rf) paste0("| ", rf, " | ",
  paste(map_chr(mk, \(m) sprintf("**%s** (%s%s)", cell(rf, m, add, r),
        if (is.null(pct)) "" else paste0(cell(rf, m, pct, p), ", "),
                                 rng(rf, m, add, add))), collapse = " | "), " |")))
bt <- baseline_total |> mutate(market = factor(market, mk)) |> arrange(market) |>
  left_join(mp |> filter(scenario == "Baseline") |> select(market = preset, gross_permits, completions), by = "market")
rank_p <- \(col) map_chr(mk, \(m) bench |> filter(market == m, case == "central") |> arrange(desc(.data[[col]])) |>
  pull(reform) |> paste(collapse = " > "))
lines <- c(
  "# Shared results table: four historical building markets, 2027–2031", "",
  "*Generated by `results_table.R` from [`results_table.csv`](results_table.csv). Every reform is compared with current law in the same market. Reforms overlap, so do not add rows. Cells show the central estimate, its percentage above that market's baseline, and the model's own range. Ranges hold the market fixed; the columns show how the market changes the answer.*", "",
  "## Current-law baselines", "",
  "| Market | Permit window | Gross permits | Completions | Net housing growth |", "|---|---|---:|---:|---:|",
  sprintf("| %s | %s | %s | %s | %s |", bt$market, bt$window, n(bt$gross_permits), n(bt$completions), n(bt$baseline_net_finished)), "",
  "Annual growth equals the 2022–25 ACS trend plus the change in that year's completions relative to the current market. Percentages apply to finished homes only.", "",
  "## Additional net homes finished by 2031", "", table_for("additional_net_finished", "pct_net_finished"), "",
  "## Additional net permits, 2027–2031", "", table_for("additional_net_permits", NULL), "",
  "## Rankings by additional net homes finished (central, unrounded)", "",
  sprintf("- **%s:** %s", mk, rank_p("additional_net_finished")), "",
  "## What changes within a market", "",
  "- ADUs and Missing Middle scale with single-family permits (assumed). Transit and parking scale with 2+ unit permits (assumed). Fees blend both by the fee model's own mix (estimated).",
  "- Ranges are each model's own uncertainty about response, not uncertainty about the market. Missing Middle moves sale price (10% lower or higher) with the construction premium for buildings with three to six homes (26% or none). The duplex-only setting in the CSV varies builder uptake (25% to 75%).",
  "- Filter results_table.csv to period = year for annual changes. Each percentage uses that year’s current-law denominator. Early Missing Middle losses reflect removals and forgone completions.", "")
writeLines(lines, file.path(out, "comparison_tables.md"))
cat("Wrote results_table.csv (", nrow(res), "rows) and comparison_tables.md\n")
