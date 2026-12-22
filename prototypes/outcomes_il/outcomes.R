# =============================================================================
# outcomes.R -- one housing outcome for every scenario: net homes finished by year five
# =============================================================================
# PURPOSE
#   Answers: "How many more homes does each reform add to Illinois over five
#   years, and how big is that compared with what Illinois would build anyway?"
#   The Participant Handbook asks for a statewide 5-year effect relative to a
#   current-law, current-market baseline, and for the housing outcome to be
#   defined and justified. We define it as
#
#       NET HOMES FINISHED = homes completed because of the reform
#                            minus existing homes demolished because of it,
#
#   counted over the illustrative window 2027-2031. Net permits (units
#   authorised minus those demolitions) are reported beside it as the leading
#   indicator. Only finished homes are expressed relative to projected stock growth.
#
# INPUTS  (label: OBSERVED = measured data, ESTIMATED = model output, ASSUMED = our choice)
#   prototypes/fees_il/output/by_county.csv        ESTIMATED  baseline permits by county and
#                                                  building type (2021-25 BPS average, split by
#                                                  county and type); also fee-scenario finished homes
#   prototypes/completion_timing/output/completion_rates.csv
#                                                  ESTIMATED  months from permit to completion and
#                                                  share ever completed, by building type
#   data/raw/bps/state/st2025a.txt                 OBSERVED   Census Building Permits Survey, Illinois, 2025
#   data/raw/acs1_b25001/acsdt1y{2022,2025}-b25001.dat    Illinois housing stock
#   prototypes/tod_il/output/block_projection_il.csv      ESTIMATED  transit-density scenario
#   prototypes/parking_il/output/sensitivity.csv          ESTIMATED  parking scenario
#   prototypes/fees_il/output/{sensitivity,fee_range,timing_cases}.csv  ESTIMATED  fee scenario
#   prototypes/missing_middle/statewide/output/{implied_scaled_summary,policy_range}.csv  ESTIMATED  Missing Middle (up to six homes)
#   ADU paths from adu_uptake_benchmarks/output/statewide_scenarios.json. ACS changes in section 1.
#
# OUTPUTS (prototypes/outcomes_il/output/)
#   baseline.csv, baseline_cohorts.csv, baseline_completions_by_year.csv,
#   outcomes.csv (one row per scenario), summary.md.
#   With --app it also writes app/outcomes.js (only when an app refresh is requested).
#
# WHERE IT RUNS  scripts/rebuild.sh, stage "outcomes", after all scenario models.
#                Supports docs/MODEL_AND_ASSUMPTIONS.md ("What we count") and
#                docs/permits_completions_demolitions.md.
# HOW TO RUN     Rscript prototypes/outcomes_il/outcomes.R      (from the repository root)
# TESTS          Rscript scripts/test-r.R   (prototypes/outcomes_il/tests)
#
# It reads scenario outputs and historical permit data; it changes no scenario model.
# =============================================================================
suppressPackageStartupMessages({library(dplyr); library(tidyr); library(readr); library(purrr); library(stringr); library(tibble)})
source("prototypes/outcomes_il/cohort_lib.R")
OUT <- "prototypes/outcomes_il/output"
dir.create(OUT, showWarnings = FALSE, recursive = TRUE)

# ---- 0. Constants (assumptions kept apart from the mechanics below) -------------------------
# Length of the outcome window, in years. Fixed by the Handbook (5-year horizon).
YEARS <- 5
# First year of the illustrative outcome window (2027-2031). ASSUMED: chosen because 2025 is the
# last complete annual BPS vintage and 2026 is still unfinished; it is not a real-time forecast.
# Moving it later changes only how much of the baseline pipeline is "observed" versus "assumed".
start_year <- 2027
# Illinois ACS one-year housing stock estimates. The endpoints span three annual changes.
stock <- function(year) {
  path <- sprintf("data/raw/acs1_b25001/acsdt1y%d-b25001.dat", year)
  rows <- read_delim(path, delim = "|", col_types = cols(.default = "c"), progress = FALSE)
  units <- as.numeric(rows$B25001_E001[rows$GEO_ID == "0400000US17"])
  stopifnot(length(units) == 1, is.finite(units), units > 0)
  units
}
acs_start <- stock(2022)
acs_end <- stock(2025)
acs_net_per_year <- (acs_end - acs_start) / (2025 - 2022)

