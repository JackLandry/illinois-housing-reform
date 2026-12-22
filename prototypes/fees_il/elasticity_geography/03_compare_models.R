# 03_compare_models.R -- OPTIONAL research comparison (not in stage_fees; changes no production assumption or output).
# Question: how much does the geography of the supply elasticity change the Illinois fee estimate?
#   Model 1  regional: frozen Cook / collar / Other Illinois coefficients (the published estimate)
#   Model 2  county:   county elasticity where supported, otherwise Model 1
#   Model 3  tract:    local elasticity partially pooled toward Model 2; Model 2 where a location cannot be matched
# Plan: docs/fee_elasticity_geography_plan.md. Run from the repository root after 01_calibrate.R, 02_locations.R and
#   fees_il/run_fees.R (reads output/by_county.csv):  Rscript prototypes/fees_il/elasticity_geography/03_compare_models.R
# Writes (prototypes/fees_il/elasticity_geography/output/): comparison.md, scenario_totals.csv, county_type_results.csv, coverage_audit.csv.
suppressPackageStartupMessages(library(tidyverse))
source("prototypes/fees_il/fees_lib.R")
source("prototypes/fees_il/passthrough_lib.R")
source("prototypes/fees_il/elasticity_geography/geography_lib.R")
source("prototypes/completion_timing/timing_lib.R")
root <- "prototypes/fees_il/elasticity_geography"; out <- file.path(root, "output"); cache <- "data/cache/fees_il/elasticity_geography"
INDEX_RANGE <- c(.5, 2)   # ASSUMED bounds on a tract's value relative to its county mean (extension only)
THRESHOLD <- .05      # proposed statewide change worth further investigation (plan; a screening rule, not a significance test)
area_of <- \(x) case_when(x == "17031" ~ "Cook", x %in% COLLAR ~ "Collar", .default = "Other")

# ---- 1. Production inputs, rebuilt without rerunning run_fees.R ----
a <- yaml::read_yaml("prototypes/fees_il/assumptions.yml")
pro <- yaml::read_yaml("prototypes/fee_proforma/assumptions.yml")
fee <- pro$fees$total_per_unit; cut <- pro$fees$cut_share
fee_types <- mutate(build_times(), type = recode(type, one = "single")) |> filter(type %in% c("single", "multi"))
sh <- ramp_shares_by_type(unlist(a$timing$cases[[a$timing$central]]), fee_types)
pace <- map_dbl(sh, "permit_share"); done <- map_dbl(sh, "finished_share") / pace
stock <- sum(read_csv("prototypes/cost_gap_il/output/il_tract_cost_gap.csv", col_select = hu_2026, show_col_types = FALSE)$hu_2026, na.rm = TRUE)
production <- read_csv("prototypes/fees_il/output/by_county.csv", col_types = cols(county = "c"), show_col_types = FALSE)
d <- production |> select(county, type, name, base, value, demo_rate) |>
  mutate(area = area_of(county), pace = unname(pace[type]), finished = unname(done[type]))
stopifnot(near(sum(d$base), 5 * a$baseline_per_year), all(d$base >= 0))

# ---- 2. Calibration inputs from 01 and 02 ----
counties <- read_csv(file.path(out, "county_elasticities.csv"), col_types = cols(county = "c"), show_col_types = FALSE)
alloc <- read_csv(file.path(cache, "tract_allocation.csv"), col_types = cols(tract = "c", county = "c"), show_col_types = FALSE)
k_central <- as.numeric(readLines(file.path(cache, "k_central.txt")))
weights <- read_csv(file.path(cache, "location_weights.csv"), col_types = cols(county = "c", tract = "c"), show_col_types = FALSE)
historical <- alloc |> mutate(share = permits / sum(permits), .by = county) |> filter(share > 0) |>
  cross_join(tibble(type = c("single", "multi"))) |> mutate(source = "historical", index = 1) |> select(county, type, source, tract, share, index)

uncovered <- read_csv(file.path(out, "uncovered_rates.csv"), col_types = cols(county = "c"), show_col_types = FALSE)

# County rates by variant. Counties outside the variant use their region's frozen rate (Model 1).
county_rates <- function(spec, variant) {
  keep <- switch(variant, central = counties$valid, screened = counties$valid & counties$covered,
                 no_extremes = counties$valid & !counties$extreme)
  tibble(county = counties$county, rate = if_else(keep, counties[[paste0("rate_", spec)]], NA_real_))
}

