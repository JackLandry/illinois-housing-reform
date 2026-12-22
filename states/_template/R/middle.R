# Missing Middle / Gentle Density, portable first-pass version of
# prototypes/missing_middle/statewide/ (profit.R, activity.R, policy.R, timing.R).
# Originals in prototypes/ are never modified.
#
# Labels:
#   STATE-INPUT:            county 1-unit BPS permits, county FHFA land shares, county ACS new-home medians.
#   STATE-ASSUMPTION:       eligibility, builder uptake, cost premium for 3-6 units, site-type shares.
#   BORROWED-FROM-ILLINOIS: product value ratios, soft-cost/profit shares, lot-fit curve, Chicago activity
#                           anchor/reference, upzoning ramp, build-time ever-completed shares.

middle_borrowed <- function(root = ".") {
  fees_cfg <- yaml::read_yaml(file.path(root, "prototypes/fee_proforma/assumptions.yml"))
  tod_cfg <- yaml::read_yaml(file.path(root, "prototypes/tod_il/assumptions.yml"))
  values <- readr::read_csv(file.path(root, "prototypes/missing_middle/statewide/profit_values.csv"),
                            show_col_types = FALSE)
  lot_fit <- readr::read_csv(file.path(root, "prototypes/missing_middle/statewide/lot_fit.csv"),
                             show_col_types = FALSE)
  height_fit <- readr::read_csv(file.path(root, "prototypes/missing_middle/statewide/height_fit.csv"),
                                show_col_types = FALSE)
  freq <- readr::read_csv(file.path(root, "prototypes/missing_middle/frequency_estimates.csv"),
                          show_col_types = FALSE) |>
    dplyr::filter(.data$pathway == "units_byright", .data$use %in% c("single-family", "vacant")) |>
    dplyr::transmute(site_type = dplyr::if_else(.data$use == "vacant", "infill", "residential"),
                     ratio = .data$ratio)
  il_places <- readr::read_csv(file.path(root, "prototypes/missing_middle/illinois/places.csv"),
                               col_types = readr::cols(place_key = readr::col_character(),
                                                       county = readr::col_character(),
                                                       .default = readr::col_guess()),
                               show_col_types = FALSE) |>
    dplyr::filter(.data$place_key != "14000")
  site_shares <- il_places |>
    dplyr::summarise(one = sum(.data$one),
                     residential = sum(.data$residential) / one,
                     infill = sum(.data$infill) / one,
                     greenfield = sum(.data$greenfield) / one,
                     other = sum(.data$other) / one)
  completion <- readr::read_csv(file.path(root, "prototypes/completion_timing/output/completion_rates.csv"),
                                show_col_types = FALSE) |>
    dplyr::filter(.data$type %in% c("one", "small", "multi")) |>
    dplyr::select(type, months, ever_completed)

  list(
    soft_share = fees_cfg$for_sale$soft_cost_share_of_price,
    hurdle_share = fees_cfg$for_sale$profit_share_of_price,
    values = values,
    lot_fit = lot_fit,
    height_fit = height_fit,
    freq = freq,
    # Illinois non-Chicago site shares (BORROWED-FROM-ILLINOIS proxy for states without parcel histories)
    il_site_shares = c(residential = site_shares$residential, infill = site_shares$infill),
    # Fixed Chicago six-home reference under zero fee and 2,000 sq ft detached house
    # (prototypes/missing_middle/statewide/policy.R::activity_reference).
    chicago_reference = 0.290907488217,
    chicago_activity_transfer = 0.50,
    # Shared Midwest house floor area proxy (Census SOC 2022-24 Midwest median for homes built for sale)
    house_sf_midwest = 2158,
    alt_unit_sf = 1500,
    # Upzoning ramp and builder-switch schedule (prototypes/tod_il/assumptions.yml & statewide/assumptions.yml)
    ramp = unlist(tod_cfg$extrapolation$ramp_cases$upzonings, use.names = FALSE),
    ramp_immediate = unlist(tod_cfg$extrapolation$ramp_cases$immediate, use.names = FALSE),
    builder_switch_multipliers = c(1.0, 1.2, 1.4, 1.6, 1.8),
    completion = completion
  )
}