# ---- 1. Baseline: what Illinois builds and finishes with no reform ---------------------------
# Question: how many net homes would be finished in 2027-31 at the current pace?
# Steps: (a) gross permits by building type; (b) turn permit cohorts into completions with
# build times. Changes in completions shift the ACS trend under other markets.
# Gross permits by building type: the observed 2021-25 BPS total, allocated using
# the same five-year county and type mix used by the fee model.
base_permits <- read_csv("prototypes/fees_il/output/by_county.csv", show_col_types = FALSE) |>
  summarise(permits = sum(base), .by = type)

# The 2025 BPS cohort is observed; 2026 is not yet a complete annual BPS vintage, so its
# pre-window pipeline is assumed to match the 2021-25 average by building type.
# `timing`: for each type, how many months a permit takes to become a finished home and what
# share are ever finished. The completion-timing prototype calls one-unit "one" and 2+ units
# "multi"; here one-unit permits are called "single". The stopifnot checks that both types are
# present and that every lag is under 24 months (the cohort logic assumes a lag under two years).
timing <- read_csv("prototypes/completion_timing/output/completion_rates.csv", show_col_types = FALSE) |>
  filter(type %in% c("one", "multi")) |>
  transmute(type = recode(type, one = "single"), months, ever_completed)
stopifnot(nrow(timing) == 2, all(timing$months < 24), setequal(base_permits$type, timing$type))

# (b) Permit cohorts. Illinois totals in the annual BPS files; year-specific building mix is observed.
# The BPS file has no usable header, so columns are addressed by position: X5 holds the state name,
# X7 the 1-unit permit count, and X10 + X13 + X16 are summed as the multifamily count (2+ unit
# buildings). Column meanings were not re-checked against the BPS layout sheet here.
read_bps <- function(year) {
  path <- sprintf("data/raw/bps/state/st%da.txt", year)
  x <- read_csv(path, skip = 3, col_names = FALSE, col_types = cols(.default = "c"),
                show_col_types = FALSE) |>
    filter(str_to_lower(str_trim(X5)) == "illinois")
  if (nrow(x) != 1) stop("Expected exactly one Illinois row in ", path)
  tibble(calendar_year = year, type = c("single", "multi"),
         permits = c(as.numeric(x$X7), sum(as.numeric(unlist(x[c("X10", "X13", "X16")])))))
}
# Cohorts, by calendar year: observed 2025 (start_year - 2), assumed 2026 (start_year - 1) at the
# 2021-25 annual average (base permits / YEARS), and assumed 2027-31 at the same pace.
# Worked example with made-up numbers: 5,000 single-family permits over 2021-25 is 1,000 a year,
# so each of 2026-2031 gets 1,000 single-family permits.
historical <- map_dfr(start_year - 2, read_bps) |>
  mutate(source = "observed BPS")
pre_window <- crossing(calendar_year = start_year - 1, base_permits) |>
  transmute(calendar_year, type, permits = permits / YEARS, source = "assumed pre-window pipeline")
future <- crossing(calendar_year = start_year + seq_len(YEARS) - 1, base_permits) |>
  transmute(calendar_year, type, permits = permits / YEARS, source = "assumed future pace")
cohorts <- bind_rows(historical, pre_window, future) |>
  mutate(permit_year = calendar_year - start_year + 1) |>
  left_join(timing, by = "type")
if (anyNA(cohorts)) stop("Missing or invalid permit cohort or completion timing")
# cohort_completions() (cohort_lib.R) turns each permit cohort into completions per outcome year.
cohort_results <- cohort_completions(cohorts, YEARS)
base_permits <- base_permits |>
  left_join(summarise(cohort_results, completions = sum(completions), .by = type), by = "type")
# Comparison figure: completions if the starting pipeline were simply the average year's permits
# times the ever-completed share (no cohort lags). `pre_reform_completions` = completions in the
# window from permits issued before it (permit_year <= 0).
steady_completions <- sum(base_permits$permits * timing$ever_completed[match(base_permits$type, timing$type)])
pre_reform_completions <- sum(cohort_results$completions[cohort_results$permit_year <= 0])

# Stock growth already reflects losses. Keep unrounded values for comparisons.
baseline <- tibble(gross_permits = sum(base_permits$permits),
                   completions = sum(base_permits$completions),
                   acs2022 = acs_start, acs2025 = acs_end, acsPerYear = acs_net_per_year,
                   net_finished = YEARS * acs_net_per_year)

