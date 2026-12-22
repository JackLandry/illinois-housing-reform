#!/usr/bin/env Rscript
# Exclude regional ADU permits that cannot be confirmed as existing-home permits
# because they are paired with a new SFD permit or lack a usable parcel key.
#
# Run from the repository root:
#   Rscript prototypes/adu_uptake_ca/screen_existing_home_adus.R

suppressPackageStartupMessages(library(tidyverse))

adu_years <- 2018L:2025L
sfd_years <- 2017L:2026L
pair_window_days <- 365L
bad_apn <- "PEND|^N/?A$|NONE|NULL|UNKNOWN|TBD|VARIOUS|MULTIPLE|AVAILABLE|^\\*+$"

hcd_path <- "data/raw/hcd_apr/tablea2.csv"
scag_path <- "data/cache/ca_adu_events_scag_tag.csv"
obi_path <- "data/cache/ca_adu_events_obi_tag.csv"
scag_output <- "data/cache/ca_adu_events_scag_no_sfd_match.csv"
obi_output <- "data/cache/ca_adu_events_obi_no_sfd_match.csv"
report_path <- "docs/ca_adu_regional_permit_screen.md"

normalize_apn <- function(x) {
  key <- str_remove_all(str_to_upper(coalesce(x, "")), "[^A-Z0-9]")
  valid <- !str_detect(key, bad_apn) & str_count(key, "[0-9]") >= 5
  if_else(valid, key, NA_character_)
}

normalize_jurisdiction <- function(x) {
  key <- str_squish(str_to_upper(coalesce(x, "")))
  na_if(key, "")
}

parse_permit_date <- function(x) {
  as.Date(str_sub(coalesce(x, ""), 1, 10), format = "%Y-%m-%d")
}

require_columns <- function(data, columns, path) {
  missing <- setdiff(columns, names(data))
  if (length(missing) > 0) {
    stop(sprintf("%s is missing required columns: %s",
                 path, paste(missing, collapse = ", ")), call. = FALSE)
  }
}

read_chars <- function(path, col_select = everything()) {
  if (!file.exists(path)) {
    stop(sprintf("Required input file not found: %s", path), call. = FALSE)
  }
  read_csv(path, col_types = cols(.default = col_character()),
           col_select = {{ col_select }}, show_col_types = FALSE)
}

hcd <- read_chars(
  hcd_path,
  c(JURIS_NAME, APN, UNIT_CAT, BP_ISSUE_DT1)
) |>
  mutate(
    jurisdiction_key = normalize_jurisdiction(JURIS_NAME),
    apn_key = normalize_apn(APN),
    permit_date = parse_permit_date(BP_ISSUE_DT1)
  )

require_columns(hcd, c("JURIS_NAME", "APN", "UNIT_CAT", "BP_ISSUE_DT1"), hcd_path)

sfd_permits <- hcd |>
  filter(UNIT_CAT == "SFD", !is.na(permit_date),
         !is.na(jurisdiction_key), !is.na(apn_key)) |>
  filter(as.integer(format(permit_date, "%Y")) %in% sfd_years) |>
  transmute(
    jurisdiction_key,
    apn_key,
    sfd_date = permit_date,
    sfd_window_start = sfd_date - pair_window_days,
    sfd_window_end = sfd_date + pair_window_days
  ) |>
  distinct()

if (nrow(sfd_permits) == 0) {
  stop("No dated SFD permits with usable jurisdiction and APN keys were found.",
       call. = FALSE)
}

screen_region <- function(path, region, tag_column, tag_value) {
  tagged <- read_chars(path)
  require_columns(tagged, c("JURIS_NAME", "APN", tag_column), path)

  date_column <- if ("bp" %in% names(tagged)) "bp" else "BP_ISSUE_DT1"
  require_columns(tagged, date_column, path)

  candidates <- tagged |>
    filter(.data[[tag_column]] == tag_value) |>
    mutate(
      adu_date = parse_permit_date(.data[[date_column]]),
      adu_year = as.integer(format(adu_date, "%Y"))
    ) |>
    filter(!is.na(adu_date), adu_year %in% adu_years) |>
    mutate(
      .event_id = row_number(),
      region = region,
      jurisdiction_key = normalize_jurisdiction(JURIS_NAME),
      apn_key = normalize_apn(APN)
    )

  matches <- candidates |>
    filter(!is.na(jurisdiction_key), !is.na(apn_key)) |>
    inner_join(
      sfd_permits,
      by = join_by(
        jurisdiction_key,
        apn_key,
        adu_date >= sfd_window_start,
        adu_date <= sfd_window_end
      ),
      relationship = "many-to-many"
    ) |>
    mutate(gap_days = abs(as.integer(adu_date - sfd_date))) |>
    summarise(
      nearest_sfd_date = sfd_date[which.min(gap_days)],
      nearest_sfd_gap_days = min(gap_days),
      .by = .event_id
    )

  candidates |>
    left_join(matches, by = ".event_id") |>
    mutate(
      sfd_screen_status = case_when(
        is.na(jurisdiction_key) | is.na(apn_key) ~ "unmatchable_missing_key",
        !is.na(nearest_sfd_gap_days) ~ "paired_new_sfd",
        TRUE ~ "no_sfd_match"
      )
    )
}

