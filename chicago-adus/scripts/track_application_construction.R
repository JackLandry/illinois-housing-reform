#!/usr/bin/env Rscript
# Purpose: Select permit-linked application projects as assumed ADU construction and preserve unit/matching uncertainty.
# Inputs: Observed applications, permit families and assessor/site links; construction date and selected application are explicit proxies/rules, not verified occupancy.
# Outputs: construction_assumed_projects.csv, status/audit tables and construction summary under processed_YYYYMMDD/.
# Pipeline: rebuild_inputs.sh build.
# Supports: chicago-adus/README.md and the current Chicago ADU panel input. Run: Rscript chicago-adus/scripts/track_application_construction.R.

# Address-based candidate links and observed permit milestones. The legacy
# matching script remains available for comparisons with earlier runs.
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
permits_path <- adu_permits_path(root)
snapshot <- str_match(basename(permits_path), "_([0-9]{8})\\.csv$")[, 2]
as_of <- as.Date(snapshot, "%Y%m%d")

normalize_street <- function(x) {
  value <- str_squish(str_replace_all(str_to_upper(coalesce(x, "")), "[.,]", ""))
  replacements <- c(AV = "AVE", AVENUE = "AVE", BV = "BLVD", BOULEVARD = "BLVD",
    STREET = "ST", ROAD = "RD", DRIVE = "DR", PLACE = "PL", COURT = "CT",
    LANE = "LN", PARKWAY = "PKWY", TERRACE = "TER", HIGHWAY = "HWY")
  for (from in names(replacements)) {
    value <- str_replace_all(value, paste0("\\b", from, "\\b"), replacements[[from]])
  }
  value
}
make_address <- function(number, direction, street) {
  str_squish(paste(coalesce(as.character(number), ""),
    str_to_upper(coalesce(direction, "")), normalize_street(street)))
}
evidence <- function(status, milestone) {
  case_when(
    milestone == "CERTIFICATE OF OCCUPANCY ISSUED" ~ "Occupancy certificate recorded",
    milestone == "COMPLETE" | status == "COMPLETE" ~ "Permit marked complete",
    milestone == "POST CONSTRUCTION FILING" ~ "Post construction filing",
    str_detect(milestone, "TEMPORARY OR PARTIAL OCCUPANCY") ~ "Temporary or partial occupancy recorded",
    str_detect(milestone, "INSPECTIONS|FINAL INSPECTION") ~ "Inspection stage recorded",
    milestone == "INSPECTION ELIGIBLE" ~ "Inspection eligible",
    milestone == "PERMIT ISSUED (FEE DUE)" ~ "Permit fee due",
    milestone %in% c("CANCELLED", "DENIED", "STOP WORK", "EXPIRED", "SUSPENDED") |
      status %in% c("CANCELLED", "REVOKED", "EXPIRED", "SUSPENDED") ~ "Adverse or inactive status",
    TRUE ~ "Permit without construction milestone"
  )
}
is_completion <- function(x) x %in% c("Occupancy certificate recorded", "Permit marked complete")

apps <- read_csv(file.path(output_dir, "applications_clean.csv"), show_col_types = FALSE, guess_max = Inf) |>
  transmute(
    application_key = paste(source_dataset_id, id, sep = ":"), application_id = id,
    application_vintage, status, submission_date = as.Date(submission_date),
    address, street_number = as.character(street_number),
    street_direction = str_to_upper(street_direction), street_name,
    address_key = make_address(street_number, street_direction, street_name),
    street_root = str_remove(normalize_street(street_name), " (AVE|BLVD|ST|RD|DR|PL|CT|LN|PKWY|TER|HWY)$"),
    latitude, longitude, adu_type, proposed_units = new_adus,
    in_approved_subset = status == "Issued" | str_detect(status, "^Pre-Certified"),
    followup_days = as.integer(as_of - submission_date),
    submission_year = year(submission_date)
  )
stopifnot(!anyDuplicated(apps$application_key), !any(is.na(apps$submission_date)))

