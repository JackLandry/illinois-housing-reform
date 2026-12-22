#!/usr/bin/env Rscript

suppressPackageStartupMessages({
  library(readr)
  library(dplyr)
  library(stringr)
  library(lubridate)
})

script_path <- commandArgs(trailingOnly = FALSE) %>%
  str_subset("^--file=") %>%
  str_remove("^--file=") %>%
  normalizePath(mustWork = TRUE)
source(file.path(dirname(script_path), "analysis_paths.R"))
root <- analysis_root(script_path)
output_dir <- analysis_output_dir(root)
permits_path <- latest_dated_file(root, "Building_Permits", "Building_Permits_20260405.csv")

adu <- read_csv(file.path(output_dir, "applications_clean.csv"), show_col_types = FALSE, guess_max = Inf) %>%
  mutate(
    address_key = str_squish(str_to_upper(paste(street_number, street_direction, street_name))),
    submission_date = as.Date(submission_date)
  )

perm <- read_chicago_permits(permits_path) %>%
  mutate(
    address_key = str_squish(str_to_upper(paste(STREET_NUMBER, STREET_DIRECTION, STREET_NAME))),
    application_start_date = mdy(APPLICATION_START_DATE),
    issue_date = mdy(ISSUE_DATE),
    work_text = str_to_lower(str_squish(paste(coalesce(WORK_TYPE, ""), coalesce(WORK_DESCRIPTION, ""), coalesce(PERMIT_TYPE, ""))))
  )

matched_addresses <- intersect(unique(adu$address_key), unique(perm$address_key))

cat("ADDRESS MATCH COVERAGE\n")
cat("adu_records", nrow(adu), "\n")
cat("adu_unique_addresses", n_distinct(adu$address_key), "\n")
cat("permit_unique_addresses", n_distinct(perm$address_key), "\n")
cat("matched_unique_addresses", length(matched_addresses), "\n")
cat("adu_records_with_any_address_match", sum(adu$address_key %in% matched_addresses), "\n\n")

cat("TEXT TERM COUNTS IN PERMITS\n")
terms <- c("adu", "additional dwelling", "accessory dwelling", "coach house", "basement apartment", "attic apartment", "dwelling unit", "convert", "conversion")
for (term in terms) {
  cat(term, sum(str_detect(perm$work_text, fixed(term))), "\n")
}
cat("\n")

cat("SAMPLE DIRECT ADU-LIKE PERMIT TEXT\n")
perm %>%
  filter(str_detect(work_text, "adu|additional dwelling|accessory dwelling|coach house")) %>%
  select(`PERMIT#`, APPLICATION_START_DATE, ISSUE_DATE, STREET_NUMBER, STREET_DIRECTION, STREET_NAME, WORK_TYPE, WORK_DESCRIPTION) %>%
  head(20) %>%
  print(n = 20)
cat("\n")

joined <- adu %>%
  inner_join(
    perm %>%
      select(address_key, `PERMIT#`, application_start_date, issue_date, WORK_TYPE, WORK_DESCRIPTION, work_text),
    by = "address_key"
  ) %>%
  mutate(app_to_permit_days = as.numeric(application_start_date - submission_date))

cat("DATE-WINDOW MATCH COVERAGE AFTER ADDRESS JOIN\n")
date_summary <- joined %>%
  summarise(
    adu_records_with_address_match = n_distinct(id),
    joined_rows = n(),
    matched_rows_within_180 = sum(!is.na(app_to_permit_days) & between(app_to_permit_days, -30, 180)),
    matched_rows_within_365 = sum(!is.na(app_to_permit_days) & between(app_to_permit_days, -30, 365)),
    matched_adu_records_within_180 = n_distinct(id[!is.na(app_to_permit_days) & between(app_to_permit_days, -30, 180)]),
    matched_adu_records_within_365 = n_distinct(id[!is.na(app_to_permit_days) & between(app_to_permit_days, -30, 365)]),
    matched_adu_records_within_180_adu_like = n_distinct(id[!is.na(app_to_permit_days) & between(app_to_permit_days, -30, 180) & str_detect(work_text, "adu|additional dwelling|accessory dwelling|coach house|basement apartment|attic apartment|dwelling unit|convert|conversion")]),
    matched_adu_records_within_365_adu_like = n_distinct(id[!is.na(app_to_permit_days) & between(app_to_permit_days, -30, 365) & str_detect(work_text, "adu|additional dwelling|accessory dwelling|coach house|basement apartment|attic apartment|dwelling unit|convert|conversion")])
  )
print(date_summary, width = Inf)
cat("\n")

cat("SAMPLE ADDRESS+DATE MATCHES WITHIN 180 DAYS\n")
joined %>%
  filter(!is.na(app_to_permit_days), between(app_to_permit_days, -30, 180)) %>%
  select(id, address, submission_date, `PERMIT#`, application_start_date, issue_date, WORK_TYPE, WORK_DESCRIPTION, app_to_permit_days) %>%
  head(20) %>%
  print(n = 20)
cat("\n")

cat("SAMPLE ADDRESS+DATE MATCHES WITH ADU-LIKE TEXT\n")
joined %>%
  filter(!is.na(app_to_permit_days), between(app_to_permit_days, -30, 365), str_detect(work_text, "adu|additional dwelling|accessory dwelling|coach house|dwelling unit|conversion")) %>%
  select(id, address, submission_date, `PERMIT#`, application_start_date, issue_date, WORK_TYPE, WORK_DESCRIPTION, app_to_permit_days) %>%
  head(20) %>%
  print(n = 20)