# County FHFA residential land share (Cross-Section Counties, 2012-22 pooled, base 2015).
# Cached as RDS under data/cache/states/<abbr>/ to avoid re-reading the 17 MB Excel workbook.
read_fhfa_land_shares <- function(fips, cache, root = ".") {
  f <- file.path(cache, "fhfa_land_shares_county.rds")
  if (file.exists(f)) return(readRDS(f))
  xlsx <- file.path(root, "data/raw/fhfa_land/land-prices_2024_20_june.xlsx")
  if (!file.exists(xlsx)) stop("Missing FHFA land prices workbook: ", xlsx, call. = FALSE)
  raw <- readxl::read_excel(xlsx, sheet = "Cross-Section Counties ", skip = 1)
  out <- raw |>
    dplyr::transmute(
      county = sprintf("%05d", as.integer(.data$FIPS)),
      land_share = suppressWarnings(as.numeric(.data$`Land Share of Property Value`))
    ) |>
    dplyr::filter(stringr::str_starts(.data$county, fips),
                  is.finite(.data$land_share),
                  dplyr::between(.data$land_share, 0, 1))
  saveRDS(out, f)
  out
}

# County-level inputs: BPS 1-unit permits, FHFA land shares, ACS new-home medians (context only).
middle_county_inputs <- function(cfg) {
  bps <- read_bps_county(cfg$state_fips, cfg$bps_years, cfg$root) |>
    dplyr::summarise(
      one_unit_5yr = sum(.data$single) * 5 / length(cfg$bps_years),
      multi_5yr = sum(.data$multi) * 5 / length(cfg$bps_years),
      name = dplyr::first(.data$name),
      .by = county
    ) |>
    dplyr::filter(.data$one_unit_5yr > 0)

  fhfa <- read_fhfa_land_shares(cfg$state_fips, cfg$cache, cfg$root)
  state_med_land <- stats::median(fhfa$land_share, na.rm = TRUE)

  # ACS county median new-home value (context / diagnostics; cancels out of implied-cost relative surplus)
  ct <- read_acs5_counties(cfg$state_fips, cfg$cache, cfg$root)
  state_home <- read_acs5("b25107", cfg$state_fips, "0400000US", cfg$cache, cfg$root)
  state_prem <- state_home$B25107_E002 / state_home$B25107_E001
  fb_val <- stats::weighted.mean(ct$median_value, ct$sf_stock, na.rm = TRUE)

  bps |>
    dplyr::left_join(fhfa, by = "county") |>
    dplyr::left_join(ct |> dplyr::select(county, median_value, new_home_median), by = "county") |>
    dplyr::mutate(
      land_source = dplyr::if_else(!is.na(.data$land_share), "FHFA county", "FHFA state median"),
      land = dplyr::coalesce(.data$land_share, state_med_land),
      median_value_filled = dplyr::coalesce(.data$median_value, fb_val),
      price_proxy = dplyr::if_else(is.finite(.data$new_home_median) & .data$new_home_median > 0,
                                   .data$new_home_median,
                                   .data$median_value_filled * state_prem),
      price_source = dplyr::if_else(is.finite(.data$new_home_median) & .data$new_home_median > 0,
                                    "ACS county new-build", "ACS state-ratio fallback")
    ) |>
    dplyr::select(county, name, one_unit_5yr, multi_5yr, land, land_source, price_proxy, price_source) |>
    dplyr::arrange(.data$county)
}

# Nested lot-fit shares -> exact capacity mass for max k in 1:6 homes.
middle_capacity <- function(fit_shares) {
  stopifnot(length(fit_shares) == 5, all(is.finite(fit_shares)),
            all(fit_shares >= 0 & fit_shares <= 1),
            all(diff(fit_shares) <= 1e-12))
  x <- tibble::tibble(cap = 1:6, fits = c(1, fit_shares)) |>
    dplyr::transmute(cap, mass = pmax(0, .data$fits - dplyr::lead(.data$fits, default = 0)))
  stopifnot(abs(sum(x$mass) - 1) < 1e-9)
  x
}

middle_completion_type <- function(project_size, timing_case) {
  switch(
    timing_case,
    standard_multi = "multi",
    small_building = if (project_size <= 4) "small" else "multi",
    duplex_townhouse = if (project_size == 2) "one" else "multi",
    stop("Unknown timing case: ", timing_case, call. = FALSE)
  )
}