raw_permits <- read_chicago_permits(permits_path)
stopifnot(nrow(problems(raw_permits)) == 0L)
all_permits <- raw_permits |>
  transmute(
    permit_number = .data[["PERMIT#"]],
    permit_app_date = mdy(APPLICATION_START_DATE), issue_date = mdy(ISSUE_DATE),
    permit_status = str_to_upper(coalesce(PERMIT_STATUS, "")),
    permit_milestone = str_to_upper(coalesce(PERMIT_MILESTONE, "")),
    permit_type = PERMIT_TYPE, work_type = WORK_TYPE, work_description = WORK_DESCRIPTION,
    subtotal_paid = SUBTOTAL_PAID, subtotal_unpaid = SUBTOTAL_UNPAID, pin_list = PIN_LIST,
    street_number = STREET_NUMBER, street_direction = str_to_upper(STREET_DIRECTION),
    street_name = STREET_NAME,
    address_key = make_address(STREET_NUMBER, STREET_DIRECTION, STREET_NAME),
    street_root = str_remove(normalize_street(STREET_NAME), " (AVE|BLVD|ST|RD|DR|PL|CT|LN|PKWY|TER|HWY)$"),
    latitude = LATITUDE, longitude = LONGITUDE,
    work_text = str_to_lower(coalesce(WORK_DESCRIPTION, "")),
    explicit_adu = str_detect(work_text, "\\badu\\b|\\ba\\.\\s*d\\.\\s*u\\b|\\b(additional|accessory) dwelling units?\\b"),
    coach_house = str_detect(work_text, "coach[ -]?house|backyard house|carriage house"),
    full_plan = str_detect(coalesce(PERMIT_TYPE, ""), "NEW CONSTRUCTION|RENOVATION/ALTERATION"),
    legalization = str_detect(work_text, "legaliz|unpermitted|illegal.*(unit|apartment)|existing non.?conforming.*unit"),
    separate_adu_permit = str_detect(work_text,
      "(?:\\badu\\b|coach house).{0,20}(?:under|on)\\s+(?:a\\s+)?separate\\s+(?:building\\s+)?permit"),
    adu_removal_only = explicit_adu &
      str_detect(work_text, "(?:remov(?:al|e|ing)|reoval|eliminat(?:e|ion))\\s+(?:of\\s+)?(?:an?\\s+)?(?:existing\\s+)?(?:basement\\s+|attic\\s+)?(?:adu|accessory dwelling unit|additional dwelling unit)|(?:deconvert|deconversion).{0,60}(?:adu|accessory dwelling unit|additional dwelling unit).{0,30}(?:storage|no occupancy)") &
      !str_detect(work_text, "\\bnew\\b.{0,40}(?:adu|additional dwelling|accessory dwelling|coach house)|\\b(?:add|adding|establish|construct|erect)\\b.{0,40}(?:adu|additional dwelling|accessory dwelling|coach house)"),
    revises_permit = str_match(work_text,
      "(?:revisions? to|revises?|revising)\\s+(?:building\\s+)?permit\\s*(?:number|no\\.?|#)?\\s*([a-z]?[0-9]{9,10})")[, 2] |> str_to_upper(),
    possible_unit_creation = str_detect(work_text, "\\b(new|erect|construct|build|add|convert|legaliz)"),
    demolition_type = str_detect(coalesce(PERMIT_TYPE, ""), "WRECKING|DEMOLITION")
  )
stopifnot(!anyDuplicated(all_permits$permit_number))

# Resolve revision parents without replacing an original permit's milestone
# with a newer revision's status. Missing parents retain their revision date.
revision_rows <- all_permits |> filter(!is.na(revises_permit))
parent_map <- list2env(setNames(as.list(revision_rows$revises_permit),
  revision_rows$permit_number), hash = TRUE, parent = emptyenv())
resolve_root <- function(number) {
  seen <- character()
  while (exists(number, envir = parent_map, inherits = FALSE) && !(number %in% seen)) {
    seen <- c(seen, number)
    number <- get(number, envir = parent_map, inherits = FALSE)
  }
  number
}
seeds <- all_permits |>
  filter(!is.na(issue_date), issue_date >= as.Date("2021-05-01"),
    explicit_adu | (coach_house & possible_unit_creation)) |>
  mutate(root_permit = vapply(permit_number, resolve_root, character(1)))

seed_summary <- seeds |>
  group_by(address_key, root_permit) |>
  summarise(
    permit_numbers = paste(sort(unique(permit_number)), collapse = "; "),
    any_explicit_adu = any(explicit_adu), any_full_plan = any(full_plan),
    any_legalization = any(legalization), any_coach_house = any(coach_house),
    separate_adu_permit = any(separate_adu_permit),
    has_adu_addition_scope = any(explicit_adu & full_plan & !adu_removal_only),
    has_adu_removal_scope = any(adu_removal_only & full_plan),
    seed_description = work_description[order(is.na(revises_permit), issue_date, decreasing = TRUE)][1],
    latest_seed_issue_date = max(issue_date), .groups = "drop"
  )
representatives <- seeds |>
  arrange(address_key, root_permit, is.na(revises_permit), desc(issue_date)) |>
  group_by(address_key, root_permit) |> slice(1) |> ungroup()
