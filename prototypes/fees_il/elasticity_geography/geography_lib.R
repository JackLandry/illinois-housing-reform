# =====================================================================================================================
# geography_lib.R -- arithmetic for the fee-elasticity geography comparison (library; no file output)
# =====================================================================================================================
# PURPOSE   Pure functions used by 01_calibrate.R and 03_compare_models.R. Unit-tested in prototypes/fees_il/tests/test-geography.R.
#           Requires fees_lib.R (estimate_fees, market_ratio) to be sourced first for run_fee_model().
# FUNCTIONS
#   county_elasticity()    county permit elasticity = mean new-unit coefficient x county stock / county authorizations
#   pool_tract()           partial pooling of a tract's own elasticity toward its county's
#   calibrate_all()        calibrate_county() for every county with a rate
#   calibrate_county()     pools one county's tracts, floors them at zero and rescales so the historical
#                          permit-weighted mean (fallback tracts included) equals the county elasticity
#   expand_locations()     splits each county x type baseline into locations (tracts plus an unmatched remainder)
#   run_fee_model()        the production run() arithmetic for any row-level elasticity and value vector
# =====================================================================================================================

# coefficient: weighted mean of the authors' predicted new-unit response (per cent of stock per cent of price).
# initial: county housing units in 2000. authorized: county units authorized over the same decade.
county_elasticity <- function(coefficient, initial, authorized) coefficient * initial / authorized

# stock: tract stock S. coef: tract coefficient g. permits: tract historical permits B. prior: county elasticity E.
# k: number of historical permits the county prior is worth. Result = (S g + k E) / (B + k).
# Worked example: S 1,000, g 0.2, B 100, E 1.5, k 100 -> (200 + 150) / 200 = 1.75.
pool_tract <- function(stock, coef, permits, prior, k) {
  stopifnot(k > 0)
  (stock * coef + k * prior) / (permits + k)
}

# tr: one county's tracts with stock, coef, permits (allocated historical authorizations, all tracts),
# usable (logical). rate: the county elasticity E. k: pooling strength. max_scale: widest allowed rescaling factor.
# Unusable tracts keep E and are not rescaled. Returns tr with `rate` and the scale factor and status.
calibrate_county <- function(tr, rate, k, max_scale = 5) {
  tr$pooled <- if_else(tr$usable, pool_tract(tr$stock, tr$coef, tr$permits, rate, k), NA_real_)
  tr$negative <- tr$usable & tr$pooled < 0
  tr$floored <- if_else(tr$usable, pmax(tr$pooled, 0), NA_real_)
  b <- sum(tr$permits[tr$usable]); t <- sum((tr$permits * tr$floored)[tr$usable])
  scale <- if (b > 0 && is.finite(t) && t > 0 && rate > 0) rate * b / t else NA_real_
  ok <- is.finite(scale) && scale <= max_scale && scale >= 1 / max_scale
  if (rate == 0) { scale <- 1; ok <- TRUE; tr$floored <- if_else(tr$usable, 0, NA_real_) }
  tr$scale <- scale
  tr$status <- case_when(!ok ~ "county rate (rescaling infeasible or unstable)", .default = "calibrated")
  tr$rate <- if (ok) if_else(tr$usable, tr$floored * scale, rate) else rep(rate, nrow(tr))
  tr
}

# alloc: one row per historical tract (county, tract, stock, coef_linear, coef_quadratic, permits, usable).
# county_rates: county, rate (counties absent or with NA rate are left out). Returns calibrated tracts with `rate`.
calibrate_all <- function(alloc, county_rates, spec = "linear", k, max_scale = 5) {
  alloc |> inner_join(filter(county_rates, is.finite(rate)) |> select(county, county_rate = rate), by = "county") |>
    mutate(coef = .data[[paste0("coef_", spec)]]) |>
    group_by(county) |> group_modify(\(tr, key) calibrate_county(tr, tr$county_rate[1], k, max_scale)) |> ungroup()
}

# d: county x type rows (county, type, base, value, demo_rate, ...). shares: county, type, tract, share (of that
# county x type baseline; shares sum to at most 1). Returns one row per location with the unmatched remainder as
# tract = NA. base is the location's baseline units.
expand_locations <- function(d, shares) {
  stopifnot(!anyNA(shares$share), all(shares$share >= 0))
  total <- summarise(shares, matched = sum(share), .by = c(county, type))
  stopifnot(all(total$matched <= 1 + 1e-9))
  located <- d |> inner_join(shares, by = c("county", "type"), relationship = "one-to-many") |>
    mutate(base = base * share) |> select(-share)
  rest <- d |> left_join(total, by = c("county", "type")) |>
    mutate(base = base * (1 - coalesce(pmin(matched, 1), 0)), tract = NA_character_) |> select(-matched)
  bind_rows(located, rest) |> arrange(county, type, tract)
}

# loc: rows with county, type, base, value, demo_rate, pace, finished. elasticity: one value per row.
# stock, demand: as in run_fees.R. Reproduces run(): the same market_ratio() and estimate_fees() calls.
run_fee_model <- function(loc, elasticity, fee, cut, stock, demand, price_feedback = TRUE, effective = 1, demolition = loc$demo_rate) {
  p <- if (price_feedback) market_ratio(loc, fee, cut, effective, elasticity, demolition, stock, loc$finished, demand, loc$pace) else 1
  estimate_fees(loc, fee, cut, effective, elasticity, demolition, p, loc$pace) |>
    mutate(elasticity = .env$elasticity, price_ratio = p, completed = net * finished)
}