# ---- 2. Scenarios: net permits and net finished homes, five years, with ranges --------------
# Each row: net permits and net finished homes over five years, central and the range each
# scenario's own documentation reports. Where a model gives no finished figure for a range end,
# the central finished-to-permit ratio is applied and the row says so.
num <- \(x) as.numeric(x)

# Read the same unrounded paths as the ADU app.
adu_paths <- jsonlite::fromJSON("prototypes/adu_uptake_benchmarks/output/statewide_scenarios.json")$scenarios
stopifnot(all(c("low","central","high") %in% names(adu_paths)))
adu <- tibble(scenario="ADUs",net_permits=sum(adu_paths$central$permits),net_finished=sum(adu_paths$central$completions),
              permits_low=sum(adu_paths$low$permits),permits_high=sum(adu_paths$high$permits),
              finished_low=sum(adu_paths$low$completions),finished_high=sum(adu_paths$high$completions),
              range_basis="Slow adoption (10th percentile) through California-like uptake, averaging over municipal differences",
              timing = "Ramps up over years 1-2; each year's permits follow ADU closeout timing from four cities")

# Transit-oriented density, about 4-5 stories. Range = weak or strong Chicago effect, with half or 1.5 times the carryover elsewhere (tod_il/assumptions.yml).
tod_row <- read_csv("prototypes/tod_il/output/block_projection_il.csv", show_col_types = FALSE) |>
  filter(area == "Illinois", target == "400-700")
# Central timing: average of the Auckland and Sao Paulo permit series after upzonings (tod_il/assumptions.yml).
stopifnot(tod_row$ramp_case == "upzonings")
tod <- tibble(scenario = "Transit-oriented density (4-5 stories)", net_permits = tod_row$net_permits_ramp,
              net_finished = tod_row$net_completions_ramp, permits_low = tod_row$range_lo_ramp, permits_high = tod_row$range_hi_ramp,
              finished_low = tod_row$range_completions_lo_ramp, finished_high = tod_row$range_completions_hi_ramp,
              range_basis = "Chicago effect from the bottom of its 95% range to twice the estimate; places outside Chicago respond half to 1.5 times as strongly; central timing",
              timing = "Follows the Auckland and São Paulo upzoning permit series (3%, 35%, 50%, 84%, 100% of full pace); each year's permits finish after Census Midwest build times")

# Parking reduction from current law. Range = how much parking builders drop and how strongly building responds.
park <- read_csv("prototypes/parking_il/output/sensitivity.csv", show_col_types = FALSE)
pick <- \(pattern) filter(park, str_detect(test, pattern)) |> slice(1)
pc <- pick("^Central$"); pl <- pick("^Range low:"); ph <- pick("^Range high:")
parking <- tibble(scenario = "Parking reduction", net_permits = pc$permits_5yr, net_finished = pc$completions_5yr,
                  permits_low = pl$permits_5yr, permits_high = ph$permits_5yr,
                  finished_low = pl$completions_5yr, finished_high = ph$completions_5yr,
                  range_basis = "Builders drop fewer or more spaces, and building responds less or more strongly to the saving (same regional response cases as development fees)",
                  timing = "Cost savings follow the fee ramp (Mayer and Somerville); extra homes per site follow the transit ramp; Census Midwest build times")

# Development fees, $50,000 to $25,000. Central = linear Census model with price feedback.
# Range = weak or strong building response (fees_il/assumptions.yml, census_permits).
fs <- read_csv("prototypes/fees_il/output/sensitivity.csv", show_col_types = FALSE)
fee_net <- \(name) fs |> filter(scenario == name) |> pull(net)
fee_finished <- read_csv("prototypes/fees_il/output/by_county.csv", show_col_types = FALSE) |> summarise(sum(completed)) |> pull()
fee_ends <- read_csv("prototypes/fees_il/output/fee_range.csv", show_col_types = FALSE) |> column_to_rownames("case")
fee_imm <- read_csv("prototypes/fees_il/output/timing_cases.csv", show_col_types = FALSE) |> filter(case == "immediate")
fees <- tibble(scenario = "Development fees ($25,000 cut)", net_permits = fee_net("Main estimate"), net_finished = fee_finished,
               permits_low = fee_ends["low", "net"], permits_high = fee_ends["high", "net"],
               finished_low = fee_ends["low", "finished"], finished_high = fee_ends["high", "finished"]) |>
  mutate(range_basis = "Building responds weakly or strongly to the saving (same model, different elasticities); central timing",
         timing = "Pace rises evenly to full over six quarters (Mayer and Somerville 2000): 42%, 96%, then 100%; Census Midwest build times")

