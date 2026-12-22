#!/usr/bin/env Rscript

suppressPackageStartupMessages({
  library(tidyverse)
  library(yaml)
})

source("prototypes/missing_middle/statewide/inputs.R")
source("prototypes/missing_middle/statewide/projects.R")
source("prototypes/missing_middle/statewide/timing.R")

baseline_summary_table <- function(config) {
  baseline <- config$baseline
  tibble(
    period = sprintf(
      "%d-%d", baseline$start_year,
      baseline$start_year + baseline$years - 1
    ),
    gross_permits = baseline$gross_permits,
    completions = baseline$completions,
    net_finished = baseline$net_finished,
    baseline_one_unit_permits = baseline$one_unit_permits,
    source = baseline$source
  )
}

make_sensitivity_row <- function(inputs, params, timing, name, dimension, value) {
  case_params <- params
  case_params[[dimension]] <- value
  result <- run_project_case(inputs, case_params, timing)
  bind_cols(
    tibble(sensitivity = name, parameter = dimension, setting = as.character(value)),
    result$summary
  )
}

make_sensitivities <- function(inputs, params, timing, reference_summary) {
  rows <- list()
  add_cases <- function(name, parameter, values) {
    for (value in values) {
      rows[[length(rows) + 1L]] <<- make_sensitivity_row(
        inputs, params, timing, name, parameter, value
      )
    }
  }
  config <- inputs$config$scenario
  add_cases("Eligibility", "eligibility_share", unlist(config$eligibility_sensitivity))
  add_cases("Uptake outside Chicago", "suburban_uptake", unlist(config$suburban_uptake_sensitivity))
  add_cases("Compact-price discount", "compact_price_discount",
            unlist(config$price_discount_sensitivity))
  add_cases(
    "Incremental construction cost ($/sq ft)",
    "construction_cost_per_incremental_sqft",
    unlist(config$construction_cost_sensitivity)
  )
  add_cases("Matched-site coverage", "coverage_case", unlist(config$coverage_cases))
  add_cases("Building form", "suburban_building_form", unlist(config$building_forms))
  add_cases("Five/six-home project share", "five_six_project_share",
            unlist(config$five_six_project_share_sensitivity))
  add_cases("Chicago size-response transfer", "chicago_size_transfer",
            unlist(config$chicago_size_transfer_sensitivity))
  add_cases("Chicago activity transfer", "chicago_activity_transfer",
            unlist(config$chicago_activity_transfer_sensitivity))
  add_cases("Suburban activity transfer", "suburban_activity_transfer",
            unlist(config$suburban_activity_transfer_sensitivity))
  add_cases("Rest-of-state economics", "rest_method", unlist(config$rest_cases))
  add_cases("Subdivision switching", "subdivision_response", unlist(config$subdivision_cases))
  add_cases("Chicago similarity cutoff", "similarity_percentile", unlist(config$similarity_cases))
  add_cases("Additional-project demolition share",
            "additional_project_demolition_share",
            unlist(config$additional_project_demolition_sensitivity))
  add_cases("New-project size", "new_project_size",
            unlist(config$new_project_size_sensitivity))
  add_cases("Completion timing", "timing_case", unlist(config$timing_cases))
  add_cases("Demolition timing", "demolition_timing",
            unlist(config$demolition_timing_cases))

  for (discount in unlist(config$price_discount_sensitivity)) {
    for (uptake in unlist(config$suburban_uptake_sensitivity)) {
      case_params <- params
      case_params$compact_price_discount <- discount
      case_params$suburban_uptake <- uptake
      result <- run_project_case(inputs, case_params, timing)
      rows[[length(rows) + 1L]] <- bind_cols(
        tibble(
          sensitivity = "Price discount x uptake outside Chicago",
          parameter = "compact_price_discount x suburban_uptake",
          setting = paste0(discount, " x ", uptake)
        ),
        result$summary
      )
    }
  }
  for (eligibility in unlist(config$eligibility_sensitivity)) {
    for (activity in c(0, 0.5, 1)) {
      case_params <- params
      case_params$eligibility_share <- eligibility
      case_params$chicago_activity_transfer <- activity
      case_params$suburban_activity_transfer <- activity
      result <- run_project_case(inputs, case_params, timing)
      rows[[length(rows) + 1L]] <- bind_cols(
        tibble(
          sensitivity = "Eligibility x activity transfer",
          parameter = "eligibility_share x activity transfer",
          setting = paste0(eligibility, " x ", activity)
        ),
        result$summary
      )
    }
  }

  bind_rows(rows) |>
    mutate(
      net_permit_change_from_reference =
        .data$net_permit_change - reference_summary$net_permit_change,
      net_finished_change_from_reference =
        .data$net_finished_change - reference_summary$net_finished_change,
      absolute_finished_change = abs(.data$net_finished_change_from_reference)
    ) |>
    arrange(desc(.data$absolute_finished_change), .data$sensitivity, .data$setting)
}

