# Reruns the transit, parking and fee models over every setting the app offers and writes app/results.js.
# The page reads these numbers; it does no modeling of its own. ADU paths are written separately by
# prototypes/adu_uptake_benchmarks/statewide_scenarios.R (app/adu.js).
#
# Run from the repo root (about a minute), after the three models' own inputs are built:
#   Rscript app/export_app_data.R
suppressPackageStartupMessages(library(tidyverse))
source("prototypes/completion_timing/timing_lib.R")   # build_times(), ramp_by_year()

# Each model script runs in its own environment, so the app always matches the code as it stands.
# This also rewrites that model's usual output files.
run_model <- function(path) {
  env <- new.env()
  invisible(capture.output(sys.source(path, env)))
  env
}
named <- \(x, f) map(set_names(x), f)


# ---- transit: net homes by density allowed, demolition case and position in the 95% range ----
tod <- run_model("prototypes/tod_il/project_blocks_il.R")
ends <- \(mid, low, high) list(low = low, central = mid, high = high)
tod_out <- list(
  expectedAnyway = sum(tod$all_cells$now[tod$all_cells$band %in% tod$BANDS[1:2]]),   # land at one home per 2,500 sq ft or more
  completion = tod$ex$completion_ratio,
  chicagoShare = with(filter(tod$proj, target == tod$ex$strong_target), net_permits[area == "Chicago"] / net_permits[area == "Illinois"]),
  cases = map(c(mid = tod$ex$moderate_target, high = tod$ex$strong_target), \(t) {
    g <- filter(tod$proj, target == t, area == "Illinois")
    list(gross = ends(g$extra_permits, g$lo, g$hi),
         net = named(tod$ex$demolition_cases, \(k) with(filter(tod$demo_sens, target == t, case == k), ends(net_permits, net_lo, net_hi))))
  }))

source("app/transit_scenarios.R")
tod_out$scenarios <- transit_scenarios(tod)
tod_out$populationTotal <- attr(tod_out$scenarios, "populationTotal")

# ---- parking: both ways of adding homes, for every combination of settings ----
p <- run_model("prototypes/parking_il/run_parking.R")
minimums <- list(vehicles = p$tract, low = p$rentals(p$tract$renter_veh), high = p$rentals(1.5 * p$tract$renter_veh), flat = p$rentals(1.6))
rules <- list(sharp = p$by_curve("sharp"), central = p$central_rule, gentle = p$by_curve("gentle"))
VALUES <- c(.25, .5, .75)
chicago_before <- list(half = p$el$chicago_required)
# Export fixed-price permits and the first two price derivatives of (price + gain)^e.
# Count unaffected homes once in outside. Near adds only the difference from no saving.
parking_cell <- function(d, rule, near = FALSE) {
  d <- filter(d, type != "one", units_here > 0)
  r <- run_parking(d, p$limited(1), rule, p$soft)
  named(c("small", "large"), \(t) {
    x <- filter(r, type == t)
    n <- x$units_here * x$outside_share
    base <- if (near) 0 else x$units_here
    list(room = sum(x$density_5yr), response = map(p$responses, \(rates) {
      e <- unname(unlist(rates)[x$region])
      map(VALUES, \(v) {
        g <- 1 + x$dropped * x$per_space * (1 - v) / x$home_value
        c(sum(n * (g^e - 1)), sum(e * (base + n * (g^(e-1) - 1))),
          sum(e * (e-1) / 2 * (base + n * (g^(e-2) - 1))))
      })
    }))
  })
}
cat("Running parking combinations...\n")
covered <- \(d) with(filter(d, type != "one"), sum(units_here * outside_share))
types <- p$a$building_types[c("small", "large")]
parking_out <- list(
  stock = p$stock, demand = p$demand, baseline = map(names(types) |> set_names(), \(t) sum(p$tract$units_here[p$tract$type == t])),
  values = VALUES, responses = p$responses,
  demolition = map(types, "demolition_share_cost"), completion = p$a$completion_ratio[c("small", "large")],
  homes = list(outside = covered(p$tract), near = covered(inside_law(p$tract, p$el$chicago_required))),
  outside = map(minimums, \(d) map(rules, \(r) parking_cell(d, r))),
  near = map(chicago_before, \(chi) map(minimums, \(d) map(rules, \(r) parking_cell(inside_law(d, chi), p$near_rule(r), near = TRUE)))),
  existingLaw = with(filter(p$laws, str_starts(case, "Central:")), list(permits = sum(permits_5yr), completions = sum(completions_5yr))))

# ---- response timing shared by parking and fees (since 2026-12-17) ----
# For a ramp w (share of the full yearly pace in years 1-5) and each building type: permits, the share of five years'
# full-pace permits issued; finished, the share of those full-pace permits finished by year five (prototypes/completion_timing/timing_lib.R);
# byYear, permits and finished homes in each year per unit of full yearly pace, for the year-by-year table.
bt <- build_times()
ramp_out <- \(w, types) named(names(types), \(k) { r <- filter(bt, type == types[[k]]); y <- ramp_by_year(unlist(w), r$months, r$ever_completed)
  list(permits = sum(y$permits) / 5, finished = sum(y$finished) / 5, byYear = list(permits = y$permits, finished = y$finished)) })
