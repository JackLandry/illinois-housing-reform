# Option B. One mutually exclusive choice for each county x price x lot size.
source("prototypes/missing_middle/statewide/simple.R")

profit_inputs <- function(root = ".") {
  d <- simple_inputs(root)
  from <- function(name) read_input(root, paste0("prototypes/missing_middle/statewide/profit_", name, ".csv"))
  d$fees <- read_input(root, "prototypes/fee_proforma/assumptions.yml")
  d$cost <- read_input(root, "prototypes/missing_middle/profitability/revised/cost_curve.csv")
  d$values <- from("values")
  d$local_fit <- from("chicago_fit")
  d$prices <- bind_rows(d$prices, from("chicago_prices"))
  local <- from("local_cost") |> mutate(county = as.character(county))
  d$areas <- d$places |>
    left_join(d$county_key, by = c("county" = "GEOID")) |>
    mutate(area = if_else(market %in% c("Chicago", "Suburban Cook"), market, NAME),
           area = if_else(area %in% d$prices$county, area, "Pooled")) |>
    summarise(one = sum(one), greenfield = sum(greenfield),
              .by = c(county, market, reporting_region, area)) |>
    left_join(local, by = "county", relationship = "many-to-one") |>
    # Cook assessor medians for 2020–24 builds. Elsewhere use the median
    # of 2022–24 Midwest annual medians for houses built for sale.
    mutate(house_sf = case_when(market == "Chicago" ~ 2506.5,
                                market == "Suburban Cook" ~ 3286, TRUE ~ 2158))
  stopifnot(all(table(d$prices$county) == 20), all(d$areas$area %in% d$prices$county),
            all(d$areas$labor_relative > 0), all(between(d$areas$land, 0, 1)),
            identical(as.integer(d$cost$units), 1:6), all(d$cost$curve > 0))
  d
}

# The share fitting exactly k homes is the difference between nested fit shares.
capacity <- function(fit) {
  stopifnot(all(fit$size == 2:6), all(diff(fit$fit_share) <= 0))
  x <- tibble(cap = 1:6, fits = c(1, fit$fit_share)) |>
    transmute(cap, mass = fits - lead(fits, default = 0))
  stopifnot(all(x$mass >= 0), abs(sum(x$mass) - 1) < 1e-9)
  x
}

