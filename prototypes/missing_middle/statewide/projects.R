source("prototypes/missing_middle/statewide/prices.R")
project_size_values <- 2:6

get_project_mix <- function(inputs, reporting_region, five_six_share) {
  if (reporting_region == "Chicago") {
    mix <- inputs$frequency_mix |>
      transmute(size = as.integer(.data$units_byright), share = .data$weight) |>
      filter(.data$size %in% project_size_values)
  } else {
    regional <- inputs$local_validation |>
      filter(.data$region == reporting_region)
    if (nrow(regional) != 1) {
      stop("Expected one building-mix row for reporting region: ", reporting_region,
           call. = FALSE)
    }
    counts <- c(regional$two, regional$three, regional$four)
    if (sum(counts) == 0) {
      pooled <- inputs$local_validation |>
        filter(.data$region != "Chicago") |>
        summarise(across(c(two, three, four), sum))
      counts <- c(pooled$two, pooled$three, pooled$four)
    }
    small_shares <- counts / sum(counts) * (1 - five_six_share)
    five_six_split <- inputs$config$scenario$five_six_split
    mix <- tibble(
      size = project_size_values,
      share = c(
        small_shares,
        five_six_share * five_six_split$five,
        five_six_share * five_six_split$six
      )
    )
  }
  mix <- mix |>
    complete(size = project_size_values, fill = list(share = 0)) |>
    arrange(.data$size)
  if (anyNA(mix$share) || any(mix$share < 0) || abs(sum(mix$share) - 1) > 1e-8) {
    stop("Project-size shares must be nonnegative and sum to one for ",
         reporting_region, call. = FALSE)
  }
  mutate(mix, reporting_region = .env$reporting_region)
}

suburban_feasibility <- function(inputs, params) {
  prior <- inputs$suburban_inputs |>
    filter(
      .data$radius == 5000,
      .data$additional_nonfee_cost == 104000,
      .data$discount == 0
    ) |>
    select(county, mapped, available, matched)
  if (nrow(prior) != 4 || anyDuplicated(prior$county)) {
    stop("Expected one 5 km, $104,000, no-discount site-coverage row for each of four counties.",
         call. = FALSE)
  }
  prior$coverage <- switch(
    params$coverage_case,
    matched = prior$matched / prior$mapped,
    average = (prior$matched + prior$available) / (2 * prior$mapped),
    available = prior$available / prior$mapped,
    stop("Unknown suburban coverage case: ", params$coverage_case, call. = FALSE)
  )
  choices <- inputs$choices |>
    filter(
      .data$mode == "Chicago mix",
      .data$form == params$suburban_building_form,
      .data$cost == params$construction_cost_per_incremental_sqft,
      abs(.data$discount - params$compact_price_discount) < 1e-9,
      .data$cap == 6
    )
  if (nrow(choices) != 4 || anyDuplicated(choices$county)) {
    stop(
      "Missing selected Chicago-mix/cap-6 feasibility rows for form ",
      params$suburban_building_form, ", cost ",
      params$construction_cost_per_incremental_sqft,
      ", price discount ", params$compact_price_discount, ".",
      call. = FALSE
    )
  }
  mix <- inputs$frequency_mix |>
    filter(.data$units_byright %in% project_size_values) |>
    arrange(.data$units_byright)
  if (nrow(mix) != length(project_size_values) || abs(sum(mix$weight) - 1) > 1e-8) {
    stop("Original Chicago 2-6 project weights do not sum to one.", call. = FALSE)
  }

  rates <- choices |>
    left_join(prior, by = "county") |>
    pivot_longer(
      cols = all_of(paste0("n", project_size_values)),
      names_to = "size", values_to = "expected_sites"
    ) |>
    mutate(size = as.integer(str_remove(.data$size, "^n"))) |>
    left_join(
      mix |> transmute(size = as.integer(.data$units_byright),
                       original_weight = .data$weight),
      by = "size"
    ) |>
    mutate(rate = .data$expected_sites /
             (.data$original_weight * .data$matched) * .data$coverage) |>
    select(county, coverage, size, rate) |>
    pivot_wider(names_from = size, values_from = rate,
                names_prefix = "size_") |>
    arrange(.data$county)
  rate_values <- rates |> select(starts_with("size_")) |> as.matrix()
  if (any(!is.finite(rate_values)) || any(rate_values < 0) ||
      any(rate_values > 1 + 1e-8)) {
    stop("A suburban size-specific feasibility rate is outside [0, 1].",
         call. = FALSE)
  }
  rates
}

