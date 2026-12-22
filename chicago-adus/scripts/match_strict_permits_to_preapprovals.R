#!/usr/bin/env Rscript
# Purpose: Match preapproval applications to related building permits using the documented strict matching rules.
# Inputs: Observed application and permit snapshots, cleaned applications and property/site links.
# Outputs: matched application/permit audit tables and match summary under the dated processed folder.
# Pipeline: rebuild_inputs.sh build; also run independently for matching diagnostics.
# Supports: chicago-adus/README.md. Run: Rscript chicago-adus/scripts/match_strict_permits_to_preapprovals.R.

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
permits_path <- adu_permits_path(root)

normalize_street_name <- function(x) {
  x %>%
    str_to_upper() %>%
    str_replace_all("\\bAV\\b|\\bAVE\\b|\\bAVENUE\\b", "AVE") %>%
    str_replace_all("\\bBV\\b|\\bBLVD\\b|\\bBOULEVARD\\b", "BLVD") %>%
    str_replace_all("\\bST\\b|\\bSTREET\\b", "ST") %>%
    str_replace_all("\\bRD\\b|\\bROAD\\b", "RD") %>%
    str_replace_all("\\bDR\\b|\\bDRIVE\\b", "DR") %>%
    str_replace_all("\\bPL\\b|\\bPLACE\\b", "PL") %>%
    str_replace_all("\\bCT\\b|\\bCOURT\\b", "CT") %>%
    str_replace_all("\\bLN\\b|\\bLANE\\b", "LN") %>%
    str_replace_all("\\bPKWY\\b|\\bPARKWAY\\b", "PKWY") %>%
    str_replace_all("\\bTER\\b|\\bTERRACE\\b", "TER") %>%
    str_replace_all("\\bHWY\\b|\\bHIGHWAY\\b", "HWY") %>%
    str_replace_all("\\s+", " ") %>%
    str_squish()
}

street_root <- function(x) {
  x %>%
    normalize_street_name() %>%
    str_remove("\\s+(AVE|BLVD|ST|RD|DR|PL|CT|LN|PKWY|TER|HWY)$") %>%
    str_squish()
}

issued_historical <- read_csv(file.path(output_dir, "issued_clean.csv"), show_col_types = FALSE) %>%
  mutate(preapproval_stage = "issued_historical")
current_pre_certified_path <- file.path(output_dir, "pre_certified_current_clean.csv")
current_pre_certified <- if (file.exists(current_pre_certified_path)) {
  read_csv(current_pre_certified_path, show_col_types = FALSE) %>%
    mutate(preapproval_stage = "pre_certified_current")
} else {
  NULL
}
preapprovals <- bind_rows(issued_historical, current_pre_certified) %>%
  mutate(
    issue_id = id,
    preapproval_date = as.Date(submission_date),
    street_number_chr = as.character(street_number),
    street_direction_chr = str_to_upper(street_direction),
    street_name_norm = normalize_street_name(street_name),
    street_root = street_root(street_name),
    address_key = str_squish(str_to_upper(paste(street_number_chr, street_direction_chr, street_name_norm)))
  )

