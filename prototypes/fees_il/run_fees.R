# =====================================================================================================================
# run_fees.R -- MAIN MODEL: Illinois Development Fee Reduction (Handbook Scenario 5), 2027-2031
# =====================================================================================================================
# PURPOSE (plain English)
#   Estimates how many extra homes Illinois would permit over five years if every development fee were halved
#   ($50,000 -> $25,000 per unit). In one sentence: the $25,000 saving is divided by what a home is worth, which gives
#   the percentage improvement in the builder's margin; an elasticity ("percent more building per percent better
#   margin") turns that into extra permits on top of the baseline; some existing homes are torn down to make room;
#   and the extra homes push prices down a little, which dampens the response (price feedback).
#
#   WORKED EXAMPLE (one county, one type; round numbers, not model output):
#     baseline permits 1,000 over five years, home value $400,000, fee cut $25,000, share counted 100%, elasticity 1.0
#       margin gain      = 25,000 / 400,000                 = 6.25%
#       extra permits    = 1,000 * ((1 + 0.0625)^1.0 - 1)   = 62.5     (times the ramp "pace", e.g. 0.88 -> 55)
#       demolished       = 62.5 * 10% teardown rate         = 6.3     -> net added = 56.3
#     The model repeats this for every county x {single-family, 2+ units}, then sums to Illinois.
#
# INPUTS (O = observed data, E = estimated by this repo, A = assumed; A items live in the YAML files)
#   fees_il/assumptions.yml                A  elasticities, ramp, demand, cap rate, sensitivity settings (see its comments)
#   fee_proforma/assumptions.yml           A  the $50,000 fee and 50% cut (Challenge definition)
#   tod_il/assumptions.yml                 A  apartment vacancy, operating-expense share, cost loadings
#   data/raw/bps/county/co2021a..co2025a   O  Census Building Permits Survey: permitted units by county (baseline shape)
#   cost_gap_il/output/il_tract_cost_gap.csv   E  tract-level new-home prices/costs (single-family values and stock)
#   tod_il/output/il_tract_tod_screen.csv  E  tract-level rents/costs for apartments (used by the feasibility screen)
#   output/demolition_rates.csv            E  teardowns per extra home (build_demolition.R)
#   data/cache/fees_il/*.csv               E  lot-price gaps, permit weights, home/apartment values, apartment sites
#   prototypes/completion_timing/timing_lib.R   E  turns the response ramp into permits vs finished homes
# OUTPUTS (all in prototypes/fees_il/output/)
#   summary.md (the headline report), sensitivity.csv, fee_range.csv, timing_cases.csv, by_county.csv,
#   land_by_county.csv, feasibility.csv
# PIPELINE POSITION  scripts/rebuild.sh -> stage_fees, last step (after build_passthrough, build_demolition,
#   build_apartment_sites, new_construction_values_il/{run,costs}.R and build_values.R).
# DOCS SUPPORTED     docs/fee_cut_elasticity_and_implementation.md, docs/MODEL_AND_ASSUMPTIONS.md, prototypes/fees_il/README.md
# HOW TO RUN         Rscript prototypes/fees_il/run_fees.R     (from the repository root; takes about a minute)
#
# HOW THE FILE IS ORGANISED
#   0. Constants and settings   1. Load assumptions and inputs   2. Values by county (what a home is worth)
#   3. Pass-through shares      4. Response timing               5. Core runs (estimate_fees in fees_lib.R)
#   6. Tested range & feasibility screen   7. Cost-based comparison   8. Sensitivity table   9. Report
# The arithmetic itself lives in fees_lib.R (estimate_fees, market_ratio) and passthrough_lib.R, with unit tests in
# tests/. This script wires assumptions to that arithmetic and writes the outputs.
# =====================================================================================================================
suppressPackageStartupMessages(library(tidyverse))

