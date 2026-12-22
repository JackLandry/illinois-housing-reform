suppressPackageStartupMessages({
  library(tidyverse)
  library(yaml)
})

statewide_input_paths <- c(
  "prototypes/missing_middle/statewide/county_names.csv",
  "prototypes/missing_middle/illinois/places.csv",
  "prototypes/missing_middle/illinois/collar_update.csv",
  "prototypes/missing_middle/anchor_sizes.csv",
  "prototypes/missing_middle/frequency_estimates.csv",
  "prototypes/missing_middle/frequency_mix.csv",
  "prototypes/missing_middle/local_validation.csv",
  "prototypes/missing_middle/local_support.csv",
  "prototypes/missing_middle/suburban_inputs.csv",
  "prototypes/missing_middle/suburban_choices.csv",
  "prototypes/missing_middle/local_scenarios.csv",
  "prototypes/missing_middle/anchor_summary.csv",
  "prototypes/missing_middle/illinois/output/acs_attached_detached_gap.csv",
  "prototypes/new_construction_values_il/output/by_county.csv",
  "prototypes/completion_timing/output/completion_rates.csv",
  "prototypes/tod_il/assumptions.yml",
  "docs/MODEL_AND_ASSUMPTIONS.md"
)

read_input <- function(root, path, col_types = NULL) {
  full_path <- file.path(root, path)
  if (!file.exists(full_path)) {
    stop("Required input file is missing: ", path, call. = FALSE)
  }
  if (grepl("\\.ya?ml$", path, ignore.case = TRUE)) {
    return(yaml::read_yaml(full_path))
  }
  if (grepl("\\.md$", path, ignore.case = TRUE)) {
    return(readLines(full_path, warn = FALSE))
  }
  readr::read_csv(full_path, col_types = col_types, show_col_types = FALSE, progress = FALSE)
}

assert_has_columns <- function(data, columns, path) {
  missing <- setdiff(columns, names(data))
  if (length(missing) > 0) {
    stop("Input ", path, " is missing required column(s): ",
         paste(missing, collapse = ", "), call. = FALSE)
  }
}

assert_unique_key <- function(data, key, label) {
  if (anyDuplicated(data[key])) {
    stop("Duplicate key in ", label, ": ", paste(key, collapse = ", "), call. = FALSE)
  }
}

