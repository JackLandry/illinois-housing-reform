#!/usr/bin/env Rscript

# Classify permits issued at the same address after each incomplete linked ADU
# permit, or citing its number. A later reinstatement, revision or replacement
# permit can mean the project continued under another number; later trade work
# is weaker evidence. Run after download_later_permits.py.
suppressPackageStartupMessages({
  library(readr)
  library(dplyr)
  library(stringr)
  library(tidyr)
})

script_path <- commandArgs(trailingOnly = FALSE) |>
  str_subset("^--file=") |> str_remove("^--file=") |> normalizePath(mustWork = TRUE)
source(file.path(dirname(script_path), "analysis_paths.R"))
root <- analysis_root(script_path)
output_dir <- analysis_output_dir(root)
permits_path <- latest_dated_file(root, "Building_Permits_Incomplete_ADU_Addresses")
stopifnot(!is.null(permits_path))

incomplete <- read_csv(file.path(output_dir, "incomplete_linked_permits.csv"),
  col_types = cols(root_permit = col_character(), .default = col_guess()), guess_max = 1e5)
families <- read_csv(file.path(output_dir, "construction_permit_projects.csv"),
  col_types = cols(root_permit = col_character(), .default = col_guess()), guess_max = 1e5)
permits <- read_csv(permits_path, col_types = cols(.default = col_character())) |>
  transmute(permit_number = `PERMIT#`, issue_date = as.Date(str_sub(ISSUE_DATE, 1, 10)),
    app_date = as.Date(str_sub(APPLICATION_START_DATE, 1, 10)),
    address = str_squish(paste(STREET_NUMBER, coalesce(STREET_DIRECTION, ""), STREET_NAME)),
    permit_type = PERMIT_TYPE, permit_status = PERMIT_STATUS, permit_milestone = PERMIT_MILESTONE,
    work_description = str_squish(WORK_DESCRIPTION), text = str_to_lower(coalesce(WORK_DESCRIPTION, "")))

# Permits already grouped into each family by the construction tracker.
members <- families |>
  transmute(root_permit, member = str_split(permit_numbers, ";\\s*")) |>
  unnest(member) |> bind_rows(transmute(families, root_permit, member = root_permit)) |> distinct()

roots <- incomplete |>
  select(root_permit, group, root_issue = issue_date, days_since_issue, adu_type = adu_types,
    root_status = permit_status, root_milestone = permit_milestone) |>
  left_join(select(permits, root_permit = permit_number, root_address = address), by = "root_permit")
stopifnot(!anyNA(roots$root_address))

same_address <- roots |>
  inner_join(permits, by = c(root_address = "address"), relationship = "many-to-many") |>
  filter(coalesce(app_date, issue_date) > root_issue | issue_date > root_issue)
citing <- roots |>
  cross_join(select(permits, permit_number, cites_text = text)) |>
  filter(str_detect(cites_text, fixed(root_permit))) |>
  select(root_permit, permit_number)
