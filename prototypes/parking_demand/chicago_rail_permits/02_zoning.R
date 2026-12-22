# Classifies projects as zoning change / no zoning change with ONE rule for 2019-2026.
#
# change = (a) the site is in a Planned Development, or
#          (b) the zoning map shows an applicant-filed ordinance for the site dated within LOOKBACK years before the
#              permit. City-initiated ordinances (numbered A... or MA...) are skipped: they can rezone a whole corridor
#              (the one over 4725 N Clifton covers 12 hectares) and are not project approvals, or
#          (c) a passed City Council reclassification title covers one of the project's permit addresses in that window.
# (a) and (b) use location, so rezonings filed under another frontage are caught. The current map keeps only the latest
# ordinance for a site, so (c) covers sites rezoned again after the permit.
#
# Sourced by 03_compare.R. Reads only the extracts in data/.
source("prototypes/parking_demand/chicago_rail_permits/helpers.R")
LOOKBACK <- 8

zoning_map <- st_read(file.path(DATA, "zoning_current_sites.geojson"), quiet = TRUE) |> st_transform(26916) |> st_make_valid() |>
  transmute(zone_class, applicant_filed = !str_detect(coalesce(ordinance, ""), "^M?A"), ord_date = as.Date(str_sub(as.character(ordinance_1), 1, 10)), pd = as.numeric(pd_num) > 0 | str_detect(zone_class, "^PD"))
zoning_2016 <- st_read(file.path(DATA, "zoning_2016_sites.geojson"), quiet = TRUE) |> st_transform(26916) |> st_make_valid() |>
  transmute(zone_2016 = zone_class)

SUFFIX <- "(?:AVE|AV|ST|BLVD|RD|PL|DR|CT|PKWY|PARKWAY|HWY|TER|WAY|LN|SQ)"
clerk <- read_csv(file.path(DATA, "clerk_rezonings_passed.csv"), show_col_types = FALSE) |>
  filter(str_detect(subStatus, "^Passed")) |>
  transmute(recordNumber, passed = as.Date(str_sub(coalesce(finalActionDate, introductionDate), 1, 10)),
            hit = str_match_all(str_to_upper(title), paste0("(\\d{1,5})(?:\\s*-\\s*(\\d{1,5}))?\\s+([NSEW])\\s+([A-Z0-9 ]+?)\\s+", SUFFIX, "\\b"))) |>
  mutate(hit = map(hit, \(m) tibble(lo = as.numeric(m[, 2]), hi = as.numeric(m[, 3]), dir = m[, 4], street = m[, 5]))) |>
  unnest(hit) |>
  mutate(hi = coalesce(hi, lo), hi = if_else(hi < lo, lo - lo %% 10^nchar(hi) + hi, hi))   # "1472-76" style ranges

classify_zoning <- function(p) {   # p: permit, address, issued, latitude, longitude
  pts <- st_as_sf(p, coords = c("longitude", "latitude"), crs = 4326) |> st_transform(26916)
  near <- st_nearest_feature(pts, zoning_map); old <- st_nearest_feature(pts, zoning_2016)
  titles <- p |> mutate(num = as.numeric(str_extract(address, "^\\d+")), dir = str_match(address, "^\\d+ ([NSEW]) ")[, 2],
                        street = str_remove(str_remove(address, "^\\d+ [NSEW] "), paste0("\\s+", SUFFIX, "$"))) |>
    inner_join(clerk, by = c("dir", "street"), relationship = "many-to-many") |>
    filter(num >= lo, num <= hi, passed <= issued, passed >= issued - 365.25 * LOOKBACK) |>
    summarise(clerk_records = str_c(unique(recordNumber), collapse = " "), title_date = max(passed), .by = permit)
  p |> mutate(zone_class = zoning_map$zone_class[near], ord_date = zoning_map$ord_date[near], zone_2016 = zoning_2016$zone_2016[old],
              in_pd = zoning_map$pd[near] %in% TRUE,
              map_change = !is.na(ord_date) & zoning_map$applicant_filed[near] & ord_date <= issued & ord_date >= issued - 365.25 * LOOKBACK) |>
    left_join(titles, by = "permit") |>
    mutate(title_change = !is.na(clerk_records), zoning_change = in_pd | map_change | title_change)
}
