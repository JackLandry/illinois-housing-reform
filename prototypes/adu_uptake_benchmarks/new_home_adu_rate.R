# Share of newly permitted single-family houses that also get an ADU on the same parcel.
#
# City benchmarks use municipal permit exports; California uses HCD APR Table A2.
# A new house counts as paired if its parcel has a qualifying ADU permit issued within the window
# (or if the house permit itself describes an ADU). Each parcel counts once.
# Years stop at 2024 for the city headline so every house has a full follow-up window.
#
# Run from the repository root: Rscript prototypes/adu_uptake_benchmarks/new_home_adu_rate.R
suppressPackageStartupMessages({
  library(data.table) # benchmark_helpers.R expects data.table inputs
  library(tidyverse)
  library(sf)
  library(tigris)
})
options(tigris_use_cache = TRUE)
source("prototypes/adu_uptake_benchmarks/benchmark_helpers.R")
out_dir <- "prototypes/adu_uptake_benchmarks/output"
raw_dir <- "data/raw/adu_benchmarks"
cache_dir <- "data/cache/adu_benchmarks"
windows <- c(180, 365)

latest <- function(dir, pattern) {
  list.files(file.path(raw_dir, dir), pattern, full.names = TRUE) |> sort() |> last()
}
city_polygon <- function(state, geoid) {
  places(state = state, cb = TRUE, year = 2023, progress_bar = FALSE) |>
    filter(GEOID == geoid) |>
    st_transform(5070)
}

# One row per new-house parcel, with the gap to the nearest ADU permit on that parcel.
pair_parcels <- function(houses, adus) {
  gaps <- houses |>
    inner_join(adus, by = "site_id", relationship = "many-to-many") |>
    mutate(gap = abs(as.integer(adu_date - house_date))) |>
    summarise(gap = min(gap), .by = site_id)
  houses |>
    arrange(house_date) |>
    summarise(house_date = first(house_date), house_permits = n(),
              same_permit = any(same_permit), .by = site_id) |>
    left_join(gaps, by = "site_id") |>
    mutate(year = year(house_date), gap = if_else(same_permit, 0L, gap))
}
rate_table <- function(parcels, place) {
  map(windows, \(w) parcels |>
        summarise(houses = n(), paired = sum(!is.na(gap) & gap <= w), .by = year) |>
        mutate(place = place, window_days = w)) |>
    list_rbind() |>
    mutate(pct = 100 * paired / houses)
}

# Durham ----------------------------------------------------------------------
dur_poly <- city_polygon("NC", "3719000")
dur_raw <- fread(latest("durham", "^durham_building_permits_201910_.*\\.csv$"),
                 colClasses = list(character = c("PARCEL_ID", "PIN", "PIN15", "PermitNum", "PID")))
dur_adu <- durham_permits(dur_raw, city_poly = dur_poly)$all_candidates |>
  as_tibble() |>
  filter(is_issued, !is_negated, !is_non_construction, !is_non_sf_host)
dur_loc <- check_in_polygon(dur_raw, "X", "Y", dur_poly)
dur_houses <- dur_raw |>
  as_tibble() |>
  mutate(in_city = dur_loc$in_city, site_id = normalize_site_id(PIN15, PID),
         house_date = parse_ms_date(ISSUE_DATE)) |>
  filter(BLD_Type == "Single Family House", BLDB_ACTIVITY == "NEW",
         !PmtStatus %in% c("Void", "On Hold", ""), !is.na(PmtStatus), nzchar(site_id), in_city %in% TRUE) |>
  mutate(same_permit = PermitNum %in% dur_adu$PermitNum)
dur_demo <- dur_raw |>
  as_tibble() |>
  filter(BLDB_ACTIVITY == "DEM", BLD_Type == "Single Family House") |>
  transmute(site_id = normalize_site_id(PIN15, PID)) |>
  filter(nzchar(site_id)) |>
  distinct()
dur_parcels <- dur_houses |>
  select(site_id, house_date, same_permit) |>
  pair_parcels(dur_adu |> filter(!PermitNum %in% dur_houses$PermitNum) |>
                 select(site_id, adu_date = issue_date)) |>
  mutate(teardown = site_id %in% dur_demo$site_id)