# Missing Middle / Gentle Density, benchmark of up to six homes per site. Central = selected model (Chicago activity scaled by
# local profitability, 5% premium on 3-6 unit buildings, and a 50%-to-90% builder-switch ramp). Range = sale price and premium move together:
# 10% lower price with a 26% premium (low), 10% higher price with no premium (high).
# Net permits already count incremental demolitions once; net finished homes net out forgone house completions.
mm_central <- read_csv("prototypes/missing_middle/statewide/output/implied_scaled_summary.csv", show_col_types = FALSE)
mm_range <- read_csv("prototypes/missing_middle/statewide/output/policy_range.csv", show_col_types = FALSE) |>
  filter(max_units == 6) |> column_to_rownames("endpoint")
stopifnot(near(mm_range["central", "net_finished_change"], mm_central$net_finished_change),
          near(mm_central$baseline_net_finished, baseline$net_finished))
middle <- tibble(scenario = "Missing Middle (up to six homes)", net_permits = mm_central$net_permit_change,
                 net_finished = mm_central$net_finished_change,
                 permits_low = mm_range["low", "net_permit_change"], permits_high = mm_range["high", "net_permit_change"],
                 finished_low = mm_range["low", "net_finished_change"], finished_high = mm_range["high", "net_finished_change"],
                 range_basis = "Sale price 10% lower with a 26% construction premium on three-to-six-unit buildings (low) to price 10% higher with no premium (high); central 5%; duplex costs at parity",
                 timing = "Planned switches start at 50% builder uptake and rise to 90%, multiplied by the 3%, 35%, 50%, 84%, 100% rollout; new-site activity follows that rollout; forgone house completions and demolitions are netted")

# ---- 3. Compare each scenario with the baseline -------------------------------------------
# finished_share = how much of the net permits become finished homes within five years.
# Compare finished homes to projected growth. Permits are counts only.
scenarios <- bind_rows(adu, tod, parking, fees, middle) |>
  mutate(finished_share = net_finished / net_permits,
         pct_finished = net_finished / baseline$net_finished)

write_csv(baseline, file.path(OUT, "baseline.csv"))
write_csv(cohort_results, file.path(OUT, "baseline_cohorts.csv"))
write_csv(summarise(cohort_results, completions = sum(completions), .by = completion_year),
          file.path(OUT, "baseline_completions_by_year.csv"))
write_csv(scenarios, file.path(OUT, "outcomes.csv"))