profit_case <- function(d, valuation = "geographic", construction = "curve",
                        objective = "dollars", city_lots = FALSE, price_factor = 1,
                        cost_factor = 1, eligibility = d$config$scenario$eligibility_share,
                        uptake = d$config$scenario$suburban_uptake,
                        subdivision = d$config$scenario$subdivision_response,
                        land_factor = 1, budget_check = FALSE, margin_floor = d$fees$for_sale$profit_share_of_price,
                        max_units = 6L, incremental_fee = NULL, larger_factor = if (construction == "implied") 1.05 else 1) {
  stopifnot(length(max_units)==1, max_units %in% 1:6, all(between(c(eligibility, uptake, subdivision), 0, 1)),
            price_factor > 0, cost_factor > 0, land_factor >= 0)
  implied <- construction %in% c("implied", "implied_curve")
  stopifnot(larger_factor > 0, implied || larger_factor == 1)
  if (implied) stopifnot(!budget_check, objective == "legacy")
  fee <- if (implied) 0 else d$fees$fees$total_per_unit
  if (is.null(incremental_fee)) incremental_fee <- if (implied) 0 else fee
  stopifnot(length(incremental_fee) == 1, is.finite(incremental_fee), incremental_fee >= 0)
  soft <- d$fees$for_sale$soft_cost_share_of_price
  hurdle <- d$fees$for_sale$profit_share_of_price
  fit <- bind_rows(mutate(capacity(d$fit), chicago = FALSE),
                   mutate(capacity(if (city_lots) d$local_fit else d$fit), chicago = TRUE))
  # Duplexes use paired/attached housing. Two-apartment value scope is ambiguous.
  choices <- crossing(chicago = c(FALSE, TRUE), size = 1:6) |>
    mutate(sample = if (valuation == "geographic") if_else(chicago, "chicago", "outside_chicago")
                    else if (valuation == "flat") "recent" else valuation,
           product = c("house","attached","three_four","three_four","five_nine","five_nine")[size]) |>
    left_join(d$values, by = c("sample","product"), relationship = "many-to-one") |>
    mutate(ratio = if_else(size == 1, 1, price_factor *
             if (valuation == "flat") d$ratio$combined else price_ratio))
  stopifnot(all(is.finite(choices$ratio)))
  grid <- d$areas |>
    mutate(chicago = market == "Chicago") |>
    inner_join(d$prices, by = c("area" = "county"), relationship = "many-to-many") |>
    inner_join(fit, by = "chicago", relationship = "many-to-many") |>
    inner_join(choices |> select(chicago, size, ratio), by = "chicago", relationship = "many-to-many") |>
    filter(size <= cap, size <= max_units, mass > 0) |>
    mutate(
      sites = (one - greenfield * (1 - subdivision)) * eligibility * mass / 20,
      sales = price * ratio * size,
      site_land = land_factor * land * price,
      budget = price * (1 - soft - hurdle) - site_land - fee,
      # A nonpositive budget leaves the original project in place.
      hard_house = if (implied) pmax(0, budget) else cost_factor * switch(construction,
        curve = d$cost$curve[1] * labor_relative,
        city_cost = d$cost$curve[1],
        flat = 2000 * d$config$scenario$construction_cost_per_incremental_sqft,
        stop("Unknown construction costs")),
      # Diagnostic: cut all hard costs proportionally until the planned
      # house can earn the normal margin. Never increase costs to hit it.
      cost_scale = if (budget_check) pmin(1, pmax(0, budget / hard_house)) else 1,
      # Apply the relative cost factor only to alternative buildings.
      hard = if (implied) hard_house * if_else(size == 1, 1,
        cost_factor * if_else(size >= 3, larger_factor, 1) * size * (if (construction == "implied") 1500/house_sf
                              else d$cost$curve[size]/d$cost$curve[1])) else cost_scale * cost_factor * switch(construction,
        curve = size * d$cost$curve[size] * labor_relative,
        city_cost = size * d$cost$curve[size],
        flat = if_else(size == 1, 2000, 1500 * size) *
               d$config$scenario$construction_cost_per_incremental_sqft),
      capital = hard + (fee + incremental_fee * (size - 1)) + soft * sales + site_land,
      house_capital = fee + price * soft + site_land + hard_house * cost_scale,
      house_profit = price - house_capital,
      profit = sales - capital, roi = profit / capital,
      surplus = profit - hurdle * sales,
      score = switch(objective, dollars = profit, roi = roi, legacy = surplus,
                     stop("Unknown objective")),
      # With a planned house as fallback, alternatives must meet a normal margin.
      # Legacy comparison instead ranks surplus versus the house, as in the pilot.
      allowed = size == 1 | ((!(budget_check | implied) | budget > 0) &
                (objective == "legacy" | profit >= margin_floor * sales)))
  stopifnot(all(is.finite(grid$score)))
  winners <- grid |>
    filter(allowed) |>
    arrange(desc(score), size) |>
    distinct(market, county, point, cap, .keep_all = TRUE) |>
    mutate(switches = if_else(size > 1, sites * uptake, 0))
  expected <- sum(d$areas$one - d$areas$greenfield * (1 - subdivision)) * eligibility
  stopifnot(abs(sum(winners$sites) - expected) < 1e-6, all(winners$size <= winners$cap))
  projects <- winners |>
    filter(size > 1) |>
    summarise(annual_projects_full_pace = sum(switches) / d$config$baseline$years,
              .by = c(market, reporting_region, size)) |>
    rename(project_size = size) |>
    mutate(mechanism = "planned_switch", site_type = "planned", demolition_share = 0,
           builder_switch_start_share = uptake,
           source = paste(valuation, construction, objective))
  params <- parameters_from_config(d$config)
  params$suburban_uptake <- uptake
  sim <- simulate_project_flows(projects, d, params, load_statewide_timing(d))
  flows <- sim$annual_flows
  n <- sum(flows$projects_permit_year)
  summary <- summarize_project_flows(sim, d) |>
    mutate(switched = n, chicago = sum(flows$net_finished_homes_by_2031[flows$market == "Chicago"]),
           six_share = if (n > 0) sum(flows$projects_permit_year[flows$project_size == 6])/n else 0,
           below_cap = if (n > 0) sum(winners$switches[winners$size < winners$cap])/sum(winners$switches) else 0)
  list(projects = projects, summary = summary, winners = winners, simulation = sim, choices = choices)
}
