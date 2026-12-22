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
permits_path <- adu_permits_path(root)

perm <- read_chicago_permits(permits_path) %>%
  mutate(
    permit_number = `PERMIT#`,
    issue_date = mdy(ISSUE_DATE),
    app_date = mdy(APPLICATION_START_DATE),
    street = str_squish(str_to_upper(paste(STREET_NUMBER, STREET_DIRECTION, STREET_NAME))),
    ward = suppressWarnings(as.integer(WARD)),
    work_text = str_squish(str_to_lower(paste(
      coalesce(PERMIT_TYPE, ""),
      coalesce(WORK_TYPE, ""),
      coalesce(WORK_DESCRIPTION, "")
    )))
  )

adu_permits <- perm %>%
  mutate(
    has_adu_text = str_detect(work_text, "adu|additional dwelling|accessory dwelling"),
    has_coach_house = str_detect(work_text, "coach house|backyard house"),
    has_basement = str_detect(work_text, "basement apartment|basement unit|garden unit|basement dwelling|garden apartment"),
    has_attic = str_detect(work_text, "attic apartment|attic unit|attic dwelling"),
    has_conversion = str_detect(work_text, "dwelling unit|conversion|convert"),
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
    strict_adu = possible_adu & explicit_adu_reference
  )

adu_review <- adu_permits %>%
  filter(possible_adu, !strict_adu)

adu_permits <- adu_permits %>%
  filter(strict_adu) %>%
  mutate(
    canonical_permit = coalesce(revises_permit, permit_number),
    backyard_units = if_else(has_coach_house, 1L, 0L),
    basement_units = if_else(has_basement, 1L, 0L),
    attic_units = if_else(has_attic, 1L, 0L),
    other_units = if_else(
      !has_coach_house & !has_basement & !has_attic & (has_adu_text | has_conversion),
      1L,
      0L
    ),
    inferred_units = backyard_units + basement_units + attic_units + other_units
  ) %>%
  arrange(street, canonical_permit, desc(is_revision), desc(issue_date), desc(app_date), desc(permit_number)) %>%
  group_by(street, canonical_permit) %>%
  slice(1) %>%
  ungroup()

cat("ADU-LIKE PERMITS\n")
cat("permits", n_distinct(adu_permits$canonical_permit), "\n")
cat("rows", nrow(adu_permits), "\n")
cat("inferred_units", sum(adu_permits$inferred_units, na.rm = TRUE), "\n")
cat("most_recent_issue_date", as.character(max(adu_permits$issue_date, na.rm = TRUE)), "\n\n")

cat("POSSIBLE BUT NOT EXPLICIT ADU PERMITS\n")
cat("permits", n_distinct(adu_review$permit_number), "\n")
cat("rows", nrow(adu_review), "\n\n")

cat("TYPE BREAKDOWN\n")
type_summary <- tibble(
  backyard_permits = sum(adu_permits$has_coach_house, na.rm = TRUE),
  backyard_units = sum(adu_permits$backyard_units, na.rm = TRUE),
  basement_permits = sum(adu_permits$has_basement, na.rm = TRUE),
  basement_units = sum(adu_permits$basement_units, na.rm = TRUE),
  attic_permits = sum(adu_permits$has_attic, na.rm = TRUE),
  attic_units = sum(adu_permits$attic_units, na.rm = TRUE),
  other_permits = sum(adu_permits$other_units > 0, na.rm = TRUE),
  other_units = sum(adu_permits$other_units, na.rm = TRUE)
) 
print(type_summary, width = Inf)
cat("\n")

cat("WARD BREAKDOWN\n")
ward_summary <- adu_permits %>%
  group_by(ward) %>%
  summarise(
    permits = n_distinct(permit_number),
    dwelling_units = sum(inferred_units, na.rm = TRUE),
    basement_units = sum(basement_units, na.rm = TRUE),
    backyard_units = sum(backyard_units, na.rm = TRUE),
    other_units = sum(other_units, na.rm = TRUE),
    .groups = "drop"
  ) %>%
  arrange(desc(permits), ward)
print(ward_summary, n = 60)
cat("\n")

cat("SAMPLE ADU-LIKE PERMITS\n")
adu_permits %>%
  select(
    permit_number,
    canonical_permit,
    is_revision,
    revises_permit,
    issue_date,
    ward,
    street,
    WORK_TYPE,
    WORK_DESCRIPTION,
    has_adu_text,
    has_coach_house,
    has_basement,
    has_attic,
    other_units
  ) %>%
  arrange(desc(issue_date), permit_number) %>%
  head(50) %>%
  print(n = 50, width = Inf)

cat("\nFULL DESCRIPTION SAMPLE\n")
sample_rows <- adu_permits %>%
  arrange(desc(issue_date), permit_number) %>%
  select(
    permit_number,
    canonical_permit,
    is_revision,
    revises_permit,
    issue_date,
    ward,
    street,
    WORK_DESCRIPTION
  ) %>%
  head(25)

for (i in seq_len(nrow(sample_rows))) {
  row <- sample_rows[i, ]
  cat("---\n")
  cat("Issue date:", as.character(row$issue_date), "\n")
  cat("Permit:", row$permit_number, "\n")
  cat("Canonical:", row$canonical_permit, "\n")
  cat("Revision:", row$is_revision, "\n")
  cat("Revises permit:", coalesce(row$revises_permit, ""), "\n")
  cat("Ward:", row$ward, "\n")
  cat("Address:", row$street, "\n")
  cat("Description:", row$WORK_DESCRIPTION, "\n")
}

cat("\nPOSSIBLE ADU REVIEW SAMPLE\n")
review_rows <- adu_review %>%
  arrange(desc(issue_date), permit_number) %>%
  select(
    permit_number,
    issue_date,
    ward,
    street,
    WORK_DESCRIPTION
  ) %>%
  head(20)

for (i in seq_len(nrow(review_rows))) {
  row <- review_rows[i, ]
  cat("---\n")
  cat("Issue date:", as.character(row$issue_date), "\n")
  cat("Permit:", row$permit_number, "\n")
  cat("Ward:", row$ward, "\n")
  cat("Address:", row$street, "\n")
  cat("Description:", row$WORK_DESCRIPTION, "\n")
}