# Bend ------------------------------------------------------------------------
bnd_adu_raw <- fread(latest("bend", "^bend_adu_permits_.*\\.csv$"))
bnd_sfd_raw <- fread(latest("bend", "^bend_new_sfd_permits_201907_.*\\.csv$"))
bnd_adu <- bend_permits(bnd_adu_raw, bnd_sfd_raw, city_poly = city_polygon("OR", "4105800"))$all_candidates |>
  as_tibble() |>
  filter(is_issued, !is_negated, !is_non_new_unit, !is_reissue, nzchar(site_id))
bnd_parcels <- bnd_sfd_raw |>
  as_tibble() |>
  filter(StatusDesc %in% c("Closed", "Permit(s) Issued", "Finaled"), nzchar(trimws(TAXLOT))) |>
  transmute(site_id = trimws(as.character(TAXLOT)), house_date = parse_ms_date(IssueDate), same_permit = FALSE) |>
  pair_parcels(select(bnd_adu, site_id, adu_date = issue_date))

# Portland --------------------------------------------------------------------
pdx_sfd_raw <- fread(latest("portland", "^portland_new_sfd_permits_201701_.*\\.csv$"),
                     colClasses = list(character = c("IS_ADU", "PROPGISID1", "PROPERTYRO", "PROPLOT", "FOLDERNUMB", "REV")))
pdx_adu_raw <- read.csv(latest("portland", "^portland_adu_permits\\.csv$"), stringsAsFactors = FALSE) |> as.data.table()
pdx_demo_raw <- fread(latest("portland", "^portland_res_demo_permits_201701_.*\\.csv$"),
                      colClasses = list(character = c("STATEIDKEY", "PROPERTYKEY", "APPLICATION", "YEAR")))
pdx_houses <- portland_new_houses(pdx_sfd_raw)
pdx_adu_valid <- copy(pdx_adu_raw)[, `:=`(
  adu_date = as.Date(substr(ISSUED_DATE, 1, 10)),
  site_id = normalize_site_id(TAXLOT_STATE_ID),
  app_short = sub("^20(\\d{2}-)", "\\1", APPLICATION),
  revision = grepl("-REV-", APPLICATION, ignore.case = TRUE)
)][!is.na(adu_date) & year(adu_date) %in% 2017:2026 &
     PERMIT_STATUS %in% c("Final", "Issued", "Under Inspection") &
     !grepl("3 or more units", SUB_TYPE, ignore.case = TRUE) &
     NEW_UNIT_COUNT >= 1 & !revision]
pdx_demo <- pdx_demo_raw[
  STATUS %in% c("Final", "Issued", "Under Inspection") &
  TYPE == "Single Family Dwelling" &
  nzchar(normalize_site_id(STATEIDKEY))
] |> as_tibble() |> transmute(site_id = normalize_site_id(STATEIDKEY)) |> distinct()
pdx_parcels <- pdx_houses |>
  as_tibble() |>
  select(site_id, house_date, same_permit) |>
  pair_parcels(pdx_adu_valid |>
                 filter(nzchar(site_id), !app_short %in% pdx_houses$FOLDERNUMB, !APPLICATION %in% pdx_houses$FOLDERNUMB) |>
                 as_tibble() |>
                 select(site_id, adu_date)) |>
  mutate(teardown = site_id %in% pdx_demo$site_id)

# Raleigh ---------------------------------------------------------------------
ral_sfd_raw <- fread(latest("raleigh", "^raleigh_new_sfd_permits_201901_.*\\.csv$"),
                     colClasses = list(character = c("pin", "permitnum", "adu_type")))
ral_adu_raw <- fread(latest("raleigh", "^raleigh_adu_permits\\.csv$"),
                     colClasses = list(character = c("pin", "permitnum", "adu_type")))
ral_houses <- raleigh_new_houses(ral_sfd_raw, ral_adu_raw)
ral_adu_valid <- copy(ral_adu_raw)[, `:=`(
  adu_date = as.Date(substr(issueddate, 1, 10)),
  site_id = normalize_site_id(pin)
)][jurisdiction_inout_ral == "Inside City Limits" &
     statuscurrentmapped %in% c("Permit Finaled", "Permit Issued") &
     !is.na(adu_date)]