middle_completion_matrix <- function(schedule, building_type, completion, step = 0.01) {
  row <- completion |> dplyr::filter(.data$type == building_type)
  stopifnot(nrow(row) == 1)
  purrr::map_dfr(seq_along(schedule), \(permit_year) {
    one_cohort <- rep(0, length(schedule))
    one_cohort[permit_year] <- schedule[permit_year]
    ramp_by_year(one_cohort, months = row$months, ever = row$ever_completed, step = step) |>
      dplyr::transmute(permit_year = permit_year, completion_year = .data$year,
                       finished_per_full_pace = .data$finished)
  })
}

# Run one Missing Middle scenario (implied construction budget, zero separate fee).
# Matches prototypes/missing_middle/statewide/profit.R + activity.R + timing.R.
run_middle_case <- function(areas, b,
                            max_units = 6L,
                            eligibility = 0.75,
                            uptake = 0.50,
                            larger_factor = 1.05,
                            house_sf = b$house_sf_midwest,
                            alt_unit_sf = b$alt_unit_sf,
                            valuation = "outside_chicago",
                            lots = "standard",
                            land_factor = 1.0,
                            cost_factor = 1.0,
                            price_factor = 1.0,
                            include_additional = TRUE,
                            activity_transfer = b$chicago_activity_transfer,
                            demolition_share = 1.0,
                            ramp = b$ramp,
                            timing_case = "standard_multi",
                            baseline_net_finished = NA_real_) {
  stopifnot(length(max_units) == 1, max_units %in% 1:6,
            dplyr::between(eligibility, 0, 1), dplyr::between(uptake, 0, 1),
            larger_factor > 0, house_sf > 0, alt_unit_sf > 0,
            land_factor >= 0, cost_factor > 0, price_factor > 0,
            dplyr::between(activity_transfer, 0, 1),
            dplyr::between(demolition_share, 0, 1),
            length(ramp) == 5, all(ramp >= 0 & ramp <= 1))

  fit_shares <- switch(
    lots,
    standard = b$lot_fit$fit_share,
    height = b$height_fit$suburban,
    none = rep(1, 5),
    stop("Unknown lot screen: ", lots, call. = FALSE)
  )
  cap_dist <- middle_capacity(fit_shares)

  # Product relative price ratios (outside_chicago default; all_ages or recent sensitivities)
  choices <- tibble::tibble(
    size = 1:6,
    product = c("house", "attached", "three_four", "three_four", "five_nine", "five_nine")
  ) |>
    dplyr::left_join(b$values |> dplyr::filter(.data$sample == valuation) |> dplyr::select(product, price_ratio),
                     by = "product") |>
    dplyr::mutate(ratio = dplyr::if_else(.data$size == 1, 1, price_factor * .data$price_ratio))
  stopifnot(all(is.finite(choices$ratio)))

  # Evaluate every county x lot capacity x feasible building size (price factors out linearly)
  grid <- areas |>
    tidyr::crossing(cap_dist) |>
    tidyr::crossing(choices |> dplyr::select(size, ratio)) |>
    dplyr::filter(.data$size <= .data$cap, .data$size <= max_units, .data$mass > 0) |>
    dplyr::mutate(
      sites = .data$one_unit_5yr * eligibility * .data$mass,
      site_land_rel = land_factor * .data$land,
      budget_rel = (1 - b$soft_share - b$hurdle_share) - .data$site_land_rel,
      hard_house_rel = pmax(0, .data$budget_rel),
      hard_rel = .data$hard_house_rel * dplyr::if_else(
        .data$size == 1, 1,
        cost_factor * dplyr::if_else(.data$size >= 3, larger_factor, 1) * .data$size * (alt_unit_sf / house_sf)
      ),
      sales_rel = .data$ratio * .data$size,
      capital_rel = .data$hard_rel + b$soft_share * .data$sales_rel + .data$site_land_rel,
      profit_rel = .data$sales_rel - .data$capital_rel,
      surplus_rel = .data$profit_rel - b$hurdle_share * .data$sales_rel,
      allowed = .data$size == 1 | .data$budget_rel > 0
    )

  winners <- grid |>
    dplyr::filter(.data$allowed) |>
    dplyr::arrange(dplyr::desc(.data$surplus_rel), .data$size) |>
    dplyr::distinct(.data$county, .data$cap, .keep_all = TRUE) |>
    dplyr::mutate(switches = dplyr::if_else(.data$size > 1, .data$sites * uptake, 0))

  expected_sites <- sum(areas$one_unit_5yr) * eligibility
  stopifnot(abs(sum(winners$sites) - expected_sites) < 1e-6)

  # Channel 1: planned switches on eligible 1-unit permit sites
  planned_projects <- winners |>
    dplyr::filter(.data$size > 1, .data$switches > 0) |>
    dplyr::summarise(annual_projects_full_pace = sum(.data$switches) / 5,
                     .by = c(county, name, size)) |>
    dplyr::rename(project_size = size) |>
    dplyr::mutate(mechanism = "planned_switch", site_type = "planned",
                  demolition_share = 0, builder_switch_start_share = uptake)

  # Channels 2 & 3: additional redevelopment & vacant infill sites (using IL non-Chicago site shares)
  extra_projects <- planned_projects[0, ]
  if (include_additional && eligibility > 0 && max_units > 1 && activity_transfer > 0) {
    local_score <- winners |>
      dplyr::filter(.data$sites > 0) |>
      dplyr::summarise(score = stats::weighted.mean(dplyr::if_else(.data$size > 1, pmax(.data$surplus_rel, 0), 0), .data$sites),
                       .by = c(county, name))
    mix <- winners |>
      dplyr::filter(.data$size > 1, .data$surplus_rel > 0, .data$sites > 0) |>
      dplyr::summarise(w = sum(.data$sites), .by = c(county, size)) |>
      dplyr::mutate(share = .data$w / sum(.data$w), .by = county) |>
      dplyr::select(county, size, share)

    rates <- areas |>
      dplyr::select(county, name, one_unit_5yr) |>
      tidyr::crossing(tibble::tibble(site_type = c("residential", "infill"))) |>
      dplyr::mutate(exposure = .data$one_unit_5yr * unname(b$il_site_shares[.data$site_type])) |>
      dplyr::left_join(local_score, by = c("county", "name")) |>
      dplyr::left_join(b$freq, by = "site_type") |>
      dplyr::mutate(
        response = (.data$ratio - 1) * activity_transfer,
        scale = .data$score / b$chicago_reference,
        rate = .data$response * .data$scale,
        count = .data$exposure * eligibility * .data$rate / 5
      )

    extra_projects <- rates |>
      dplyr::filter(.data$count > 0) |>
      dplyr::inner_join(mix, by = "county", relationship = "many-to-many") |>
      dplyr::mutate(
        annual_projects_full_pace = .data$count * .data$share,
        project_size = .data$size,
        mechanism = "additional_project",
        demolition_share = dplyr::if_else(.data$site_type == "residential", demolition_share, 0),
        builder_switch_start_share = NA_real_
      ) |>
      dplyr::select(county, name, project_size, annual_projects_full_pace, mechanism, site_type,
                    demolition_share, builder_switch_start_share)
  }

  projects <- dplyr::bind_rows(planned_projects, extra_projects)
  if (nrow(projects) == 0) {
    empty_summary <- tibble::tibble(
      gross_permits_added = 0, baseline_permits_displaced = 0, incremental_removals = 0,
      net_permit_change = 0, new_completions = 0, forgone_completions = 0,
      net_finished_change = 0, baseline_net_finished = baseline_net_finished,
      net_finished_change_pct = if (is.finite(baseline_net_finished)) 0 else NA_real_,
      planned_finished = 0, redevelopment_finished = 0, infill_finished = 0,
      excluded_site_share = stats::weighted.mean(winners$budget_rel <= 0, winners$sites)
    )
    return(list(summary = empty_summary, winners = winners,
                channels = tibble::tibble(), by_size = tibble::tibble(),
                by_county = tibble::tibble(), annual = tibble::tibble(), flows = tibble::tibble()))
  }

  # Simulate 5-year permit cohorts and completion flows
  one_mat <- middle_completion_matrix(ramp, "one", b$completion)
  types <- unique(purrr::map_chr(unique(projects$project_size), \(s) middle_completion_type(s, timing_case)))
  comp_mats <- purrr::map_dfr(types, \(tp) middle_completion_matrix(ramp, tp, b$completion) |> dplyr::mutate(project_type = tp))

  py <- projects |>
    dplyr::mutate(project_id = dplyr::row_number(),
                  project_type = purrr::map_chr(.data$project_size, \(s) middle_completion_type(s, timing_case))) |>
    tidyr::crossing(permit_year = 1:5) |>
    dplyr::mutate(
      ramp_share = ramp[.data$permit_year],
      bs_share = dplyr::if_else(is.na(.data$builder_switch_start_share), NA_real_,
                                pmin(1, .data$builder_switch_start_share * b$builder_switch_multipliers[.data$permit_year])),
      bs_scale = dplyr::if_else(is.na(.data$builder_switch_start_share), 1,
                                .data$bs_share / pmax(.data$builder_switch_start_share, .Machine$double.eps)),
      projects_permit_year = .data$annual_projects_full_pace * .data$ramp_share * .data$bs_scale
    )

  comp_detail <- py |>
    dplyr::left_join(comp_mats, by = c("project_type", "permit_year"), relationship = "many-to-many") |>
    dplyr::left_join(one_mat |> dplyr::select(permit_year, completion_year, one_fin = finished_per_full_pace),
                     by = c("permit_year", "completion_year")) |>
    dplyr::mutate(
      new_completed = .data$annual_projects_full_pace * .data$bs_scale * .data$project_size * .data$finished_per_full_pace,
      forgone = dplyr::if_else(.data$mechanism == "planned_switch",
                               .data$annual_projects_full_pace * .data$bs_scale * .data$one_fin, 0)
    )

  comp_tot <- comp_detail |>
    dplyr::summarise(new_completions = sum(.data$new_completed),
                     forgone_completions = sum(.data$forgone),
                     .by = c(project_id, permit_year))

  flows <- py |>
    dplyr::left_join(comp_tot, by = c("project_id", "permit_year")) |>
    dplyr::mutate(
      channel = dplyr::case_when(
        .data$mechanism == "planned_switch" ~ "Planned switches",
        .data$site_type == "residential" ~ "Additional redevelopment",
        .data$site_type == "infill" ~ "Additional vacant lots"
      ),
      gross_permits_added = .data$projects_permit_year * .data$project_size,
      baseline_permits_displaced = dplyr::if_else(.data$mechanism == "planned_switch", .data$projects_permit_year, 0),
      incremental_removals = .data$projects_permit_year * .data$demolition_share,
      net_permit_change = .data$gross_permits_added - .data$baseline_permits_displaced - .data$incremental_removals,
      net_finished_change = .data$new_completions - .data$forgone_completions - .data$incremental_removals
    )

  annual_comp <- comp_detail |>
    dplyr::summarise(new_completed = sum(.data$new_completed),
                     forgone_completions = sum(.data$forgone),
                     .by = completion_year) |>
    dplyr::full_join(
      flows |> dplyr::summarise(demolitions = sum(.data$incremental_removals),
                                net_permits = sum(.data$net_permit_change),
                                .by = permit_year) |> dplyr::rename(completion_year = permit_year),
      by = "completion_year"
    ) |>
    dplyr::mutate(
      dplyr::across(c(new_completed, forgone_completions, demolitions, net_permits), \(x) dplyr::coalesce(x, 0)),
      net_finished = .data$new_completed - .data$forgone_completions - .data$demolitions
    ) |>
    dplyr::arrange(.data$completion_year)

  agg <- function(keys) {
    flows |> dplyr::summarise(
      projects = sum(.data$projects_permit_year),
      gross_permits_added = sum(.data$gross_permits_added),
      baseline_permits_displaced = sum(.data$baseline_permits_displaced),
      incremental_removals = sum(.data$incremental_removals),
      net_permit_change = sum(.data$net_permit_change),
      new_completions = sum(.data$new_completions),
      forgone_completions = sum(.data$forgone_completions),
      net_finished_change = sum(.data$net_finished_change),
      .by = dplyr::all_of(keys)
    )
  }

  ch <- agg("channel")
  get_ch <- function(label) { v <- ch$net_finished_change[ch$channel == label]; if (length(v) == 1) v else 0 }

  summary <- tibble::tibble(
    gross_permits_added = sum(flows$gross_permits_added),
    baseline_permits_displaced = sum(flows$baseline_permits_displaced),
    incremental_removals = sum(flows$incremental_removals),
    net_permit_change = sum(flows$net_permit_change),
    new_completions = sum(flows$new_completions),
    forgone_completions = sum(flows$forgone_completions),
    net_finished_change = sum(flows$net_finished_change),
    baseline_net_finished = baseline_net_finished,
    net_finished_change_pct = if (is.finite(baseline_net_finished) && baseline_net_finished > 0)
      100 * sum(flows$net_finished_change) / baseline_net_finished else NA_real_,
    planned_finished = get_ch("Planned switches"),
    redevelopment_finished = get_ch("Additional redevelopment"),
    infill_finished = get_ch("Additional vacant lots"),
    excluded_site_share = stats::weighted.mean(winners$budget_rel <= 0, winners$sites)
  )

  # Accounting invariants
  stopifnot(
    abs(summary$net_permit_change - (summary$gross_permits_added - summary$baseline_permits_displaced - summary$incremental_removals)) < 1e-6,
    abs(summary$net_finished_change - (summary$new_completions - summary$forgone_completions - summary$incremental_removals)) < 1e-6,
    abs(sum(annual_comp$net_finished) - summary$net_finished_change) < 1e-6
  )

  list(summary = summary, winners = winners, channels = ch,
       by_size = agg("project_size") |> dplyr::arrange(.data$project_size),
       by_county = agg(c("county", "name")) |> dplyr::arrange(dplyr::desc(.data$net_finished_change)),
       annual = annual_comp, flows = flows)
}

