# Market-environment presets: the baseline and every reform under four Illinois building markets.
# Method and reasons: docs/market_environment_plan.md.
#
# Each preset is a five-year window of Illinois permit history. Its single-family multiplier
# (m_sf) and 2+ unit multiplier (m_mf) are that window's permits divided by 2021-25 permits of
# the same type (observed). Applying them is an assumption: the baseline and each reform's extra
# homes scale in proportion by building type. ADU uptake is assumed to track single-family
# activity (m_sf). Share finished by year five, demolition rates per extra home and each model's
# own uncertainty range are unchanged. The change in completions adjusts ACS growth.
#
# INPUTS   assumptions.yml (presets; ASSUMED mapping of each reform to building type);
#          output/il_five_year_windows_by_type.csv (OBSERVED, il_permit_cycle.R);
#          fees_il/output/{by_county,fee_range}.csv, outcomes_il/output/{baseline,baseline_cohorts,outcomes}.csv (ESTIMATED).
# OUTPUTS  output/market_presets.csv, output/fig_market_presets.png, output/summary.md; with --app, the app's
#          market input (do not run --app unless an app refresh is requested).
# WHERE    scripts/rebuild.sh stage "market" (after outcomes). Tests: tests/test-market.R (market_lib.R).
# Worked example (made-up numbers): a preset with m_sf = 0.8 and m_mf = 0.5 turns a baseline of 600 single-family
# and 400 2+ unit permits into 600*0.8 + 400*0.5 = 680. A reform whose extra homes are 25% single-family is
# scaled by 0.25*0.8 + 0.75*0.5 = 0.575.
#
# Reads scenario outputs only; it changes no model. Run from the repository root:
#   Rscript prototypes/market_environment/il_permit_cycle.R      # permit history (once)
#   Rscript prototypes/outcomes_il/outcomes.R                    # current-market outcomes
#   Rscript prototypes/market_environment/check_fee_rerun.R      # optional accuracy check
#   Rscript prototypes/market_environment/apply_market.R
suppressPackageStartupMessages(library(tidyverse))
root <- "prototypes/market_environment"
out <- file.path(root, "output")
source(file.path(root, "market_lib.R"))
a <- yaml::read_yaml(file.path(root, "assumptions.yml"))

# ---- 1. Presets: exact multipliers from Illinois permit history -------------------------------
windows <- read_csv(file.path(out, "il_five_year_windows_by_type.csv"), show_col_types = FALSE)
presets <- preset_multipliers(a$presets, windows)
stopifnot(windows$sf_ratio[windows$window == a$reference_window] == 1)

# ---- 2. Current-market inputs (baseline and reforms as they stand today) ---------------------------------------------------------------
# Each market starts in 2027. Permits issued earlier (permit_year <= 0) keep their current values.
fee_county <- read_csv("prototypes/fees_il/output/by_county.csv", show_col_types = FALSE)
cohorts <- read_csv("prototypes/outcomes_il/output/baseline_cohorts.csv", show_col_types = FALSE)
base <- fee_county |> summarise(permits = sum(base), .by = type) |>
  left_join(summarise(cohorts, completions_new = sum(completions[permit_year > 0]),
                      completions = sum(completions), .by = type), by = "type")
current_baseline <- read_csv("prototypes/outcomes_il/output/baseline.csv", show_col_types = FALSE)
stopifnot(near(sum(base$permits), current_baseline$gross_permits),
          near(sum(base$completions), current_baseline$completions))
stock_growth <- current_baseline$net_finished

scenarios <- read_csv("prototypes/outcomes_il/output/outcomes.csv", show_col_types = FALSE) |>
  select(scenario, net_permits, net_finished, permits_low, permits_high, finished_low, finished_high)

# Single-family shares of each reform's extra homes (see assumptions.yml, scenario_types).
# The weak and strong responses change the mix of buildings in the fee model.
fee_mix <- read_csv("prototypes/fees_il/output/fee_range.csv", show_col_types = FALSE) |>
  select(case, w_permits, w_finished) |> column_to_rownames("case")
weights <- enframe(unlist(a$scenario_types), "scenario", "rule") |>
  mutate(w_permits = case_when(rule == "single" ~ 1, rule == "multi" ~ 0, rule == "by_type" ~ fee_mix["central", "w_permits"]),
         w_finished = case_when(rule == "single" ~ 1, rule == "multi" ~ 0, rule == "by_type" ~ fee_mix["central", "w_finished"]))