ral_parcels <- ral_houses |>
  as_tibble() |>
  select(site_id, house_date, same_permit) |>
  pair_parcels(ral_adu_valid |>
                 filter(nzchar(site_id), !permitnum %in% ral_houses$permitnum) |>
                 as_tibble() |>
                 select(site_id, adu_date))

# Seattle ---------------------------------------------------------------------
sea_sfd_raw <- fread(latest("seattle", "^seattle_new_sfd_permits_.*\\.csv$"),
                     colClasses = list(character = c("PRMT_NR", "RECORDNUMBER", "DEVSITE_ID", "GEOID20", "YEAR_ISSUED")))
sea_demo_raw <- fread(latest("seattle", "^seattle_sfd_demo_permits_.*\\.csv$"),
                      colClasses = list(character = c("PRMT_NR", "RECORDNUMBER", "DEVSITE_ID", "GEOID20", "YEAR_ISSUED")))
sea_dadu_raw <- as.data.table(read.csv(latest("seattle", "^seattle_dadu\\.csv$"),
                                       colClasses = c(GEOID20 = "character", Permit.Number = "character", DevSite_ID = "character"),
                                       stringsAsFactors = FALSE))
sea_aadu_raw <- as.data.table(read.csv(latest("seattle", "^seattle_aadu\\.csv$"),
                                       colClasses = c(GEOID20 = "character", Permit.Number = "character", DevSite_ID = "character"),
                                       stringsAsFactors = FALSE))
sea_houses <- seattle_new_houses(sea_sfd_raw)
sea_adu_valid <- rbind(
  sea_dadu_raw[, .(prmt = Permit.Number, issued_str = Issued.Date, dev_id = DevSite_ID,
                   addr = Project.Address, new_u = New.Units.Permitted)],
  sea_aadu_raw[, .(prmt = Permit.Number, issued_str = Issued.Date, dev_id = DevSite_ID,
                   addr = Project.Address, new_u = New.Units.Permitted)]
)[, `:=`(
  adu_date = as.Date(lubridate::parse_date_time(issued_str, orders = c("mdy HMS p", "mdy"))),
  dev_key = normalize_site_id(dev_id),
  addr_key = norm_addr(addr)
)][!is.na(adu_date) & new_u >= 1]
sea_houses[, same_permit := (PRMT_NR %in% sea_adu_valid$prmt) | desc_mentions_adu]

# Match Seattle ADUs to development sites first by DevSite_ID, then by normalized address.
sea_sites <- sea_houses |>
  as_tibble() |>
  arrange(house_date) |>
  summarise(house_date = first(house_date), house_permits = n(),
            same_permit = any(same_permit), any_condo = any(CONDO_Y_N == "Y"),
            dev_key = first(dev_key),
            addr_keys = list(unique(addr_key[nzchar(addr_key)])), .by = site_id)
sea_sep_adu <- sea_adu_valid |> filter(!prmt %in% sea_houses$PRMT_NR) |> as_tibble()
sea_gap_dev <- sea_sites |> filter(nzchar(dev_key)) |> select(site_id, house_date, dev_key) |>
  inner_join(filter(sea_sep_adu, nzchar(dev_key)), by = "dev_key", relationship = "many-to-many") |>
  transmute(site_id, gap = abs(as.integer(adu_date - house_date)))
sea_gap_adr <- sea_sites |> select(site_id, house_date, addr_keys) |> unnest(addr_keys) |> rename(addr_key = addr_keys) |>
  inner_join(filter(sea_sep_adu, nzchar(addr_key)), by = "addr_key", relationship = "many-to-many") |>
  transmute(site_id, gap = abs(as.integer(adu_date - house_date)))
sea_gaps <- bind_rows(sea_gap_dev, sea_gap_adr) |> summarise(gap = min(gap), .by = site_id)