load_statewide_inputs <- function(root = ".", planned_only = FALSE) {
  config_path <- "prototypes/missing_middle/statewide/assumptions.yml"
  config <- read_input(root, config_path)
  names_path <- "prototypes/missing_middle/statewide/county_names.csv"
  county_key <- read_input(root, names_path, col_types = cols(.default = col_character())) |>
    mutate(NAME = recode(NAME, "De Witt" = "DeWitt", "LaSalle" = "La Salle"))
  stopifnot(nrow(county_key) == 102, !anyDuplicated(county_key$GEOID))
  places_path <- "prototypes/missing_middle/illinois/places.csv"
  places <- read_input(
    root, places_path,
    col_types = cols(place_key = col_character(), county = col_character())
  )
  revisions_path <- "prototypes/missing_middle/illinois/collar_update.csv"
  revisions <- read_input(root, revisions_path)

  assert_has_columns(
    places,
    c("place_key", "county", "place", "one", "region",
      "residential", "greenfield", "infill", "other"),
    places_path
  )
  assert_unique_key(places, "place_key", places_path)
  if (anyNA(places$place_key) || anyNA(places$county) || any(places$one <= 0)) {
    stop("Expected nonmissing text keys and positive one-unit counts in ", places_path,
         call. = FALSE)
  }
  historical_total <- sum(places$one)
  if (!isTRUE(all.equal(historical_total, config$historical_opportunities$one_unit_permits))) {
    stop("Unexpected one-unit total in ", places_path, ": ",
         format(historical_total, scientific = FALSE), call. = FALSE)
  }
  if (abs(historical_total - 51404) > 1e-8) {
    stop("The place table no longer reconciles to 51,404; inspect its source rows.",
         call. = FALSE)
  }

  revisions <- revisions |>
    filter(.data$case == "reference", .data$county != "Illinois") |>
    mutate(revision_county = .data$county)
  assert_unique_key(revisions, "revision_county", revisions_path)
  county_names <- c(
    "17043" = "DuPage", "17089" = "Kane", "17197" = "Will",
    "17031" = "Suburban Cook", "17097" = "Lake",
    "17111" = "McHenry", "17093" = "Kendall"
  )
  places <- places |>
    mutate(
      county_name = unname(county_names[.data$county]),
      market = case_when(
        .data$place_key == "14000" ~ "Chicago",
        .data$county == "17031" ~ "Suburban Cook",
        .data$county == "17043" ~ "DuPage",
        .data$county == "17089" ~ "Kane",
        .data$county == "17197" ~ "Will",
        .data$county == "17097" ~ "Lake",
        .data$county == "17111" ~ "McHenry",
        .data$county == "17093" ~ "Kendall",
        .data$county %in% c("17119", "17163") ~ "Madison and St. Clair",
        .default = "Rest of Illinois"
      ),
      reporting_region = case_when(
        .data$market == "Chicago" ~ "Chicago",
        .data$market %in% c("Suburban Cook", "DuPage") ~ .data$market,
        .data$market %in% c("Kane", "Will") ~ "Kane and Will",
        .data$market %in% c("Lake", "McHenry", "Kendall") ~ "Lake McHenry Kendall",
        .data$market == "Madison and St. Clair" ~ "Madison and St Clair",
        .default = "Rest of Illinois"
      )
    ) |>
    left_join(
      revisions |>
        select(revision_county, reference_one = one,
               reference_residential = residential,
               reference_greenfield = greenfield,
               reference_infill = infill),
      by = c("county_name" = "revision_county")
    ) |>
    mutate(
      across(
        c(residential, greenfield, infill),
        \(value) value
      ),
      residential = if_else(
        !is.na(.data$reference_one),
        .data$one * .data$reference_residential / .data$reference_one,
        .data$residential
      ),
      greenfield = if_else(
        !is.na(.data$reference_one),
        .data$one * .data$reference_greenfield / .data$reference_one,
        .data$greenfield
      ),
      infill = if_else(
        !is.na(.data$reference_one),
        .data$one * .data$reference_infill / .data$reference_one,
        .data$infill
      ),
      other = .data$one - .data$residential - .data$greenfield - .data$infill
    )

  if (anyNA(places$market) || anyNA(places$reporting_region)) {
    stop("A place row could not be assigned to an explicit market/reporting region.",
         call. = FALSE)
  }
  site_columns <- c("residential", "greenfield", "infill", "other")
  if (any(as.matrix(places[site_columns]) < -0.01)) {
    stop("A site-category allocation is negative after applying county revisions.",
         call. = FALSE)
  }
  if (any(abs(rowSums(places[site_columns]) - places$one) > 0.01)) {
    stop("Site-category allocations do not reconcile to place one-unit permits.",
         call. = FALSE)
  }

  scale <- config$baseline$one_unit_permits / historical_total
  places <- places |>
    mutate(
      one_unscaled = .data$one,
      scale_to_baseline = scale,
      one = .data$one * scale,
      across(all_of(site_columns), \(value) value * scale)
    )
  if (abs(sum(places$one) - config$baseline$one_unit_permits) > 1e-7) {
    stop("Scaled one-unit opportunities do not match the baseline one-unit total.",
         call. = FALSE)
  }

  market_totals <- places |>
    summarise(one = sum(.data$one), .by = market)
  suburban_total <- sum(market_totals$one[market_totals$market %in% c(
    "Suburban Cook", "DuPage", "Kane", "Will", "Lake", "McHenry", "Kendall"
  )])
  outside_eight <- sum(market_totals$one[market_totals$market %in% c(
    "Madison and St. Clair", "Rest of Illinois"
  )])
  if (abs(market_totals$one[market_totals$market == "Chicago"] - 1812 * scale) > 0.01 ||
      abs(suburban_total - 32337 * scale) > 0.01 ||
      abs(outside_eight - 17255 * scale) > 0.01) {
    stop("Place totals do not reconcile to Chicago + seven suburban markets + remaining Illinois.",
         call. = FALSE)
  }

  local_validation <- read_input(
    root, "prototypes/missing_middle/local_validation.csv"
  )
  frequency_mix <- read_input(root, "prototypes/missing_middle/frequency_mix.csv")
  anchor_sizes <- read_input(root, "prototypes/missing_middle/anchor_sizes.csv")
  completion_rates <- read_input(
    root, "prototypes/completion_timing/output/completion_rates.csv"
  )
  tod_assumptions <- read_input(root, "prototypes/tod_il/assumptions.yml")
  config$response$schedule <- tod_assumptions$extrapolation$ramp_cases[[config$response$schedule_case]]
  stopifnot(length(config$response$schedule) == config$baseline$years,
            length(config$response$builder_switch_multipliers) == config$baseline$years,
            all(is.finite(config$response$builder_switch_multipliers)),
            all(config$response$builder_switch_multipliers >= 0),
            all(places$county %in% county_key$GEOID))
  if (planned_only) {
    return(list(config = config, county_key = county_key, places = places,
                local_validation = local_validation, frequency_mix = frequency_mix,
                anchor_sizes = anchor_sizes, completion_rates = completion_rates))
  }

  choices <- read_input(
    root, "prototypes/missing_middle/suburban_choices.csv"
  )
  suburban_inputs <- read_input(
    root, "prototypes/missing_middle/suburban_inputs.csv"
  )
  local_scenarios <- read_input(
    root, "prototypes/missing_middle/local_scenarios.csv"
  )
  frequency_estimates <- read_input(root, "prototypes/missing_middle/frequency_estimates.csv")
  local_support <- read_input(root, "prototypes/missing_middle/local_support.csv")
  acs_gap <- read_input(
    root, "prototypes/missing_middle/illinois/output/acs_attached_detached_gap.csv"
  )
  county_values <- read_input(
    root, "prototypes/new_construction_values_il/output/by_county.csv"
  )
  anchor_summary <- read_input(root, "prototypes/missing_middle/anchor_summary.csv")
  stopifnot(all(county_values$county %in% county_key$NAME), !anyDuplicated(county_values$county))
  needed <- list(
    suburban_choices = c("mode", "form", "cost", "discount", "cap", "county",
                         paste0("n", 1:6)),
    suburban_inputs = c("county", "radius", "additional_nonfee_cost",
                        "discount", "mapped", "available", "matched", "one"),
    local_scenarios = c("region", "discount", "share_5_6", "screen", "percentile",
                        "one", "new_replacement_sites", "new_infill_sites"),
    local_validation = c("region", "two", "three", "four"),
    frequency_mix = c("units_byright", "n", "weight"),
    anchor_sizes = c("use", "extra"),
    frequency_estimates = c("use", "pathway", "ratio"),
    local_support = c("region", "one"),
    county_values = c("county", "filings", "median"),
    anchor_summary = c("scenario", "region", "net", "permits", "finished"),
    completion_rates = c("type", "months", "ever_completed")
  )
  data_tables <- list(
    suburban_choices = choices, suburban_inputs = suburban_inputs,
    local_scenarios = local_scenarios, local_validation = local_validation,
    frequency_mix = frequency_mix, anchor_sizes = anchor_sizes,
    frequency_estimates = frequency_estimates, local_support = local_support,
    county_values = county_values, anchor_summary = anchor_summary,
    completion_rates = completion_rates
  )
  data_paths <- c(
    suburban_choices = "prototypes/missing_middle/suburban_choices.csv",
    suburban_inputs = "prototypes/missing_middle/suburban_inputs.csv",
    local_scenarios = "prototypes/missing_middle/local_scenarios.csv",
    local_validation = "prototypes/missing_middle/local_validation.csv",
    frequency_mix = "prototypes/missing_middle/frequency_mix.csv",
    anchor_sizes = "prototypes/missing_middle/anchor_sizes.csv",
    frequency_estimates = "prototypes/missing_middle/frequency_estimates.csv",
    local_support = "prototypes/missing_middle/local_support.csv",
    county_values = "prototypes/new_construction_values_il/output/by_county.csv",
    anchor_summary = "prototypes/missing_middle/anchor_summary.csv",
    completion_rates = "prototypes/completion_timing/output/completion_rates.csv"
  )
  purrr::iwalk(data_tables, \(data, name) {
    path <- data_paths[[name]]
    assert_has_columns(data, needed[[name]], path)
  })

  list(
    config = config, county_key = county_key,
    places = places,
    revisions = revisions,
    choices = choices,
    suburban_inputs = suburban_inputs,
    local_scenarios = local_scenarios,
    local_validation = local_validation,
    frequency_mix = frequency_mix,
    anchor_sizes = anchor_sizes,
    frequency_estimates = frequency_estimates,
    local_support = local_support,
    acs_gap = acs_gap,
    county_values = county_values,
    anchor_summary = anchor_summary,
    completion_rates = completion_rates,
    tod_assumptions = tod_assumptions,
    root = root
  )
}