later <- bind_rows(same_address |> select(root_permit, permit_number),
    citing) |>
  distinct() |>
  anti_join(members, by = c(root_permit = "root_permit", permit_number = "member")) |>
  filter(permit_number != root_permit) |>
  left_join(roots, by = "root_permit") |>
  left_join(permits, by = "permit_number") |>
  mutate(
    cites_root = str_detect(text, fixed(root_permit)),
    adu_scope = str_detect(text, "\\badu\\b|a\\.\\s*d\\.\\s*u|(additional|accessory) dwelling|coach[ -]?house|basement (unit|apartment|dwelling)|garden (unit|apartment)"),
    unit_scope = str_detect(text, "(convert|conversion|legaliz|add|new).{0,40}dwelling units?|\\b[0-9]+ (d\\.?u\\.?|dwelling units?) to [0-9]+"),
    # Contractor-change filings ("FOR PERMIT ...: REPLACEMENT ... CONTRACTOR")
    # are administrative; their COMPLETE status says nothing about the work.
    contractor_change = cites_root & str_detect(text, "contractor|\\bgc\\b") &
      (str_detect(text, "^for permit") | !str_detect(text,
        "dwelling|\\bunits?\\b|layout|as[- ]built|reconfigur|\\badd(ing)?\\b|alternat|pvc|code approval|basement|design|plans")),
    category = case_when(
      cites_root & (str_detect(text, "reinstat") | str_detect(permit_type, "REINSTATE")) ~ "1 Reinstates this permit",
      contractor_change ~ "3 Contractor change on this permit",
      cites_root ~ "2 Revision or companion permit citing this one",
      str_detect(permit_type, "REINSTATE") ~ "4 Reinstates another permit at address",
      str_detect(permit_type, "NEW CONSTRUCTION|RENOVATION") & (adu_scope | unit_scope) ~ "5 Replacement ADU/unit permit",
      str_detect(permit_type, "WRECKING|DEMOLITION") ~ "7 Demolition",
      str_detect(permit_type, "NEW CONSTRUCTION|RENOVATION|PORCH") ~ "6 Other major work",
      TRUE ~ "8 Trade or minor (electrical, plumbing, express/easy)"),
    later_complete = permit_status == "COMPLETE" & !contractor_change) |>
  arrange(root_permit, category, issue_date)

other_complete <- families |>
  filter(completion_recorded) |>
  select(address_key, other_complete_root = root_permit) |>
  inner_join(select(families, address_key, root_permit), by = "address_key", relationship = "many-to-many") |>
  filter(other_complete_root != root_permit) |>
  group_by(root_permit) |>
  summarise(other_complete_adu_permit = paste(sort(unique(other_complete_root)), collapse = "; "), .groups = "drop")

per_root <- roots |>
  left_join(later |> group_by(root_permit) |>
    summarise(later_permits = n(), strongest_later = min(category),
      later_complete = sum(later_complete, na.rm = TRUE),
      later_permit_numbers = paste(permit_number, collapse = "; "), .groups = "drop"), by = "root_permit") |>
  left_join(other_complete, by = "root_permit") |>
  mutate(later_permits = coalesce(later_permits, 0L),
    strongest_later = coalesce(strongest_later, "9 No later permit"),
    strongest_later = if_else(!is.na(other_complete_adu_permit) & strongest_later >= "5",
      "0 Other ADU permit at address complete", strongest_later))

write_csv(select(later, root_permit, group, root_address, root_issue, permit_number, category,
    issue_date, permit_type, permit_status, permit_milestone, work_description),
  file.path(output_dir, "later_permits_at_incomplete_addresses.csv"))
write_csv(per_root, file.path(output_dir, "incomplete_permits_later_activity.csv"))

summary <- per_root |> count(group, strongest_later) |>
  pivot_wider(names_from = group, values_from = n, values_fill = 0) |> arrange(strongest_later)
write_csv(summary, file.path(output_dir, "incomplete_permits_later_activity_summary.csv"))
print(summary, width = Inf)

# Carry the later-permit evidence onto the manual-review sheet, if one exists.
review_path <- file.path(output_dir, "incomplete_permits_review_sample.csv")
if (file.exists(review_path)) {
  review <- read_csv(review_path, col_types = cols(root_permit = col_character(), .default = col_guess())) |>
    select(-any_of(c("later_permits", "strongest_later", "later_complete", "later_permit_numbers"))) |>
    left_join(select(per_root, root_permit, later_permits, strongest_later, later_complete,
      later_permit_numbers), by = "root_permit") |>
    relocate(later_permits, strongest_later, later_complete, later_permit_numbers, .before = reviewer_built)
  write_csv(review, review_path)
}
cat("\nLater permits found:", nrow(later), "across", n_distinct(later$root_permit), "of", nrow(roots), "incomplete permits\n")
