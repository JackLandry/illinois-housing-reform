# Purpose: Refine SCAG (Southern California) and OBI (Bay Area) 2018-2025 ADU extracts
#   to validated existing single-family parcels, deduplicated to first ADU per parcel.
# Inputs:
#   - data/cache/ca_adu_events_scag_no_sfd_match.csv
#   - data/cache/ca_adu_events_obi_no_sfd_match.csv
#   - data/cache/scag_adu_parcel_land_use.csv (adds LU19 pre-reform existing land use)
#   - data/raw/hcd_apr/tablea2.csv (same-APN 2-4/5+/MH check, PRIOR_APN SFD check, NOTES/PROJECT_NAME)
# Outputs:
#   - data/cache/ca_adu_events_scag_refined.csv
#   - data/cache/ca_adu_events_obi_refined.csv
#   - docs/ca_adu_refined_screen.md
# Run: Rscript prototypes/adu_uptake_ca/refine_existing_sf_adus.R

suppressPackageStartupMessages({
  library(data.table)
  library(tidyverse)
})

SF_CODES <- c("1110", "1111", "1112", "1113")
PAIR_DAYS <- 365L

norm_key <- function(x) {
  y <- toupper(gsub("[^A-Za-z0-9]", "", coalesce(as.character(x), "")))
  y[y %in% c("", "NA", "NONE", "NULL", "0", "TBD", "PENDING") | nchar(gsub("[^0-9]", "", y)) < 5] <- NA_character_
  y
}

norm_juris <- function(x) toupper(trimws(coalesce(as.character(x), "")))

# 1. Load HCD Table A2 lookup tables (non-SF permits, SFD dates incl. PRIOR_APN, ADU notes).
t2_cols <- c("JURIS_NAME", "CNTY_NAME", "PRIOR_APN", "APN", "JURS_TRACKING_ID",
             "BP_ISSUE_DT1", "UNIT_CAT", "PROJECT_NAME", "NOTES")
t2 <- fread("data/raw/hcd_apr/tablea2.csv", select = t2_cols,
            colClasses = list(character = t2_cols))
t2[, juris_norm := norm_juris(JURIS_NAME)]
t2[, apn_norm := norm_key(APN)]
t2[, prior_apn_norm := norm_key(PRIOR_APN)]
t2[, bp_dt := as.Date(substr(BP_ISSUE_DT1, 1, 10))]
t2[bp_dt < as.Date("2017-01-01") | bp_dt > as.Date("2026-12-31"), bp_dt := as.Date(NA)]

# Any (juris, APN) with a 2-4, 5+, or MH permit anywhere in Table A2 (also check PRIOR_APN).
mf_main <- t2[UNIT_CAT %in% c("2 to 4", "5+", "MH") & !is.na(apn_norm), .(juris_norm, apn_norm)]
mf_prior <- t2[UNIT_CAT %in% c("2 to 4", "5+", "MH") & !is.na(prior_apn_norm), .(juris_norm, apn_norm = prior_apn_norm)]
mf_keys <- unique(rbindlist(list(mf_main, mf_prior)))
mf_keys[, has_mf_mh_permit := TRUE]

# SFD permits indexed by PRIOR_APN (to catch SFD pairs whose APN changed).
sfd_prior <- unique(t2[UNIT_CAT == "SFD" & !is.na(prior_apn_norm) & !is.na(bp_dt),
                       .(juris_norm, apn_norm = prior_apn_norm, sfd_dt = bp_dt)])

# ADU notes / project name lookup (by juris, apn, tid).
adu_notes <- unique(
  t2[UNIT_CAT == "ADU" & !is.na(apn_norm),
     .(juris_norm, apn_norm, tid = as.character(JURS_TRACKING_ID),
       t2_notes = NOTES, t2_proj = PROJECT_NAME)],
  by = c("juris_norm", "apn_norm", "tid")
)