borrowed_suburban_feasibility <- function(inputs, county_rates) {
  source_weights <- inputs$places |>
    filter(.data$county_name %in% c("Kane", "Will")) |>
    summarise(one = sum(.data$one), .by = county_name)
  if (nrow(source_weights) != 2 || any(source_weights$one <= 0)) {
    stop("Cannot calculate the Kane/Will one-unit-weighted feasibility proxy.",
         call. = FALSE)
  }
  county_rates |>
    filter(.data$county %in% c("Kane", "Will")) |>
    pivot_longer(starts_with("size_"), names_to = "size", values_to = "rate") |>
    mutate(size = as.integer(str_remove(.data$size, "size_"))) |>
    left_join(source_weights, by = c("county" = "county_name")) |>
    summarise(
      rate = weighted.mean(.data$rate, .data$one),
      .by = size
    ) |>
    arrange(.data$size)
}

append_project_flows <- function(market, site_type, mechanism, mix,
                                 annual_opportunities, eligible_share,
                                 response_share, source) {
  if (annual_opportunities < -1e-8 || eligible_share < 0 || eligible_share > 1 ||
      response_share < 0 || response_share > 1 + 1e-8) {
    stop("Invalid opportunity, eligibility, or response share in ", market, ".",
         call. = FALSE)
  }
  if (nrow(mix) != length(project_size_values)) {
    stop("Project mix must provide weights for sizes 2 through 6.", call. = FALSE)
  }
  tibble(
    market = market,
    site_type = site_type,
    mechanism = mechanism,
    project_size = project_size_values,
    reporting_region = mix$reporting_region[1],
    annual_eligible_opportunities = annual_opportunities * eligible_share *
      mix$share,
    project_size_share = mix$share,
    response_share = response_share,
    annual_projects_full_pace = annual_opportunities * eligible_share *
      response_share * mix$share,
    source = source
  )
}