parents <- all_permits |>
  transmute(root_permit = permit_number, parent_address = address_key,
    parent_date = issue_date, parent_app_date = permit_app_date,
    parent_status = permit_status, parent_milestone = permit_milestone,
    parent_description = work_description, parent_type = permit_type,
    parent_paid = subtotal_paid, parent_unpaid = subtotal_unpaid)
projects <- seed_summary |>
  left_join(representatives |>
    select(address_key, root_permit, issue_date, permit_app_date, permit_status,
      permit_milestone, permit_type, work_description, subtotal_paid, subtotal_unpaid,
      pin_list, street_number, street_direction, street_name, street_root, latitude, longitude),
    by = c("address_key", "root_permit")) |>
  left_join(parents, by = "root_permit") |>
  mutate(
    parent_available = !is.na(parent_address) & parent_address == address_key,
    issue_date = if_else(parent_available, parent_date, issue_date),
    permit_app_date = if_else(parent_available, parent_app_date, permit_app_date),
    permit_status = if_else(parent_available, parent_status, permit_status),
    permit_milestone = if_else(parent_available, parent_milestone, permit_milestone),
    work_description = if_else(parent_available, parent_description, work_description),
    permit_type = if_else(parent_available, parent_type, permit_type),
    subtotal_paid = if_else(parent_available, parent_paid, subtotal_paid),
    subtotal_unpaid = if_else(parent_available, parent_unpaid, subtotal_unpaid),
    any_legalization = any_legalization | str_detect(str_to_lower(coalesce(work_description, "")),
      "legaliz|unpermitted|illegal.*(unit|apartment)|existing non.?conforming.*unit"),
    scope_class = case_when(
      separate_adu_permit ~ "ADU stated to be under a separate permit; review",
      any_explicit_adu & any_full_plan & !has_adu_addition_scope ~ "ADU removal/deconversion; excluded",
      any_explicit_adu & any_full_plan ~ "Explicit ADU in full-plan permit family",
      any_explicit_adu ~ "Explicit ADU in ancillary permit; review",
      TRUE ~ "Coach house without explicit ADU reference; review"
    ),
    project_key = paste(address_key, root_permit, sep = "::"),
    milestone_evidence = evidence(permit_status, permit_milestone),
    completion_recorded = is_completion(milestone_evidence),
    inactive_or_adverse = permit_status %in% c("CANCELLED", "REVOKED", "EXPIRED", "SUSPENDED") |
      permit_milestone %in% c("CANCELLED", "DENIED", "STOP WORK", "EXPIRED", "SUSPENDED"),
    strict_scope = scope_class == "Explicit ADU in full-plan permit family"
  ) |>
  select(-starts_with("parent_"))
stopifnot(!anyDuplicated(projects$project_key))

links <- apps |>
  inner_join(projects |>
    select(-street_number, -street_direction, -street_name, -street_root, -latitude, -longitude),
    by = "address_key", relationship = "many-to-many") |>
  mutate(days_to_permit = as.integer(issue_date - submission_date),
    timing = case_when(days_to_permit >= 0 ~ "Permit issued on/after application submission",
      days_to_permit >= -30 ~ "Permit issued 1-30 days before submission; review",
      TRUE ~ "Older permit; excluded"))
post <- links |> filter(days_to_permit >= 0, strict_scope)
post <- post |>
  add_count(application_key, name = "candidate_projects_for_application") |>
  add_count(project_key, name = "candidate_applications_for_project") |>
  mutate(unambiguous = candidate_projects_for_application == 1 & candidate_applications_for_project == 1)
stopifnot(all(post$days_to_permit >= 0), all(post$strict_scope),
  !anyDuplicated(post[c("application_key", "project_key")]), all(post$issue_date <= as_of))

per_application <- post |>
  group_by(application_key) |>
  summarise(
    candidate_projects = n_distinct(project_key),
    completion_recorded = any(completion_recorded),
    inspection_stage_recorded = any(milestone_evidence == "Inspection stage recorded"),
    within_365_days = any(days_to_permit <= 365),
    within_730_days = any(days_to_permit <= 730),
    legalization_candidate = any(any_legalization),
    unambiguous_link = any(unambiguous),
    earliest_permit_issue = min(issue_date),
    candidate_permit_numbers = paste(sort(unique(root_permit)), collapse = "; "),
    milestone_labels = paste(sort(unique(milestone_evidence)), collapse = "; "), .groups = "drop"
  )