scag <- screen_region(scag_path, "Southern California (SCAG)",
                      "land_use_class", "single_family")
obi <- screen_region(obi_path, "Bay Area (OBI)", "zoning_class", "sf_zoned")

screen_summary <- bind_rows(scag, obi) |>
  summarise(
    tagged_candidates = n(),
    paired_new_sfd = sum(sfd_screen_status == "paired_new_sfd"),
    unmatchable_missing_key = sum(sfd_screen_status == "unmatchable_missing_key"),
    no_sfd_match_retained = sum(sfd_screen_status == "no_sfd_match"),
    .by = region
  )

if (any(screen_summary$tagged_candidates !=
        screen_summary$paired_new_sfd +
          screen_summary$unmatchable_missing_key +
          screen_summary$no_sfd_match_retained)) {
  stop("Screen status totals do not reconcile to the candidate permit counts.",
       call. = FALSE)
}

format_count <- function(x) {
  format(x, big.mark = ",", scientific = FALSE, trim = TRUE)
}

jurisdiction_summary <- function(data) {
  data |>
    mutate(JURIS_NAME = coalesce(JURIS_NAME, "(missing jurisdiction)")) |>
    summarise(
      tagged = n(),
      paired = sum(sfd_screen_status == "paired_new_sfd"),
      unmatchable = sum(sfd_screen_status == "unmatchable_missing_key"),
      retained = sum(sfd_screen_status == "no_sfd_match"),
      .by = JURIS_NAME
    ) |>
    arrange(desc(retained), desc(tagged), JURIS_NAME) |>
    slice_head(n = 15)
}

write_filtered <- function(data, path) {
  data |>
    filter(sfd_screen_status == "no_sfd_match") |>
    select(-any_of(c(".event_id", "region", "jurisdiction_key", "apn_key",
                     "adu_date", "adu_year", "nearest_sfd_date",
                     "nearest_sfd_gap_days"))) |>
    write_csv(path)
}

dir.create(dirname(scag_output), recursive = TRUE, showWarnings = FALSE)
dir.create(dirname(report_path), recursive = TRUE, showWarnings = FALSE)
write_filtered(scag, scag_output)
write_filtered(obi, obi_output)

summary_row <- function(region) {
  screen_summary |> filter(.data$region == .env$region)
}

counts_for <- function(region) {
  row <- summary_row(region)
  paste(
    format_count(row$tagged_candidates),
    format_count(row$paired_new_sfd),
    format_count(row$unmatchable_missing_key),
    format_count(row$no_sfd_match_retained),
    sep = " | "
  )
}

table_lines <- function(data) {
  jurisdiction_summary(data) |>
    mutate(rank = row_number()) |>
    transmute(
      line = paste0(
        "| ", rank, " | ", JURIS_NAME, " | ", format_count(tagged),
        " | ", format_count(paired), " | ", format_count(unmatchable),
        " | ", format_count(retained), " |"
      )
    ) |>
    pull(line)
}

sfd_date_range <- range(sfd_permits$sfd_date)
outside_window_pairs <- bind_rows(scag, obi) |>
  filter(sfd_screen_status == "paired_new_sfd",
         as.integer(format(nearest_sfd_date, "%Y")) < min(adu_years) |
           as.integer(format(nearest_sfd_date, "%Y")) > max(adu_years)) |>
  count(region, name = "pairs")

outside_pairs_for <- function(region) {
  n <- outside_window_pairs |> filter(.data$region == .env$region) |> pull(pairs)
  if (length(n) == 0) 0L else n
}