for (end in c("low", "high")) {
  for (w in c("w_permits", "w_finished")) {
    weights[[paste(w, end, sep = "_")]] <- if_else(weights$rule == "by_type", fee_mix[end, w], weights[[w]])
  }
}
weights <- select(weights, -rule)
stopifnot(setequal(weights$scenario, scenarios$scenario))

# ---- 3. Apply each preset to the baseline and every reform ---------------------------------------------------------------------------------
results <- presets |> pmap(\(preset, window, m_sf, m_mf) {
  b <- market_baseline(base, m_sf, m_mf, stock_growth)
  s <- scale_scenarios(scenarios, weights, m_sf, m_mf)
  bind_rows(
    tibble(scenario = "Baseline", net_finished = b$net_finished,
           gross_permits = b$gross_permits, completions = b$completions),
    s |> mutate(pct_finished = net_finished / b$net_finished)) |>
    mutate(preset, window, m_sf, m_mf, m_all = b$m_all, .before = 1)
}) |> list_rbind()

# Every preset multiplies, so the current preset must reproduce today's outcomes exactly.
cur <- filter(results, preset == "Current", scenario != "Baseline")
stopifnot(isTRUE(all.equal(cur$net_permits, scenarios$net_permits)),
          isTRUE(all.equal(cur$net_finished, scenarios$net_finished)),
          isTRUE(all.equal(filter(results, preset == "Current", scenario == "Baseline")$net_finished,
                           current_baseline$net_finished)))
write_csv(results, file.path(out, "market_presets.csv"))

# ---- 4. Figure ------------------------------------------------------------------------------
order <- presets$preset
short <- c("ADUs" = "ADUs (assumed to track single-family building)",
           "Transit-oriented density (4-5 stories)" = "Transit-oriented density",
           "Parking reduction" = "Parking reduction",
           "Missing Middle (up to six homes)" = "Missing Middle (assumed to track single-family building)",
           "Development fees ($25,000 cut)" = "Development fees ($25,000 cut)")
fig <- results |> filter(scenario != "Baseline") |>
  mutate(preset = factor(preset, order), label = short[scenario]) |>
  ggplot(aes(preset, net_finished, colour = label, group = label)) +
  geom_ribbon(aes(ymin = finished_low, ymax = finished_high, fill = label), alpha = .08, colour = NA) +
  geom_line(linewidth = 1) + geom_point(size = 2) +
  scale_y_continuous(labels = scales::label_comma()) +
  labs(x = NULL, y = "Net extra homes finished by 2031",
       colour = NULL, fill = NULL,
       title = "Reform effects under four Illinois building markets",
       subtitle = "Lines: central estimates. Shading: each model's own range, scaled the same way.\nMarkets are past five-year windows of Illinois permits; scaling by building type is assumed.") +
  theme_minimal(base_size = 11) + theme(legend.position = "bottom", legend.direction = "vertical")
ggsave(file.path(out, "fig_market_presets.png"), fig, width = 8, height = 6, dpi = 150, bg = "white")

# ---- 5. Summary text (summary.md) and optional app output -------------------------------------------------------------------------------
n <- \(x) format(round(x), big.mark = ",", trim = TRUE)
r <- \(x) { to <- case_when(abs(x) < 100 ~ 1, abs(x) < 1000 ~ 10, TRUE ~ 100); format(round(x / to) * to, big.mark = ",", trim = TRUE) }
p <- \(x) ifelse(x < 0.01, sprintf("%.2f%%", 100 * x), sprintf("%.1f%%", 100 * x))
f2 <- \(x) sprintf("%.2f", x)
wide <- \(col, fmt, rows = scenarios$scenario) map_chr(rows, \(s) {
  v <- map_chr(order, \(pr) fmt(results[[col]][results$preset == pr & results$scenario == s]))
  paste0("| ", s, " | ", paste(v, collapse = " | "), " |")
})
head_row <- paste0("| | ", paste(order, collapse = " | "), " |")
rule_row <- paste0("|---|", strrep("---:|", length(order)))
bl <- filter(results, scenario == "Baseline")
fees <- filter(results, scenario == "Development fees ($25,000 cut)")
adus <- filter(results, scenario == "ADUs")
cur_b <- filter(bl, preset == "Current"); sd_b <- filter(bl, preset == "Severe downturn"); bm_b <- filter(bl, preset == "Multifamily boom")
sd_fee <- filter(fees, preset == "Severe downturn")
rerun_file <- file.path(out, "fee_rerun_check.csv")
rerun <- if (file.exists(rerun_file)) read_csv(rerun_file, show_col_types = FALSE) else NULL
weak <- filter(results, preset == "Weak")
wb <- filter(weak, scenario == "Baseline"); wt <- filter(weak, scenario == "Transit-oriented density (4-5 stories)")

