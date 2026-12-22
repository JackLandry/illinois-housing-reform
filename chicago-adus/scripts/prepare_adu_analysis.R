#!/usr/bin/env Rscript
# Purpose: Clean and combine historical/current ADU applications and prepare dated analysis tables.
# Inputs: Observed City application snapshots; status/date filters are explicit cleaning decisions.
# Outputs: applications_clean.csv, historical/current subsets and summaries under processed_YYYYMMDD/.
# Pipeline: rebuild_inputs.sh build, before matching and construction tracking.
# Supports: chicago-adus/README.md. Run: Rscript chicago-adus/scripts/prepare_adu_analysis.R from the repository root.

suppressPackageStartupMessages({
  library(readr)
  library(dplyr)
  library(stringr)
  library(purrr)
  library(tidyr)
  library(glue)
  library(janitor)
  library(scales)
})

script_path <- commandArgs(trailingOnly = FALSE) %>%
  str_subset("^--file=") %>%
  str_remove("^--file=") %>%
  normalizePath(mustWork = TRUE)
source(file.path(dirname(script_path), "analysis_paths.R"))
root <- analysis_root(script_path)

historical_apps_path <- latest_dated_file(
  root,
  "Additional_Dwelling_Unit_Preapproval_Applications_Historical",
  "Additional_Dwelling_Unit_Preapproval_Applications_20260403.csv"
)
current_apps_path <- latest_dated_file(
  root,
  "Additional_Dwelling_Unit_Preapproval_Applications_Current"
)
issued_history_path <- latest_dated_file(
  root,
  "Additional_Dwelling_Unit_Preapprovals_Issued_Historical",
  "Additional_Dwelling_Unit_Preapprovals_Issued_20260403.csv"
)

snapshot_date <- if (!is.null(current_apps_path)) {
  str_match(basename(current_apps_path), "_([0-9]{8})\\.csv$")[, 2]
} else {
  NULL
}
output_dir <- analysis_output_dir(root, snapshot_date)

as_integer <- function(x) suppressWarnings(as.integer(x))

as_logical <- function(x) {
  if (is.logical(x)) return(x)
  value <- str_to_lower(as.character(x))
  case_when(
    value %in% c("true", "t", "1", "yes") ~ TRUE,
    value %in% c("false", "f", "0", "no") ~ FALSE,
    TRUE ~ NA
  )
}

parse_adu_date <- function(x) {
  value <- as.character(x)
  iso_date <- str_detect(value, "^[0-9]{4}-[0-9]{2}-[0-9]{2}")
  parsed <- as.Date(rep(NA_character_, length(value)))
  parsed[iso_date & !is.na(iso_date)] <- as.Date(str_sub(value[iso_date & !is.na(iso_date)], 1, 10))
  other <- !is.na(value) & !iso_date
  if (any(other)) parsed[other] <- parse_date(value[other], format = "%m/%d/%Y")
  parsed
}

status_group <- function(status) {
  case_when(
    status == "Issued" ~ "issued",
    str_detect(status, "^Pre-Certified") ~ "pre_certified",
    status == "Affordability docs requested" ~ "affordability_docs_requested",
    status == "Notification docs requested" ~ "notification_docs_requested",
    status == "Denied" ~ "denied",
    TRUE ~ "other"
  )
}

clean_historical_data <- function(path, dataset, dataset_id, application_vintage) {
  read_csv(path, show_col_types = FALSE) %>%
    clean_names() %>%
    mutate(
      submission_date = parse_adu_date(submission_date),
      status_updated_date = parse_adu_date(status_updated_date),
      across(c(id, comm_area, ward, year_built, current_dus, max_adus, new_adus, aff_adus), as_integer),
      street_number = as.character(street_number),
      across(c(owner_occ, existing_bldg, prev_adus), as_logical),
      source_file = dataset,
      source_dataset_id = dataset_id,
      application_vintage = application_vintage,
      affordable_measure = "minimum_affordable_adus",
      is_affordable_project = !is.na(aff_adus) & aff_adus > 0,
      non_affordable_adus = if_else(
        !is.na(new_adus),
        as_integer(pmax(new_adus - coalesce(aff_adus, 0L), 0L)),
        NA_integer_
      ),
      affordable_share_of_new_adus = if_else(
        !is.na(new_adus) & new_adus > 0,
        aff_adus / new_adus,
        NA_real_
      ),
      submission_year = format(submission_date, "%Y"),
      status_group = status_group(status)
    ) %>%
    relocate(source_file, source_dataset_id, application_vintage, .before = id)
}