# ---- 0. Named constants (not in assumptions.yml because they are accounting identities or sensitivity grids) ----
# Apartment value = monthly rent x 12 x OCCUPANCY x NOI_SHARE / (cap rate + PROPERTY_TAX_RATE), i.e. net operating
# income capitalised. OCCUPANCY and NOI_SHARE equal 1 - vacancy (0.05) and 1 - non-tax operating-expense share (0.24)
# in tod_il/assumptions.yml; they are checked against that file in section 1. PROPERTY_TAX_RATE is the statewide
# 2.2% effective rate also used in new_construction_values_il/values.R (source not documented there).
OCCUPANCY <- .95
NOI_SHARE <- .76
PROPERTY_TAX_RATE <- yaml::read_yaml("prototypes/fees_il/assumptions.yml")$property_tax_rate
HORIZON_YEARS <- 5            # permit_years in assumptions.yml cover five years; the forecast is five years too
# Sensitivity grids (assumed; each is one row group of output/sensitivity.csv). Central values are in assumptions.yml.
START_FEE_TESTS <- c(10000, 20000, 30000)     # "what if the real starting fee were lower than $50,000"
SHARE_TESTS <- c(0, .25, .5, .75)             # same share of the saving counted everywhere (former land model)
ELASTICITY_TESTS <- c(.5, 1.2, 1.5, 3)        # same elasticity everywhere (former land model)
CUT_TESTS <- c(.25, .75)                      # alternatives to the 50% cut
RENT_MULTIPLIERS <- c(1, 1.25, 1.5)           # "apartments rent for X times the neighborhood estimate" feasibility check
TEARDOWN_YEARS_TESTS <- c(1, 5, 30)           # count demolitions this many years before the new permit
OPEN_LAND_M2_TESTS <- c(500, 2000)            # new developed land per home needed to count as open land
TEARDOWN_MULTIPLIER <- 2                      # "twice the estimated teardown rates"
RESAMPLE_SEED <- 1                            # fixed seed so the lot-sale resampling range is reproducible
root <- "prototypes/fees_il"
# ---- 1. Load assumptions and inputs ----
source(file.path(root, "fees_lib.R"))          # estimate_fees(), market_ratio(), tract_inputs(), check_screen()
source(file.path(root, "passthrough_lib.R"))   # lot-gap and pass-through helpers
out <- file.path(root, "output")
dir.create(out, showWarnings = FALSE)
a <- yaml::read_yaml(file.path(root, "assumptions.yml"))
pro <- yaml::read_yaml("prototypes/fee_proforma/assumptions.yml")
rent <- yaml::read_yaml("prototypes/tod_il/assumptions.yml")$rental
fee <- pro$fees$total_per_unit    # $50,000 per unit (Challenge definition)
cut <- pro$fees$cut_share        # 0.50 (Challenge definition) -> saving of $25,000 per unit
# The named constants above must agree with the rental assumptions they stand for.
stopifnot(near(1 - rent$vacancy, OCCUPANCY), near(1 - rent$non_tax_opex_share, NOI_SHARE),
          length(a$permit_years) == HORIZON_YEARS)
# Observed permitted units by county and type (single and multi-unit), 2021-25. Only their SHAPE is used:
# county totals are rescaled to the 5-year baseline in assumptions.yml (baseline_per_year x 5) inside county_inputs().
permits <- map(a$permit_years, read_county_units) |> list_rbind()
# Tract tables from other prototypes. `houses`: estimated new-home price and stock (cost_gap_il). `rentals`: estimated
# new-apartment rent and cost (tod_il). Both are estimates, used for values and for the feasibility screen only.
houses <- read_csv("prototypes/cost_gap_il/output/il_tract_cost_gap.csv", col_types = cols(county = "c"))
rentals <- read_csv("prototypes/tod_il/output/il_tract_tod_screen.csv", col_types = cols(county = "c", geoid = "c"))
# Apartment values are averaged over where apartments get permitted (see build_apartment_sites.R), not where renters live.
sites <- read_csv("data/cache/fees_il/apartment_sites.csv", col_types = cols(geoid = "c", units = "d"))
rentals <- rentals |> left_join(sites, by = "geoid", relationship = "one-to-one") |> mutate(new_units = replace_na(units, 0))
# tract_inputs() (fees_lib.R) turns the two tract tables into per-tract value and "gap" (saving needed to pencil).
# rent_scale multiplies apartment rents; mf_weight chooses the column that weights apartment tracts within a county.
make_tracts <- \(cap, rent_scale = 1, mf_weight = "new_units") tract_inputs(houses,
  mutate(rentals, est_new_rent = est_new_rent * rent_scale), pro, rent, cap, mf_weight)
tracts <- make_tracts(a$cap_rate)
# ---- 2. Demolition rates and values by county ----
# Demolitions per extra home, by area and type (estimated; see build_demolition.R). demolition() picks the row for the
# main setting (a$demolition: count teardowns up to 3 years before the permit; 1,000 m2 of new land = open land).
area_of <- \(county) case_when(county == "17031" ~ "Cook", county %in% COLLAR ~ "Collar counties", .default = "Other Illinois")
rates <- read_csv(file.path(out, "demolition_rates.csv"), show_col_types = FALSE)
demolition <- function(data, years = a$demolition$years_before, lot = a$demolition$lot_m2, column = "rate") {
  x <- filter(rates, years_before == years, lot_m2 == lot)
  i <- match(paste(area_of(data$county), data$type), paste(x$area, x$type))
  stopifnot(!anyNA(i))
  x[[column]][i]
}
# Previous benchmark retained for sensitivity comparisons only (the "earlier values" rows of the sensitivity table).
# Apartments: each area's level is set to the value implied by rents in buildings built since 2020, keeping the
# neighborhood-rent differences between counties within the area.
sale_values <- read_csv("data/cache/fees_il/sale_values.csv", col_types = cols(county = "c"))
survey <- read_csv("prototypes/new_construction_values_il/output/rental_values.csv", show_col_types = FALSE)
of <- \(r) survey$proxy[match(r, survey$region)]
# Cook mixes Chicago and its suburbs by their 2021-25 apartment permits (new_construction_values_il/costs.R).
split <- read_csv("prototypes/new_construction_values_il/output/cost_cases.csv", show_col_types = FALSE) |>
  filter(case == "rent_value", region %in% c("Chicago", "Suburban Cook"))
