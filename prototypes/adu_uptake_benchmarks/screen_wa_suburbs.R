# Screen Bellevue and Tacoma ADU permit candidates and tag single-family hosts.
# Exploratory (not part of the live rebuild). Run after collect_wa_suburbs.R, from repo root:
#   Rscript prototypes/adu_uptake_benchmarks/screen_wa_suburbs.R
# Reads raw exports in data/raw/adu_benchmarks/{bellevue,tacoma}/; queries the WA statewide parcel
# layer (WA Geoservices, free) only to look up the assessor land-use code of Tacoma permit parcels.
# Writes output/wa_suburb_adu_screen.md and output/wa_suburb_adu_permits.csv (no parcel IDs kept).
suppressPackageStartupMessages({library(httr2); library(jsonlite); library(dplyr); library(readr); library(purrr); library(stringr); library(tidyr); library(lubridate)})

out_dir <- "prototypes/adu_uptake_benchmarks/output"
latest <- function(pattern) tail(sort(Sys.glob(pattern)), 1)
ms_date <- function(x) as.Date(as.POSIXct(as.numeric(x) / 1000, origin = "1970-01-01", tz = "UTC"))
bad_status <- c("canceled", "cancelled", "voided", "expired", "denied", "screened out", "withdrawn")

# ---- Bellevue ---------------------------------------------------------------
# Host type comes from the permit type itself: these are single-family permit categories.
bel_raw <- read_csv(latest("data/raw/adu_benchmarks/bellevue/bellevue_permits_adu_candidates_*.csv"),
                    show_col_types = FALSE, guess_max = 1e5)
bel <- bel_raw |>
  filter(PERMITTYPEDESCRIPTION %in% c("Single Family New", "Single Family Addition", "Single Family Remodel Plan Review",
                                       "SF Remodel No Plan Review", "Middle Housing New")) |>
  mutate(
    text_hit = str_detect(str_to_upper(coalesce(PROJECTDESCRIPTION, "")), "\\bD?ADU\\b|ACCESSORY DWELLING") &
      !str_detect(str_to_upper(coalesce(PROJECTDESCRIPTION, "")), "\\b(NO|NOT|WITHOUT|NON)\\b.{0,15}(ADU|ACCESSORY DWELLING)"),
    flag_hit = ADU %in% "Yes",
    adu_signal = case_when(flag_hit & text_hit ~ "flag+text", flag_hit ~ "flag only", text_hit ~ "text only", TRUE ~ "none"),
    issue_date = ms_date(ISSUEDDATE), applied_date = ms_date(APPLIEDDATE),
    status_bad = str_to_lower(PERMITSTATUS) %in% bad_status,
    host_class = case_when(PERMITTYPEDESCRIPTION %in% c("Single Family New", "Middle Housing New") ~ "new_home_adu",
                           TRUE ~ "existing_home_adu")) |>
  filter(adu_signal != "none", coalesce(issue_date, applied_date) >= as.Date("2021-01-01")) |>
  transmute(city = "Bellevue", permit_id = PERMITNUMBER, permit_type = PERMITTYPEDESCRIPTION, status = PERMITSTATUS,
            applied_date, issue_date, date_used = coalesce(issue_date, applied_date),
            date_basis = if_else(is.na(issue_date), "applied (no issue date)", "issued"),
            host_class, adu_signal, host_sf_source = "permit type (single-family categories)",
            land_use_cd = NA_integer_, status_bad, parcel = PARCELNUMBER, lot_sf = LOTSIZE)

# ---- Tacoma -----------------------------------------------------------------
tac_raw <- read_csv(latest("data/raw/adu_benchmarks/tacoma/tacoma_permits_adu_candidates_*.csv"),
                    show_col_types = FALSE, guess_max = 1e5)
