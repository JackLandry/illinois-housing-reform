# Planned projects only. Each builder considers one regional alternative.
source("prototypes/missing_middle/statewide/inputs.R")
source("prototypes/missing_middle/statewide/timing.R")

simple_inputs <- function(root = ".") {
  d <- load_statewide_inputs(root, planned_only = TRUE)
  path <- "prototypes/missing_middle/statewide"
  d$ratio <- read_input(root, file.path(path, "acs_price_ratio.csv"))
  d$fit <- read_input(root, file.path(path, "lot_fit.csv"))
  d$prices <- read_input(root, file.path(path, "home_price_points.csv"))
  stopifnot(identical(as.integer(d$fit$size), 2:6), all(between(d$fit$fit_share, 0, 1)),
            nrow(d$ratio) == 1, all(table(d$prices$county) == 20),
            all(d$prices$price > 0), "Pooled" %in% d$prices$county)
  d$sites <- d$places |>
    left_join(d$county_key, by = c("county" = "GEOID")) |>
    mutate(county_name = if_else(market == "Suburban Cook", market, NAME),
           price_area = case_when(market == "Chicago" ~ "Chicago",
                                  county_name %in% d$prices$county ~ county_name,
                                  TRUE ~ "Pooled")) |>
    summarise(across(c(one, greenfield, residential, infill), sum),
              .by = c(market, reporting_region, price_area))
  d
}

simple_case <- function(d, eligibility = d$config$scenario$eligibility_share,
                        uptake = d$config$scenario$suburban_uptake,
                        ratio = d$ratio$combined, cost = d$config$scenario$construction_cost_per_incremental_sqft,
                        subdivisions = d$config$scenario$subdivision_response,
                        lot_screen = TRUE, large_share = d$config$scenario$five_six_project_share) {
  stopifnot(all(between(c(eligibility, uptake, subdivisions, large_share), 0, 1)),
            ratio > 0, cost > 0)
  stopifnot(!anyDuplicated(d$local_validation$region),
            all(d$sites$reporting_region %in% d$local_validation$region),
            all(with(d$local_validation, two + three + four == buildings)))
  # Market building shares, with the Chicago five/six split for grouped BPS counts.
  tail_mix <- d$frequency_mix |> filter(units_byright >= 5)
  mix <- d$local_validation |>
    transmute(reporting_region = region, two = two/buildings, three = three/buildings,
              four = four/buildings) |>
    pivot_longer(-reporting_region, names_to = "type", values_to = "share") |>
    transmute(reporting_region, size = match(type, c("two", "three", "four")) + 1L,
              share = share * (1 - large_share)) |>
    bind_rows(crossing(reporting_region = d$local_validation$region,
                       size = tail_mix$units_byright) |>
                mutate(share = large_share * tail_mix$n[match(size, tail_mix$units_byright)] / sum(tail_mix$n)))
  # One price test replaces matched-lot, coverage and intercounty cost transfers.
  viability <- crossing(d$prices, size = 2:6) |>
    mutate(revenue = price * (size * ratio - 1),
           incremental_cost = 50000 * (size - 1) + cost * (1500 * size - 2000)) |>
    summarise(pass = mean(0.782 * revenue > incremental_cost), .by = c(county, size))
  planned <- d$sites |>
    filter(market != "Chicago") |>
    inner_join(mix, by = "reporting_region", relationship = "many-to-many") |>
    left_join(viability, by = c("price_area" = "county", "size")) |>
    left_join(d$fit |> select(size, fit_share), by = "size") |>
    mutate(fit_share = if (lot_screen) fit_share else 1,
           opportunities = (one - greenfield * (1 - subdivisions)) * eligibility * share,
           switches = opportunities * pass * fit_share * uptake)
  # Chicago's observed gain already includes decisions to stay with one home.
  city <- filter(d$sites, market == "Chicago")
  gains <- setNames(d$anchor_sizes$extra, d$anchor_sizes$use)
  city_mix <- d$frequency_mix |> transmute(size = units_byright, share = weight)
  extra <- city$residential * gains[["single-family"]] + city$infill * gains[["vacant"]]
  city_switches <- eligibility * extra / sum((city_mix$size - 1) * city_mix$share)
  city_rows <- city_mix |>
    mutate(market = "Chicago", reporting_region = "Chicago", price_area = "Chicago",
           opportunities = eligibility * (city$residential + city$infill) * share,
           pass = NA_real_, switches = city_switches * share)
  detail <- bind_rows(planned, city_rows) |>
    select(market, reporting_region, price_area, size, share, opportunities, pass, fit_share, switches)
  stopifnot(all(is.finite(detail$switches)), all(detail$switches >= 0),
            all(detail$switches <= detail$opportunities + 1e-7))
  # The same site develops in both cases, so incremental removals are zero.
  projects <- detail |>
    summarise(annual_projects_full_pace = sum(switches) / d$config$baseline$years,
              .by = c(market, reporting_region, size)) |> rename(project_size = size) |>
    mutate(mechanism = "planned_switch", site_type = "planned", demolition_share = 0,
           source = if_else(market == "Chicago", "Chicago active sites", "ACS and county prices"))
  sim <- simulate_project_flows(projects, d, parameters_from_config(d$config), load_statewide_timing(d))
  list(summary = summarize_project_flows(sim, d), detail = detail, simulation = sim)
}