run_middle <- function(cfg, baseline_net_finished = NA_real_) {
  b <- middle_borrowed(cfg$root)
  areas <- middle_county_inputs(cfg)
  if (!is.finite(baseline_net_finished)) {
    bf <- file.path(cfg$out, "baseline.csv")
    if (file.exists(bf)) baseline_net_finished <- readr::read_csv(bf, show_col_types = FALSE)$net_finished[1]
  }
  run_case <- function(...) run_middle_case(areas, b, baseline_net_finished = baseline_net_finished, ...)$summary

  central <- run_middle_case(areas, b, baseline_net_finished = baseline_net_finished)
  planned_only <- run_middle_case(areas, b, include_additional = FALSE, baseline_net_finished = baseline_net_finished)

  sens <- dplyr::bind_rows(
    "Central (up to 6 units, 5% cost premium, all 3 channels)" = central$summary,
    "Planned switches only (no borrowed site shares)" = planned_only$summary,
    "Up to 2 units (duplexes only)" = run_case(max_units = 2L),
    "Up to 4 units (fourplexes)" = run_case(max_units = 4L),
    "Same cost per sq ft (0% premium for 3-6 units)" = run_case(larger_factor = 1.00),
    "Higher cost premium (26% for 3-6 units)" = run_case(larger_factor = 1.26),
    "Sale prices of 2-6 unit homes -10%" = run_case(price_factor = 0.90),
    "Sale prices of 2-6 unit homes +10%" = run_case(price_factor = 1.10),
    "Eligibility 50%" = run_case(eligibility = 0.50),
    "Eligibility 100%" = run_case(eligibility = 1.00),
    "Builder uptake 25% start" = run_case(uptake = 0.25),
    "Builder uptake 75% start" = run_case(uptake = 0.75),
    "Value ratios: all ages pooled (Illinois)" = run_case(valuation = "all_ages"),
    "Value ratios: post-2009 pooled (Illinois)" = run_case(valuation = "recent"),
    "Land share -25%" = run_case(land_factor = 0.75),
    "Land share +25%" = run_case(land_factor = 1.25),
    "Lot screen: height/footprint (suburban IL)" = run_case(lots = "height"),
    "Lot screen: none" = run_case(lots = "none"),
    "Demolition share 50% on replacement sites" = run_case(demolition_share = 0.50),
    "Activity transfer 0% (same as planned only)" = run_case(activity_transfer = 0.00),
    "Activity transfer 100% (full Chicago gap)" = run_case(activity_transfer = 1.00),
    "Immediate response (no ramp)" = run_case(ramp = b$ramp_immediate),
    "Small-building timing (13.3 mo for 2-4 units)" = run_case(timing_case = "small_building"),
    "Duplex townhouse timing (9.1 mo for 2 units)" = run_case(timing_case = "duplex_townhouse"),
    .id = "case"
  )

  list(areas = areas, central = central, planned_only = planned_only, sensitivity = sens, borrowed = b)
}