application_status <- apps |>
  left_join(per_application, by = "application_key") |>
  mutate(candidate_projects = coalesce(candidate_projects, 0L),
    across(c(completion_recorded, inspection_stage_recorded, within_365_days,
      within_730_days, legalization_candidate, unambiguous_link), ~ coalesce(.x, FALSE)))

# The primary outcome uses the user's assumption: a qualifying construction
# permit implies construction, with the quantity taken from an application.
# Completion milestones never gate inclusion. Count a property once, choosing
# its most recent approved linked application with a reported positive count,
# or its most recent linked application with a count if none is approved.
property_links <- post |>
  group_by(address_key) |>
  summarise(
    linked_applications = n_distinct(application_key),
    linked_permit_families = n_distinct(project_key),
    all_application_keys = paste(sort(unique(application_key)), collapse = "; "),
    all_root_permits = paste(sort(unique(root_permit)), collapse = "; "),
    differing_application_unit_counts = n_distinct(proposed_units[!is.na(proposed_units) & proposed_units > 0]) > 1,
    reported_application_unit_counts = paste(sort(unique(proposed_units[!is.na(proposed_units)])), collapse = "; "),
    any_completion_recorded = any(completion_recorded),
    any_legalization = any(any_legalization),
    any_inactive_or_adverse = any(inactive_or_adverse),
    first_any_permit_issue = min(issue_date), .groups = "drop"
  )
assumed_projects <- application_status |>
  filter(candidate_projects > 0) |>
  mutate(has_reported_units = !is.na(proposed_units) & proposed_units > 0) |>
  arrange(address_key, desc(has_reported_units), desc(in_approved_subset),
    desc(submission_date), application_key) |>
  group_by(address_key) |> slice(1) |> ungroup() |>
  left_join(property_links, by = "address_key") |>
  mutate(
    assumed_constructed_units = if_else(has_reported_units, proposed_units, NA_real_),
    assumed_construction_date = earliest_permit_issue,
    assumed_construction_year = year(assumed_construction_date),
    unit_source_field = if_else(application_vintage == "historical", "NEW_ADUS", "adu_applying_for"),
    unit_selection = if_else(in_approved_subset, "Latest approved linked application with a count",
      "Latest linked application with a count; no approved count available"),
    measurement_assumption = "A matched construction permit implies construction; use application ADU count"
  )
removal_links <- links |>
  filter(scope_class == "ADU removal/deconversion; excluded") |>
  group_by(address_key) |>
  summarise(latest_removal_permit_date = max(issue_date),
    removal_permit_numbers = paste(sort(unique(root_permit)), collapse = "; "), .groups = "drop")
assumed_projects <- assumed_projects |>
  left_join(removal_links, by = "address_key") |>
  mutate(later_removal_flag = !is.na(latest_removal_permit_date) &
    latest_removal_permit_date >= first_any_permit_issue)
application_status <- application_status |>
  mutate(
    assumed_constructed = candidate_projects > 0,
    primary_unit_record = application_key %in% assumed_projects$application_key,
    assumed_constructed_units_counted = if_else(primary_unit_record,
      if_else(!is.na(proposed_units) & proposed_units > 0, proposed_units, NA_real_), 0)
  )
stopifnot(!anyDuplicated(assumed_projects$address_key),
  nrow(assumed_projects) == n_distinct(post$address_key),
  sum(application_status$assumed_constructed_units_counted, na.rm = TRUE) ==
    sum(assumed_projects$assumed_constructed_units, na.rm = TRUE))
assumed_units_by_year <- assumed_projects |>
  group_by(assumed_construction_year) |>
  summarise(properties_assumed_constructed = n(),
    assumed_constructed_units = sum(assumed_constructed_units, na.rm = TRUE),
    properties_missing_unit_count = sum(!has_reported_units), .groups = "drop")
assumed_units_by_application_year <- assumed_projects |>
  group_by(application_vintage, submission_year) |>
  summarise(properties_assumed_constructed = n(),
    assumed_constructed_units = sum(assumed_constructed_units, na.rm = TRUE),
    properties_missing_unit_count = sum(!has_reported_units), .groups = "drop")

# Address variations are suggestions for review and never enter headline counts.
unmatched <- apps |> filter(!application_key %in% post$application_key)
address_review <- unmatched |>
  inner_join(projects |> filter(strict_scope),
    by = c("street_number", "street_direction"), suffix = c("", "_permit"),
    relationship = "many-to-many") |>
  mutate(
    street_distance = mapply(function(a, b) as.integer(adist(a, b)), street_root, street_root_permit),
    distance_m = 6371000 * 2 * asin(pmin(1, sqrt(
      sin((latitude_permit - latitude) * pi / 360)^2 +
      cos(latitude * pi / 180) * cos(latitude_permit * pi / 180) *
      sin((longitude_permit - longitude) * pi / 360)^2))),
    days_to_permit = as.integer(issue_date - submission_date)
  ) |>
  filter(address_key != address_key_permit, days_to_permit >= 0,
    street_distance <= 2 | (!is.na(distance_m) & distance_m <= 35)) |>
  select(application_key, address, submission_date, status, address_key_permit,
    root_permit, issue_date, days_to_permit, street_distance, distance_m,
    milestone_evidence, work_description)