flag_notes <- function(dt, note_col, proj_col = NULL) {
  txt <- toupper(coalesce(dt[[note_col]], ""))
  if (!is.null(proj_col)) txt <- paste(txt, toupper(coalesce(dt[[proj_col]], "")))
  dt[, note_legalization := grepl("LEGALIZ|AMNESTY|UNPERMIT|EXISTING.*UNIT|AB ?2533|PRE.?EXIST", txt)]
  dt[, note_multifamily := grepl("MULTI.?FAM|DUPLEX|TRIPLEX|FOURPLEX|4.?PLEX|APARTMENT|\\bAPT\\b|CONDO|TOWNHOUSE|\\bMFR\\b", txt)]
  dt[, note_new_primary := grepl("NEW (SFD|SFR|SINGLE|RESID|DWELL|PRIMARY|MAIN)|PRIMARY (DWELL|RESID|SFD)|WITH NEW", txt)]
  dt
}

check_sfd_prior <- function(dt) {
  pairs <- merge(
    dt[, .(row_id = .I, juris_norm, apn_norm, bp_dt)],
    sfd_prior,
    by = c("juris_norm", "apn_norm"),
    allow.cartesian = TRUE
  )
  hit <- pairs[abs(as.integer(bp_dt - sfd_dt)) <= PAIR_DAYS, unique(row_id)]
  dt[, paired_prior_apn := .I %in% hit]
  dt
}

# 2. SCAG refinement ----------------------------------------------------------
scag <- fread("data/cache/ca_adu_events_scag_no_sfd_match.csv",
              colClasses = list(character = c("APN", "apn_norm", "tract", "bg_geoid", "tid", "JURS_TRACKING_ID", "LU24")))
scag[, juris_norm := norm_juris(JURIS_NAME)]
scag[, apn_norm := norm_key(apn_norm)]
scag[, bp_dt := as.Date(substr(bp, 1, 10))]
scag[, tid := as.character(tid)]

lu <- fread("data/cache/scag_adu_parcel_land_use.csv",
            colClasses = list(character = c("apn", "APN24", "APN19", "LU24", "LU24_2ND", "LU19")))
lu[, apn_norm := norm_key(apn)]
lu_u <- unique(lu[!is.na(apn_norm), .(county, apn_norm, LU19, LU24_2ND)], by = c("county", "apn_norm"))
scag <- merge(scag, lu_u, by.x = c("CNTY_NAME", "apn_norm"), by.y = c("county", "apn_norm"), all.x = TRUE)
scag <- merge(scag, mf_keys, by = c("juris_norm", "apn_norm"), all.x = TRUE)
scag[, has_mf_mh_permit := coalesce(has_mf_mh_permit, FALSE)]
scag <- merge(scag, adu_notes[, .(juris_norm, apn_norm, tid, t2_proj)],
              by = c("juris_norm", "apn_norm", "tid"), all.x = TRUE)
scag <- check_sfd_prior(scag)
scag <- flag_notes(scag, "NOTES", "t2_proj")

scag_n0 <- nrow(scag)
scag[, keep_lu := (LU24 %in% SF_CODES) & (LU19 %in% SF_CODES)]
scag_n_lu <- scag[keep_lu == TRUE, .N]
scag_after <- scag[keep_lu == TRUE]
scag_n_mf <- scag_after[has_mf_mh_permit == FALSE, .N]
scag_after <- scag_after[has_mf_mh_permit == FALSE]
scag_n_prior <- scag_after[paired_prior_apn == FALSE, .N]
scag_after <- scag_after[paired_prior_apn == FALSE]
scag_n_note <- scag_after[note_multifamily == FALSE & note_new_primary == FALSE, .N]
scag_after <- scag_after[note_multifamily == FALSE & note_new_primary == FALSE]

setorder(scag_after, bp_dt, tid)
scag_after <- scag_after[is.na(tid) | !nzchar(tid) | !duplicated(data.table(juris_norm, tid))]
scag_n_tid <- nrow(scag_after)
scag_after <- unique(scag_after, by = c("CNTY_NAME", "juris_norm", "apn_norm"))
scag_n_first <- nrow(scag_after)