targets <- c("Cook" = weighted.mean(of(split$region), split$base), "Collar counties" = of("Collar"), "Other Illinois" = of("Other Illinois"))
stopifnot(!anyNA(targets))
# The earlier values, from neighborhood estimates alone.
earlier_inputs <- \(tr) county_inputs(permits, tr, HORIZON_YEARS * a$baseline_per_year) |> (\(x) mutate(x, demo_rate = demolition(x)))()
with_sales <- function(x) {
  stopifnot(all(x$county[x$type == "single" & x$base > 0] %in% sale_values$county))
  x |> left_join(sale_values, by = "county") |>
    mutate(value = if_else(type == "single" & !is.na(sale_value), sale_value, value)) |> select(-sale_value)
}
# scale moves the apartment levels when a test changes rents or the cap rate.
with_new_rents <- function(x, scale = 1) {
  x |> mutate(area = area_of(county)) |>
    mutate(value = if_else(type == "multi", value * scale * targets[area] / weighted.mean(value[base > 0], base[base > 0]), value), .by = c(area, type)) |>
    select(-area)
}
# Municipality blends and permit-site PUMA rents from build_values.R.
valuations <- read_csv("data/cache/fees_il/production_values.csv", col_types=cols(county="c"))
# inputs(): the MAIN values per county and type. See build_values.R for how the home and rent estimates are built.
# Apartment value = capitalised rent: monthly rent x 12 x occupancy x NOI share / (cap rate + property tax rate).
#   Illustrative: $1,900 x 12 x .95 x .76 / (.0575 + .022) = about $207,000 per apartment. The cap rate is assumed
#   (assumptions.yml); the rent is an estimate (build_values.R).
inputs <- function(tr, cap=a$cap_rate, rent_scale=1) {
  x <- earlier_inputs(tr) |> left_join(valuations, by="county", relationship="many-to-one") |>
    mutate(value=case_when(base==0 ~ value, type=="single" ~ home,
      TRUE ~ monthly * rent_scale * 12 * OCCUPANCY * NOI_SHARE / (cap + PROPERTY_TAX_RATE))) |>
    select(-home,-monthly)
  active <- x$value[x$base>0]
  stopifnot(all(is.finite(active)), all(active>0))
  x
}
d <- inputs(tracts)
previous <- with_new_rents(with_sales(earlier_inputs(tracts)))

# ---- 3. Share of the saving that reaches builders, by county and type (see build_passthrough.R) ----
# Logic: where a vacant lot sells far above its value as extra yard, zoning probably binds, and a builder's saving gets
# bid into land prices. gap_share() (passthrough_lib.R) converts each lot's gap into a 0-1 share of the $25,000 that
# "counts"; area_shares() averages by town -> county -> region. NOTE: the MAIN estimate does not use these shares
# (assumptions.yml: effective_share = 1.0, because the Census elasticities already include land-price effects);
# they drive the former land-price model and many sensitivity rows.
lots <- read_csv("data/cache/fees_il/lot_gaps.csv", col_types = cols(county = "c", zip = "c", tier = "c"))
weights <- read_csv("data/cache/fees_il/permit_weights.csv", col_types = cols(county = "c", tier = "c"))
clean <- filter(lots, !houselike)
shares <- function(x = clean, gap = x$gap, cost = normal_lot_cost(gap, x$county), least = 0, steps = FALSE, weighted = TRUE, rate = cut) {
  s <- gap_share(gap - cost, fee * rate, least)
  if (steps) s <- case_when(s >= 1 ~ 1, s <= 0 ~ 0, .default = .5)
  area_shares(mutate(x, share = s), weights, a$passthrough$min_town_sales, a$passthrough$min_county_sales, weighted) |> county_shares()
}
with_shares <- function(data, s) {
  out <- data |> left_join(s, by = c("county", "type"))
  stopifnot(!anyNA(out$share[out$base > 0]))
  out |> mutate(share = replace_na(share, 0))
}
main <- shares()
d <- with_shares(d, main)
# ---- 4. Response timing (since 2026-12-17) ----
# Builders do not reach the full yearly pace at once. A ramp (assumptions.yml, timing) gives the share of the full pace in
# years 1-5; completion_timing/timing_lib.R turns it into the share of five years' full-pace permits issued by year five
# (pace) and the share of those ramped permits finished by year five (done), by building type.
source("prototypes/completion_timing/timing_lib.R")
fee_types <- mutate(build_times(), type = recode(type, one = "single")) |> filter(type %in% c("single", "multi"))
ramp_of <- \(case) { sh <- ramp_shares_by_type(unlist(a$timing$cases[[case]]), fee_types)
  list(pace = map_dbl(sh, "permit_share"), done = map_dbl(sh, "finished_share") / map_dbl(sh, "permit_share")) }