sea_demo_dedup <- sea_demo_raw[!duplicated(PRMT_NR)]
sea_demo_dev <- unique(normalize_site_id(sea_demo_dedup$DEVSITE_ID))
sea_demo_adr <- unique(norm_addr(sea_demo_dedup$ADDRESS))
sea_parcels <- sea_sites |>
  left_join(sea_gaps, by = "site_id") |>
  mutate(year = year(house_date),
         gap = if_else(same_permit, 0L, gap),
         teardown = (nzchar(dev_key) & dev_key %in% sea_demo_dev) |
                    map_lgl(addr_keys, \(ak) any(ak %in% sea_demo_adr)))

# Minneapolis -----------------------------------------------------------------
mpls_poly <- city_polygon("MN", "2743000")
mpls_sfd_raw <- fread(latest("minneapolis", "^minneapolis_new_sfd_permits_201501_.*\\.csv$"),
                      colClasses = list(character = c("APN", "permitNumber")))
mpls_demo_raw <- fread(latest("minneapolis", "^minneapolis_sfd_demo_permits_201501_.*\\.csv$"),
                       colClasses = list(character = c("APN", "permitNumber")))
mpls_adu_raw <- fread(latest("minneapolis", "^minneapolis_adu_permits\\.csv$"),
                      colClasses = list(character = c("APN", "permitNumber")))
mpls_houses <- minneapolis_new_houses(mpls_sfd_raw)
mpls_adu_valid <- minneapolis_permits(mpls_adu_raw, city_poly = mpls_poly, years = 2016:2026)$all_candidates |>
  as_tibble() |>
  filter(!is_trade, is_issued, !is_commercial_daycare, !is_negated, !is_repair_or_nonunit,
         !is_duplex_host, has_xy %in% TRUE, in_city %in% TRUE, nzchar(site_id),
         !permitNumber %in% mpls_houses$permitNumber)
mpls_demo <- mpls_demo_raw[!status %in% c("Expired", "Cancelled") & nzchar(normalize_site_id(APN))] |>
  as_tibble() |> transmute(site_id = normalize_site_id(APN)) |> distinct()
mpls_parcels <- mpls_houses |>
  as_tibble() |>
  select(site_id, house_date, same_permit) |>
  pair_parcels(select(mpls_adu_valid, site_id, adu_date = issue_date)) |>
  mutate(teardown = site_id %in% mpls_demo$site_id)

# California ------------------------------------------------------------------
# Houses: single-family detached rows. Repeated reports of one permit collapse because each
# parcel counts once. Placeholder APNs are dropped from both sides.
bad_apn <- "PEND|^N/?A$|NONE|NULL|UNKNOWN|TBD|VARIOUS|MULTIPLE|AVAILABLE"
ca <- read_csv("data/raw/hcd_apr/tablea2.csv", show_col_types = FALSE, guess_max = 1e5,
               col_select = c(JURIS_NAME, CNTY_NAME, APN, UNIT_CAT, BP_ISSUE_DT1)) |>
  mutate(date = ymd(BP_ISSUE_DT1, quiet = TRUE),
         apn = str_remove_all(str_to_upper(APN), "[^A-Z0-9]")) |>
  filter(UNIT_CAT %in% c("SFD", "ADU"), year(date) %in% 2018:2025,
         str_count(apn, "[0-9]") >= 5, !str_detect(apn, bad_apn)) |>
  mutate(site_id = paste(str_to_upper(JURIS_NAME), apn))
ca_parcels <- ca |>
  filter(UNIT_CAT == "SFD") |>
  distinct(site_id, house_date = date) |>
  mutate(same_permit = FALSE) |>
  pair_parcels(ca |> filter(UNIT_CAT == "ADU") |> distinct(site_id, adu_date = date)) |>
  left_join(distinct(ca, site_id, county = CNTY_NAME) |> distinct(site_id, .keep_all = TRUE), by = "site_id")

rates <- bind_rows(
  rate_table(filter(dur_parcels, year %in% 2020:2025), "Durham"),
  rate_table(filter(bnd_parcels, year %in% 2020:2025), "Bend"),
  rate_table(filter(pdx_parcels, year %in% 2018:2025), "Portland"),
  rate_table(filter(ral_parcels, year %in% 2020:2025), "Raleigh"),
  rate_table(filter(sea_parcels, year %in% 2019:2025), "Seattle"),
  rate_table(filter(mpls_parcels, year %in% 2016:2025), "Minneapolis"),
  rate_table(ca_parcels, "California"),
  rate_table(filter(ca_parcels, county == "Los Angeles"), "Los Angeles County"),
  rate_table(filter(ca_parcels, county != "Los Angeles"), "California excluding LA County")
) |>
  arrange(place, window_days, year)