format_number <- function(value, digits = 0) {
  format(round(value, digits), big.mark = ",", scientific = FALSE, trim = TRUE)
}

format_markdown_table <- function(data) {
  header <- paste0("| ", paste(names(data), collapse = " | "), " |")
  separator <- paste0("| ", paste(rep("---", ncol(data)), collapse = " | "), " |")
  rows <- vapply(
    seq_len(nrow(data)),
    \(i) paste0(
      "| ",
      paste(vapply(data, \(column) as.character(column[[i]]), character(1)),
            collapse = " | "),
      " |"
    ),
    character(1)
  )
  paste(c(header, separator, rows), collapse = "\n")
}

write_plain_language_report <- function(output_dir, inputs, reference, sensitivity,
                                        reproduction, regional) {
  summary <- reference$summary
  ranked <- sensitivity |>
    group_by(.data$sensitivity) |>
    slice_max(.data$absolute_finished_change, n = 1, with_ties = FALSE) |>
    ungroup() |>
    arrange(desc(.data$absolute_finished_change)) |>
    slice_head(n = 10) |>
    transmute(
      Driver = .data$sensitivity,
      `Test setting` = .data$setting,
      `Net permits` = format_number(.data$net_permit_change),
      `Net homes finished` = format_number(.data$net_finished_change),
      `Finished change vs working case` =
        format_number(.data$net_finished_change_from_reference)
    )
  region_table <- regional |>
    group_by(.data$market) |>
    summarise(
      planned = sum(.data$net_permit_change[.data$mechanism == "planned_switch"]),
      new_projects = sum(.data$net_permit_change[.data$mechanism == "additional_project"]),
      net_permits = sum(.data$net_permit_change),
      net_finished = sum(.data$net_finished_change),
      .groups = "drop"
    ) |>
    transmute(
      Market = .data$market,
      `Planned-site net permits` = format_number(.data$planned),
      `Additional-project net permits` = format_number(.data$new_projects),
      `Total net permits` = format_number(.data$net_permits),
      `Net homes finished` = format_number(.data$net_finished)
    )
  legacy_table <- reproduction |>
    transmute(
      Coverage = .data$coverage_case,
      `Legacy net permits` = format_number(.data$planned_net_permits),
      `Legacy finished` = format_number(.data$planned_finished)
    )
  settings <- parameters_from_config(inputs$config)
  pct <- function(x) paste0(round(100 * x, 2), "%")
  price_detail <- attr(reference$projects, "county_rates")
  counties <- distinct(price_detail, county, direct, one)
  focused <- sensitivity |>
    filter(parameter %in% c("eligibility_share", "rest_method", "similarity_percentile",
                            "subdivision_response", "new_project_size")) |>
    arrange(parameter, setting) |>
    transmute(Driver = sensitivity, Setting = setting,
              Permits = format_number(net_permit_change),
              Finished = format_number(net_finished_change))
  report <- c(
    "# Illinois Missing Middle detailed comparison",
    "",
    sprintf(
      "Under the **conditional %s eligibility working case**, the model estimates **%s additional net permits** and **%s additional net homes finished by the end of 2031** relative to the current-law baseline. These are scenario calculations, not a forecast or confidence interval. They are conditional on unmeasured statewide zoning eligibility, developer response and the transfer of local associations.",
      pct(settings$eligibility_share),
      format_number(summary$net_permit_change),
      format_number(summary$net_finished_change)
    ),
    "",
    "## Working case and baseline",
    "",
    sprintf(
      "Against projected stock growth of %s homes, this case adds %s net permits and **%s net finished homes (%s%%)**.",
      format_number(inputs$config$baseline$net_finished),
      format_number(summary$net_permit_change),
      format_number(summary$net_finished_change),
      format_number(summary$net_finished_change_pct, 2)
    ),
    "",
    sprintf("The working case assumes %s eligibility and %s uptake of viable alternatives outside Chicago. It uses %s coverage, %s, $%s per extra square foot and a %s reduction in compact prices. Subdivision switching is set at %s of other planned sites. The five- and six-home share outside Chicago is %s before feasibility screening.",
            pct(settings$eligibility_share), pct(settings$suburban_uptake), settings$coverage_case,
            settings$suburban_building_form, settings$construction_cost_per_incremental_sqft,
            pct(settings$compact_price_discount), pct(settings$subdivision_response),
            pct(settings$five_six_project_share)),
    sprintf("Chicago retains %s of the active-site size association and %s of the activity association. The suburban activity transfer is %s at similarity percentile %s. Additional projects use the %s setting. Completion timing uses %s and removals use %s.",
            pct(settings$chicago_size_transfer), pct(settings$chicago_activity_transfer),
            pct(settings$suburban_activity_transfer), settings$similarity_percentile,
            settings$new_project_size, settings$timing_case, settings$demolition_timing),
    "",
    "Eligibility is a scenario choice. The data do not show how many planned houses were legally restricted to one dwelling. The effective share also allows for attached homes counted as single units and sites already permitting multiple homes.",
    "",
    "## Geography and mechanism",
    "",
    "The table separates larger planned projects from additional projects. Lake, McHenry and Kendall borrow size-specific Kane and Will rates weighted by permits. Chicago uses its observed size distribution. The suburban switching mix weights each size by its local feasibility, with two homes as the fallback if none pass.",
    "",
    format_markdown_table(region_table),
    "",
    "Market rows are rounded for display; their unrounded totals reconcile to the statewide summary.",
    sprintf("Outside Chicago and the seven suburban markets the selected method is %s. Of %s counties with one-unit activity, %s have at least %s filings. They represent %s of these permits. Other counties use a permit-weighted average of qualifying county medians in their reporting region.",
            settings$rest_method, nrow(counties), sum(counties$direct),
            inputs$config$scenario$minimum_county_filings,
            pct(sum(counties$one[counties$direct]) / sum(counties$one))),
    "",
    "The county price scenario scales both proposed and displaced home values relative to Kane and Will. Fees and construction costs stay fixed. The model interpolates between $79, $104 and $154 per extra square foot. Outside this range it uses the nearest endpoint, which may overstate switching in cheaper areas. The exclude_above_grid test assigns zero feasibility above its upper cost. Donor prices remove the adjustment. The flat one percent and no response cases test alternatives. See prices.R and county_price_context.csv for each county, donor and size.",
    "",
    "## Legacy reproduction and revised timing",
    "",
    "The legacy check reproduces the older suburban calculation by converting its unphased planned-site gains with the old aggregate permit and completion factors. It uses full eligibility, 50% uptake, no extra projects and the full Chicago 5-6 size share. The new primary result instead applies the shared five-year response schedule once to annual full-pace flows and separately counts the new building's completions, forgone one-home completions and incremental removals.",
    "",
    format_markdown_table(legacy_table),
    "",
    "Differences between the legacy reproduction and the new cohort result are expected: the old method applies one aggregate completion ratio to net additional units, while the cohort method distinguishes one-unit projects from small/multifamily replacements and records removals separately. No pre-2027 permit cohort contributes to the reform delta.",
    "",
    "## Sensitivity",
    "",
    "The values below change one assumption at a time around the working case, except for the explicitly labelled joint tests. They are not confidence limits. The full ranked table is in `sensitivity.csv`; the widest combined drivers include eligibility and response assumptions.",
    "",
    format_markdown_table(ranked),
    "",
    "### Eligibility, subdivisions, geographic transfer and project size",
    "",
    "The subdivision setting multiplies switching on greenfield sites alone. A zero similarity cutoff removes suburban additional projects. The two-home test applies to all additional projects, including Chicago.",
    "",
    format_markdown_table(focused),
    "",
    "## Worked accounting example",
    "",
    "If 100 planned one-home projects become triplexes, gross permits rise by 300 and 100 baseline permits are displaced, for a net increase of 200. If 10 additional triplex projects replace existing homes, they add 30 gross permits and remove 10 homes, for 20 net permits. Together, 330 gross permits added less 100 baseline permits displaced gives a gross change of 230. Ten removals leave 220 net permits. If 70% of the 330 new homes finish by 2031 and 80% of the 100 displaced homes would have finished, net completed homes are 231 - 80 - 10 = 141. The implementation applies cohort-specific rates rather than these illustrative probabilities.",
    "",
    "## What the model cannot tell policymakers",
    "",
    "- A high assumed eligibility share can overstate production where existing zoning already permits several homes.",
    "- Chicago frequency and size differences are associations, not causal effects of a zoning reform; suburb and downstate transfers may fail.",
    "- Suburban economics use a selected matched-site sample; for the other three suburban markets they borrow Kane/Will fractions. Unmatched sites and physical buildability remain uncertain.",
    "- County prices mix different types and sizes. Their relative levels are a proxy for revenue differences, with uncertain transfer of lot sizes, costs and buyer demand. They do not identify a duplex discount.",
    "- BPS one-unit permits are opportunities, not a count of lots or detached-only sites. Counts include qualifying attached townhouses, estimated reports and jurisdictions with reporting-area conventions that can span counties.",
    "- Site history is an allocation, not proof of zoning, demolition or a distinct original lot. Existing two-or-more-unit production remains in baseline.",
    "- Separate-lot and stacked screens are imperfect size/feasibility proxies. The model omits conversions without comparable construction records, absorption, financing, land assembly and displacement of construction elsewhere.",
    "- Permit-to-completion timing, the 2027-31 baseline pace and removal timing are shared assumptions. A permitted project can remain unfinished at the reporting date; under permit-year removal timing, a demolished existing home can make the interim stock change negative.",
    "",
    "## Reproducibility and source scope",
    "",
    "From the repository root, run `Rscript prototypes/missing_middle/statewide/detailed.R`; the focused checks run with `Rscript prototypes/missing_middle/statewide/tests.R`. The workflow reads committed aggregate inputs only and makes no network requests. `input_manifest.csv` records each selected file's MD5 fingerprint, bytes, row count, units, coverage and selection rule.",
    "",
    "This implementation read the local plan, selected project notes, input table headers and aggregate rows, the shared completion helper and baseline documentation. It did **not** re-verify the underlying public source records or read every linked source document in full. Follow each source's scope notes in `docs/DATA_PROVENANCE.md`; the current public inputs and their reuse terms still require human review.",
    "",
    "No app files or generated app inputs are changed. This exploratory calculation must be reviewed before it is promoted or ranked with the other reforms."
  )
  writeLines(report, file.path(output_dir, "detailed.md"), useBytes = TRUE)
}