perm <- read_chicago_permits(permits_path) %>%
  mutate(
    permit_number = `PERMIT#`,
    issue_date = mdy(ISSUE_DATE),
    app_date = mdy(APPLICATION_START_DATE),
    ward = suppressWarnings(as.integer(WARD)),
    street_number_chr = as.character(STREET_NUMBER),
    street_direction_chr = str_to_upper(STREET_DIRECTION),
    street_name_norm = normalize_street_name(STREET_NAME),
    street_root = street_root(STREET_NAME),
    address_key = str_squish(str_to_upper(paste(street_number_chr, street_direction_chr, street_name_norm))),
    work_text = str_squish(str_to_lower(paste(
      coalesce(PERMIT_TYPE, ""),
      coalesce(WORK_TYPE, ""),
      coalesce(WORK_DESCRIPTION, "")
    ))),
    has_adu_text = str_detect(work_text, "adu|additional dwelling|accessory dwelling"),
    has_coach_house = str_detect(work_text, "coach house|backyard house"),
    has_basement = str_detect(work_text, "basement apartment|basement unit|garden unit|basement dwelling|garden apartment"),
    has_attic = str_detect(work_text, "attic apartment|attic unit|attic dwelling"),
    explicit_adu_reference = str_detect(
      work_text,
      "adu|additional dwelling unit|accessory dwelling|per adu ordinance|adu north zone|adu pilot program|city of chicago adu"
    ),
    revises_permit = str_match(
      str_to_lower(coalesce(WORK_DESCRIPTION, "")),
      "revision to permit\\s*#?\\s*([a-z0-9]+)"
    )[, 2],
    is_revision = !is.na(revises_permit),
    has_positive_action = str_detect(
      work_text,
      "new adu|add 1 du|add\\s+[0-9]+\\s+du|additional dwelling unit|new additional dwelling unit|proposed.*adu|erect.*coach house|new.*coach house|build.*coach house|include 1 dwelling unit|adding unit|convert.*to.*[0-9]+\\s*d\\.u\\.|convert.*to.*[0-9]+\\s*du|convert.*into.*dwelling unit|legalize.*garden unit|legalize.*basement unit|basement buildout.*dwelling unit"
    ),
    has_negative_action = str_detect(
      work_text,
      "wreck|remove|demol|deconvert|remove.*unit|coach house only|replace.*coach house|fire damage repair|repair only|tuckpoint|masonry repair|replace exterior windows|replace windows and doors|pergola|roof deck|cannabis dispensary|retail"
    ),
    is_adu_like = has_adu_text | has_coach_house | has_basement | has_attic,
    possible_adu = is_adu_like & has_positive_action & !has_negative_action,
    strict_adu = possible_adu & explicit_adu_reference,
    canonical_permit = coalesce(revises_permit, permit_number)
  ) %>%
  filter(strict_adu) %>%
  arrange(address_key, canonical_permit, desc(is_revision), desc(issue_date), desc(app_date), desc(permit_number)) %>%
  group_by(address_key, canonical_permit) %>%
  slice(1) %>%
  ungroup()

joined_exact <- preapprovals %>%
  inner_join(perm, by = "address_key", relationship = "many-to-many") %>%
  mutate(
    days_from_preapproval_to_permit_app = as.numeric(app_date - preapproval_date),
    days_from_preapproval_to_permit_issue = as.numeric(issue_date - preapproval_date)
  )

joined_fuzzy <- preapprovals %>%
  select(issue_id, preapproval_stage, address, preapproval_date, street_number_chr, street_direction_chr, street_root) %>%
  inner_join(
    perm %>%
      select(canonical_permit, permit_number, issue_date, app_date, ward, WORK_DESCRIPTION, address_key, street_number_chr, street_direction_chr, street_root),
    by = c("street_number_chr", "street_direction_chr"),
    relationship = "many-to-many"
  ) %>%
  mutate(
    root_distance = mapply(function(a, b) as.integer(adist(a, b)), street_root.x, street_root.y),
    days_from_preapproval_to_permit_issue = as.numeric(issue_date - preapproval_date)
  ) %>%
  filter(root_distance <= 2) %>%
  anti_join(joined_exact %>% distinct(issue_id, canonical_permit), by = c("issue_id", "canonical_permit"))

# Preserve the original algorithm for comparison and export its full results.
# These are candidate address associations, including matches outside the date
# window; they are not verified application-to-project links.
write_csv(perm, file.path(output_dir, "legacy_strict_adu_permits.csv"), na = "")
write_csv(joined_exact, file.path(output_dir, "legacy_exact_permit_matches.csv"), na = "")
write_csv(joined_fuzzy, file.path(output_dir, "legacy_fuzzy_permit_matches.csv"), na = "")
legacy_summary <- tibble(
  metric = c("preapproval_records_for_match", "strict_permits",
    "preapproval_records_with_exact_normalized_address_match",
    "preapproval_records_matching_exact_within_365_days_issue"),
  value = c(nrow(preapprovals), nrow(perm), n_distinct(joined_exact$issue_id),
    n_distinct(joined_exact$issue_id[
      !is.na(joined_exact$days_from_preapproval_to_permit_issue) &
      joined_exact$days_from_preapproval_to_permit_issue >= -30 &
      joined_exact$days_from_preapproval_to_permit_issue <= 365]))
)
write_csv(legacy_summary, file.path(output_dir, "legacy_matching_summary.csv"), na = "")