# Order of reforms by central net homes finished (the headline outcome) and by net permits in each
# preset.
rank_by <- \(v) map_chr(set_names(order), \(pr) filter(results, preset == pr, scenario != "Baseline") |>
  arrange(desc(.data[[v]])) |> pull(scenario) |> paste(collapse = ", then "))
rankings <- rank_by("net_finished"); rankings_permits <- rank_by("net_permits")
rank_line <- \(r, what) if (length(unique(r)) == 1) sprintf("- **The ranking by %s is the same in every preset:** %s.", what, r[[1]]) else
  paste0("- **The ranking by ", what, " changes across presets:** ", paste(sprintf("%s: %s", names(r), r), collapse = "; "), ".")

lines <- c(
  "# Reforms under four Illinois building markets", "",
  "*Generated by `apply_market.R`. Method, reasons and limits: [market environment plan](../../../docs/market_environment_plan.md).*", "",
  "Current gross permits follow the 2021–25 average. These tables ask what happens to the baseline and to each reform if 2027–2031 looks like an earlier Illinois market instead. Each **preset** is a five-year window of Census Building Permits Survey history. Its multipliers are that window's permits divided by 2021–25 permits, separately for single-family homes (`m_sf`) and homes in 2+ unit buildings (`m_mf`). The windows are **observed**; applying them to the baseline and to each reform's extra homes, in proportion by building type, is an **assumption**.", "",
  "## The presets", "",
  "| Preset | Modeled on | m_sf | m_mf | All homes |", "|---|---|---:|---:|---:|",
  sprintf("| %s | %s | %s | %s | %s |", presets$preset, presets$window, f2(presets$m_sf), f2(presets$m_mf),
          f2(bl$m_all[match(presets$preset, bl$preset)])), "",
  "## Baseline, 2027–2031", "",
  "Start with the 2022–25 ACS trend and add the change in gross completions from the current market. Other sources of stock change stay fixed.", "",
  "| Market | Gross permits | Completions | Net housing growth |", "|---|---:|---:|---:|",
  sprintf("| %s | %s | %s | %s |", bl$preset, n(bl$gross_permits), n(bl$completions), n(bl$net_finished)), "",
  "Each preset scales only permits issued in 2027–2031, by building type. Homes finished from 2025 and 2026 permits are the same in every market, as if the market changed at the start of 2027. Completions follow the same fixed build times and shares ever built as the current baseline.", "",
  "## Net extra homes finished by 2031", "",
  head_row, rule_row, wide("net_finished", r), "",
  "## Net extra permits, 2027–2031", "",
  head_row, rule_row, wide("net_permits", r), "",
  "## Above baseline", "",
  "Net homes finished, as a share of baseline net homes finished in the same preset:", "",
  head_row, rule_row, wide("pct_finished", p), "",
  "## Each model's own range, scaled the same way (net homes finished by 2031)", "",
  head_row, rule_row,
  map_chr(scenarios$scenario, \(s) paste0("| ", s, " | ", paste(map_chr(order, \(pr) {
    x <- filter(results, preset == pr, scenario == s); paste(r(x$finished_low), "to", r(x$finished_high)) }), collapse = " | "), " |")), "",
  "These ranges are the scenario models' own uncertainty (for ADUs, slow adoption through California-like uptake). The presets are a separate dimension: the table shows both, rather than one wider interval, so a reader can tell uncertainty about the policy from uncertainty about the economy.", "",
  "## What changes and what does not", "",
  rank_line(rankings, "net homes finished (central)"),
  rank_line(rankings_permits, "net permits (central)"),
  sprintf("- **Why the order changes.** Reforms that follow single-family building (ADUs, Missing Middle) scale by %s to %s across the four presets, while apartment-only reforms (transit, parking) scale by %s to %s, so the apartment reforms fall behind in downturns and gain in the boom. Missing Middle and the fee cut are close in finished homes. Missing Middle leads in every market except the boom, where the fee cut's apartment-heavy mix gains more.",
          f2(min(presets$m_sf)), f2(max(presets$m_sf)), f2(min(presets$m_mf)), f2(max(presets$m_mf))),
  "Permit effects are counts. Only finished homes are compared with projected stock growth.", "")