# ---- 3. One comparison: the three models on the same location rows ----
# shares: location weights (current, historical or observed only). values: uniform (county value) or local
# (county value x tract index, rescaled to keep each county x type baseline-weighted mean).
compare <- function(spec = "linear", variant = "central", k_mult = 1, locations = "current", values = "uniform", price_feedback = TRUE, fallback = "regional", cap = Inf) {
  regional <- unname(unlist(a$census_permits[[spec]])[d$area])
  cr <- county_rates(spec, variant)
  d$e1 <- regional
  # Counties with no county coefficient: the frozen regional rate (published) or an alternative from 04_uncovered_rates.R.
  # Only Models 2 and 3 use the alternative; Model 1 stays the published regional estimate.
  alt <- if (fallback == "regional") rep(NA_real_, nrow(d)) else uncovered[[fallback]][match(d$county, uncovered$county)]
  d$e2 <- coalesce(cr$rate[match(d$county, cr$county)], alt, regional)
  tr <- calibrate_all(alloc, cr, spec, k_central * k_mult)
  shares <- switch(locations, current = weights, historical = historical, observed = filter(weights, source == "observed"))
  loc <- expand_locations(d, shares)
  stopifnot(near(sum(loc$base), sum(d$base)), all(abs(summarise(loc, b = sum(base), .by = c(county, type))$b - summarise(d, b = sum(base), .by = c(county, type))$b) < 1e-8))
  loc <- loc |> mutate(index = pmin(pmax(coalesce(index, 1), INDEX_RANGE[1]), INDEX_RANGE[2])) |>
    mutate(value = if (values == "local") value * index / weighted.mean(index, pmax(base, 1e-12)) else value, .by = c(county, type))
  loc$e3 <- pmin(coalesce(tr$rate[match(loc$tract, tr$tract)], loc$e2), cap)   # cap: ASSUMED ceiling on any tract rate (Model 3 only)
  map_dfr(c(M1 = "e1", M2 = "e2", M3 = "e3"), \(col) run_fee_model(loc, loc[[col]], fee, cut, stock, a$feedback$demand, price_feedback), .id = "model") |>
    mutate(specification = spec, variant = variant, k = k_central * k_mult, locations = locations, values = values,
           pricing = if (price_feedback) "statewide price feedback" else "fixed prices")
}
totals <- function(r) r |> summarise(gross = sum(gross), replaced = sum(demolished), net = sum(net), completed = sum(completed),
  price_change = first(price_ratio) - 1, .by = any_of(c("label", "model", "pricing")))

# ---- 4. Reproduce the published run and validate the machinery ----
central <- compare()
published <- tibble(net = sum(production$net), completed = sum(production$completed))
m1 <- totals(central) |> filter(model == "M1")
cat(sprintf("Model 1 net %.3f vs production %.3f; finished %.3f vs %.3f\n", m1$net, published$net, m1$completed, published$completed))
stopifnot(abs(m1$net - published$net) < 1e-4, abs(m1$completed - published$completed) < 1e-4,
          near(m1$price_change, unique(production$price_ratio) - 1, tol = 1e-9), round(m1$net) == 10639, round(m1$completed) == 7558)