clean_current_applications <- function(path, dataset, dataset_id = "j4h8-ug9m") {
  read_csv(path, show_col_types = FALSE) %>%
    clean_names() %>%
    mutate(
      submission_date = parse_adu_date(submission_date),
      status_updated_date = parse_adu_date(action_date),
      id = as_integer(id),
      street_number = as.character(street_number),
      comm_area = NA_integer_,
      ward = as_integer(ward),
      adu_zone = NA_character_,
      owner_name = str_squish(paste(coalesce(property_owner_first_name, ""), coalesce(property_owner_last_name, ""))),
      applicant_name = str_squish(paste(coalesce(applicant_first_name, ""), coalesce(applicant_last_name, ""))),
      owner_occ = as_logical(property_owner_occupied),
      adu_type = case_when(
        coalesce(coach_house, FALSE) ~ "coach_house",
        coalesce(conversion_unit, FALSE) ~ "conversion_unit",
        TRUE ~ NA_character_
      ),
      existing_bldg = NA,
      year_built = as_integer(principal_building_built_year),
      current_dus = as_integer(dwelling_units_in_lot),
      max_adus = as_integer(max_number_of_adu_allowed),
      new_adus = as_integer(adu_applying_for),
      aff_adus = as_integer(number_affordable_units_required),
      prev_adus = as_logical(has_one_applied_previously),
      source_file = dataset,
      source_dataset_id = dataset_id,
      application_vintage = "current",
      affordable_measure = "number_affordable_units_required",
      is_affordable_project = !is.na(aff_adus) & aff_adus > 0,
      non_affordable_adus = if_else(
        !is.na(new_adus),
        as_integer(pmax(new_adus - coalesce(aff_adus, 0L), 0L)),
        NA_integer_
      ),
      affordable_share_of_new_adus = if_else(
        !is.na(new_adus) & new_adus > 0,
        aff_adus / new_adus,
        NA_real_
      ),
      submission_year = format(submission_date, "%Y"),
      status_group = status_group(status)
    ) %>%
    relocate(source_file, source_dataset_id, application_vintage, .before = id)
}

write_csv_if_any <- function(data, path) {
  write_csv(data, path, na = "")
}

summarize_affordability <- function(data, dataset) {
  affordable <- data %>% filter(is_affordable_project)
  has_fee_values <- "fee_affordable_units_required" %in% names(data) &&
    any(!is.na(data$fee_affordable_units_required))
  total_fee_required <- if (has_fee_values) {
    sum(data$fee_affordable_units_required, na.rm = TRUE)
  } else {
    NA_real_
  }

  list(
    headline = tibble(
      dataset = dataset,
      total_records = nrow(data),
      total_new_adus = sum(data$new_adus, na.rm = TRUE),
      total_aff_adus = sum(data$aff_adus, na.rm = TRUE),
      total_fee_affordable_units_required = total_fee_required,
      affordable_projects = nrow(affordable),
      affordable_project_share = nrow(affordable) / nrow(data),
      affordable_unit_share = sum(data$aff_adus, na.rm = TRUE) / sum(data$new_adus, na.rm = TRUE)
    ),
    by_status = affordable %>%
      count(status, name = "projects") %>%
      arrange(desc(projects), status),
    by_year = affordable %>%
      count(submission_year, wt = aff_adus, name = "affordable_adus") %>%
      left_join(affordable %>% count(submission_year, name = "projects"), by = "submission_year") %>%
      arrange(submission_year),
    by_zone = affordable %>%
      count(adu_zone, wt = aff_adus, name = "affordable_adus") %>%
      left_join(affordable %>% count(adu_zone, name = "projects"), by = "adu_zone") %>%
      arrange(desc(affordable_adus), adu_zone),
    by_ward = affordable %>%
      count(ward, wt = aff_adus, name = "affordable_adus") %>%
      left_join(affordable %>% count(ward, name = "projects"), by = "ward") %>%
      arrange(desc(affordable_adus), ward)
  )
}

dir.create(output_dir, showWarnings = FALSE, recursive = TRUE)

cat("APPLICATIONS (HISTORICAL):", basename(historical_apps_path), "\n")
cat("APPLICATIONS (CURRENT):", ifelse(is.null(current_apps_path), "not found", basename(current_apps_path)), "\n")
cat("ISSUED (HISTORICAL):", basename(issued_history_path), "\n")
cat("OUTPUT DIRECTORY:", output_dir, "\n\n")

historical_apps <- clean_historical_data(
  historical_apps_path,
  "applications_historical",
  "xbwc-ntpx",
  "historical"
)
current_apps <- if (!is.null(current_apps_path)) {
  clean_current_applications(current_apps_path, "applications_current")
} else {
  NULL
}
applications <- bind_rows(historical_apps, current_apps)