cat("SUMMARY\n")
cat("preapproval_records_for_match", nrow(preapprovals), "\n")
cat("strict_permits", nrow(perm), "\n")
cat("strict_permits_matching_exact_normalized_address", n_distinct(joined_exact$canonical_permit), "\n")
cat("preapproval_records_with_exact_normalized_address_match", n_distinct(joined_exact$issue_id), "\n")
cat("strict_permits_with_fuzzy_same_number_direction_match", n_distinct(joined_fuzzy$canonical_permit), "\n")
cat("preapproval_records_with_fuzzy_same_number_direction_match", n_distinct(joined_fuzzy$issue_id), "\n")
cat("strict_permits_with_any_exact_or_fuzzy_match", n_distinct(c(joined_exact$canonical_permit, joined_fuzzy$canonical_permit)), "\n")
cat("preapproval_records_with_any_exact_or_fuzzy_match", n_distinct(c(joined_exact$issue_id, joined_fuzzy$issue_id)), "\n")
cat(
  "strict_permits_matching_exact_within_365_days_issue",
  n_distinct(joined_exact$canonical_permit[
    !is.na(joined_exact$days_from_preapproval_to_permit_issue) &
      joined_exact$days_from_preapproval_to_permit_issue >= -30 &
      joined_exact$days_from_preapproval_to_permit_issue <= 365
  ]),
  "\n"
)
cat(
  "preapproval_records_matching_exact_within_365_days_issue",
  n_distinct(joined_exact$issue_id[
    !is.na(joined_exact$days_from_preapproval_to_permit_issue) &
      joined_exact$days_from_preapproval_to_permit_issue >= -30 &
      joined_exact$days_from_preapproval_to_permit_issue <= 365
  ]),
  "\n\n"
)

cat("MATCH COVERAGE BY PREAPPROVAL STATUS SOURCE\n")
preapprovals %>%
  group_by(preapproval_stage) %>%
  summarise(preapproval_records = n_distinct(issue_id), .groups = "drop") %>%
  left_join(
    joined_exact %>%
      group_by(preapproval_stage) %>%
      summarise(exact_address_matches = n_distinct(issue_id), .groups = "drop"),
    by = "preapproval_stage"
  ) %>%
  left_join(
    joined_fuzzy %>%
      group_by(preapproval_stage) %>%
      summarise(fuzzy_address_matches = n_distinct(issue_id), .groups = "drop"),
    by = "preapproval_stage"
  ) %>%
  mutate(across(c(exact_address_matches, fuzzy_address_matches), ~ coalesce(.x, 0L))) %>%
  print(width = Inf)

cat("MATCHED WITHIN 365 DAYS\n")
joined_exact %>%
  filter(
    !is.na(days_from_preapproval_to_permit_issue),
    days_from_preapproval_to_permit_issue >= -30,
    days_from_preapproval_to_permit_issue <= 365
  ) %>%
  transmute(
    address,
    preapproval_stage,
    preapproval_date,
    permit_number,
    canonical_permit,
    app_date,
    issue_date,
    days_from_preapproval_to_permit_issue,
    work_description = WORK_DESCRIPTION
  ) %>%
  arrange(desc(issue_date), address) %>%
  head(30) %>%
  print(n = 30, width = Inf)

cat("\nFUZZY MATCH SAMPLE\n")
joined_fuzzy %>%
  transmute(
    address,
    preapproval_stage,
    permit_number,
    canonical_permit,
    permit_address = address_key,
    root_distance,
    issue_date,
    work_description = WORK_DESCRIPTION
  ) %>%
  arrange(root_distance, desc(issue_date), address) %>%
  head(20) %>%
  print(n = 20, width = Inf)

cat("\nSTRICT PERMITS WITH NO ISSUED OR PRE-CERTIFIED ADDRESS MATCH SAMPLE\n")
perm %>%
  anti_join(
    bind_rows(
      joined_exact %>% distinct(canonical_permit),
      joined_fuzzy %>% distinct(canonical_permit)
    ),
    by = "canonical_permit"
  ) %>%
  transmute(
    issue_date,
    permit_number,
    canonical_permit,
    address_key,
    ward,
    WORK_DESCRIPTION
  ) %>%
  arrange(desc(issue_date), address_key) %>%
  head(20) %>%
  print(n = 20, width = Inf)