# Row-level reproduction (location rows summed back to county x type).
by_ct <- central |> filter(model == "M1") |> summarise(net = sum(net), gross = sum(gross), .by = c(county, type)) |> arrange(county, type)
prod_ct <- arrange(production, county, type)
stopifnot(all(abs(by_ct$net - prod_ct$net) < 1e-4), all(abs(by_ct$gross - prod_ct$gross) < 1e-4))
# Baseline conservation, market clearing and a zero response to a zero cut at unchanged prices.
for (m in c("M1", "M2", "M3")) {
  r <- filter(central, model == m)
  stopifnot(near(sum(r$base), sum(d$base)), abs(sum(r$completed) - stock * (first(r$price_ratio)^(-a$feedback$demand) - 1)) < .01)
}
loc0 <- expand_locations(d, weights)
zero_cut <- run_fee_model(loc0, rep(1.5, nrow(loc0)), fee, 0, stock, a$feedback$demand, price_feedback = FALSE)
stopifnot(all(zero_cut$gross == 0), all(zero_cut$net == 0))
# A vanishing cut makes the response linear, so with historical locations Model 3 must return Model 2 (the calibration's mean-preserving property).
tiny <- function(locations) {
  cr <- county_rates("linear", "central"); tr <- calibrate_all(alloc, cr, "linear", k_central)
  e2 <- coalesce(cr$rate[match(d$county, cr$county)], unname(unlist(a$census_permits$linear)[d$area])); d$e2 <- e2
  loc <- expand_locations(d, if (locations == "historical") historical else weights)
  e3 <- coalesce(tr$rate[match(loc$tract, tr$tract)], coalesce(cr$rate[match(loc$county, cr$county)], unname(unlist(a$census_permits$linear)[loc$area])))
  g <- \(e) sum(run_fee_model(loc, e, fee, 1e-7, stock, a$feedback$demand, FALSE)$gross)
  g(e3) / g(coalesce(cr$rate[match(loc$county, cr$county)], unname(unlist(a$census_permits$linear)[loc$area]))) - 1
}
stopifnot(abs(tiny("historical")) < 1e-6)
cat("Validation passed. Linear Model 3 / Model 2 with a vanishing cut and current locations differs by", signif(tiny("current"), 3), "(location mix)\n")

# ---- 5. Scenarios ----
scenarios <- tribble(
  ~label, ~spec, ~variant, ~k_mult, ~locations, ~values, ~fallback, ~cap,
  "Central (linear)", "linear", "central", 1, "current", "uniform", "regional", Inf,
  "Quadratic coefficients", "quadratic", "central", 1, "current", "uniform", "regional", Inf,
  "Pooling strength half", "linear", "central", .5, "current", "uniform", "regional", Inf,
  "Pooling strength double", "linear", "central", 2, "current", "uniform", "regional", Inf,
  "Historical locations within each county", "linear", "central", 1, "historical", "uniform", "regional", Inf,
  "Observed locations only (Chicago projects)", "linear", "central", 1, "observed", "uniform", "regional", Inf,
  "Counties covering at least 80% of stock", "linear", "screened", 1, "current", "uniform", "regional", Inf,
  "Counties without extreme elasticities", "linear", "no_extremes", 1, "current", "uniform", "regional", Inf,
  "Local values, current locations", "linear", "central", 1, "current", "local", "regional", Inf,
  "Local values, historical locations", "linear", "central", 1, "historical", "local", "regional", Inf,
  "Direct tract estimates (no pooling)", "linear", "central", 1e-6, "current", "uniform", "regional", Inf,
  "Direct tract estimates, historical locations", "linear", "central", 1e-6, "historical", "uniform", "regional", Inf,
  "Direct tract estimates, quadratic", "quadratic", "central", 1e-6, "current", "uniform", "regional", Inf,
  "Uncovered counties at Cook/collar rate (low bound)", "linear", "central", 1, "current", "uniform", "cook_collar", Inf,
  "Uncovered counties at pooled calibrated rate", "linear", "central", 1, "current", "uniform", "pooled", Inf,
  "Uncovered counties at regression-predicted rate", "linear", "central", 1, "current", "uniform", "predicted", Inf,
  "Uncovered at predicted rate, no extreme counties", "linear", "no_extremes", 1, "current", "uniform", "predicted", Inf,
  "Direct tract, uncovered at predicted rate", "linear", "central", 1e-6, "current", "uniform", "predicted", Inf,
  "Pooled tract rates capped at 10", "linear", "central", 1, "current", "uniform", "regional", 10,
  "Direct tract rates capped at 10", "linear", "central", 1e-6, "current", "uniform", "regional", 10,
  "Direct tract rates capped at 5", "linear", "central", 1e-6, "current", "uniform", "regional", 5,
  "Direct tract capped at 5, no extreme counties", "linear", "no_extremes", 1e-6, "current", "uniform", "regional", 5,
  "Direct tract capped at 5, historical locations", "linear", "central", 1e-6, "historical", "uniform", "regional", 5)
runs <- pmap(scenarios, \(label, spec, variant, k_mult, locations, values, fallback, cap) {
  both <- map(c(TRUE, FALSE), \(f) compare(spec, variant, k_mult, locations, values, f, fallback, cap))
  map(both, \(r) mutate(r, label = label))
}) |> list_flatten()
all_runs <- list_rbind(runs)
sc <- totals(all_runs)
wide <- sc |> select(label, pricing, model, net, completed, gross, replaced, price_change) |>
  pivot_wider(names_from = model, values_from = c(net, completed, gross, replaced, price_change)) |>
  mutate(d21 = net_M2 - net_M1, d32 = net_M3 - net_M2, d31 = net_M3 - net_M1,
         pct21 = d21 / net_M1, pct32 = d32 / net_M2, pct31 = d31 / net_M1, over = abs(pct31) >= THRESHOLD)