summarize_applications <- function(data) {
  data |> summarise(applications = n(), addresses = n_distinct(address_key),
    with_permit_candidate = sum(candidate_projects > 0),
    with_completion_recorded = sum(completion_recorded),
    with_inspection_stage = sum(inspection_stage_recorded),
    with_unambiguous_link = sum(unambiguous_link),
    permit_candidate_share = mean(candidate_projects > 0), .groups = "drop")
}
year_summary <- application_status |>
  group_by(application_vintage, submission_year) |> summarize_applications()
fixed_followup <- bind_rows(lapply(c(365L, 730L), function(window) {
  application_status |> filter(followup_days >= window) |>
    group_by(application_vintage) |>
    summarise(window_days = window, applications_with_full_followup = n(),
      with_permit_in_window = sum(if (window == 365L) within_365_days else within_730_days),
      share = with_permit_in_window / applications_with_full_followup, .groups = "drop")
}))
matched_projects <- post |> distinct(project_key, .keep_all = TRUE)
milestone_summary <- matched_projects |> count(permit_status, permit_milestone, milestone_evidence, name = "permit_projects")
status_summary <- application_status |> group_by(application_vintage, status) |> summarize_applications()

write_csv(projects, file.path(output_dir, "construction_permit_projects.csv"), na = "")
write_csv(links, file.path(output_dir, "construction_exact_candidates.csv"), na = "")
write_csv(post, file.path(output_dir, "construction_subsequent_candidates.csv"), na = "")
write_csv(application_status, file.path(output_dir, "construction_application_status.csv"), na = "")
write_csv(address_review, file.path(output_dir, "construction_address_review.csv"), na = "")
write_csv(year_summary, file.path(output_dir, "construction_by_submission_year.csv"), na = "")
write_csv(fixed_followup, file.path(output_dir, "construction_fixed_followup.csv"), na = "")
write_csv(milestone_summary, file.path(output_dir, "construction_milestones.csv"), na = "")
write_csv(status_summary, file.path(output_dir, "construction_by_application_status.csv"), na = "")
write_csv(assumed_projects, file.path(output_dir, "construction_assumed_projects.csv"), na = "")
write_csv(assumed_units_by_year, file.path(output_dir, "construction_assumed_units_by_permit_year.csv"), na = "")
write_csv(assumed_units_by_application_year, file.path(output_dir, "construction_assumed_units_by_application_year.csv"), na = "")

md_table <- function(df) {
  for (column in names(df)[str_detect(names(df), "share")]) {
    df[[column]] <- paste0(formatC(100 * df[[column]], format = "f", digits = 1), "%")
  }
  df[] <- lapply(df, as.character)
  paste(c(paste0("| ", paste(names(df), collapse = " | "), " |"),
    paste0("| ", paste(rep("---", ncol(df)), collapse = " | "), " |"),
    apply(df, 1, function(x) paste0("| ", paste(x, collapse = " | "), " |"))), collapse = "\n")
}
approved <- application_status |> filter(in_approved_subset)
assumed_summary <- tibble(
  Measure = c("Properties assumed to have constructed ADUs after a matching permit",
    "Estimated ADUs using selected application unit counts",
    "Matched application records before removing repeats",
    "Reported ADUs summed across matched applications before removing repeats",
    "Properties with differing unit counts across linked applications",
    "Properties missing a selected application unit count",
    "Properties flagged for a later ADU removal/deconversion permit"),
  Count = c(nrow(assumed_projects), sum(assumed_projects$assumed_constructed_units, na.rm = TRUE),
    sum(application_status$candidate_projects > 0),
    sum(application_status$proposed_units[application_status$candidate_projects > 0], na.rm = TRUE),
    sum(assumed_projects$differing_application_unit_counts), sum(!assumed_projects$has_reported_units),
    sum(assumed_projects$later_removal_flag))
)
write_csv(assumed_summary, file.path(output_dir, "construction_assumed_summary.csv"), na = "")
highlights <- tibble(
  Measure = c("Application records in combined feeds", "Distinct normalized application addresses",
    "Applications in historical Issued/current Pre-Certified subset",
    "Applications with a subsequent exact-address, explicit ADU permit candidate",
    "Distinct permit families associated with those applications",
    "Distinct addresses with subsequent permit candidates",
    "Applications with a one-application/one-permit-family candidate link",
    "Applications associated with a permit marked complete or an occupancy certificate",
    "Distinct linked permit families marked complete or with an occupancy certificate",
    "Approved-subset applications with subsequent permit candidates",
    "Approved-subset applications associated with a completion record",
    "Linked permit families currently expired, suspended, canceled or otherwise inactive",
    "Linked permit families with a legalization reference",
    "Address variations requiring manual review"),
  Count = c(nrow(apps), n_distinct(apps$address_key), nrow(approved),
    sum(application_status$candidate_projects > 0), nrow(matched_projects),
    n_distinct(post$address_key), sum(application_status$unambiguous_link),
    sum(application_status$completion_recorded), sum(matched_projects$completion_recorded),
    sum(approved$candidate_projects > 0), sum(approved$completion_recorded),
    sum(matched_projects$inactive_or_adverse),
    sum(matched_projects$any_legalization), nrow(address_review))
)
legacy_keys <- c("preapproval_records_for_match", "strict_permits",
  "preapproval_records_with_exact_normalized_address_match",
  "preapproval_records_matching_exact_within_365_days_issue")