timing <- ramp_of(a$timing$central)
# Full pace from day one must reproduce the flat completion shares used before.
stopifnot(max(abs(ramp_of("immediate")$done[c("single", "multi")] - unlist(a$feedback$completion)[c("single", "multi")])) < .005)
pace_of <- \(data, t = timing) unname(t$pace[data$type])
# ---- 5. Core runs ----
# Preserve the old lot-price model at fixed prices for its own sensitivity suite.
land_run <- \(data = d, rate = cut, share = data$share, response = a$elasticity, demo = data$demo_rate, t = timing,
              starting_fee = fee)
  estimate_fees(data, starting_fee, rate, share, response, demo, pace = pace_of(data, t))
land <- land_run()
benchmark <- land_run(share = a$effective_share)
full <- fee_totals(benchmark)
stock <- sum(houses$hu_2026, na.rm = TRUE)
# run(): the MAIN model. Elasticity comes from a$census_permits[[specification]] by area (Cook / Collar / Other),
# the full saving counts (effective_share), prices fall as extra homes finish (market_ratio), timing ramp applies.
run <- function(data = d, rate = cut, specification = "linear", demo = data$demo_rate,
                price_feedback = TRUE, starting_fee = fee, demand = a$feedback$demand, t = timing) {
  region <- permit_region(data$county)
  response <- unname(unlist(a$census_permits[[specification]])[region])
  finished <- unname(t$done[data$type]); pace <- pace_of(data, t)
  share <- a$effective_share
  p <- if (price_feedback) market_ratio(data, starting_fee, rate, share, response, demo,
                                        stock, finished, demand, pace) else 1
  estimate_fees(data, starting_fee, rate, share, response, demo, p, pace) |>
    mutate(share = .env$share, elasticity = response, price_ratio = p, pace = pace, completed = net * finished)
}
# Tested range: only the elasticity set changes (weak / central linear / strong); see assumptions.yml.
central <- run()
quadratic <- run(specification = "quadratic")
weak <- run(specification = "weak"); strong <- run(specification = "strong")
fee_range <- map(list(low = weak, central = central, high = strong), \(r) {
  single <- r$type == "single"
  tibble(net = sum(r$net), finished = sum(r$completed),
         w_permits = sum(r$net[single]) / sum(r$net),
         w_finished = sum(r$completed[single]) / sum(r$completed))
}) |> list_rbind(names_to = "case")
stopifnot(!is.unsorted(fee_range$net))
write_csv(fee_range, file.path(out, "fee_range.csv"))
# price_ratio = statewide price after / before. Consistency checks: screen totals match model totals, and finished
# homes equal the demand-implied stock change stock * (ratio^-demand - 1).
ratio <- unique(central$price_ratio)
total <- fee_totals(central)
by_type <- central |> group_by(type) |> fee_totals() |> ungroup() |> mutate(share = a$effective_share)
screen <- check_screen(central, tracts, fee * cut * central$share)
stopifnot(near(sum(screen$additional), total$gross), near(sum(screen$baseline), total$base),
          abs(sum(central$completed) - stock * (ratio^(-a$feedback$demand) - 1)) < .01)