write_csv(rates, file.path(out_dir, "new_home_adu_rates.csv"))

# Census Building Permits Survey, one-unit permits. The California parcel match covers only about
# half of these houses, so paired / BPS is a floor if unmatched houses have no ADU.
bps <- list.files("data/raw/bps/county", "^co20\\d\\da\\.txt$", full.names = TRUE) |>
  map(\(f) read_csv(f, skip = 3, col_names = FALSE, show_col_types = FALSE,
                    col_types = cols(.default = "c")) |>
        transmute(year = as.integer(str_extract(basename(f), "20\\d\\d")), state = X2, county = X3,
                  homes = as.numeric(X8))) |>
  list_rbind()
ca_floor <- rates |>
  filter(place == "California", window_days == 365) |>
  left_join(summarise(filter(bps, state == "06"), bps = sum(homes), .by = year), by = "year") |>
  mutate(floor_pct = 100 * paired / bps)
il_homes <- bps |>
  filter(state == "17", year %in% 2020:2025) |>
  summarise(homes = sum(homes), .by = year) |>
  pull(homes) |>
  mean()

bps_place <- read_csv(file.path(cache_dir, "bps_place_1unit_2018_2025.csv"), show_col_types = FALSE) |>
  filter(year %in% 2020:2024) |>
  summarise(bps_1unit = sum(units_1_unit), .by = place)

raw_permits_20_24 <- tibble(
  place = c("Durham", "Bend", "Portland", "Raleigh", "Seattle", "Minneapolis"),
  raw_permits = c(
    sum(year(dur_houses$house_date) %in% 2020:2024),
    nrow(filter(bnd_sfd_raw, StatusDesc %in% c("Closed", "Permit(s) Issued", "Finaled"),
                nzchar(trimws(TAXLOT)), year(parse_ms_date(IssueDate)) %in% 2020:2024)),
    sum(year(pdx_houses$house_date) %in% 2020:2024),
    sum(year(ral_houses$house_date) %in% 2020:2024),
    sum(year(sea_houses$house_date) %in% 2020:2024),
    sum(year(mpls_houses$house_date) %in% 2020:2024)
  )
)

ca_county <- ca_parcels |>
  filter(year %in% 2022:2025) |>
  summarise(houses = n(), paired = sum(!is.na(gap) & gap <= 365), .by = county) |>
  filter(houses >= 200) |>
  mutate(pct = 100 * paired / houses)
headline <- rates |>
  filter(window_days == 365, year %in% 2020:2024) |>
  summarise(houses = sum(houses), paired = sum(paired), .by = place) |>
  mutate(pct = 100 * paired / houses, il = il_homes * pct / 100) |>
  arrange(match(place, c("Portland", "Raleigh", "Seattle", "Minneapolis", "Durham", "Bend",
                         "California", "California excluding LA County", "Los Angeles County")))

bps_comp <- headline |>
  inner_join(raw_permits_20_24, by = "place") |>
  left_join(bps_place, by = "place") |>
  mutate(pct_of_bps = 100 * raw_permits / bps_1unit)

teardown_tbl <- bind_rows(
  dur_parcels |> filter(year %in% 2020:2024) |> mutate(place = "Durham"),
  pdx_parcels |> filter(year %in% 2020:2024) |> mutate(place = "Portland"),
  sea_parcels |> filter(year %in% 2020:2024) |> mutate(place = "Seattle"),
  mpls_parcels |> filter(year %in% 2020:2024) |> mutate(place = "Minneapolis")
) |>
  summarise(houses = n(), paired = sum(!is.na(gap) & gap <= 365), .by = c(place, teardown)) |>
  mutate(pct = 100 * paired / houses) |>
  arrange(match(place, c("Portland", "Seattle", "Minneapolis", "Durham")), desc(teardown))

