#!/usr/bin/env Rscript

# Draw a stratified manual-review sample of incomplete linked ADU permits,
# balancing coach houses and in-building units within each status stratum and
# adding legalization cases. Run after summarize_incomplete_permits.R; the
# fixed seed keeps the sample stable for a given processed directory.
suppressPackageStartupMessages({
  library(readr)
  library(dplyr)
  library(stringr)
  library(purrr)
})

script_path <- commandArgs(trailingOnly = FALSE) |>
  str_subset("^--file=") |> str_remove("^--file=") |> normalizePath(mustWork = TRUE)
source(file.path(dirname(script_path), "analysis_paths.R"))
root <- analysis_root(script_path)
output_dir <- analysis_output_dir(root)

incomplete <- read_csv(file.path(output_dir, "incomplete_linked_permits.csv"), show_col_types = FALSE) |>
  mutate(
    type = if_else(str_detect(adu_types, "coach|Coach"), "Coach house", "In-building/conversion"),
    stratum = case_when(
      group == "Expired" ~ "Expired",
      group == "Suspended" ~ "Suspended",
      group == "Active: in inspections" & days_since_issue > 730 ~ "Active >2 yrs in inspections",
      group == "Active: in inspections" ~ "Active <2 yrs in inspections",
      group == "Active: fee due (not started)" & days_since_issue > 90 ~ "Fee due >90 days",
      TRUE ~ group))

set.seed(20261028)
quota <- c("Expired" = 8, "Suspended" = 6, "Active >2 yrs in inspections" = 5,
  "Active <2 yrs in inspections" = 3, "Fee due >90 days" = 2,
  "Active: temp/partial occupancy" = 3, "Other/blank" = 3)
sample_rows <- incomplete |>
  filter(stratum %in% names(quota)) |>
  group_by(stratum, type) |> group_split() |> map_dfr(~.x) |>
  group_by(stratum) |>
  group_modify(~{
    n <- min(quota[[.y$stratum]], nrow(.x))
    # Alternate ADU types so each stratum mixes coach houses and in-building units.
    .x |> mutate(r = runif(n())) |> arrange(r) |> group_by(type) |>
      mutate(k = row_number()) |> ungroup() |> arrange(k, r) |> head(n)
  }) |> ungroup()
legalizations <- incomplete |>
  filter(legalization, !root_permit %in% sample_rows$root_permit) |>
  slice_sample(n = 3) |> mutate(stratum = paste0(stratum, " (legalization)"))

review <- bind_rows(sample_rows, legalizations) |>
  mutate(stratum = factor(stratum, levels = unique(c(names(quota), unique(legalizations$stratum))))) |>
  arrange(stratum, issue_date) |>
  transmute(review_id = row_number(), stratum, address, adu_type = type, proposed_units,
    application_ids, root_permit, permit_type, issue_date, days_since_issue, permit_status,
    permit_milestone, legalization, subtotal_unpaid, work_description = str_squish(work_description),
    permit_api_url = paste0("https://data.cityofchicago.org/resource/ydr8-5enu.json?permit_=", root_permit),
    building_records_lookup = "https://webapps1.chicago.gov/buildingrecords/",
    reviewer_built = NA_character_, reviewer_evidence = NA_character_, reviewer_notes = NA_character_)
write_csv(review, file.path(output_dir, "incomplete_permits_review_sample.csv"))
cat(nrow(review), "review rows written\n")