report <- c(
  "# California regional ADU permit screen",
  "",
  paste0("Generated by `prototypes/adu_uptake_ca/screen_existing_home_adus.R` on ",
         format(Sys.Date(), "%Y-%m-%d"), "."),
  "",
  "## Scope and rule",
  "",
  "This is a regional, parcel-tagged sample—not a statewide ADU total. Candidate events come only from the Southern California Association of Governments (SCAG) and Bay Area Othering & Belonging Institute (OBI) extracts. The statewide HCD APR Table A2 file is used only to look for matching SFD permits; no statewide ADU totals are included. The screen covers 2018–2025 events tagged as single-family in the SCAG extract or single-family-zoned in the OBI extract.",
  "",
  "An ADU event is excluded as paired when an HCD Annual Progress Report (APR) Table A2 single-family-detached (SFD) building-permit record has the same normalized jurisdiction and APN and an issue date within an inclusive 365 days before or after the ADU issue date. APNs are uppercased, punctuation is removed, and placeholders or keys with fewer than five digits are treated as unusable. The SFD comparison uses dated, keyed SFD rows from 2017–2026, the available one-year halo around the 2018–2025 ADU window; implausible dates outside that range are ignored.",
  "",
  "Rows without a usable jurisdiction/APN key are classified as unmatchable and are not written to the retained datasets. The retained outputs therefore contain only events with a usable key and no observed same-parcel SFD permit in the matching window. This is a conservative data-screening choice, not proof that the parcel was an existing single-family home.",
  "",
  "## Sample totals",
  "",
  "| Regional tag sample | Candidate permits | Paired with SFD | Missing/unusable key excluded | Retained, no SFD match |",
  "| --- | ---: | ---: | ---: | ---: |",
  paste0("| Southern California (SCAG) | ", counts_for("Southern California (SCAG)"), " |"),
  paste0("| Bay Area (OBI) | ", counts_for("Bay Area (OBI)"), " |"),
  "",
  paste0("The keyed SFD issue dates in the current HCD file range from ",
         format(min(sfd_date_range), "%Y-%m-%d"), " through ",
         format(max(sfd_date_range), "%Y-%m-%d"), ". Matching uses available records across that range; the 2018–2025 ADU endpoints are not perfectly symmetric where the source lacks dates outside it. In particular, late-2025 ADUs have incomplete forward observation if later-2026 SFD permits are absent."),
  "",
  paste0("The wider SFD-date lookup identified ",
         outside_pairs_for("Southern California (SCAG)"),
         " SCAG and ", outside_pairs_for("Bay Area (OBI)"),
         " paired events whose closest matching SFD issue date fell outside 2018–2025."),
  "",
  "## Highest-volume jurisdictions",
  "",
  "Counts below are permit events in each regional tag sample, not statewide jurisdiction totals and not completed units. The table shows the 15 jurisdictions with the most retained events without an observed SFD match in each region.",
  "",
  "### Southern California (SCAG)",
  "",
  "| Rank | Reporting jurisdiction | Tagged permits | Paired and excluded | Unmatchable key | Retained, no SFD match |",
  "| ---: | --- | ---: | ---: | ---: | ---: |",
  table_lines(scag),
  "",
  "### Bay Area (OBI)",
  "",
  "| Rank | Reporting jurisdiction | Tagged permits | Paired and excluded | Unmatchable key | Retained, no SFD match |",
  "| ---: | --- | ---: | ---: | ---: | ---: |",
  table_lines(obi),
  "",
  "## Interpretation and limitations",
  "",
  "- SCAG classifies parcels using 2024 existing-land-use categories; this is not necessarily the parcel's use when an earlier permit was issued. OBI classifies parcels using 2020 zoning; single-family zoning is not evidence of actual single-family use.",
  "- A same-APN/date match is a screening proxy. It can exclude unrelated permits issued close together and miss a new home recorded under another APN or jurisdiction, a pair more than 365 days apart, or an ADU mentioned only in the SFD permit without a separate ADU row.",
  "- The 434 Bay Area events with an unusable APN are excluded rather than presumed unpaired. That reduces the sample and can omit true existing-home ADUs.",
  "- The script reads all rows from HCD Table A2 using only the fields needed for matching; individual permit records were not manually reviewed. The SCAG/OBI classification files are existing generated caches, not rebuilt by this command, and are not included in the repository.",
  "- HCD permit events are not evidence of completed units. 2025 permits may also include legalization of pre-existing units under AB 2533 unless the record identifies that pathway.",
  "",
  "## Reproduction",
  "",
  "From the repository root, run `Rscript prototypes/adu_uptake_ca/screen_existing_home_adus.R`. The script requires `data/raw/hcd_apr/tablea2.csv`, `data/cache/ca_adu_events_scag_tag.csv`, and `data/cache/ca_adu_events_obi_tag.csv`. It writes rows without a matching SFD record to `data/cache/ca_adu_events_scag_no_sfd_match.csv` and `data/cache/ca_adu_events_obi_no_sfd_match.csv`; generated permit data are not committed."
)

writeLines(report, report_path)

cat("Screen totals (permit events):\n")
print(screen_summary)
cat("\nWrote:\n  ", scag_output, "\n  ", obi_output, "\n  ", report_path, "\n", sep = "")