sea_condo_tbl <- sea_parcels |>
  filter(year %in% 2020:2024) |>
  summarise(houses = n(), paired = sum(!is.na(gap) & gap <= 365), .by = any_condo) |>
  mutate(pct = 100 * paired / houses) |>
  arrange(desc(any_condo))

# Unmatched ADUs (missing parcel/lot key) across city ADU pools
unmatched_tbl <- tibble(
  place = c("Portland", "Raleigh", "Seattle", "Minneapolis", "Durham", "Bend"),
  window = c("2018–2025", "2021–2025", "2020–2025", "2022–2025", "2020–2025", "2020–2024"),
  total_valid = c(
    nrow(filter(pdx_adu_valid, year(adu_date) %in% 2018:2025)),
    nrow(filter(ral_adu_valid, issueddate_yr %in% 2021:2025)),
    nrow(filter(sea_adu_valid, year(adu_date) %in% 2020:2025)),
    nrow(filter(mpls_adu_valid, issue_yr %in% 2022:2025)),
    nrow(filter(dur_adu, issue_yr %in% 2020:2025)),
    nrow(filter(bnd_adu, issue_yr %in% 2020:2024))
  ),
  missing_lot_key = c(
    sum(!nzchar(filter(pdx_adu_valid, year(adu_date) %in% 2018:2025)$site_id)),
    sum(!nzchar(filter(ral_adu_valid, issueddate_yr %in% 2021:2025)$site_id)),
    sum(!nzchar(filter(sea_adu_valid, year(adu_date) %in% 2020:2025)$dev_key) &
          !nzchar(filter(sea_adu_valid, year(adu_date) %in% 2020:2025)$addr_key)),
    sum(!nzchar(filter(mpls_adu_valid, issue_yr %in% 2022:2025)$site_id)),
    sum(!nzchar(filter(dur_adu, issue_yr %in% 2020:2025)$site_id)),
    sum(!nzchar(filter(bnd_adu, issue_yr %in% 2020:2024)$site_id))
  )
)

n <- \(x) format(round(x), big.mark = ",", trim = TRUE)