parameters_from_config <- function(config) {
  scenario <- config$scenario
  list(
    eligibility_share = scenario$eligibility_share,
    suburban_uptake = scenario$suburban_uptake,
    coverage_case = scenario$coverage_case,
    construction_cost_per_incremental_sqft =
      scenario$construction_cost_per_incremental_sqft,
    compact_price_discount = scenario$compact_price_discount,
    suburban_building_form = scenario$suburban_building_form,
    five_six_project_share = scenario$five_six_project_share,
    chicago_size_transfer = scenario$chicago_size_transfer,
    chicago_activity_transfer = scenario$chicago_activity_transfer,
    suburban_activity_transfer = scenario$suburban_activity_transfer,
    rest_method = scenario$rest_method,
    subdivision_response = scenario$subdivision_response,
    similarity_percentile = scenario$similarity_percentile,
    additional_project_demolition_share =
      scenario$additional_project_demolition_share,
    new_project_size = scenario$new_project_size,
    timing_case = scenario$timing_case,
    demolition_timing = scenario$demolition_timing
  )
}

build_input_manifest <- function(root, inputs) {
  descriptions <- tribble(
    ~path, ~selected_rows, ~units, ~coverage, ~selection,
    "prototypes/missing_middle/illinois/places.csv",
    "All positive one-unit place rows; 716 expected",
    "BPS permitted units over 2021-25",
    "Illinois places with one-unit activity",
    "Retain source county reporting convention; Chicago place 14000 first",
    "prototypes/missing_middle/illinois/collar_update.csv",
    "Reference case for Will, Kane, DuPage; exclude Illinois total",
    "Estimated site-category allocation of five-year one-unit permits",
    "Three counties",
    "Replace these counties' original category shares; normalize residual",
    "prototypes/missing_middle/anchor_sizes.csv",
    "Detached and vacant rows",
    "Additional homes per active site",
    "Chicago RS/RT comparison sites",
    "Use detached estimate for residential replacements and vacant estimate for infill",
    "prototypes/missing_middle/frequency_estimates.csv",
    "units_byright pathway for single-family and vacant",
    "Relative activity ratio",
    "Chicago comparison tracts",
    "Use ratio minus one for additional project activity",
    "prototypes/missing_middle/frequency_mix.csv",
    "All rows for 2-6 units; 297 projects",
    "Share of projects by home count",
    "Chicago by-right RT sites",
    "Use Chicago mix for Chicago; reserve observed 5-6 share for other size mixes",
    "prototypes/missing_middle/local_validation.csv",
    "All seven reporting regions",
    "Observed BPS building counts by size",
    "Illinois grouped reporting regions, 2016-25",
    "Use regional 2-4 shares for project-size mix, not as causal treatment effects",
    "prototypes/missing_middle/local_support.csv",
    "All seven regions",
    "Supported share of residential and vacant exposure",
    "Illinois places, similarity to Chicago",
    "Diagnostic only; suburban activity counts use precomputed cutoff rows",
    "prototypes/missing_middle/suburban_inputs.csv",
    "5 km, $104,000 additional cost, no discount; four markets",
    "Mapped, available and matched site counts",
    "Suburban Cook, DuPage, Kane, Will",
    "Use matched/mapped and available/mapped as coverage endpoints",
    "prototypes/missing_middle/suburban_choices.csv",
    "Chicago mix, cap 6, all forms/costs/discounts; default uses $104 and 0%",
    "Expected matched sites by selected home count",
    "Four matched suburban county samples",
    "Derive size-specific pass fractions from original Chicago size weights",
    "prototypes/missing_middle/local_scenarios.csv",
    "All similarity cutoff rows; verify activity counts invariant across inputs",
    "Five-year additional residential replacement and infill sites",
    "Seven suburban markets grouped into four reporting regions",
    "Convert old phased counts to full-pace annual counts once",
    "prototypes/missing_middle/anchor_summary.csv",
    "Illinois, All sites row",
    "Legacy full-pace net units, response-ramped permits and finishes",
    "Historical reproduction reference",
    "Use permits/net as the old permit response factor",
    "prototypes/completion_timing/output/completion_rates.csv",
    "one, small and multi rows",
    "Months and eventual completion share",
    "Midwest timing and Chicago ever-built shares",
    "Use shared cohort timing for current scenario; retain old aggregate ratio for reproduction",
    "prototypes/tod_il/assumptions.yml",
    "extrapolation.ramp_cases.upzonings",
    "Annual share of full pace",
    "Five response years",
    "Apply once to each full-pace flow",
    "prototypes/new_construction_values_il/output/by_county.csv",
    "All county rows",
    "Filings and median new-home sales value",
    "Illinois counties",
    "Adjust Kane and Will feasibility for relative prices elsewhere in Illinois",
    "prototypes/missing_middle/illinois/output/acs_attached_detached_gap.csv",
    "Attached one-unit and two-apartment comparisons by age and region",
    "Owner-reported value gap percent",
    "PUMA groups; not duplex-side transactions",
    "Plausibility context only; not a duplex discount calibration",
    "docs/MODEL_AND_ASSUMPTIONS.md",
    "Section 4 baseline totals",
    "Five-year current-law permits, completions and removals",
    "Illinois, 2027-31 illustrative window",
    "Freeze the shared baseline totals; reform deltas are added to them"
  )
  config_row <- tibble(
    path = "prototypes/missing_middle/statewide/assumptions.yml",
    selected_rows = "All working parameters and source-status labels",
    units = "Mixed; see named parameter fields",
    coverage = "Illinois statewide scenario",
    selection = "Working, conditional reference specification"
  )
  names_row <- tibble(path = "prototypes/missing_middle/statewide/county_names.csv",
    selected_rows = "All Illinois counties", units = "FIPS and county name",
    coverage = "2024 Census cartographic boundaries", selection = "Join price data to permit geography")
  manifest <- bind_rows(config_row, names_row, descriptions) |>
    mutate(full_path = file.path(root, .data$path)) |>
    rowwise() |>
    mutate(
      file_bytes = as.numeric(file.info(.data$full_path)$size),
      md5 = unname(tools::md5sum(.data$full_path)),
      rows_in_file = if (grepl("\\.csv$", .data$path, ignore.case = TRUE)) {
        readr::read_csv(.data$full_path, show_col_types = FALSE, progress = FALSE) |>
          nrow()
      } else {
        NA_integer_
      }
    ) |>
    ungroup() |>
    select(-full_path)
  if (anyNA(manifest$md5) || anyNA(manifest$file_bytes)) {
    stop("Could not fingerprint every required input. Check file access and paths.",
         call. = FALSE)
  }
  manifest
}

build_input_coverage <- function(inputs) {
  inputs$places |>
    pivot_longer(
      cols = c("residential", "greenfield", "infill", "other"),
      names_to = "site_type", values_to = "five_year_opportunities"
    ) |>
    summarise(
      five_year_opportunities = sum(.data$five_year_opportunities),
      annual_full_pace = .data$five_year_opportunities / inputs$config$baseline$years,
      .by = c(market, reporting_region, site_type)
    ) |>
    arrange(.data$market, .data$site_type)
}