legacy_values <- function(path) {
  csv_path <- file.path(dirname(dirname(path)), "legacy_matching_summary.csv")
  if (file.exists(csv_path)) {
    values <- read_csv(csv_path, show_col_types = FALSE)
    return(as.integer(values$value[match(legacy_keys, values$metric)]))
  }
  if (!file.exists(path)) return(rep(NA_integer_, length(legacy_keys)))
  rows <- readLines(path)
  vapply(legacy_keys, function(key) {
    line <- rows[str_detect(rows, paste0("^", key, " "))]
    if (length(line)) as.integer(str_extract(line[1], "[0-9]+\\s*$")) else NA_integer_
  }, integer(1))
}
legacy_comparison <- tibble(
  measure = legacy_keys,
  previous_20261016 = legacy_values(file.path(root, "processed_20261016/reports/match_strict_permits_to_preapprovals.txt")),
  !!paste0("refreshed_", snapshot) := legacy_values(file.path(output_dir, "reports/match_strict_permits_to_preapprovals.txt"))
)
write_csv(legacy_comparison, file.path(output_dir, "construction_legacy_comparison.csv"), na = "")
audit_path <- file.path(root, paste0("inspection_audit_", snapshot, ".md"))
audit_text <- if (file.exists(audit_path)) readLines(audit_path)[-(1:2)] else
  "No manual inspection sample is recorded for this snapshot."