# ---- 4. Summary (summary.md) ----------------------------------------------------------------
# Round to the precision the models support: whole homes below 100, tens below 1,000, hundreds above.
r <- \(x) { to <- case_when(x < 100 ~ 1, x < 1000 ~ 10, TRUE ~ 100); format(round(x / to) * to, big.mark = ",", trim = TRUE) }
n <- \(x) format(round(x), big.mark = ",", trim = TRUE)
p <- \(x) ifelse(x < 0.01, sprintf("%.2f%%", 100 * x), sprintf("%.1f%%", 100 * x))
writeLines(c(
  "# The housing outcome: net homes finished by 2031", "",
  "Every scenario reports **net homes finished by the end of 2031**: homes completed because of the reform, minus existing homes demolished because of it. This is the reform's addition to Illinois's housing stock over 2027–2031. **Net permits** (units authorized minus those demolitions) are reported beside it as the leading indicator. Percentages compare finished homes with projected net stock growth. Definitions and reasons are in [What we count](../../../docs/MODEL_AND_ASSUMPTIONS.md#what-we-count).", "",
  "## Baseline, 2027–2031", "",
  "| Measure | Homes | How it is made | Kind |", "|---|---:|---|---|",
  sprintf("| Gross permits | %s | Assumed future pace of %s a year, the 2021-25 BPS average | Assumed |", n(baseline$gross_permits), n(baseline$gross_permits / YEARS)),
  sprintf("| Completions | %s | Historical and future permit cohorts, with build times and shares ever built | Estimated |", n(baseline$completions)),
  sprintf("| **Net housing growth** | **%s** | Illinois ACS one-year B25001 grew from %s in 2022 to %s in 2025. Extend the annual gain of %s for five years, rounding only at the end. | Assumed |", n(baseline$net_finished), n(acs_start), n(acs_end), n(acs_net_per_year)), "",
  "The permit pipeline above measures gross construction for market adjustments. The stock trend already includes losses.", "",
  "## Each scenario, 2027–2031", "",
  "| Scenario | Net homes finished | Range | Above baseline | Net permits | Range | Share finished by 2031 |",
  "|---|---:|---:|---:|---:|---:|---:|",
  sprintf("| %s | **%s** | %s to %s | %s | %s | %s to %s | %s |", scenarios$scenario, r(scenarios$net_finished),
          r(scenarios$finished_low), r(scenarios$finished_high), p(scenarios$pct_finished),
          r(scenarios$net_permits), r(scenarios$permits_low), r(scenarios$permits_high),
          sprintf("%.0f%%", 100 * scenarios$finished_share)), "",
  "Missing Middle is the selected statewide model's six-home benchmark ([model](../../missing_middle/statewide/implied.md)). Do not add the rows: reforms overlap.", "",
  "**Under other building markets.** We assume 2021–25 permit volumes and 2022–25 net housing growth continue. [Reforms under four Illinois building markets](../../market_environment/output/summary.md) rescales the baseline and every reform to past five-year Illinois markets (a 2009-13 severe downturn to the 2015-19 apartment boom), in proportion by building type. Transit density loses ground in downturns because it acts only on apartments.", "",
  "## Where the ranges and timing come from", "",
  "| Scenario | Range | Timing of permits and completions |", "|---|---|---|",
  sprintf("| %s | %s | %s |", scenarios$scenario, scenarios$range_basis, scenarios$timing), "",
  sprintf("**Every scenario follows annual permits through to completion, but its response ramp differs.** The updated ADU model reaches 44.6%% of full pace in year one and 81.4%% in year two, using phase observations from Raleigh, Durham and Tacoma; Tacoma's phases are complete policy-anniversary years beginning May 1, 2019. It assumes full pace in years three through five and follows ADU closeout records. Transit follows permit series measured after upzonings in Auckland and São Paulo. Fees, and parking's cost savings, follow Mayer and Somerville (2000): the pace rises evenly to full over six quarters. Parking's extra homes per site follow the transit ramp. Missing Middle planned switches add a separate assumed builder-uptake path, starting at 50%% and rising to 90%%; it multiplies the upzoning rollout. New-site activity follows the upzoning rollout. The non-ADU scenarios share one completion calculation (`prototypes/completion_timing/timing_lib.R`). At full pace from day one, transit would give %s net permits and %s finished, and fees %s and %s ([transit timing](../../tod_il/output/block_projection_summary.md#timing), [fee timing](../../fees_il/output/summary.md#response-timing)).", r(tod_row$net_permits), r(tod_row$net_completions), r(fee_imm$net), r(fee_imm$completed)), "",
  "Reproduce: run the scenario models, then `Rscript prototypes/outcomes_il/outcomes.R`. Needs the Illinois ACS B25001 and annual BPS state files (`python3 scripts/download_data.py acs_b25001 bps`)."),
  file.path(OUT, "summary.md"))
print(baseline); print(select(scenarios, scenario, net_permits, net_finished, finished_low, finished_high, pct_finished))

# ---- 5. App inputs (only with --app) -------------------------------------------------------------
# The stock trend and gross construction inputs, and build times and shares ever built by type, so the page can
# show finished homes by year under the same timing the models use.
if ("--app" %in% commandArgs(TRUE)) {
  timing <- read_csv("prototypes/completion_timing/output/completion_rates.csv", show_col_types = FALSE)
  app <- list(
    baseline = as.list(baseline),
    timing = map(set_names(timing$type), \(t) with(filter(timing, type == t), list(months = months, ever = ever_completed))))
  writeLines(c("// Generated by prototypes/outcomes_il/outcomes.R --app. Do not edit by hand.",
               paste0("const OUTCOMES = ", jsonlite::toJSON(app, auto_unbox = TRUE, digits = 6), ";"),
               'if (typeof module !== "undefined") module.exports = OUTCOMES;'), "app/outcomes.js")
  cat("Wrote app/outcomes.js\n")
}