root <- normalizePath(".", mustWork = TRUE)
output_dir <- file.path(
  root, "prototypes/missing_middle/statewide/output"
)
dir.create(output_dir, recursive = TRUE, showWarnings = FALSE)

inputs <- load_statewide_inputs(root)
timing <- load_statewide_timing(inputs)
params <- parameters_from_config(inputs$config)
reference <- run_project_case(inputs, params, timing)

baseline_table <- baseline_summary_table(inputs$config)
coverage_table <- build_input_coverage(inputs)
manifest <- build_input_manifest(root, inputs)
annual_flows <- reference$simulation$annual_flows
completion_by_year <- reference$simulation$completion_by_year
annual_completions <- reference$simulation$annual_completions
project_flows <- reference$projects |>
  mutate(scenario = "working_reference") |>
  select(
    scenario, market, reporting_region,
    site_type, mechanism, project_size,
    annual_eligible_opportunities, project_size_share,
    response_share, annual_projects_full_pace,
    demolition_share, source
  )

regional_permits <- annual_flows |>
  summarise(
    gross_permits_added = sum(.data$gross_permits_added),
    baseline_permits_displaced = sum(.data$baseline_permits_displaced),
    gross_permit_change = sum(.data$gross_permit_change),
    incremental_removals = sum(.data$incremental_removals),
    net_permit_change = sum(.data$net_permit_change),
    .by = c(market, mechanism)
  )