text <- c(
  "# Estimated ADU construction from applications and permits", "",
  paste("Analysis snapshot:", as.character(as_of), "(America/Chicago date)."),
  paste("Permit source:", basename(permits_path), "; latest recorded permit issue date:",
    as.character(max(all_permits$issue_date, na.rm = TRUE)), "."), "",
  "The primary estimate follows the user's measurement assumption: once an application is linked to a qualifying ADU construction permit, assume its ADUs were constructed and use the unit count reported in the application. Completion certificates and inspection evidence are supporting checks and do not determine inclusion. The underlying links are based on addresses and timing, so the result is an estimate under this assumption.", "",
  "## Main estimate using the permitting assumption", "", md_table(assumed_summary), "",
  "Count each matched property once. Where repeated applications share an address, choose the latest linked approved application with a positive reported ADU count; if none is available, choose the latest linked application with a reported count. Preserve all other applications and permits for review. This avoids adding duplicate applications or permit revisions as additional units.", "",
  "Units come from historical NEW_ADUS or current adu_applying_for, as mapped to proposed_units. No completion milestone is required. Missing unit counts are not imputed. Differing application quantities and multiple permit scopes remain flagged. Treating one address as one project can combine distinct phases, so those flagged properties warrant review.", "",
  "The estimate measures gross assumed ADU construction/program delivery. Existing-unit legalizations remain included and flagged, consistent with using the application quantities. Removal/deconversion-only permits do not trigger assumed construction. A later removal flag does not subtract a previously assumed constructed unit; this is not an estimate of the current net housing stock.", "",
  "### Estimated units by permit proxy year", "", md_table(assumed_units_by_year), "",
  "The proxy date is the earliest qualifying permit linked to the selected application. It is used to place assumed construction in a year and is not an observed construction completion date.", "",
  "## Matching results and supporting checks", "", md_table(highlights), "",
  "### Rerun of the original matching recipe", "", md_table(legacy_comparison), "",
  paste("The legacy recipe uses", nrow(approved), "historical Issued/current Pre-Certified records and a narrow text classifier. Its date window runs from 30 days before submission to 365 days after submission. The broader follow-up also includes other application statuses, more explicit ADU scopes, and longer permit delays; it should not be read as the same estimator with only newer data."), "",
  "### By application vintage and submission year", "", md_table(year_summary), "",
  "### By application status", "", md_table(status_summary), "",
  "### Fixed follow-up windows", "",
  "Only applications observed for the entire window enter these denominators. This avoids comparing new 2026 applications with applications that have had years to progress. Permit dates are measured from application submission, not the preapproval decision date.", "",
  md_table(fixed_followup), "",
  "### Current milestones of linked permit families", "", md_table(milestone_summary), "",
  "## Matching method", "",
  "- Include every application status from both feeds, with source-qualified identifiers. Also retain a flag for the historical Issued/current Pre-Certified subset used by the older exercise.",
  "- Normalize street abbreviations, punctuation, case, street number, and direction. Headline links require an exact normalized address and a permit issue date on or after application submission. There is no upper time limit in the main result; 365- and 730-day results are also exported.",
  "- Identify explicit ADU references using word boundaries and spelled-out Additional/Accessory Dwelling Unit terms. Require a new-construction or renovation/alteration permit in the permit family. Ancillary permits and coach houses without an explicit ADU reference are retained for review and excluded from headline links.",
  "- Exclude descriptions that directly state the ADU is under a separate permit from the headline scope; preserve them in the candidate inventory for review. The older classifier also rejected any description containing terms such as demolition, remove, replace, or roof deck, which can occur in genuine ADU projects. The new classifier retains those candidate scopes for inspection rather than treating every such term as disqualifying.",
  "- Exclude ADU removal/deconversion-only scopes from construction matches. A description that also expressly adds a new ADU remains a candidate. Preserve later removal permits as a separate flag.",
  "- Group revisions with their referenced original permit, including multi-step revision chains. Prefer the original permit's issue date, description, and current milestone when it exists at the same address. Preserve the individual permit numbers and source descriptions for review.",
  "- A later revision can add an ADU to an older permit. Such a family can fail the subsequent-original-issue-date rule; these associations remain in the full candidate export for review.",
  "- Retain all qualifying associations; do not force a one-to-one allocation when repeated applications or multiple permits share an address. Report application records, addresses, and permit families separately. The unambiguous subset has exactly one candidate application and one candidate permit family.",
  "- Save near street-name/coordinate matches with the same street number and direction as a manual review queue. They are excluded from headline results. Permits up to 30 days before submission remain visible in the full candidate export but are excluded from the subsequent-permit result.", "",
  "## What the construction indicators establish", "",
  "The primary estimate assumes construction at the permitting stage. The following indicators are descriptive checks; missing completion evidence does not exclude a matched property or reduce its application-based unit count.", "",
  "- An issue date usually means the permit was ready to issue, subject to fee payment. It does not establish that work began. Positive fee payments also do not establish a construction start.",
  "- INSPECTION ELIGIBLE and INSPECTIONS are permit workflow stages. Do not treat the label as a dated inspection event or proof that work occurred. Inspection results or signoffs would be stronger evidence.",
  "- COMPLETE status/milestone is a recorded permit completion signal, not independent observation of construction or occupancy. CERTIFICATE OF OCCUPANCY ISSUED is a stronger administrative occupancy signal where applicable. Missing completion labels do not establish that a project was never built.",
  "- Milestones are current states, without completion dates in this export. They cannot establish when work was completed or support a historical completion hazard without additional dated records.",
  "- Some permits legalize existing units. They remain in the assumed construction/program-delivery estimate with a legalization flag. The reported unit count therefore includes units brought into the legal housing supply and does not exclusively measure newly created physical dwellings.",
  "- Canceled or denied applications can still share an address with a subsequent permit or another application. The association does not override the source application status. Voided or revoked permits can also disappear from the published permit dataset.",
  "- Inspection-stage labels can coexist with an expired or suspended permit status. Inspect both raw fields and the inactive_or_adverse flag; do not interpret the workflow stage as evidence that the permit is currently active.", "",
  "## Source extraction and validation", "",
  paste0("The refreshed permit snapshot is a scoped extract from the City's API, including every permit that satisfies any text flag used by the legacy matcher or broader inventory, plus recursively referenced parent permits. Its query, row count, retrieval time, and SHA-256 hash are saved in permit_candidate_metadata_", snapshot, ".json. The all-city export from October 16 is retained separately."),
  "The extraction reconciles the API candidate count to downloaded unique permit numbers and records unavailable revision parents. The analysis checks source parsing, unique application keys and permit numbers, unique candidate pairs, and the subsequent-date rule. A manual address-level inspection sample, when available, is reproduced below. It does not replace a permit-specific inspection/signoff crosswalk.", "",
  "## Inspection sample", "", audit_text, "",
  "## Stronger confirmation and alternative approaches", "",
  "1. **Permit-specific inspection/signoff review.** Use the matched DOB permit numbers to inspect public Building Permit and Inspection Records. Capture dated final structural, electrical, plumbing, and other required signoffs, the permitted unit count and scope, and the building concerned. This can distinguish a main building from a coach house sharing the address. A status label alone is insufficient.",
  "2. **DOH–DOB crosswalk and dated completion records.** Request an official application-to-permit crosswalk containing the ADU application ID, DOB permit/application number, address/PIN, coach-house versus conversion type, approved unit count, legalization indicator, final inspection/signoff dates and outcomes, completion/occupancy dates where applicable, and withdrawn/canceled project flags. This would reduce both missed links and address ambiguity. No request has been submitted.",
  "3. **Parcel and address-range matching.** The permit export includes PIN_LIST, while the ADU feeds do not supply a parcel identifier. Geocode applications to parcels and check PIN overlap, corner addresses, ranges, and rear-building aliases. Retain ambiguous links for review rather than automatically accepting nearest parcels.",
  "4. **Cityscape comparison.** Cityscape's ADU portal inventories issued ADU permits and has quarterly charts and geographic summaries. Its permit browser exposes DOB status/milestone filters. Compare permit numbers and scope classifications to find misses in the keyword-based inventory; it is an additional classification source, not an independent observation that construction finished. Filters/data access may require membership.",
  "5. **Physical and administrative corroboration.** Dated aerial/Street View imagery can corroborate new coach houses, while assessor building/unit histories can offer lagged supporting evidence. Indoor conversions, existing-unit legalizations, and assessment timing limit those approaches. A targeted manual sample should compare the evidence sources before estimating a completion rate.", "",
  "## Reproduction and files", "",
  "Run Rscript scripts/prepare_adu_analysis.R, then Rscript scripts/match_strict_permits_to_preapprovals.R for the legacy comparison, and Rscript scripts/track_application_construction.R for this follow-up. Outputs use the newest dated permit snapshot and the selected processed directory.", "",
  "- construction_application_status.csv: every application with observed candidate links and milestones.",
  "- construction_assumed_projects.csv: one counted property and selected application, its assumed constructed units, source quantity field, permit date, duplicate/conflict flags, and full linked identifiers.",
  "- construction_assumed_summary.csv and construction_assumed_units_by_permit_year.csv: the primary estimate and its permit proxy year breakdown. construction_assumed_units_by_application_year.csv groups it by the selected application's vintage/year.",
  "- construction_subsequent_candidates.csv: qualifying subsequent candidate associations, including ambiguity and legalization flags.",
  "- construction_permit_projects.csv and construction_exact_candidates.csv: permit inventory and all exact-address candidates, including excluded timing and scope classes.",
  "- construction_address_review.csv: address variations requiring review.",
  "- construction_by_submission_year.csv, construction_fixed_followup.csv, construction_milestones.csv: summary tables.", "",
  "## Sources", "",
  "- [Chicago Building Permits dataset and field descriptions](https://data.cityofchicago.org/Buildings/Building-Permits/ydr8-5enu)",
  "- [Historical ADU applications](https://data.cityofchicago.org/Buildings/Additional-Dwelling-Unit-Preapproval-Applications-/xbwc-ntpx)",
  "- [Current ADU applications](https://data.cityofchicago.org/Buildings/Additional-Dwelling-Unit-Preapproval-Applications/j4h8-ug9m)",
  "- [Chicago Building Permit and Inspection Records](https://webapps1.chicago.gov/buildingrecords/)",
  "- [Cityscape ADU portal](https://www.chicagocityscape.com/adu/index.php)",
  "- [Cityscape permit browser and limitations](https://www.chicagocityscape.com/permits.php)",
  "- [Cityscape permit browser documentation](https://publish.obsidian.md/chicagocityscape/buildingpermitsbrowser)"
)
writeLines(text, file.path(output_dir, "construction_followup.md"))
print(highlights, n = Inf)
print(assumed_summary, n = Inf)
print(milestone_summary, n = Inf)
cat("Saved construction follow-up to", output_dir, "\n")