adu_re <- "\\bD?ADUS?\\b|ACCESSORY DWELLING|MOTHER.IN.LAW|DETACHED (DWELLING|UNIT)"
tac <- tac_raw |>
  filter(permit_type == "Building", permit_subtype == "Residential", permit_category %in% c("New Building", "Alteration")) |>
  mutate(desc_u = str_to_upper(coalesce(description, "")),
         trade_code = str_detect(desc_u, "^(MEC|PLM|ELE|FPS|DEM)[0-9]{4}"),
         negated = str_detect(desc_u, "\\b(NO|NOT|WITHOUT|NON)\\b.{0,15}(ADU|ACCESSORY DWELLING)"),
         trade_only = str_detect(desc_u, "^(INSTALL|REPLACE|REPAIR|REMOVE)\\b") & !str_detect(desc_u, "CONVERT|CONSTRUCT|CREATE|LEGALIZ|NEW "),
         adu_text = str_detect(desc_u, adu_re),
         issue_date = ms_date(issued_date), applied_date = ms_date(application_date),
         status_bad = str_to_lower(current_status) %in% bad_status,
         # description says the ADU is built together with a new main house
         cobuild_text = str_detect(desc_u, "NEW (SFD|SINGLE.FAMILY)|SFD ON SAME|VACANT LOT|BECOME (A )?D?ADU|EXISTING .{0,30}TO BECOME")) |>
  filter(adu_text, !negated, !trade_code, !trade_only)

parcel_ids <- unique(na.omit(tac$parcel_number))
lookup_landuse <- function(ids) {
  chunks <- split(ids, ceiling(seq_along(ids) / 100))
  map_dfr(chunks, function(ch) {
    w <- sprintf("ORIG_PARCEL_ID IN (%s)", paste0("'", ch, "'", collapse = ","))
    r <- request("https://services.arcgis.com/jsIt88o09Q0r1j8h/arcgis/rest/services/Current_Parcels/FeatureServer/0/query") |>
      req_url_query(where = w, outFields = "ORIG_PARCEL_ID,PARCEL_ID_NR,LANDUSE_CD", returnGeometry = "false", f = "json") |>
      req_retry(max_tries = 3) |> req_perform() |> resp_body_string() |> fromJSON(simplifyVector = TRUE)
    if (is.null(r$features) || length(r$features) == 0) return(tibble())
    as_tibble(r$features$attributes)
  })
}
lu <- lookup_landuse(parcel_ids) |> filter(str_starts(PARCEL_ID_NR, "053-")) |> distinct(ORIG_PARCEL_ID, .keep_all = TRUE)

tac <- tac |>
  left_join(lu |> select(ORIG_PARCEL_ID, land_use_cd = LANDUSE_CD), by = c("parcel_number" = "ORIG_PARCEL_ID")) |>
  mutate(host_class = case_when(
           permit_category == "New Building" & cobuild_text ~ "new_home_adu",
           TRUE ~ "existing_home_adu"),
         host_sf = land_use_cd %in% 11L) |>
  transmute(city = "Tacoma", permit_id = permit_number, permit_type = paste(permit_type, permit_subtype, permit_category, sep = "/"),
            status = current_status, applied_date, issue_date, date_used = coalesce(issue_date, applied_date),
            date_basis = if_else(is.na(issue_date), "applied (no issue date)", "issued"),
            host_class, adu_signal = "description", host_sf_source = "WA parcel land-use code 11",
            land_use_cd = as.integer(land_use_cd), status_bad, parcel = parcel_number, lot_sf = NA_real_, host_sf)

# ---- Combine, dedupe and summarise -------------------------------------------
all_adu <- bind_rows(bel |> mutate(host_sf = NA), tac) |>
  filter(!status_bad) |>
  arrange(city, parcel, date_used) |>
  group_by(city, parcel) |> mutate(dup_parcel = row_number() > 1) |> ungroup()

write_csv(all_adu |> select(-parcel), file.path(out_dir, "wa_suburb_adu_permits.csv"))
kept <- all_adu |> filter(!dup_parcel)
by_year <- kept |> mutate(yr = year(date_used)) |> count(city, host_class, yr) |> pivot_wider(names_from = c(city, host_class), values_from = n, values_fill = 0) |> arrange(yr)
# Place-level eligible single-family homes: ACS 2020-24 1-unit detached + attached (data/raw/adu_benchmarks/acs_wa_places_2024.csv)
acs <- read_csv("data/raw/adu_benchmarks/acs_wa_places_2024.csv", show_col_types = FALSE) |>
  filter(GEO_ID %in% c(5305210, 5370000)) |>
  transmute(city = if_else(GEO_ID == 5305210, "Bellevue", "Tacoma"), sf_homes)