regional_completions <- annual_flows |>
  summarise(
    new_completions = sum(.data$new_completions_by_2031),
    forgone_completions = sum(.data$forgone_completions_by_2031),
    net_finished_change = sum(.data$net_finished_homes_by_2031),
    .by = c(market, mechanism)
  )
regional <- full_join(
  regional_permits, regional_completions,
  by = c("market", "mechanism")
) |>
  mutate(across(where(is.numeric), \(value) coalesce(value, 0))) |>
  arrange(.data$market, .data$mechanism)

sensitivity <- make_sensitivities(inputs, params, timing, reference$summary)
reproduction <- legacy_reproduction_check(inputs, params)
county_price_context <- attr(reference$projects, "county_rates")

summary_table <- bind_cols(
  tibble(
    scenario = "Illinois Missing Middle, working reference",
    !!!params
  ),
  reference$summary
)

write_csv(baseline_table, file.path(output_dir, "baseline_summary.csv"))
write_csv(coverage_table, file.path(output_dir, "input_coverage.csv"))
write_csv(manifest, file.path(output_dir, "input_manifest.csv"))
write_csv(project_flows, file.path(output_dir, "project_flows.csv"))
write_csv(annual_flows, file.path(output_dir, "annual_flows.csv"))
write_csv(completion_by_year, file.path(output_dir, "completion_by_year.csv"))
write_csv(annual_completions, file.path(output_dir, "annual_completions.csv"))
write_csv(regional, file.path(output_dir, "regional_totals.csv"))
write_csv(summary_table, file.path(output_dir, "statewide_summary.csv"))
write_csv(sensitivity, file.path(output_dir, "sensitivity.csv"))
write_csv(reproduction, file.path(output_dir, "legacy_reproduction.csv"))
write_csv(county_price_context, file.path(output_dir, "county_price_context.csv"))

write_plain_language_report(
  output_dir, inputs, reference, sensitivity, reproduction, regional
)
message("Wrote the Illinois Missing Middle statewide calculation to: ",
        file.path(output_dir, "detailed.md"))
