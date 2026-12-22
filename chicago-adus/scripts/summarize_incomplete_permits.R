#!/usr/bin/env Rscript

# List linked ADU permit families without a completion or occupancy record and
# summarize them by current status, age and ADU type. Run after
# track_application_construction.R.
suppressPackageStartupMessages({
  library(readr)
  library(dplyr)
  library(stringr)
  library(lubridate)
  library(tidyr)
})

script_path <- commandArgs(trailingOnly = FALSE) |>
  str_subset("^--file=") |> str_remove("^--file=") |> normalizePath(mustWork = TRUE)
source(file.path(dirname(script_path), "analysis_paths.R"))
root <- analysis_root(script_path)
output_dir <- analysis_output_dir(root)
as_of <- as.Date(str_match(basename(output_dir), "([0-9]{8})$")[, 2], "%Y%m%d")

candidates <- read_csv(file.path(output_dir, "construction_subsequent_candidates.csv"),
  col_types = cols(root_permit = col_character(), .default = col_guess()), guess_max = 1e5)

families <- candidates |>
  group_by(root_permit) |>
  summarise(
    address = first(address), issue_date = as.Date(first(issue_date)),
    permit_app_date = as.Date(first(permit_app_date)),
    permit_status = first(permit_status), permit_milestone = first(permit_milestone),
    permit_type = first(permit_type), scope_class = first(scope_class),
    coach_house = any(any_coach_house), legalization = any(any_legalization),
    completion = any(completion_recorded), subtotal_unpaid = first(subtotal_unpaid),
    vintages = paste(sort(unique(application_vintage)), collapse = "+"),
    adu_types = paste(sort(unique(na.omit(adu_type))), collapse = "+"),
    proposed_units = max(proposed_units, na.rm = TRUE),
    application_ids = paste(unique(application_id), collapse = ";"),
    work_description = first(work_description), .groups = "drop") |>
  mutate(
    days_since_issue = as.numeric(as_of - issue_date), issue_year = year(issue_date),
    group = case_when(
      completion ~ "Complete / CO",
      permit_status == "ACTIVE" & str_detect(permit_milestone, "FEE DUE") ~ "Active: fee due (not started)",
      permit_status == "ACTIVE" & str_detect(permit_milestone, "PENDING") ~ "Active: temp/partial occupancy",
      permit_status == "ACTIVE" ~ "Active: in inspections",
      permit_status == "EXPIRED" ~ "Expired",
      permit_status == "SUSPENDED" ~ "Suspended",
      TRUE ~ "Other/blank"))

incomplete <- filter(families, group != "Complete / CO")
write_csv(arrange(incomplete, group, issue_date), file.path(output_dir, "incomplete_linked_permits.csv"))

cat("Linked permit families:", nrow(families), "; not complete:", nrow(incomplete), "\n\n")
print(incomplete |> group_by(group) |>
  summarise(n = n(), median_days = median(days_since_issue),
    p25 = quantile(days_since_issue, .25), p75 = quantile(days_since_issue, .75),
    over_2yrs = sum(days_since_issue > 730), .groups = "drop") |> arrange(desc(n)), width = Inf)
cat("\n")
print(families |> count(issue_year, group) |>
  pivot_wider(names_from = group, values_from = n, values_fill = 0), width = Inf)