scag_out <- scag_after[, .(
  JURIS_NAME, CNTY_NAME, apn_norm, tid, bp = as.character(bp_dt), year,
  tract, bg_geoid, units, LATITUDE, LONGITUDE, LU19, LU24, LU24_2ND,
  in_2020_2024 = year %in% 2020:2024,
  is_multi_unit_row = coalesce(units, 1) > 1,
  note_legalization
)]
fwrite(scag_out, "data/cache/ca_adu_events_scag_refined.csv")

# 3. OBI refinement -----------------------------------------------------------
obi <- fread("data/cache/ca_adu_events_obi_no_sfd_match.csv",
             colClasses = list(character = c("APN", "tract", "tid")))
obi[, juris_norm := norm_juris(JURIS_NAME)]
obi[, apn_norm := norm_key(APN)]
obi[, bp_dt := as.Date(substr(bp, 1, 10))]
obi[, tid := as.character(tid)]

obi <- merge(obi, mf_keys, by = c("juris_norm", "apn_norm"), all.x = TRUE)
obi[, has_mf_mh_permit := coalesce(has_mf_mh_permit, FALSE)]
obi <- merge(obi, adu_notes, by = c("juris_norm", "apn_norm", "tid"), all.x = TRUE)
obi <- check_sfd_prior(obi)
obi <- flag_notes(obi, "t2_notes", "t2_proj")

obi_n0 <- nrow(obi)
obi_after <- obi[has_mf_mh_permit == FALSE]
obi_n_mf <- nrow(obi_after)
obi_after <- obi_after[paired_prior_apn == FALSE]
obi_n_prior <- nrow(obi_after)
obi_after <- obi_after[note_multifamily == FALSE & note_new_primary == FALSE]
obi_n_note <- nrow(obi_after)

setorder(obi_after, bp_dt, tid)
obi_after <- obi_after[is.na(tid) | !nzchar(tid) | !duplicated(data.table(juris_norm, tid))]
obi_n_tid <- nrow(obi_after)
obi_after <- unique(obi_after, by = c("CNTY_NAME", "juris_norm", "apn_norm"))
obi_n_first <- nrow(obi_after)

obi_out <- obi_after[, .(
  JURIS_NAME, CNTY_NAME, apn_norm, tid, bp = as.character(bp_dt), year,
  tract, units, LATITUDE, LONGITUDE, zoning_class, zoning_source, dist_m,
  in_2020_2024 = year %in% 2020:2024,
  is_multi_unit_row = coalesce(units, 1) > 1,
  note_legalization
)]
fwrite(obi_out, "data/cache/ca_adu_events_obi_refined.csv")

# 4. Write summary report -----------------------------------------------------
scag_wf <- tibble(
  step = c(
    "Start: no_sfd_match extract (2018-2025)",
    "Require LU24 and LU19 both single-family (1110-1113)",
    "Exclude (juris, APN) with any 2-4 / 5+ / MH permit in Table A2",
    "Exclude SFD permit matched on PRIOR_APN within +-365 days",
    "Exclude NOTES/PROJECT_NAME mentioning MF/duplex/condo or new primary SFD",
    "Deduplicate duplicate (juris, tracking ID)",
    "Keep first ADU per (county, juris, APN) across 2018-2025"
  ),
  rows = c(scag_n0, scag_n_lu, scag_n_mf, scag_n_prior, scag_n_note, scag_n_tid, scag_n_first)
) |> mutate(dropped = lag(rows, default = first(rows)) - rows)

obi_wf <- tibble(
  step = c(
    "Start: no_sfd_match extract (2018-2025)",
    "Exclude (juris, APN) with any 2-4 / 5+ / MH permit in Table A2",
    "Exclude SFD permit matched on PRIOR_APN within +-365 days",
    "Exclude NOTES/PROJECT_NAME mentioning MF/duplex/condo or new primary SFD",
    "Deduplicate duplicate (juris, tracking ID)",
    "Keep first ADU per (county, juris, APN) across 2018-2025"
  ),
  rows = c(obi_n0, obi_n_mf, obi_n_prior, obi_n_note, obi_n_tid, obi_n_first)
) |> mutate(dropped = lag(rows, default = first(rows)) - rows)