# Feasibility check: if apartments rent for 1.25x or 1.5x the neighborhood estimate, how many baseline/extra apartments
# are still below the pro forma threshold after the cut? (Diagnostic only; never changes the estimate.)
rent_check <- function(mult) {
  tr <- make_tracts(a$cap_rate, mult)
  alternative <- run(with_shares(inputs(tr, rent_scale = mult), main))
  mf <- check_screen(alternative, tr, fee * cut * alternative$share) |> filter(type == "multi")
  tibble(rents = mult, net = sum(alternative$net),
         below_base = sum(mf$baseline[mf$screen == "Still below threshold"]) / sum(mf$baseline),
         below_extra = sum(mf$additional[mf$screen == "Still below threshold"]) / sum(mf$additional))
}
rents <- map(RENT_MULTIPLIERS, rent_check) |> list_rbind()
# ---- 6. Inputs for sensitivity rows ----
# alt(): rerun the former land-price model with a different pass-through rule. other_cut(): different cut share.
alt <- \(...) fee_totals(land_run(with_shares(select(d, -share), shares(...))))
other_cut <- \(r) fee_totals(run(rate = r))
# Our gaps 15-30 miles out are larger than Gyourko and Krimmel's. Shrink them to match the published median.
rings <- read_csv(file.path(out, "passthrough_rings.csv"), show_col_types = FALSE) |> filter(ring == "15-30 miles")
near_suburb <- coalesce(between(clean$miles_out, 15, 30), FALSE)
published_gap <- if_else(near_suburb, clean$gap * rings$paper / rings$median, clean$gap)
# Hold statewide gross permits fixed to isolate changes in location.
matched <- uniroot(\(e) sum(land_run(response = e)$gross) - full$gross, c(a$elasticity, 30))$root
cost <- normal_lot_cost(clean$gap, clean$county)
apartments_full <- if_else(d$type == "multi", 1, d$share)
set.seed(RESAMPLE_SEED)
draws <- map_dbl(seq_len(a$passthrough$resamples), \(i) alt(slice_sample(clean, prop = 1, replace = TRUE, by = region))$net)
sampling <- quantile(draws, c(.025, .975))
# ---- 7. Saving relative to building COST instead of value (a robustness view) ----
# Same saving divided by the cost of building a home instead of its estimated value.
# Single-family: the price needed to build (cost-gap mppc_std). Apartments: the rental screen's total cost at the challenge fee.
costs <- bind_rows(
  houses |> filter(is.finite(R * mppc_std), R * mppc_std > 0, sf_stock > 0) |>
    summarise(cost = weighted.mean(mppc_std, sf_stock), .by = county) |> mutate(type = "single"),
  rentals |> mutate(cost = total_cost_unit + (fee - rent$fees_per_unit) * (1 + rent$soft_cost_share_of_hard_and_fees)) |>
    filter(is.finite(cost), is.finite(est_new_rent), new_units > 0) |>
    summarise(cost = weighted.mean(cost, new_units), .by = county) |> mutate(type = "multi"))
d_cost <- d |> left_join(costs, by = c("county", "type"), relationship = "one-to-one")
stopifnot(all(is.finite(d_cost$cost[d_cost$base > 0])))
d_cost <- mutate(d_cost, value = cost)
other_fee <- \(f) fee_totals(run(starting_fee = f))
# How large the fee and saving are next to a home's value and cost, weighted by baseline permits.
ratios <- central |> mutate(cost = d_cost$value) |> filter(base > 0) |>
  summarise(value_avg = weighted.mean(value, base), cost_avg = weighted.mean(cost, base),
            fee_value = weighted.mean(fee / value, base), fee_cost = weighted.mean(fee / cost, base),
            saving_value = weighted.mean(fee * cut * share / value, base), .by = type)
timing_label <- c(mayer_somerville = "Mayer and Somerville, full pace after six quarters",
                  caldera_johansson_rescaled = "Caldera and Johansson, rescaled to the decade-average elasticity",
                  caldera_johansson = "Caldera and Johansson, model's pace taken as the mature pace",
                  immediate = "full pace from day one")
timing_cases <- map(names(a$timing$cases), \(k) { r <- run(t = ramp_of(k))
  tibble(case = k, ramp = paste0(round(100 * unlist(a$timing$cases[[k]])), "%", collapse = ", "),
         net = sum(r$net), completed = sum(r$completed), price = unique(r$price_ratio)) }) |> list_rbind()