PARKING_TYPES <- c(small = "small", large = "multi")
parking_out$timing <- list(cost = ramp_out(p$ramp_cost, PARKING_TYPES), density = ramp_out(p$ramp_density, PARKING_TYPES))
stopifnot(near(map_dbl(parking_out$timing$cost, "permits"), unname(p$a$timing$cost_permits[c("small", "large")]), 1e-9),
          near(map_dbl(parking_out$timing$density, "finished"), unname(p$a$timing$density_finished[c("small", "large")]), 1e-9))

# ---- fees: gross permits and demolitions by type, for each way of modeling the response and each demolition case ----
# These benchmark runs use the challenge's 50% cut; fee_scenarios.R supplies the adjustable savings grid.
# "linear" is the main estimate (regional Census elasticities, full saving,
# statewide price feedback); "weak" and "strong" the same model at the ends of the tested range; "quadratic" its other specification; "land" the former land-price model and "full" the
# full-saving benchmark (both at fixed prices and elasticity 2).
f <- run_model("prototypes/fees_il/run_fees.R")
source("app/fee_scenarios.R")
export_fee_scenarios(f)
fee_demos <- list(main = f$d$demo_rate, chicago = f$demolition(f$d, column = "chicago_rate"), none = 0, double = 2 * f$d$demo_rate)
fee_cell <- \(x) x |> summarise(gross = sum(gross), demo = sum(demolished), .by = type) |>
  (\(r) named(c("single", "multi"), \(t) list(gross = r$gross[r$type == t], demo = r$demo[r$type == t])))()
# Every run is repeated for each response-timing case: the price feedback depends on how many homes are finished.
fee_models <- list(
  linear = \(demo, t) f$run(demo = demo, t = t),
  weak = \(demo, t) f$run(specification = "weak", demo = demo, t = t),       # the two ends of the tested range
  strong = \(demo, t) f$run(specification = "strong", demo = demo, t = t),
  quadratic = \(demo, t) f$run(specification = "quadratic", demo = demo, t = t),
  land = \(demo, t) f$land_run(demo = demo, t = t),
  full = \(demo, t) f$land_run(share = f$a$effective_share, demo = demo, t = t))
cat("Running fee combinations...\n")
FEE_TYPES <- c(single = "one", multi = "multi")
fees_out <- list(
  fee = f$fee, cut = f$cut,
  baseline = as.list(deframe(select(f$by_type, type, base))),
  timing = list(central = f$a$timing$central, cases = named(names(f$a$timing$cases), \(k) ramp_out(f$a$timing$cases[[k]], FEE_TYPES))),
  runs = named(names(f$a$timing$cases), \(k) { t <- f$ramp_of(k); map(fee_models, \(m) map(fee_demos, \(dm) fee_cell(m(dm, t)))) }))
stopifnot(near(map_dbl(fees_out$timing$cases[[f$a$timing$central]], "permits"), unname(f$timing$pace[c("single", "multi")]), 1e-9))

# ---- transit timing: the share of the full yearly pace reached in each year, and when those permits finish ----
tod_out$ramp <- list(central = tod$ex$ramp_case,
  cases = named(names(tod$ex$ramp_cases), \(k) with(filter(tod$timing, case == k), list(pace = permits, finished = finished))))

# ---- checks against each model's own results, then write ----
fee_net <- \(m, dm) sum(map_dbl(fees_out$runs[[f$a$timing$central]][[m]][[dm]], \(x) x$gross - x$demo))
pt <- parking_out$timing
# Every tested transit case, at the default eligibility, must match block_projection_range.csv.
tested_cases <- list(low = c("low", "half"), outside_low = c("central", "half"), chicago_low = c("low", "same"), central = c("central", "same"),
                     outside_high = c("central", "more"), chicago_high = c("high", "same"), high = c("high", "more"))
iwalk(c(mid = tod$ex$moderate_target, high = tod$ex$strong_target), \(t, d) iwalk(tested_cases, \(x, k)
  stopifnot(near(tod_out$scenarios$include$off$cases[[d]]$net[[tod$ex$demolition_case]][[x[1]]][[x[2]]], with(tod$tested, net[target == t & case == k]), 1e-6))))
stopifnot(
  near(fee_net("weak", "main"), sum(f$weak$net), 1e-6), near(fee_net("strong", "main"), sum(f$strong$net), 1e-6),
  near(tod_out$cases$mid$net$fixed_mix$central, filter(tod$proj, area == "Illinois", target == tod$ex$moderate_target)$net_permits, 1e-6),
  near(fee_net("linear", "main"), f$total$net, 1e-6), near(fee_net("land", "main"), sum(f$land$net), 1e-6),
  near(sum(map_dbl(c("small", "large"), \(t) { x <- parking_out$outside$vehicles$central[[t]]; x$response$linear[[2]][1] * (1 - types[[t]]$demolition_share_cost) * pt$cost[[t]]$permits + x$room / 2 * pt$density[[t]]$permits })),
       filter(p$tallies$current_law, test == "Fixed prices")$permits_5yr, 1e-6),
  tod$ex$baseline_permits_per_year == p$a$baseline_permits_per_year, f$a$baseline_per_year == p$a$baseline_permits_per_year)
out <- list(baselinePerYear = p$a$baseline_permits_per_year, tod = tod_out, parking = parking_out, fees = fees_out)
writeLines(c("// Generated by app/export_app_data.R. Do not edit by hand.",
             paste0("const RESULTS = ", jsonlite::toJSON(out, auto_unbox = TRUE, digits = I(10)), ";"),
             'if (typeof module !== "undefined") module.exports = RESULTS;'), "app/results.js")
cat("Wrote app/results.js\n")