write_middle_summary <- function(cfg, res) {
  cs <- res$central$summary
  ps <- res$planned_only$summary
  b <- res$borrowed
  fhfa_cov <- sum(res$areas$one_unit_5yr[res$areas$land_source == "FHFA county"]) / sum(res$areas$one_unit_5yr)
  n_fhfa <- sum(res$areas$land_source == "FHFA county")
  n_acs <- sum(res$areas$price_source == "ACS county new-build")
  acs_cov <- sum(res$areas$one_unit_5yr[res$areas$price_source == "ACS county new-build"]) / sum(res$areas$one_unit_5yr)
  top <- res$central$by_county |> head(10)
  win_sizes <- res$central$winners |>
    dplyr::summarise(eligible_sites = sum(.data$sites), switches = sum(.data$switches),
                     avg_surplus_rel = stats::weighted.mean(.data$surplus_rel, .data$sites),
                     .by = size) |>
    dplyr::arrange(.data$size)

  cost0 <- res$sensitivity$net_finished_change[res$sensitivity$case == "Same cost per sq ft (0% premium for 3-6 units)"]
  cost26 <- res$sensitivity$net_finished_change[res$sensitivity$case == "Higher cost premium (26% for 3-6 units)"]
  cap2 <- res$sensitivity$net_finished_change[res$sensitivity$case == "Up to 2 units (duplexes only)"]
  cap4 <- res$sensitivity$net_finished_change[res$sensitivity$case == "Up to 4 units (fourplexes)"]

  L <- c(
    sprintf("# %s: Missing Middle / Gentle Density (first-pass model)", cfg$state_name),
    "",
    sprintf("Generated by `Rscript states/run_state.R %s middle`. **Status: first-pass model.** Replicates the structure of the Illinois statewide implied-cost model (`prototypes/missing_middle/statewide/`) using %s county permit counts and FHFA land shares, with project economics, product price ratios, lot-fit curve, activity anchor and timing borrowed from Illinois.",
            cfg$state_abbr, cfg$state_name),
    "",
    "## Headline (statewide, five years, up to 6 units)",
    "",
    "| Specification | Net permits | Net homes finished | % of baseline | Cost-premium range (finished) |",
    "|---|---:|---:|---:|---|",
    sprintf("| Central (all 3 channels) | %s | %s | %.1f%% | %s to %s (26%% to 0%% premium for 3-6 units) |",
            fmt(cs$net_permit_change), fmt(cs$net_finished_change),
            dplyr::coalesce(cs$net_finished_change_pct, 0), fmt(cost26), fmt(cost0)),
    sprintf("| Planned switches only (no borrowed site shares) | %s | %s | %.1f%% | zero borrowed site-type shares |",
            fmt(ps$net_permit_change), fmt(ps$net_finished_change),
            dplyr::coalesce(ps$net_finished_change_pct, 0)),
    "",
    sprintf("By legal limit (all 3 channels): **2 units** adds %s finished homes, **4 units** adds %s, and **6 units** adds %s.",
            fmt(cap2), fmt(cap4), fmt(cs$net_finished_change)),
    "",
    "## Channel breakdown (central, up to 6 units)",
    "",
    "| Channel | Projects | Gross permits added | Displaced 1-unit permits | Incremental removals | Net permits | Net homes finished |",
    "|---|---:|---:|---:|---:|---:|---:|",
    apply(res$central$channels, 1, \(r) sprintf("| %s | %s | %s | %s | %s | %s | %s |",
          r[["channel"]], fmt(as.numeric(r[["projects"]])), fmt(as.numeric(r[["gross_permits_added"]])),
          fmt(as.numeric(r[["baseline_permits_displaced"]])), fmt(as.numeric(r[["incremental_removals"]])),
          fmt(as.numeric(r[["net_permit_change"]])), fmt(as.numeric(r[["net_finished_change"]])))),
    "",
    "## Winning project mix (planned eligible sites)",
    "",
    "| Size (units) | Eligible sites | Switches (before ramp) | Avg surplus / house price |",
    "|---:|---:|---:|---:|",
    apply(win_sizes, 1, \(r) sprintf("| %d | %s | %s | %.3f |",
          as.integer(r[["size"]]), fmt(as.numeric(r[["eligible_sites"]])),
          fmt(as.numeric(r[["switches"]])), as.numeric(r[["avg_surplus_rel"]]))),
    "",
    "## What is local vs. borrowed",
    "",
    sprintf("- **Observed local:** %s counties with 2021-25 BPS single-family permits totaling **%s** over five years.",
            nrow(res$areas), fmt(sum(res$areas$one_unit_5yr))),
    sprintf("- **Observed local (FHFA):** County residential land share (`Cross-Section Counties`, 2012-22 pooled, base 2015) covers **%d of %d** counties (**%.1f%%** of 1-unit permits). Remaining counties use the %s median (%.3f). Permit-weighted mean land share is %.3f.",
            n_fhfa, nrow(res$areas), 100 * fhfa_cov, cfg$state_name,
            stats::median(res$areas$land[res$areas$land_source == "FHFA county"]),
            stats::weighted.mean(res$areas$land, res$areas$one_unit_5yr)),
    sprintf("- **Regional (Midwest):** Detached house size of **%s sq ft** (Census SOC 2022-24 Midwest median for new houses built for sale). Alternative unit size is **%s sq ft**.",
            fmt(b$house_sf_midwest), fmt(b$alt_unit_sf)),
    sprintf("- **Local context (ACS):** County new-build median home value covers %d of %d counties (%.1f%% of 1-unit permits). Note: in the zero-fee implied-cost model, house price factors out linearly from both the building-size choice and relative surplus (`surplus / price`), so price dispersion does not alter the central result.",
            n_acs, nrow(res$areas), 100 * acs_cov),
    sprintf("- **Borrowed from Illinois:** Non-Chicago ACS value ratios (attached 0.621, 3-4 unit 0.550, 5-6 unit 0.503), soft-cost share (%.1f%%), profit hurdle (%.1f%%), compact lot-fit distribution (1,631 sq ft/unit, suburban Illinois sample), non-Chicago site-type shares for additional channels (residential replacement %.1f%%, vacant infill %.1f%% of 1-unit permits), Chicago zoning activity anchor/reference (0.291), upzoning ramp (`%s`), and Chicago share-ever-built.",
            100 * b$soft_share, 100 * b$hurdle_share,
            100 * b$il_site_shares[["residential"]], 100 * b$il_site_shares[["infill"]],
            paste(round(b$ramp, 3), collapse = ", ")),
    "- **Assumed:** 75% zoning eligibility, builder uptake starting at 50% and rising linearly to 90% in year 5, zero separate fee difference, 5% per-sq-ft cost premium for 3-6 units (tested 0% to 26%), 100% demolition on incremental replacement sites.",
    "",
    "## Sensitivity",
    "",
    "| Case | Net permits | Net homes finished | Planned | Redev. | Infill |",
    "|---|---:|---:|---:|---:|---:|",
    apply(res$sensitivity, 1, \(r) sprintf("| %s | %s | %s | %s | %s | %s |",
          r[["case"]], fmt(as.numeric(r[["net_permit_change"]])), fmt(as.numeric(r[["net_finished_change"]])),
          fmt(as.numeric(r[["planned_finished"]])), fmt(as.numeric(r[["redevelopment_finished"]])),
          fmt(as.numeric(r[["infill_finished"]])))),
    "",
    "These are tested scenarios, not confidence intervals.",
    "",
    "## Counties with modeled response (top 10)",
    "",
    "| County | Net permits | Net homes finished |",
    "|---|---:|---:|",
    apply(top, 1, \(r) sprintf("| %s | %s | %s |",
          r[["name"]], fmt(as.numeric(r[["net_permit_change"]])), fmt(as.numeric(r[["net_finished_change"]])))),
    "",
    sprintf("Only **%d of %d** counties have a positive modeled response in the central case. Under the borrowed non-Chicago value ratios and 2,158 sq ft house proxy, the break-even land share is ~29.3%% (fourplex) to ~35.4%% (triplex); the largest permitting counties (Hamilton 21.5%%, Allen 20.8%%, Lake 22.0%%, Hendricks 18.4%%, Marion 20.7%%) sit below that threshold, so switching is concentrated in higher-land-share lake and recreation counties.",
            nrow(res$central$by_county), nrow(res$areas)),
    "",
    "## Limitations",
    "",
    "- **No local zoning map or eligibility data.** The 75% eligibility assumption could be substantially too high or too low in Indiana jurisdictions.",
    "- **No local parcel-history site classification.** Additional redevelopment and vacant infill channels borrow Illinois non-Chicago site shares (18.6% and 30.9% of 1-unit permits); treat the planned-switches-only row as the lower-assumption benchmark.",
    "- **No Indiana transaction-level sales or construction accounts.** Product price ratios and the 5% cost premium for 3-6 units are borrowed from Illinois and national prototype budgets.",
    "- **Midwest build-time and Chicago ever-built assumptions** may not match Indiana permitting and completion cohorts.",
    "- **Do not add** to other reforms without accounting for overlapping sites and market feedback."
  )
  writeLines(L, file.path(cfg$out, "middle_summary.md"))
}