rates <- kept |>
  filter(host_class == "existing_home_adu", is.na(host_sf) | host_sf, year(date_used) <= 2025) |>
  mutate(yr = year(date_used)) |> count(city, yr, name = "permits") |>
  left_join(acs, by = "city") |>
  mutate(per_1k_sf = round(1000 * permits / sf_homes, 3), sf_homes = format(sf_homes, big.mark = ","))
tac_lu <- kept |> filter(city == "Tacoma") |> count(land_use_cd, host_class, sort = TRUE)
fmt <- function(df) c(paste0("| ", paste(names(df), collapse = " | "), " |"), paste0("|", strrep("---|", ncol(df))),
                      apply(df, 1, function(r) paste0("| ", paste(ifelse(is.na(r), "NA", r), collapse = " | "), " |")))

md <- c("# Bellevue and Tacoma ADU permit screen (exploratory)", "",
  "Observed: municipal permit records (Bellevue ArcGIS ADU permit layer; Tacoma Accela export) retrieved by `collect_wa_suburbs.R`. Classification below is assumed/estimated by simple text and type rules, not audited. Sources were queried by API, not read as documentation in full; field definitions were inferred from field names and samples.", "",
  "## Rules", "",
  "- **Bellevue:** permit types limited to single-family categories (Single Family New/Addition/Remodel, SF Remodel, Middle Housing New), so the host is single-family by construction. Kept if the city's `ADU` flag is Yes or the description names an ADU/DADU/accessory dwelling (negations removed). `Single Family New` is tagged new-home ADU; additions and remodels are existing-home ADU.",
  "- **Tacoma:** Building/Residential permits in New Building or Alteration categories whose description names an ADU/DADU/accessory dwelling, excluding trade-code permits (MEC, PLM, ELE, FPS, DEM), install/repair-only text and negations. Host is single-family only if the Pierce County parcel's assessor land-use code (statewide parcel layer `LANDUSE_CD`) is 11. New-home tagging uses description wording only, so co-built ADUs are likely undercounted.",
  "- Both: drop canceled/voided/expired/denied/withdrawn permits; keep the first permit per parcel; date is the issue date, falling back to the application date when Tacoma's issue date is blank (flagged in the CSV).", "",
  "## First-ADU-per-parcel counts by year", "", fmt(by_year), "",
  "## Existing-home single-family ADU permits per 1,000 single-family homes (complete years only)", "",
  "Bellevue: 2021+ only; Tacoma: parcels with land-use code 11 only. Denominator is all ACS 1-unit homes in the place, so it is an upper bound on eligible homes (no zoning or lot screen yet). Counts include ADUs permitted in the year, not completions.", "", fmt(rates), "",
  "## Tacoma host land-use codes (11 = single-family household unit)", "", fmt(tac_lu), "",
  sprintf("Rows after status filter: %d (Bellevue %d, Tacoma %d); after parcel dedupe: %d.", nrow(all_adu), sum(all_adu$city == "Bellevue"), sum(all_adu$city == "Tacoma"), nrow(kept)),
  sprintf("Tacoma rows with issue date blank (dated by application): %d. Tacoma rows with no parcel match: %d.", sum(kept$city == "Tacoma" & kept$date_basis != "issued"), sum(kept$city == "Tacoma" & is.na(kept$land_use_cd))), "",
  "## Not yet done", "",
  "- Tighter denominators: the place-level ACS count includes homes in zones or lots where an ADU is not allowed; the other donor cities adjust by tract and zoning.",
  "- Policy-stage dates (Bellevue ADU rule changes; Tacoma 2019–2020 DADU liberalization), city-limit checks, and comparison of counts with city reports.",
  "- Bellevue is limited to 2021+ because the city's `ADU` flag is populated only from then; 2026 is excluded from rates (year not complete at retrieval).")
writeLines(md, file.path(out_dir, "wa_suburb_adu_screen.md"))
cat(md, sep = "\n")