md <- c(
  "# ADUs paired with newly built single-family houses", "",
  "Generated by `new_home_adu_rate.R`. Share of new-house parcels that also have an ADU permit within 365 days either side of the house permit (or describe an ADU inside the house permit). Each parcel counts once.", "",
  "## New houses permitted 2020–2024", "",
  sprintf("The last column applies each rate to Illinois's average of %s one-unit permits a year (Census BPS, 2020–2025).", n(il_homes)), "",
  "| Place | New-house parcels | With an ADU | Rate | Illinois ADUs/yr at this rate |", "|---|---:|---:|---:|---:|",
  sprintf("| %s | %s | %s | %.1f%% | %s |", headline$place, n(headline$houses), n(headline$paired), headline$pct, n(headline$il)), "",
  "## Teardown replacements versus other lots, 2020–2024", "",
  "Raleigh and Bend are omitted because their public permit exports lack a complete post-2019 demolition series.", "",
  "| Place | Single-family demolition permit on lot | New-house parcels | With an ADU | Rate |", "|---|---|---:|---:|---:|",
  with(teardown_tbl, sprintf("| %s | %s | %s | %s | %.1f%% |", place, if_else(teardown, "Yes", "No"), n(houses), n(paired), pct)), "",
  "## Seattle: condo/plat sites versus fee-simple lots, 2020–2024", "",
  "| Condo parcel or plat (`CONDO_Y_N = Y`) | New-house sites | With an ADU | Rate |", "|---|---:|---:|---:|",
  with(sea_condo_tbl, sprintf("| %s | %s | %s | %.1f%% |", if_else(any_condo, "Yes", "No"), n(houses), n(paired), pct)), "",
  "## Comparison with Census BPS one-unit permits, 2020–2024", "",
  "Census BPS one-unit totals include fee-simple attached townhouses/rowhouses, which explains most of the gap between detached single-family permits and BPS in Portland, Raleigh, Durham, and Bend.", "",
  "| City | New-house parcels | Raw SFD permits | Census BPS 1-unit | Raw SFD / BPS |", "|---|---:|---:|---:|---:|",
  with(bps_comp, sprintf("| %s | %s | %s | %s | %.0f%% |", place, n(houses), n(raw_permits), n(bps_1unit), pct_of_bps)), "",
  "## Unmatched ADUs (missing parcel/lot identifier)", "",
  "| City (window) | Valid ADU permits | Missing lot key | Notes |", "|---|---:|---:|---|",
  sprintf("| %s (%s) | %s | %d | %s |",
          unmatched_tbl$place, unmatched_tbl$window, n(unmatched_tbl$total_valid), unmatched_tbl$missing_lot_key,
          c("Matched on `TAXLOT_STATE_ID` (2 missing; 0 missing among tract-located modeled permits).",
            "Matched on Wake County `pin` (0 missing inside city limits).",
            "Matched on `DevSite_ID` (10 missing) then normalized `Address` (0 missing both).",
            "Matched on Hennepin County `APN` (0 missing).",
            "Matched on `PIN15`/`PID` (0 missing).",
            "Matched on `TAXLOT` (0 missing).")), "",
  "## California by year", "",
  "The floor divides the same paired parcels by all BPS one-unit permits. Parcel-matched houses cover about half of BPS permits.", "",
  "| Year | Matched-parcel rate | Floor |", "|---|---:|---:|",
  with(filter(ca_floor, !is.na(bps)), sprintf("| %d | %.1f%% | %.1f%% |", year, pct, floor_pct)), "",
  sprintf("Across %d counties with at least 200 new-house parcels in 2022–2025, the median rate is %.1f%% (middle half %.1f%%–%.1f%%).",
          nrow(ca_county), median(ca_county$pct), quantile(ca_county$pct, .25), quantile(ca_county$pct, .75)), "",
  "## Limits and data audits", "",
  sprintf("- **Subdivision and cottage-cluster lot sharing:** Counting each taxlot or development site once collapses multi-house parent lots before final platting—notably Portland Middle Housing Land Division (`MHLD`) cottage clusters (%s raw SFD permits on %s taxlots in 2020–2024) and Seattle condo/unit-lot developments (%s raw permits on %s sites). In Raleigh, %s raw permits map to %s unique PINs.",
          n(filter(bps_comp, place == "Portland")$raw_permits), n(filter(bps_comp, place == "Portland")$houses),
          n(filter(bps_comp, place == "Seattle")$raw_permits), n(filter(bps_comp, place == "Seattle")$houses),
          n(filter(bps_comp, place == "Raleigh")$raw_permits), n(filter(bps_comp, place == "Raleigh")$houses)),
  "- **Standalone ADUs and negated mentions:** Screened out standalone ADUs misclassified as `Single Family Dwelling` (1 unit) in Portland or `censuslandusecode = 101` in Raleigh, as well as negated ADU mentions (`DOES NOT INCLUDE ADU`, `NOT AN ADU`, `FUTURE ADU ... NO REQUEST RECEIVED`).",
  sprintf("- **Same-permit ADUs:** In Portland (%d of %d paired lots in 2020–2024), Seattle (%d of %d paired sites), and Minneapolis (%d of %d), most or all paired ADUs are authorized on the new house's own permit rather than a separate ADU permit. California HCD APR Table A2 misses ADUs mentioned only inside an SFD permit.",
          sum(filter(pdx_parcels, year %in% 2020:2024)$same_permit), sum(filter(pdx_parcels, year %in% 2020:2024)$gap <= 365, na.rm = TRUE),
          sum(filter(sea_parcels, year %in% 2020:2024)$same_permit), sum(filter(sea_parcels, year %in% 2020:2024)$gap <= 365, na.rm = TRUE),
          sum(filter(mpls_parcels, year %in% 2020:2024)$same_permit), sum(filter(mpls_parcels, year %in% 2020:2024)$gap <= 365, na.rm = TRUE)),
  "- **Durham:** Excludes ADU records flagged as duplex, townhouse, or multi-unit hosts (such as the Ascend Brightleaf \"Casitas\" duplexes)."
)
write_lines(md, file.path(out_dir, "new_home_adu_summary.md"))