write_csv(timing_cases, file.path(out, "timing_cases.csv"))
# ---- 8. Sensitivity table: every row reruns the model with ONE changed assumption ----
# Row groups, top to bottom: main/range/specification; fixed-price versions; pass-through variants; value-source
# variants; starting fee; share and elasticity grids; cap rate; timing; cut size; demolition settings.
sensitivity <- c(
  list("Main estimate" = total, "Weak response (low end of range)" = fee_totals(weak), "Strong response (high end of range)" = fee_totals(strong),
       "Quadratic Census permits" = fee_totals(quadratic),
       "Former land-price model (fixed prices)" = fee_totals(land),
       "Linear Census permits, fixed prices" = fee_totals(run(price_feedback = FALSE)),
       "Quadratic Census permits, fixed prices" = fee_totals(run(specification = "quadratic", price_feedback = FALSE)),
       "Linear Census permits, unit demand elasticity" = fee_totals(run(demand = 1)),
       "Full saving everywhere (benchmark)" = full),
  set_names(map(a$passthrough$lot_cost_tests, \(k) alt(cost = k)), paste("Normal lot costs", scales::dollar(a$passthrough$lot_cost_tests))),
  list("Apartments keep the full saving" = fee_totals(land_run(share = apartments_full)),
       "At least 25% counts everywhere" = alt(least = a$passthrough$least_share_test),
       "Three steps (100%, 50%, 0%) instead of a line" = alt(steps = TRUE),
       "Straight-line yard value" = alt(gap = clean$gap_straight),
       "Shrink gaps 15-30 miles out to the published level" = alt(gap = published_gap, cost = cost),
       "Keep lots priced like houses" = alt(lots),
       "Regional averages, no permit weights" = alt(weighted = FALSE),
       "Saving as a share of building cost, not value" = fee_totals(run(d_cost)),
       "Earlier values, apartments weighted by where renters live" = fee_totals(run(with_shares(earlier_inputs(make_tracts(a$cap_rate, mf_weight = "renter_hh_bg_sum")), main)))),
  list("Previous town sales and regional survey rents" = fee_totals(run(previous)),
       "Previous house prices only" = fee_totals(run(with_sales(d))),
       "Previous apartment values only" = fee_totals(run(mutate(d,value=if_else(type=="multi",previous$value,value)))),
       "Single-family values from neighborhood estimates (earlier)" = fee_totals(run(with_shares(with_new_rents(earlier_inputs(tracts)), main))),
       "Apartment values from neighborhood rents (earlier)" = fee_totals(run(with_shares(with_sales(earlier_inputs(tracts)), main))),
       "Both earlier value sources" = fee_totals(run(with_shares(earlier_inputs(tracts), main)))),
  set_names(map(START_FEE_TESTS, other_fee), paste("Starting fee of", scales::dollar(START_FEE_TESTS), "halved")),
  set_names(map(SHARE_TESTS, \(s) fee_totals(land_run(share = s))), paste("Same share everywhere,", c("0%", "25%", "50%", "75%"))),
  set_names(map(ELASTICITY_TESTS, \(e) fee_totals(land_run(response = e))), paste("Elasticity", ELASTICITY_TESTS)),
  set_names(list(fee_totals(land_run(response = matched))), sprintf("Elasticity %.1f, matching the benchmark total", matched)),
  set_names(map(a$cap_tests, \(k) fee_totals(run(with_shares(inputs(make_tracts(k), cap = k), main)))), paste("Cap rate", a$cap_tests)),
  set_names(map(setdiff(names(a$timing$cases), a$timing$central), \(k) fee_totals(run(t = ramp_of(k)))),
            paste("Timing:", timing_label[setdiff(names(a$timing$cases), a$timing$central)])),
  list("25% cut" = other_cut(CUT_TESTS[1]), "75% cut" = other_cut(CUT_TESTS[2]),
       "No demolitions" = fee_totals(run(demo = 0)),
       "Chicago teardown rate everywhere (no open-land discount)" = fee_totals(run(demo = demolition(d, column = "chicago_rate"))),
       "Twice the estimated teardown rates" = fee_totals(run(demo = TEARDOWN_MULTIPLIER * d$demo_rate))),
  set_names(map(TEARDOWN_YEARS_TESTS, \(y) fee_totals(run(demo = demolition(d, years = y)))),
            paste("Count demolitions", c("1 year", "5 years", "as far back as 30 years"), "before the new permit")),
  set_names(map(OPEN_LAND_M2_TESTS, \(m) fee_totals(run(demo = demolition(d, lot = m)))),
            paste("Open land needs", OPEN_LAND_M2_TESTS, "m2 of new development per home"))) |>
  list_rbind(names_to = "scenario")
# Explicitly label all fixed-price variants of the old approach (row positions are located by their labels).
old_rows <- which(sensitivity$scenario == "Apartments keep the full saving")
end_rows <- which(sensitivity$scenario == "Regional averages, no permit weights")
idx <- c((old_rows - length(a$passthrough$lot_cost_tests)):end_rows,
         grep("^(Same share|Elasticity )", sensitivity$scenario))
sensitivity$scenario[idx] <- paste("Land model,", sensitivity$scenario[idx])
# ---- 9. Write outputs and the plain-language report ----
by_area <- central |> mutate(area = area_of(county), quad = quadratic$net, old = land$net) |>
  summarise(response = first(elasticity), demolished_share = sum(demolished) / sum(gross),
            across(c(base, net, quad, old), sum), .by = c(area, type)) |> arrange(type, area)