write_csv(wide, file.path(out, "scenario_totals.csv"))
print(wide |> select(label, pricing, net_M1, net_M2, net_M3, pct21, pct32, pct31) |> mutate(across(where(is.double), \(v) round(v, 3))), n = 40, width = 200)

# ---- 6. Breakdowns for the central, price-feedback scenario ----
central <- all_runs |> filter(label == "Central (linear)", pricing == "statewide price feedback")
cat("Columns in run output:", names(central), "\n")
by_group <- function(...) central |> summarise(net = sum(net), gross = sum(gross), replaced = sum(demolished), .by = c(model, ...)) |>
  pivot_wider(names_from = model, values_from = c(net, gross, replaced)) |>
  mutate(d21 = net_M2 - net_M1, d32 = net_M3 - net_M2, d31 = net_M3 - net_M1)
by_area <- by_group("area") |> arrange(desc(d31))
by_type <- by_group("type")
by_county <- central |> mutate(area = area_of(county)) |> summarise(net = sum(net), .by = c(model, county)) |>
  pivot_wider(names_from = model, values_from = net) |> mutate(d31 = M3 - M1) |> arrange(desc(abs(d31)))
write_csv(by_group("county", "type"), file.path(out, "county_type_results.csv"))

# ---- 7. Coverage audit ----
audit <- tibble(
  item = c("Counties with a county coefficient", "Of which covering >= 80% of county stock", "Of which flagged extreme (E > 5)",
           "Calibrated tracts", "Share of current permits whose tract is calibrated"),
  value = c(sum(counties$valid), sum(counties$valid & counties$covered), sum(counties$valid & counties$extreme),
            n_distinct(calibrate_all(alloc, county_rates("linear", "central"), "linear", k_central)$tract),
            {tr <- calibrate_all(alloc, county_rates("linear", "central"), "linear", k_central)
             sum(weights$share[weights$tract %in% tr$tract]) / sum(weights$share)}))
write_csv(audit, file.path(out, "coverage_audit.csv"))
print(audit); print(by_area); print(by_type); print(head(by_county, 8))


# ---- 7b. Uncovered counties and direct tract diagnostics ----
unc_ids <- uncovered$county
unc <- all_runs |> filter(pricing == "statewide price feedback", model == "M2", county %in% unc_ids) |>
  summarise(net = sum(net), base = sum(base), .by = label) |>
  filter(label %in% c("Central (linear)", "Uncovered counties at Cook/collar rate (low bound)", "Uncovered counties at pooled calibrated rate",
                      "Uncovered counties at regression-predicted rate"))
m1_unc <- all_runs |> filter(label == "Central (linear)", pricing == "statewide price feedback", model == "M1", county %in% unc_ids) |> summarise(net = sum(net))
cat("Uncovered counties, Model 2 net by fallback:\n"); print(unc); cat("M1 net in uncovered counties:", m1_unc$net, "\n")
write_csv(unc, file.path(out, "uncovered_county_response.csv"))
dist <- function(k) {
  t <- calibrate_all(alloc, county_rates("linear", "central"), "linear", k)
  tibble(pooling = if (k < 1) "direct (k near 0)" else "pooled (central k)", median = median(t$rate), p90 = quantile(t$rate, .9), p99 = quantile(t$rate, .99),
         max = max(t$rate), `tracts above 20` = sum(t$rate > 20), `tracts at zero` = sum(t$rate == 0), tracts = nrow(t))
}
tract_dist <- bind_rows(dist(k_central), dist(1e-6) )
write_csv(tract_dist, file.path(out, "tract_rate_distribution.csv"))
print(tract_dist)

# ---- 8. Report ----
f0 <- \(x) format(round(x), big.mark = ","); p0 <- \(x) sprintf("%+.1f%%", 100 * x)
tab <- \(df) paste(c(paste0("| ", paste(names(df), collapse = " | "), " |"), paste0("|", strrep("---|", ncol(df))),
                     apply(df, 1, \(r) paste0("| ", paste(r, collapse = " | "), " |"))), collapse = "\n")