issued_historical <- clean_historical_data(
  issued_history_path,
  "issued_historical",
  "pzvt-tadb",
  "historical"
)
current_pre_certified <- if (!is.null(current_apps_path)) {
  clean_current_applications(current_apps_path, "pre_certified_current") %>%
    filter(str_detect(status, "^Pre-Certified"))
} else {
  NULL
}
issued <- issued_historical

write_csv_if_any(applications, file.path(output_dir, "applications_clean.csv"))
write_csv_if_any(issued, file.path(output_dir, "issued_clean.csv"))
if (!is.null(current_pre_certified)) {
  write_csv_if_any(current_pre_certified, file.path(output_dir, "pre_certified_current_clean.csv"))
}
write_csv_if_any(filter(applications, is_affordable_project), file.path(output_dir, "applications_affordable_only.csv"))
write_csv_if_any(filter(issued, is_affordable_project), file.path(output_dir, "issued_affordable_only.csv"))
if (!is.null(current_pre_certified)) {
  write_csv_if_any(
    filter(current_pre_certified, is_affordable_project),
    file.path(output_dir, "pre_certified_current_affordable_only.csv")
  )
}

summary_datasets <- list(applications = applications, issued_historical = issued)
if (!is.null(current_pre_certified)) {
  summary_datasets$pre_certified_current <- current_pre_certified
}
summaries <- tibble(
  dataset = names(summary_datasets),
  data = unname(summary_datasets)
) %>%
  mutate(summary = map2(data, dataset, summarize_affordability))

headline <- map_dfr(summaries$summary, "headline")
write_csv(headline, file.path(output_dir, "affordability_headline_summary.csv"), na = "")

walk2(
  summaries$summary,
  summaries$dataset,
  ~ write_csv(.x$by_status, file.path(output_dir, glue("{.y}_affordable_by_status.csv")), na = "")
)
walk2(
  summaries$summary,
  summaries$dataset,
  ~ write_csv(.x$by_year, file.path(output_dir, glue("{.y}_affordable_by_year.csv")), na = "")
)
walk2(
  summaries$summary,
  summaries$dataset,
  ~ write_csv(.x$by_zone, file.path(output_dir, glue("{.y}_affordable_by_zone.csv")), na = "")
)
walk2(
  summaries$summary,
  summaries$dataset,
  ~ write_csv(.x$by_ward, file.path(output_dir, glue("{.y}_affordable_by_ward.csv")), na = "")
)

headline_lines <- pmap_chr(
  headline,
  \(dataset, total_records, total_new_adus, total_aff_adus, total_fee_affordable_units_required, affordable_projects, affordable_project_share, affordable_unit_share) {
    fee_summary <- if (is.na(total_fee_affordable_units_required)) {
      "no fee field in this source"
    } else {
      glue("{dollar(total_fee_affordable_units_required, accuracy = 1)} recorded in required fees")
    }
    glue(
      "- {str_to_title(dataset)}: {total_records} records, {total_new_adus} proposed ADUs, ",
      "{total_aff_adus} required affordable ADUs, {affordable_projects} projects with a recorded requirement, ",
      "{fee_summary}, ",
      "{percent(affordable_project_share, accuracy = 0.1)} of records and ",
      "{percent(affordable_unit_share, accuracy = 0.1)} of proposed ADUs"
    )
  }
)

summary_text <- c(
  "# ADU affordability summary",
  "",
  "The historical dataset provides `AFF_ADUS` (minimum affordable ADUs). The replacement dataset provides `number_affordable_units_required`; it is mapped to the same `aff_adus` analysis field. These are application requirements, not counts of completed or occupied affordable units.",
  "",
  "## Headline",
  headline_lines,
  "",
  "## Notes",
  "- Records with a positive recorded affordable-unit requirement are counted as affordable projects.",
  "- The historical application and issued views end in March 2026. The replacement feed uses a different status vocabulary and currently has no rows labeled `Issued`; current `Pre-Certified` records are summarized separately.",
  "- The last historical submission is March 16 and the first current submission is March 31, 2026; the exported sources have no application records for March 17 to 30.",
  "- The current pre-certified subset includes rows whose status begins with `Pre-Certified`, including `Pre-Certified: admin adjust`. It is not added to the historical issued count.",
  "- Fee totals are recorded required amounts; they are not evidence that a fee was paid.",
  "- The replacement feed does not include the historical community-area or ADU-zone fields; those fields remain blank for current records."
)

write_lines(summary_text, file.path(output_dir, "affordability_summary.md"))
cat("\nHEADLINE\n")
print(headline, width = Inf)