yr_tab <- merge(
  scag_out[, .(SCAG = .N), by = year],
  obi_out[, .(OBI = .N), by = year],
  by = "year", all = TRUE
)[order(year)]

md_tbl <- function(x) knitr::kable(x, format = "pipe", format.args = list(big.mark = ","))

lines <- c(
  "# Refined California SCAG & OBI ADU Extracts",
  "",
  "Generated by `prototypes/adu_uptake_ca/refine_existing_sf_adus.R` (data refinement only).",
  "",
  "## SCAG (Southern California, 6 counties) waterfall",
  "",
  md_tbl(scag_wf),
  "",
  sprintf("- 2020-2024 subset: **%s** unique parcels (%s excluding `units > 1`, %s flagged as legalization notes).",
          format(scag_out[in_2020_2024 == TRUE, .N], big.mark = ","),
          format(scag_out[in_2020_2024 == TRUE & is_multi_unit_row == FALSE, .N], big.mark = ","),
          format(scag_out[in_2020_2024 == TRUE & note_legalization == TRUE, .N], big.mark = ",")),
  sprintf("- Without City of Los Angeles (all 2018-2025): **%s** unique parcels.",
          format(scag_out[toupper(trimws(JURIS_NAME)) != "LOS ANGELES", .N], big.mark = ",")),
  "",
  "## OBI (Bay Area, 9 counties) waterfall",
  "",
  md_tbl(obi_wf),
  "",
  sprintf("- 2020-2024 subset: **%s** unique parcels (%s excluding `units > 1`, %s flagged as legalization notes).",
          format(obi_out[in_2020_2024 == TRUE, .N], big.mark = ","),
          format(obi_out[in_2020_2024 == TRUE & is_multi_unit_row == FALSE, .N], big.mark = ","),
          format(obi_out[in_2020_2024 == TRUE & note_legalization == TRUE, .N], big.mark = ",")),
  "",
  "## Retained first-ADU parcels by year",
  "",
  md_tbl(yr_tab),
  "",
  "## Remaining data limits",
  "",
  "- **SCAG** confirms pre-reform 2019 (`LU19`) and 2024 (`LU24`) single-family land use (`1110-1113`), plus removes parcels with any HCD `2-4`, `5+`, or `MH` permit.",
  "- **OBI** still relies on 2020 single-family zoning (not assessor land use), because no Bay Area parcel land-use layer is cached locally; the Table A2 `2-4`/`5+`/`MH` permit check and `NOTES`/`PROJECT_NAME` screens remove identifiable non-SF hosts.",
  "- `note_legalization` and `is_multi_unit_row` are preserved as boolean columns in both CSVs rather than hard-dropped.",
  "- Outputs: `data/cache/ca_adu_events_scag_refined.csv` and `data/cache/ca_adu_events_obi_refined.csv`."
)
writeLines(lines, "docs/ca_adu_refined_screen.md")

cat("\n=== SCAG WATERFALL ===\n"); print(scag_wf)
cat("\n=== OBI WATERFALL ===\n"); print(obi_wf)
cat("\n=== BY YEAR ===\n"); print(yr_tab)
cat("\nSCAG 2020-24:", scag_out[in_2020_2024 == TRUE, .N],
    "multi_unit:", scag_out[in_2020_2024 == TRUE & is_multi_unit_row == TRUE, .N],
    "legaliz:", scag_out[in_2020_2024 == TRUE & note_legalization == TRUE, .N], "\n")
cat("OBI  2020-24:", obi_out[in_2020_2024 == TRUE, .N],
    "multi_unit:", obi_out[in_2020_2024 == TRUE & is_multi_unit_row == TRUE, .N],
    "legaliz:", obi_out[in_2020_2024 == TRUE & note_legalization == TRUE, .N], "\n")