build_project_flows <- function(inputs, params) {
  coverage <- build_input_coverage(inputs)
  market_site <- coverage |>
    summarise(
      annual_full_pace = sum(.data$annual_full_pace),
      five_year_opportunities = sum(.data$five_year_opportunities),
      .by = c(market, site_type, reporting_region)
    )
  project_rows <- list()
  add_row <- function(market, site_type, mechanism, mix, annual_opportunities,
                      response_share, source) {
    project_rows[[length(project_rows) + 1L]] <<- append_project_flows(
      market, site_type, mechanism, mix, annual_opportunities,
      params$eligibility_share, response_share, source
    )
  }

  chicago_mix <- get_project_mix(inputs, "Chicago", params$five_six_project_share)
  chicago_size_gain <- inputs$anchor_sizes |>
    filter(.data$use %in% c("single-family", "vacant")) |>
    select(use, extra)
  chicago_expected_gain <- c(
    residential = chicago_size_gain$extra[chicago_size_gain$use == "single-family"],
    infill = chicago_size_gain$extra[chicago_size_gain$use == "vacant"]
  )
  chicago_increment_per_switch <- sum(chicago_mix$share * (chicago_mix$size - 1))
  if (length(chicago_expected_gain) != 2 ||
      any(!is.finite(chicago_expected_gain)) ||
      chicago_increment_per_switch <= 0) {
    stop("Chicago size-response inputs are missing or invalid.", call. = FALSE)
  }
  chicago_switch_share <- chicago_expected_gain * params$chicago_size_transfer /
    chicago_increment_per_switch
  if (any(chicago_switch_share < 0 | chicago_switch_share > 1 + 1e-8)) {
    stop("Implied Chicago project-switch probability is outside [0, 1]; do not truncate.",
         call. = FALSE)
  }
  for (site in names(chicago_expected_gain)) {
    available <- market_site |>
      filter(.data$market == "Chicago", .data$site_type == site)
    if (nrow(available) != 1) {
      stop("Missing Chicago opportunity row for site type ", site, ".", call. = FALSE)
    }
    add_row(
      "Chicago", site, "planned_switch", chicago_mix,
      available$annual_full_pace,
      unname(chicago_switch_share[[site]]),
      paste0("Chicago fixed-site gain: ", if (site == "residential") "detached" else "vacant")
    )
  }

  stopifnot(params$subdivision_response >= 0, params$subdivision_response <= 1,
            params$suburban_uptake >= 0, params$suburban_uptake <= 1)
  grid <- map_dfr(c(79, 104, 154), function(cost) {
    params$construction_cost_per_incremental_sqft <- cost
    suburban_feasibility(inputs, params) |> mutate(cost = cost)
  })
  rates <- filter(grid, cost == params$construction_cost_per_incremental_sqft)
  county_rates_by_size <- county_feasibility(inputs, params, grid)
  switching_mix <- list()
  borrowed_rates <- borrowed_suburban_feasibility(inputs, rates)
  market_counties <- list(
    "Suburban Cook" = "Suburban Cook",
    DuPage = "DuPage",
    Kane = "Kane",
    Will = "Will",
    Lake = "Kane and Will",
    McHenry = "Kane and Will",
    Kendall = "Kane and Will"
  )
  sizes <- paste0("size_", project_size_values)
  for (market in names(market_counties)) {
    source_county <- market_counties[[market]]
    effective <- if (source_county == "Kane and Will") {
      borrowed_rates$rate[match(project_size_values, borrowed_rates$size)]
    } else {
      county_rates <- rates |> filter(.data$county == source_county)
      if (nrow(county_rates) != 1) {
        stop("No size-specific feasibility row for suburban market ", market, ".",
             call. = FALSE)
      }
      as.numeric(county_rates[1, sizes])
    }
    if (length(effective) != length(project_size_values) ||
        anyNA(effective) || any(effective < 0 | effective > 1 + 1e-8)) {
      stop("Invalid effective feasibility fractions for suburban market ", market, ".",
           call. = FALSE)
    }
    market_mix <- get_project_mix(inputs, unique(market_site$reporting_region[
      market_site$market == market
    ]), params$five_six_project_share)
    # Condition on a feasible switch without applying uptake twice.
    conditional <- market_mix$share * effective
    switching_mix[[market]] <- if (sum(conditional) > 0) conditional / sum(conditional) else
      as.numeric(project_size_values == 2)
    for (site in c("residential", "greenfield", "infill", "other")) {
      available <- market_site |>
        filter(.data$market == .env$market, .data$site_type == .env$site)
      if (nrow(available) != 1) {
        stop("Missing site-type opportunities for ", market, "/", site, ".",
             call. = FALSE)
      }
      for (i in seq_along(project_size_values)) {
        mix_i <- market_mix |>
          filter(.data$size == project_size_values[i])
        project_rows[[length(project_rows) + 1L]] <- tibble(
          market = market,
          site_type = site,
          mechanism = "planned_switch",
          project_size = project_size_values[i],
          reporting_region = available$reporting_region,
          annual_eligible_opportunities = available$annual_full_pace *
            params$eligibility_share * mix_i$share,
          project_size_share = mix_i$share,
          response_share = effective[i] * params$suburban_uptake,
          annual_projects_full_pace = available$annual_full_pace *
            params$eligibility_share * mix_i$share * effective[i] *
            params$suburban_uptake,
          source = paste0(
            "Matched suburban economics; ",
            if (source_county == "Kane and Will") "Kane/Will weighted proxy" else source_county
          )
        )
      }
    }
  }

  rest_mix <- map_dfr(c("Madison and St Clair", "Rest of Illinois"),
    function(region) get_project_mix(inputs, region, params$five_six_project_share))
  project_rows[[length(project_rows) + 1L]] <- county_rates_by_size |>
    pivot_longer(c(residential, greenfield, infill, other), names_to = "site_type",
                 values_to = "exposure") |>
    summarise(
      annual_eligible_opportunities = sum(exposure * weight) * params$eligibility_share /
        inputs$config$baseline$years,
      response_share = if (sum(exposure) > 0)
        weighted.mean(switch_if_considered, exposure * weight) else 0,
      .by = c(market, reporting_region, site_type, size)
    ) |>
    left_join(rest_mix, by = c("reporting_region", "size")) |>
    transmute(market, site_type, mechanism = "planned_switch", project_size = size,
              reporting_region, annual_eligible_opportunities = annual_eligible_opportunities * share,
              project_size_share = share, response_share,
              annual_projects_full_pace = annual_eligible_opportunities * response_share,
              source = paste("Rest of Illinois", params$rest_method))

  city_activity <- inputs$frequency_estimates |>
    filter(.data$pathway == "units_byright", .data$use %in% c("single-family", "vacant")) |>
    mutate(site_type = recode(.data$use, "single-family" = "residential", "vacant" = "infill"),
           activity_increase = .data$ratio - 1)
  if (nrow(city_activity) != 2 || any(city_activity$activity_increase < 0)) {
    stop("Expected positive Chicago residential and vacant activity comparisons.",
         call. = FALSE)
  }
  if (params$new_project_size == "two homes") {
    chicago_mix$share <- as.numeric(chicago_mix$size == 2)
  }
  for (i in seq_len(nrow(city_activity))) {
    site <- city_activity$site_type[i]
    available <- market_site |>
      filter(.data$market == "Chicago", .data$site_type == site)
    add_row(
      "Chicago", site, "additional_project", chicago_mix,
      available$annual_full_pace,
      city_activity$activity_increase[i] * params$chicago_activity_transfer,
      paste0("Chicago activity association; ", city_activity$use[i])
    )
  }

  suburban_activity <- inputs$local_scenarios |>
    filter(
      .data$percentile == params$similarity_percentile,
      .data$region %in% c(
        "Suburban Cook", "DuPage", "Kane and Will", "Lake McHenry Kendall"
      )
    ) |>
    select(region, screen, one, new_replacement_sites, new_infill_sites)
  activity_invariance <- suburban_activity |>
    summarise(
      replacements = n_distinct(round(.data$new_replacement_sites, 6)),
      infill = n_distinct(round(.data$new_infill_sites, 6)),
      .by = region
    )
  if (nrow(activity_invariance) != 4 ||
      any(activity_invariance$replacements != 1) ||
      any(activity_invariance$infill != 1)) {
    stop("Selected cutoff suburban activity counts vary across screens or selected rows.",
         call. = FALSE)
  }
  suburban_activity <- suburban_activity |>
    distinct(region, .keep_all = TRUE)
  legacy_anchor <- inputs$anchor_summary |>
    filter(.data$scenario == "All sites", .data$region == "Illinois")
  if (nrow(legacy_anchor) != 1 || legacy_anchor$net <= 0) {
    stop("Missing the All sites Illinois timing reference needed to unphase activity counts.",
         call. = FALSE)
  }
  old_permit_factor <- legacy_anchor$permits / legacy_anchor$net
  group_markets <- list(
    "Suburban Cook" = "Suburban Cook",
    DuPage = "DuPage",
    "Kane and Will" = c("Kane", "Will"),
    "Lake McHenry Kendall" = c("Lake", "McHenry", "Kendall")
  )
  for (group in names(group_markets)) {
    selected <- suburban_activity |> filter(.data$region == group)
    if (nrow(selected) != 1) {
      stop("Missing one selected cutoff activity row for ", group, ".", call. = FALSE)
    }
    target_markets <- group_markets[[group]]
    for (site in c("residential", "infill")) {
      source_count <- if (site == "residential") {
        selected$new_replacement_sites
      } else {
        selected$new_infill_sites
      }
      exposed <- market_site |>
        filter(.data$market %in% target_markets, .data$site_type == site)
      exposed_total <- sum(exposed$five_year_opportunities)
      if (exposed_total <= 0) {
        stop("No ", site, " exposure for suburban activity group ", group, ".",
             call. = FALSE)
      }
      group_one <- inputs$places |>
        filter(.data$market %in% target_markets) |>
        summarise(one = sum(.data$one)) |>
        pull(one)
      source_scale <- group_one / selected$one
      full_pace_projects_annual <- source_count * source_scale /
        old_permit_factor / inputs$config$baseline$years *
        params$eligibility_share * params$suburban_activity_transfer
      for (market in target_markets) {
        market_exposure <- exposed |>
          filter(.data$market == .env$market)
        if (nrow(market_exposure) != 1) {
          stop("Missing allocation exposure for suburban activity ", market, "/", site, ".",
               call. = FALSE)
        }
        allocation <- market_exposure$five_year_opportunities / exposed_total
        reporting_region <- market_exposure$reporting_region
        market_mix <- get_project_mix(
          inputs, reporting_region, params$five_six_project_share
        )
        if (params$new_project_size == "two homes") {
          market_mix$share <- as.numeric(market_mix$size == 2)
        } else if (params$new_project_size == "switching mix") {
          market_mix$share <- switching_mix[[market]]
        } else if (params$new_project_size != "regional mix") {
          stop("Unknown new-project size setting: ", params$new_project_size,
               call. = FALSE)
        }
        market_mix$reporting_region <- reporting_region
        project_rows[[length(project_rows) + 1L]] <- tibble(
          market = market,
          site_type = site,
          mechanism = "additional_project",
          project_size = project_size_values,
          reporting_region = reporting_region,
          annual_eligible_opportunities = market_exposure$annual_full_pace *
            params$eligibility_share * market_mix$share,
          project_size_share = market_mix$share,
          response_share = NA_real_,
          annual_projects_full_pace = full_pace_projects_annual *
            allocation * market_mix$share,
          source = paste0("Similarity percentile ", params$similarity_percentile, ", ", group)
        )
      }
    }
  }

  projects <- bind_rows(project_rows) |>
    mutate(
      subdivision_factor = if_else(site_type == "greenfield" & mechanism == "planned_switch",
                                   params$subdivision_response, 1),
      response_share = response_share * subdivision_factor,
      annual_projects_full_pace = annual_projects_full_pace * subdivision_factor,
      demolition_share = if_else(
        .data$mechanism == "additional_project" & .data$site_type == "residential",
        params$additional_project_demolition_share,
        0
      )
    ) |>
    filter(.data$annual_projects_full_pace > 1e-12) |>
    arrange(.data$market, .data$site_type, .data$mechanism, .data$project_size)
  if (any(projects$project_size > 6) || any(projects$project_size < 2)) {
    stop("Every modeled project must have between two and six homes.", call. = FALSE)
  }
  if (any(!is.finite(projects$annual_projects_full_pace)) ||
      any(projects$annual_projects_full_pace < 0)) {
    stop("Project counts must be finite and nonnegative.", call. = FALSE)
  }
  suburban_planned <- projects |>
    filter(.data$mechanism == "planned_switch", .data$market %in% names(market_counties)) |>
    summarise(
      projects = sum(.data$annual_projects_full_pace),
      eligible = sum(.data$annual_eligible_opportunities),
      .by = c(market, site_type)
    )
  if (any(suburban_planned$projects > suburban_planned$eligible + 1e-8)) {
    stop("Suburban planned switches exceed eligible site opportunities.",
         call. = FALSE)
  }
  attr(projects, "county_rates") <- county_rates_by_size
  projects
}