cc <- wide |> filter(label == "Central (linear)", pricing == "statewide price feedback")
scen_tab <- wide |> filter(pricing == "statewide price feedback") |>
  transmute(Scenario = label, `Model 1` = f0(net_M1), `Model 2` = f0(net_M2), `Model 3` = f0(net_M3),
            `M2 vs M1` = p0(pct21), `M3 vs M2` = p0(pct32), `M3 vs M1` = p0(pct31), `>= 5%` = if_else(over, "yes", "no"))
area_tab <- by_area |> transmute(Area = area, `Model 1` = f0(net_M1), `Model 2` = f0(net_M2), `Model 3` = f0(net_M3), `M3 - M1` = f0(d31))
type_tab <- by_type |> transmute(Type = type, `Model 1` = f0(net_M1), `Model 2` = f0(net_M2), `Model 3` = f0(net_M3), `M3 - M1` = f0(d31))
cty_tab <- head(by_county, 8) |> transmute(County = county, `Model 1` = f0(M1), `Model 2` = f0(M2), `Model 3` = f0(M3), `M3 - M1` = f0(d31))
report <- c(
"# Fee elasticity geography: comparison of Models 1, 2 and 3", "",
"Research sensitivity only. Production assumptions, published fee results and app exports are unchanged. Plan: `docs/fee_elasticity_geography_plan.md`.", "",
"## What differs", "",
"All three models cut fees by 50% of $50,000 per unit and use the same baseline (95,947 permits over 2027-2031), values, demolition rates, timing and demand (0.8). They differ only in the supply elasticity applied to the price change:", "",
"- **Model 1** uses the frozen Cook / collar / Other Illinois coefficients (the published estimate).",
"- **Model 2** uses a county coefficient where the Baum-Snow and Han (2024) tract estimates support one (26 counties), otherwise the Model 1 coefficient. The county coefficient is the occupied-unit-weighted mean of tract coefficients times the county's initial stock over its 2001-2010 permits. Aggregated by region with historical permit weights, it reproduces the Model 1 coefficients exactly (checked in `01_calibrate.R`).",
paste0("- **Model 3** applies a tract coefficient partially pooled toward the county coefficient, `(S*g + k*E)/(B + k)`, where S is tract stock, g the tract coefficient, B its 2001-2010 permits, E the county coefficient and k the median positive tract permit count (k = ", format(round(k_central), big.mark = ","), "). Negative pooled rates are floored at zero, then rescaled so the historical-permit-weighted county mean equals E. Today's permits are placed in tracts with the locations in `location_weights.csv` (observed Chicago projects; municipality-based imputation elsewhere)."), "",
"## Central result (linear coefficients, statewide price feedback)", "",
paste0("Net additional permits over 2027-2031: Model 1 ", f0(cc$net_M1), ", Model 2 ", f0(cc$net_M2), " (", p0(cc$pct21), "), Model 3 ", f0(cc$net_M3), " (", p0(cc$pct31), " vs Model 1; ", p0(cc$pct32), " vs Model 2). Both exceed the 5% (about ", f0(THRESHOLD * cc$net_M1), " permits) screening threshold, so the plan's rule says the geography of the elasticity matters and should be investigated further."), "",
"### All scenarios", "", tab(scen_tab), "",
"### By area (central)", "", tab(area_tab), "",
"### By structure type (central)", "", tab(type_tab), "",
"### Counties with the largest Model 3 - Model 1 change (central)", "", tab(cty_tab), "",
"## Counties with no county coefficient", "",
paste0("These ", nrow(uncovered), " counties (all Other Illinois; 8.5% of baseline permits) are given the frozen Other Illinois rate (2.39) in Models 1-3. They contribute ", f0(m1_unc$net), " of Model 1's net permits (about ", sprintf("%.0f%%", 100 * m1_unc$net / cc$net_M1), " of the total) from 8.5% of the baseline. `04_uncovered_rates.R` tries alternatives for Models 2 and 3 only (Model 1 stays the published estimate):"), "",
tab(unc |> transmute(Fallback = label, `Model 2 net permits in these counties` = f0(net))), "",
"- **Cook/collar rate (about 1):** a low bound that shows how much of the response is just the choice of 2.39.",
"- **Pooled calibrated rate (2.13):** authorization-weighted mean of the calibrated, non-extreme Other Illinois counties.",
"- **Regression-predicted rate:** log county rate regressed on county Census characteristics from the 2020 tract file (housing growth 2020-26 and median home value), fitted on the 23 calibrated non-extreme counties and shrunk toward the pooled rate by its leave-one-out skill (0.51). The best of eight candidates was chosen, so that skill is optimistic; with 23 points the fit is weak evidence. Predictions run only from 1.7 to 4.0 (clamped to the observed range). See `output/uncovered_regression.csv`.", "",
"## Direct tract estimates (no partial pooling)", "",
"Using each tract's own coefficient (pooling strength k near zero), still floored at zero and rescaled so each county keeps its historical-permit-weighted mean, makes the estimate explode: net permits of roughly 500,000 against a 95,947 baseline. The tract rate distribution (below) shows why: 109 of 2,421 tracts exceed 20 and the maximum is 285, because a tract's own coefficient is large relative to few historical permits. The permit response is `(price ratio)^rate`, so on a margin gain of roughly 6% a rate of 285 multiplies permits by millions, and today's permits land in some of these tracts. This is a sign that raw tract coefficients are too noisy to use directly, which is exactly what partial pooling is for, not a plausible forecast.", "",
tab(tract_dist |> mutate(across(where(is.double), \(v) signif(v, 3)), across(everything(), as.character))), "",
"Capping the direct tract rate gives usable numbers, but the cap then drives the result (see the 'capped' rows in the scenario table: capped at 10 gives 12,212, capped at 5 gives 9,402, i.e. below Model 1). Capping the pooled rate at 10 reduces Model 3 from 15,232 to 11,306, so even the pooled result depends on a tail of very high rates, largely in Vermilion (county rate 35). The cap is an assumed ceiling with no empirical basis here.", "",
"## How to read this", "",
"- **The result is driven by a few small counties with very large coefficients, mainly Vermilion (17183).** Its county coefficient (35) is about 15 times the Other Illinois coefficient (2.39) it replaces, and it carries a large baseline, so Vermilion alone adds about 1,700 net permits in Model 2 and about 4,000 in Model 3 (table above). Excluding the counties flagged extreme (E > 5), Model 2 is 4.4% below Model 1 and Model 3 is only 0.6% above Model 1, below the 5% threshold. Under the plan's decision rule the geography effect is therefore not robust: it rests on whether these extreme county estimates (small 2001-2010 permit counts relative to stock; Christian has 8.4% stock coverage) are believable.",
"- Model 3 shifts permits from Cook and Kendall (17093) toward the extreme counties and single-family housing; multifamily changes by only about 1%. Single-family goes from 4,094 to 8,612 net permits because the high-coefficient downstate counties are mostly single-family in the baseline.",
"- Placing permits where 2001-2010 permits went ('historical locations') reduces Model 3 from 15,232 to 13,937; restricting to observed Chicago projects lowers it to 11,768. So within-county placement matters (about 1,300 permits) but less than the county coefficients.",
"- The pooling strength k matters a lot: halving k roughly quadruples the Model 3 - Model 2 gap, doubling it shrinks the gap. k is a judgment (median tract permits), not an estimate.",
"- The quadratic rows show that the coefficient specification moves results as much as geography does.",
"- The 'local values' rows are an exploratory extension (tract value relative to its county mean, bounded to 0.5-2) and are unstable: they interact tract elasticity and tract value, so treat them as illustrative only.",
"- These are scenario sensitivities, not significance tests; there is no sampling distribution for the choice of geography.", "",
"## What the comparison cannot tell policymakers", "",
"- The tract coefficients come from 2001-2010 and are applied to 2027-2031 conditions.",
"- Location of future permits is imputed (observed only for Chicago projects); tract mapping goes 2020 to 2010 (land area) to 2000 (housing-unit overlap), and about 0.005% of permits could not be matched and take the county rate.",
"- Counties outside the 26 with coefficients (including most of downstate Illinois) remain at the regional rate in all three models.",
"- Christian County's coefficient rests on 8.4% stock coverage; Vermilion, Christian and Henry have E > 5 (a judgment threshold of this analysis).",
"- The Census 2000-2010 relationship file (`il17trf.txt`) and 2020-2010 `tab20` file are summarized by their documented weight columns.", "")
writeLines(report, file.path(out, "comparison.md"))