if (!is.null(rerun)) lines <- c(lines,
  "## Check: proportional scaling against a rerun of the fee model", "",
  "The fee model has a statewide price feedback: more new homes lower prices slightly, which trims the response. With fewer baseline permits the feedback is weaker. `check_fee_rerun.R` reruns the fee model with baseline permits scaled by type and compares it with the proportional shortcut used above.", "",
  "| Preset | Rerun net permits | Scaled net permits | Difference | Rerun finished | Scaled finished |", "|---|---:|---:|---:|---:|---:|",
  sprintf("| %s | %s | %s | %s (%+.1f%%) | %s | %s |", rerun$preset, n(rerun$rerun_net), n(rerun$scaled_net),
          sprintf("%+d", round(rerun$gap_net)), 100 * rerun$gap_pct, n(rerun$rerun_finished), n(rerun$scaled_finished)), "",
  sprintf("The shortcut is within %.1f%% of the rerun in every preset. It slightly understates the fee effect in downturns and overstates it in the boom, as expected.", 100 * max(abs(rerun$gap_pct))), "")

lines <- c(lines,
  "## What this cannot tell you", "",
  "- **It is not a forecast.** The presets are past Illinois episodes: read them as \"if\", not \"will\".",
  "- **It ignores why the market moves.** A rate shock, a recession and a construction-cost spike would affect reforms differently; a fee cut probably matters more when costs are the problem.",
  "- **Proportional scaling assumes each reform tips the same share of projects in every market.** In weak markets more projects sit near break-even, so fee and parking effects could be proportionally larger. Not quantified.",
  "- **Missing Middle tracks single-family building by assumption.** Planned switches replace one-unit permits, so the displaced houses and the new buildings scale together. Redevelopment and vacant-lot activity are sized from small-site projects and are scaled the same way, which is untested. Sizes of buildings chosen do not change with the market.",
  "- **ADU uptake tracks single-family building by assumption.** Homeowners already own the lot and may face different financing constraints; the ADU response could be larger or smaller.",
  "- **Completion timing is fixed.** Downturns slow construction and strand some permitted projects, which would lower finished homes more than permits.",
  "- **Statewide multipliers.** Chicago apartments and downstate single-family homes swing differently; local shifts are not shown.", "",
  "![Reform effects under four markets](fig_market_presets.png)", "",
  "Reproduce: `Rscript prototypes/market_environment/il_permit_cycle.R`, `Rscript prototypes/outcomes_il/outcomes.R`, `Rscript prototypes/market_environment/check_fee_rerun.R`, then `Rscript prototypes/market_environment/apply_market.R`. Tests: `Rscript -e 'testthat::test_dir(\"prototypes/market_environment/tests\")'`.")
writeLines(lines, file.path(out, "summary.md"))
results |> select(preset, scenario, net_permits, net_finished, pct_finished) |> print(n = Inf)

# ---- 6. App inputs (only with --app) -------------------------------------------------------------
# The page applies m_sf and m_mf to its own results by building type, so the market combines with every
# setting. It reads the baseline for each preset from here, because completions follow the cohort model.
if ("--app" %in% commandArgs(TRUE)) {
  ids <- c("Severe downturn" = "severe", "Weak" = "weak", "Current" = "current", "Multifamily boom" = "boom")
  stopifnot(all(presets$preset %in% names(ids)))
  app <- presets |> pmap(\(preset, window, m_sf, m_mf) {
    b <- market_baseline(base, m_sf, m_mf, stock_growth)
    list(id = unname(ids[preset]), name = preset, window = window, m_sf = m_sf, m_mf = m_mf,
         baseline = list(gross_permits = b$gross_permits, completions = b$completions,
                         net_finished = b$net_finished))
  })
  writeLines(c("// Generated by prototypes/market_environment/apply_market.R --app. Do not edit by hand.",
               paste0("const MARKET = ", jsonlite::toJSON(list(central = "current", presets = app), auto_unbox = TRUE, digits = 8), ";"),
               'if (typeof module !== "undefined") module.exports = MARKET;'), "app/market.js")
  cat("Wrote app/market.js\n")
}
