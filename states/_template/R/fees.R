# Development fee reduction, portable version of prototypes/fees_il (fees_lib.R functions copied, originals untouched).
estimate_fees <- function(d, fee, cut, effective, elasticity, demolition, price_ratio = 1, pace = 1) {
  d |> mutate(gross = if_else(base == 0, 0, base * ((.env$price_ratio + fee * cut * effective / value)^.env$elasticity - 1)) * .env$pace,
              demolished = gross * .env$demolition, net = gross - demolished)
}
market_ratio <- function(d, fee, cut, effective, elasticity, demolition, stock, completion, demand, pace = 1) {
  shock <- (fee * cut * effective / d$value)[d$base > 0]
  stopifnot(max(shock) < 1)
  excess <- function(p) sum(completion * estimate_fees(d, fee, cut, effective, elasticity, demolition, p, pace)$net) + stock * (1 - p^(-demand))
  uniroot(excess, c(1 - max(shock), 1), tol = 1e-11)$root
}

scale_fee_value <- function(value, type, reference_cap, reference_tax, cap, tax_load) {
  if_else(type == "multi", value * (reference_cap + reference_tax) / (cap + tax_load), value)
}

fee_new_construction_value <- function(median, new_build, state_premium, value_ratio, multiplier = 1,
                                       fallback_source = "ACS state-ratio fallback") {
  stopifnot(length(state_premium) == 1, is.finite(state_premium), state_premium > 0,
            length(value_ratio) == 1, is.finite(value_ratio), value_ratio > 0,
            all(is.finite(median)), all(median > 0), all(multiplier > 0))
  local <- is.finite(median) & median > 0 & is.finite(new_build) & new_build > 0
  premium <- if_else(local, new_build / median, state_premium)
  tibble(value = median * premium * value_ratio / state_premium * multiplier,
         new_build_ratio = premium,
         value_source = if_else(local, "ACS county new-build estimate", fallback_source))
}

# County x building-type inputs. Ratios may be state-specific overrides; see states/<abbr>/local_parameters.yml.
fee_inputs <- function(cfg, ratio = cfg$borrowed$fees$value_ratio, cap = cfg$borrowed$fees$cap_rate,
                       tax_load = cfg$borrowed$fees$property_tax_rate,
                       use_local_new_build = cfg$borrowed$fees$use_county_new_build_values %||% FALSE) {
  p <- read_bps_county(cfg$state_fips, cfg$bps_years, cfg$root) |>
    pivot_longer(c(single, multi), names_to = "type", values_to = "units") |>
    summarise(observed = sum(units), name = first(name), .by = c(county, type)) |>
    mutate(base = 5 * observed / length(cfg$bps_years))
  ct <- read_acs5_counties(cfg$state_fips, cfg$cache, cfg$root)
  state_home <- read_acs5("b25107", cfg$state_fips, "0400000US", cfg$cache, cfg$root)
  state_rent <- read_acs5("b25111", cfg$state_fips, "0400000US", cfg$cache, cfg$root)
  state_premium <- c(single = state_home$B25107_E002 / state_home$B25107_E001,
                     multi = state_rent$B25111_E002 / state_rent$B25111_E001)
  stopifnot(all(is.finite(state_premium)), all(state_premium > 0))
  # A county with no ACS median (suppressed) falls back to the state's stock-weighted mean.
  fb <- c(single = weighted.mean(ct$median_value, ct$sf_stock, na.rm = TRUE), multi = weighted.mean(ct$median_rent, ct$housing_units, na.rm = TRUE))
  ct <- ct |>
    mutate(median_value = coalesce(median_value, fb[["single"]]),
           median_rent = coalesce(median_rent, fb[["multi"]]))
  new_home <- if (use_local_new_build) ct$new_home_median else rep(NA_real_, nrow(ct))
  new_rent <- if (use_local_new_build) ct$new_rent else rep(NA_real_, nrow(ct))
  fallback_source <- if (use_local_new_build) "ACS state-ratio fallback" else "Configured value ratio"
  single_values <- fee_new_construction_value(ct$median_value, new_home, state_premium[["single"]],
                                               ratio[["single"]], fallback_source = fallback_source)
  multi_values <- fee_new_construction_value(ct$median_rent, new_rent, state_premium[["multi"]],
                                              ratio[["multi"]], multiplier = 12, fallback_source = fallback_source)
  ct <- ct |>
    mutate(single_value = single_values$value, single_new_build_ratio = single_values$new_build_ratio,
           single_value_source = single_values$value_source,
           multi_value = multi_values$value, multi_new_build_ratio = multi_values$new_build_ratio,
           multi_value_source = multi_values$value_source)
  p |> left_join(ct, by = "county") |>
    mutate(acs_base = if_else(type == "single", median_value, median_rent * 12),
           value = if_else(type == "single", single_value, multi_value),
           new_build_ratio = if_else(type == "single", single_new_build_ratio, multi_new_build_ratio),
           value_source = if_else(type == "single", single_value_source, multi_value_source),
           demo_rate = if_else(type == "single", cfg$borrowed$fees$demolition$single, cfg$borrowed$fees$demolition$multi)) |>
    mutate(value = scale_fee_value(value, type, cfg$borrowed$fees$cap_rate,
                                   cfg$borrowed$fees$property_tax_rate, cap, tax_load)) |>
    filter(base > 0) |> arrange(county, type)
}

run_fees <- function(cfg, elasticity = cfg$elasticity$central, ratio = cfg$borrowed$fees$value_ratio,
                     cap = cfg$borrowed$fees$cap_rate, tax_load = cfg$borrowed$fees$property_tax_rate,
                     demo_scale = 1, ramp = cfg$borrowed$timing$fee_ramp, effective = 1,
                     use_local_new_build = cfg$borrowed$fees$use_county_new_build_values %||% FALSE) {
  fb <- cfg$borrowed$fees; fee <- fb$fee_per_unit; cut <- fb$cut_share
  d <- fee_inputs(cfg, ratio, cap, tax_load, use_local_new_build)
  bt <- tibble(type = c("single", "multi"), months = c(cfg$borrowed$timing$one$months, cfg$borrowed$timing$multi$months),
               ever_completed = c(cfg$borrowed$timing$one$ever_completed, cfg$borrowed$timing$multi$ever_completed))
  sh <- ramp_shares_by_type(unlist(ramp), bt)
  pace <- unname(map_dbl(sh, "permit_share")[d$type]); done <- unname((map_dbl(sh, "finished_share") / map_dbl(sh, "permit_share"))[d$type])
  demo <- pmin(1, d$demo_rate * demo_scale)
  stock <- read_acs_state_units(cfg) |> filter(year == max(year)) |> pull(units)
  p <- market_ratio(d, fee, cut, effective, elasticity, demo, stock, done, fb$demand_elasticity, pace)
  r <- estimate_fees(d, fee, cut, effective, elasticity, demo, p, pace) |> mutate(price_ratio = p, pace = pace, completed = net * done)
  list(detail = r, totals = r |> summarise(base = sum(base), gross = sum(gross), demolished = sum(demolished), net = sum(net),
                                           completed = sum(completed), price_ratio = first(p)))
}
