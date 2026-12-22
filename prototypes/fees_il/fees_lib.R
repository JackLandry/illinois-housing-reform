# =====================================================================================================================
# fees_lib.R -- the arithmetic of the Development Fee Reduction model (library; sourced by run_fees.R and others)
# =====================================================================================================================
# PURPOSE   Pure functions with no file output. Unit-tested in prototypes/fees_il/tests/.
# FUNCTIONS
#   read_county_units()  O  county permits by type from Census BPS files (data/raw/bps/county/co<year>a.txt)
#   tract_inputs()       E  tract-level value and cost "gap" for houses and apartments
#   county_inputs()      E  rolls tracts to county x type and rescales permits to the 5-year baseline
#   estimate_fees()      A  THE CORE FORMULA (below)
#   fee_totals()            sums county rows to Illinois (also the fee revenue columns, below)
#   market_ratio()          solves for the statewide price change that balances new supply against demand
#   check_screen()          cross-checks the feasibility screen against the county totals
# REVENUE COLUMNS (estimate_fees): lost = baseline units x saving per unit (revenue given up on homes that would have
#   been built anyway); gained = extra units x the fee still charged; loss = lost - gained, the net public cost.
# CORE FORMULA (estimate_fees), per county x type:
#   margin gain   = fee * cut * effective / value          (e.g. 50,000 * .5 * 1 / 400,000 = 6.25%)
#   extra permits = baseline * ((price_ratio + margin gain)^elasticity - 1) * pace
#   where price_ratio = 1 when prices are held fixed, and falls below 1 as extra homes lower prices (market_ratio).
#   Worked example: baseline 1,000, margin gain 6.25%, elasticity 1.2, price_ratio 1, pace 1
#     -> 1,000 * (1.0625^1.2 - 1) = about 75.5 extra permits. Net of demolition = that * (1 - demolition rate).
# Units: dollars per unit for fee/value; permits are dwelling units over the 5-year horizon.
# =====================================================================================================================
# One baseline unit is a permitted dwelling, including units in larger buildings.
read_county_units <- function(year) {
  read_csv(sprintf("data/raw/bps/county/co%da.txt", year), skip = 3,
           col_names = FALSE, col_types = cols(.default = "c")) |>
    filter(X2 == "17") |>
    transmute(county = paste0(X2, X3), name = str_trim(X6),
              single = as.numeric(X8), multi = as.numeric(X11) + as.numeric(X14) + as.numeric(X17)) |>
    pivot_longer(c(single, multi), names_to = "type", values_to = "units")
}

# gap = fee saving needed to reach the pro forma threshold at fixed prices.
# The screen and the elasticity model share inputs but do not add their effects.
# mf_weight: the rentals column that says how much each tract counts toward its county's apartment value and cost.
tract_inputs <- function(houses, rentals, pro, rent, cap, mf_weight = "renter_hh_bg_sum") {
  fee <- pro$fees$total_per_unit
  keep <- 1 - pro$for_sale$soft_cost_share_of_price - pro$for_sale$profit_share_of_price
  sf <- houses |>
    transmute(county, type = "single", weight = sf_stock,
              value = R * mppc_std,
              gap = (mppc_std - value) * keep)
  mf <- rentals |>
    mutate(income = est_new_rent * 12 * (1 - rent$vacancy) * (1 - rent$non_tax_opex_share),
           # Replace the transit fee, including its soft cost loading. Hold other costs fixed after the cut.
           cost = total_cost_unit + (fee - rent$fees_per_unit) * (1 + rent$soft_cost_share_of_hard_and_fees)) |>
    transmute(county, type = "multi", weight = .data[[mf_weight]],
              value = income / (cap + eff_tax_rate),
              gap = cost - income / (rent$required_yield_on_cost + eff_tax_rate))
  bind_rows(sf, mf) |>
    filter(is.finite(value), value > 0, is.finite(gap), is.finite(weight), weight > 0)
}

county_inputs <- function(permits, tracts, baseline) {
  stopifnot(all(is.finite(permits$units)), all(permits$units >= 0), sum(permits$units) > 0)
  prices <- tracts |>
    summarise(value = weighted.mean(value, weight), .by = c(county, type))
  d <- permits |>
    summarise(observed = sum(units), name = first(name), .by = c(county, type)) |>
    mutate(base = baseline * observed / sum(observed)) |>
    left_join(prices, by = c("county", "type")) |>
    arrange(county, type)
  stopifnot(all(is.finite(d$value[d$base > 0])), all(d$value[d$base > 0] > 0))
  d
}

# effective is the share of the saving that reaches the building decision: one number, or one per row of d.
# pace is the share of the full five-year response permitted by year five (response timing, 1 = full pace from day one):
# one number, or one per row of d.
estimate_fees <- function(d, fee, cut, effective, elasticity, demolition, price_ratio = 1, pace = 1) {
  stopifnot(all(is.finite(c(fee, cut, effective, elasticity, demolition, pace))), all(pace >= 0),
            is.finite(price_ratio), price_ratio > 0, fee >= 0, elasticity >= 0, all(between(c(cut, effective, demolition), 0, 1)),
            all(d$base >= 0), all(is.finite(d$value[d$base > 0])), all(d$value[d$base > 0] > 0))
  d |>
    mutate(gross = if_else(base == 0, 0, base * ((.env$price_ratio + fee * cut * effective / value)^.env$elasticity - 1)) * .env$pace,
           demolished = gross * demolition, net = gross - demolished,
           lost = base * fee * cut, gained = gross * fee * (1 - cut),
           loss = lost - gained)
}

fee_totals <- function(d) {
  d |> summarise(across(c(base, gross, demolished, net, lost, gained, loss), sum)) |>
    mutate(per_gross = if_else(gross > 0, loss / gross, NA_real_),
           per_net = if_else(net > 0, loss / net, NA_real_))
}

# One proportional change in expected prices statewide.
# Incremental net completions change the year-five stock, which clears demand.
# completion is the share of the (ramped) net permits finished by year five; pace as in estimate_fees.
market_ratio <- function(d, fee, cut, effective, elasticity, demolition, stock, completion, demand, pace = 1) {
  stopifnot(stock > 0, demand > 0, all(between(completion, 0, 1)),
            length(completion) %in% c(1, nrow(d)), length(elasticity) %in% c(1, nrow(d)))
  shock <- (fee * cut * rep_len(effective, nrow(d)) / d$value)[d$base > 0]
  stopifnot(length(shock) > 0, max(shock) < 1)
  if (max(shock) == 0 || all(completion == 0) || all(elasticity == 0)) return(1)
  excess <- function(p) {
    delta <- estimate_fees(d, fee, cut, effective, elasticity, demolition, p, pace)
    sum(completion * delta$net) + stock * (1 - p^(-demand))
  }
  uniroot(excess, c(1 - max(shock), 1), tol = 1e-11)$root
}

# No tract permit observations here. Allocate both scenarios by the same stock weights
# only to diagnose where county predictions conflict with the tract budgets.
check_screen <- function(d, tracts, saving) {
  d$saving <- saving
  tracts |>
    inner_join(select(d, county, type, base, gross, saving), by = c("county", "type"), relationship = "many-to-one") |>
    mutate(share = weight / sum(weight), .by = c(county, type)) |>
    mutate(screen = case_when(gap <= 0 ~ "Already feasible", gap <= saving ~ "Newly feasible",
                              .default = "Still below threshold")) |>
    summarise(tracts = n(), baseline = sum(base * share), additional = sum(gross * share),
              .by = c(type, screen)) |> arrange(type, screen)
}