legacy_reproduction_check <- function(inputs, params) {
  legacy_anchor <- inputs$anchor_summary |>
    filter(.data$scenario == "All sites", .data$region == "Illinois")
  old_permit_factor <- legacy_anchor$permits / legacy_anchor$net
  old_finish_factor <- legacy_anchor$finished / legacy_anchor$net
  suburban_markets <- c(
    "Suburban Cook", "DuPage", "Kane", "Will", "Lake", "McHenry", "Kendall"
  )
  purrr::map_dfr(c("matched", "average", "available"), \(coverage_case) {
    reproduction_params <- params
    reproduction_params$eligibility_share <- 1
    reproduction_params$coverage_case <- coverage_case
    reproduction_params$chicago_size_transfer <- 0
    reproduction_params$chicago_activity_transfer <- 0
    reproduction_params$suburban_activity_transfer <- 0
    reproduction_params$rest_method <- "no_response"
    reproduction_params$subdivision_response <- 1
    reproduction_params$suburban_uptake <- 0.5
    reproduction_params$five_six_project_share <- 39 / 297
    reproduction_params$construction_cost_per_incremental_sqft <- 104
    reproduction_params$compact_price_discount <- 0
    reproduction_params$suburban_building_form <- "separate lots"
    projects <- build_project_flows(inputs, reproduction_params) |>
      filter(
        .data$market %in% suburban_markets,
        .data$mechanism == "planned_switch"
      )
    unphased_five_year_gain <- sum(
      projects$annual_projects_full_pace *
        (projects$project_size - 1) *
        inputs$config$baseline$years
    )
    unphased_five_year_gain <- unphased_five_year_gain *
      sum(inputs$places$one_unscaled) / sum(inputs$places$one)
    tibble(
      coverage_case = coverage_case,
      historic_unscaled_one_unit_permits = 32337,
      eligibility_share = 1,
      suburban_uptake = 0.5,
      five_six_share = 39 / 297,
      old_permit_factor = old_permit_factor,
      old_finish_factor = old_finish_factor,
      planned_net_permits = unphased_five_year_gain * old_permit_factor,
      planned_finished = unphased_five_year_gain * old_finish_factor
    )
  })
}