write_csv(land, file.path(out, "land_by_county.csv"))
write_csv(central, file.path(out, "by_county.csv"))
write_csv(screen, file.path(out, "feasibility.csv"))
write_csv(sensitivity, file.path(out, "sensitivity.csv"))

n <- scales::label_comma(accuracy = 1)
money <- scales::label_dollar(accuracy = 1)
pct <- scales::label_percent(accuracy = 1)
row <- \(x) filter(sensitivity, scenario == x)$net
writeLines(c("# Illinois development fee reduction, 2027–2031", "",
  sprintf("Cutting the benchmark fee from %s to %s gives **%s net additional homes permitted**: %s extra permits minus %s homes demolished to make room.",
          money(fee), money(fee * (1 - cut)), n(total$net), n(total$gross), n(total$demolished)), "",
  sprintf("The [linear Census permit model](../../supply_elasticity/README.md#independent-construction-counts) counts the full saving. Local elasticities reflect land constraints. The quadratic specification gives **%s** net units. The former [land-price model](passthrough.md) gives **%s** with fixed prices and elasticity 2.", n(sum(quadratic$net)), n(sum(land$net))), "",
  sprintf("The baseline distributes %s units using %s authorizations in %d Illinois counties in %d–%d. Replacements remove %.1f%% of extra permits. Estimated additions to the stock by 2031 are %s.", n(total$base), n(sum(d$observed)), n_distinct(d$county), min(a$permit_years), max(a$permit_years), 100 * total$demolished / total$gross, n(sum(central$completed))), "",
  "| Structure | Baseline | Share of saving that counts | Extra permits | Demolished | Net added |",
  "|---|---:|---:|---:|---:|---:|",
  with(by_type, sprintf("| %s | %s | %s | %s | %s | %s |", ifelse(type == "single", "1 unit", "2+ units"), n(base), pct(share), n(gross), n(demolished), n(net))), "",
  sprintf("Permit-weighted unit values average %s for single-family homes and %s for apartments. House prices blend local new sales with predictions from resale prices and region. Apartment rents apply a statewide new-build premium to local older rents. See [validation](../value_validation.md).",
          money(with(filter(d, type == "single", base > 0), weighted.mean(value, base))),
          money(with(filter(d, type == "multi", base > 0), weighted.mean(value, base)))), "",
  "## Tested range", "",
  "The range varies one thing: how strongly building responds to a better margin. Timing stays at its central setting. It is not a confidence interval.", "",
  "| Case | Cook | Collar counties | Other Illinois | Net permits | Finished by 2031 |", "|---|---:|---:|---:|---:|---:|",
  map2_chr(c(low = "weak", central = "linear", high = "strong"), c("**Low:** weak response", "**Central**", "**High:** strong response"), \(k, label) {
    e <- a$census_permits[[k]]; r <- fee_range[match(k, c("weak", "linear", "strong")), ]
    sprintf("| %s | %.2f | %.2f | %.2f | %s | %s |", label, e$Cook, e$Collar, e$Other, n(r$net), n(r$finished)) }), "",
  "The area columns show the percentage rise in building for a 1% rise in value.", "",
  "- **Low.** The flexible (quadratic) version of Baum-Snow and Han, using only tracts in the authors' own estimation sample. Outside the Chicago area that leaves 93 tracts in three counties, so the Other Illinois number is fragile ([calculation](../../supply_elasticity/output/census_check.md)).",
  "- **High.** Paciorek (2013) reports 2.19 for metropolitan Chicago. It is applied to Cook and the collar counties. Other Illinois keeps its central value.",
  "- **Landowners.** Landowners could take some of the saving by charging more for lots, and the model cannot say how much. The responses are estimated from past increases in home prices, when lots tended to cost more too, so they already reflect higher land costs. The model therefore uses the full $25,000 and takes no separate landowner discount. The former land-price model below does take one, which probably counts the same effect twice. It is kept only for comparison.", "",
  "## Fee compared with value and building cost", "",
  "Permit-weighted averages. The estimate divides the saving by **value**. Building cost is the price needed to build a single-family home, or an apartment's total development cost at the challenge fee. Both are estimates.", "",
  "| Structure | Value | Building cost | Fee as share of value | Fee as share of cost | Counted saving as share of value |",
  "|---|---:|---:|---:|---:|---:|",
  with(ratios, sprintf("| %s | %s | %s | %.1f%% | %.1f%% | %.1f%% |", ifelse(type == "single", "1 unit", "2+ units"), money(value_avg), money(cost_avg), 100 * fee_value, 100 * fee_cost, 100 * saving_value)), "",
  "## By area", "",
  "| Area | Structure | Baseline | Linear elasticity | Replaced | Net added | Quadratic | Former land model |",
  "|---|---|---:|---:|---:|---:|---:|---:|",
  with(by_area, sprintf("| %s | %s | %s | %.3f | %.1f%% | %s | %s | %s |", area, ifelse(type == "single", "1 unit", "2+ units"), n(base), response, 100 * demolished_share, n(net), n(quad), n(old))), "",
  "## Fee receipts", "",
  sprintf("At permit issuance, baseline receipts are %s. The cut costs %s on baseline units. New permits bring in %s at the reduced rate. Policy receipts total %s, a **%s decrease** or **%s per net additional home permitted**.",
          money(fee * total$base), money(total$lost), money(total$gained), money(fee * total$base - total$loss), money(total$loss), money(total$per_net)), "",
  sprintf("The loss per additional gross permit is %s. Fees apply to replacement units as well.", money(total$per_gross)), "",
  "These benchmark amounts exclude taxes, spending, collection delays and infrastructure funding. They cannot establish fiscal payback.", "",
  "## Alternative assumptions", "",
  sprintf("The full-saving benchmark holds prices fixed and uses elasticity 2. Rows marked Land model vary the former fixed-price scenario. Resampling its lot sales gives %s to %s net units in 95%% of draws. This interval applies only to sampling in the old model.", n(sampling[[1]]), n(sampling[[2]])), "",
  "| Scenario | Extra permits | Net added | Fee loss ($ millions) | Loss per net home |",
  "|---|---:|---:|---:|---:|",
  with(sensitivity, sprintf("| %s | %s | %s | %s | %s |", scenario, n(gross), n(net), n(loss / 1e6), ifelse(is.na(per_net), "Undefined", money(per_net)))), "",
  sprintf("Builders do not respond in full at once. The central timing follows Mayer and Somerville (2000), who find that permits respond over the current and next five quarters: the pace rises evenly to full over six quarters, so the 2027–2031 forecast years reach %s of the full yearly pace. That gives %s of the full-pace permits. Each year's permits finish after Census Midwest build times (9.1 months for single-family homes, 17.2 for apartments) times the share ever built, so %.0f%% of single-family and %.0f%% of apartment permits issued by 2031 are finished. With %s baseline addresses and demand elasticity −%.1f, prices fall %.3f%% statewide.", paste0(round(100 * unlist(a$timing$cases[[a$timing$central]])), "%", collapse = ", "), pct(sum(central$net) / timing_cases$net[timing_cases$case == "immediate"]), 100 * timing$done[["single"]], 100 * timing$done[["multi"]], n(stock), a$feedback$demand, 100 * (1 - ratio)), "",
  "## Response timing", "",
  "Each case is the share of the model's full yearly pace in years one to five. Price feedback is solved again for each. The cases are assumptions drawn from the literature, not statistical bounds ([evidence](../../../docs/fee_cut_elasticity_and_implementation.md#how-fast-builders-respond)).", "",
  "| Timing | Yearly pace, 2027–2031 | Net added (permits) | Finished by 2031 |", "|---|---|---:|---:|",
  with(timing_cases, sprintf("| %s | %s | %s | %s |", ifelse(case == a$timing$central, paste0("**Central: ", timing_label[case], "**"), timing_label[case]), ramp, n(net), n(completed))), "",
  "## Feasibility check", "",
  "The screen compares budgets after the part of the saving that counts. It still uses the neighborhood estimates of prices and rents, separate from the blended prices and adjusted rents in the main model. These are allocations of the same permits to tract budgets using existing single-family stock for single-family homes and recent apartment permits for 2+ units. A tract represents a typical project. Actual construction sites can differ. The screen never adds units or filters the estimate.", "",
  "| Structure | Budget at benchmark cut | Tracts | Baseline permits | Extra permits |",
  "|---|---|---:|---:|---:|",
  with(screen, sprintf("| %s | %s | %s | %s | %s |", ifelse(type == "single", "1 unit", "2+ units"), screen, n(tracts), n(baseline), n(additional))), "",
  "**Apartment budgets also miss much of the baseline.** A strict feasibility filter would discard many permits in places where construction is already expected. Higher rents at actual building sites would improve feasibility and shrink the percentage incentive from the fee cut.", "",
  "| Assumed rents vs local estimates | Net added, both types | Baseline apartments below threshold after cut | Extra apartments below threshold after cut |",
  "|---|---:|---:|---:|",
  with(rents, sprintf("| %.0f%% | %s | %.1f%% | %.1f%% |", 100 * rents, n(net), 100 * below_base, 100 * below_extra)), "",
  "Rows round independently. See the [method and limitations](../README.md)."), file.path(out, "summary.md"))
