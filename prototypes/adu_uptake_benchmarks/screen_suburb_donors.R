# STATUS: EXPLORATORY. Not run by scripts/rebuild.sh; nothing in the central ADU model or the training panel reads it.
# Screens Montgomery County, MD and Cary, NC ADU-candidate permits (downloaded by collect_suburb_donors.R) into counts of
# first-ADU-per-address by year, divided by a single-family-home denominator from ACS 2020-2024 (observed).
#   output/suburb_donor_adu_screen.md    report with counts, rates and caveats
#   output/suburb_donor_adu_permits.csv  classified permits (address text dropped; keeps permit number, year, class)
# Host type: Montgomery's permit feed has no parcel ID, only a use code (SINGLE FAMILY DWELLING, RESIDENTIAL ACCESSORY STRUCTURE,
# GARAGE kept; TOWNHOUSE and others dropped). Cary rows carry a parcel PIN but no land-use code, so the host is the permit class
# "Single Family Residential" (or a new single-family ADU permit type). Run from the repo root:
#   Rscript prototypes/adu_uptake_benchmarks/screen_suburb_donors.R
suppressPackageStartupMessages(library(tidyverse))
OUT <- "prototypes/adu_uptake_benchmarks/output"
newest <- \(dir, pat) sort(list.files(dir, pat, full.names = TRUE), decreasing = TRUE)[1]

neg <- regex(paste("not approved( for)?( an?)?( legal)? adu", "non-adu", "no adu", "not (an? )?adu", "not for adu", "remove[d]? .{0,40}adu",
                   "without (an? )?adu", "not to be used as", sep = "|"), ignore_case = TRUE)
pos <- regex("\\badu\\b|accessory dwelling|accessory apartment|utility dwelling|accessory use dwelling|accessory use permit.{0,3}dwelling", ignore_case = TRUE)
dedupe_first <- \(d) d |> filter(!is.na(site)) |> arrange(date_used) |> distinct(site, .keep_all = TRUE)

# ---- Montgomery County, MD ----
md <- read_csv(newest("data/raw/adu_benchmarks/montgomery_md", "candidates"), col_types = cols(.default = "c")) |>
  mutate(desc = str_replace_all(description, "&nbsp;", " "),
         date_used = as.Date(substr(coalesce(issueddate, addeddate), 1, 10)),
         site = str_squish(str_to_upper(paste(stno, predir, stname, suffix, zip))),
         has_tag = str_detect(desc, "This is an Accessory Dwelling Unit")) |>
  filter(usecode %in% c("SINGLE FAMILY DWELLING", "RESIDENTIAL ACCESSORY STRUCTURE", "GARAGE"),
         str_detect(desc, pos), !str_detect(desc, neg) | has_tag) |>
  mutate(city = "Montgomery Co., MD", host_class = if_else(worktype == "CONSTRUCT" & usecode == "SINGLE FAMILY DWELLING", "new_home_adu", "existing_home_adu"))
md_kept <- dedupe_first(md)

# ---- Cary, NC ----
nc <- read_csv(newest("data/raw/adu_benchmarks/cary", "candidates"), show_col_types = FALSE) |>
  mutate(date_used = coalesce(issuedate, applieddate),
         site = coalesce(as.character(pin), str_squish(str_to_upper(originaladdress1)))) |>
  filter(originalcity == "CARY", str_detect(permitclass, "^Single Family"), str_detect(description, pos),
         !str_detect(description, regex("chicken|demo", ignore_case = TRUE)),
         !str_detect(statuscurrent, "REJECTED|EXPIRED|ADMINISTRATIVELY CLOSED")) |>
  mutate(city = "Cary, NC", host_class = if_else(workclass == "New", "new_home_adu", "existing_home_adu"))
nc_kept <- dedupe_first(nc)

kept <- bind_rows(md_kept |> transmute(city, permit = permitno, date_used, host_class, usecode, desc = str_trunc(desc, 150)),
                  nc_kept |> transmute(city, permit = permitnum, date_used, host_class, usecode = permitclass, desc = str_trunc(description, 150)))
write_csv(kept |> select(-desc), file.path(OUT, "suburb_donor_adu_permits.csv"))

# ---- eligible single-family homes (ACS 2020-2024, 1-unit detached + attached) ----
acs_b25024 <- \(geo_regex) read_delim(pipe(sprintf("unzip -p data/raw/acs/acs5_2024_table_based/5YRData.zip data/prt01/prod/sumfile_new/output/2024/5YRData/acsdt5y2024-b25024.dat | LC_ALL=C grep -E '^(GEO_ID|%s)'", geo_regex)),
                                      delim = "|", col_types = cols(GEO_ID = "c", .default = "d"), progress = FALSE) |>
  transmute(GEO_ID, sf = B25024_E002 + B25024_E003)
mo <- acs_b25024("0500000US24031|1600000US24(68325|31175|76650)")
mo_sf <- mo$sf[mo$GEO_ID == "0500000US24031"] - sum(mo$sf[mo$GEO_ID != "0500000US24031"])
cary_sf <- read_csv("data/raw/adu_benchmarks/acs_nc_places_2024.csv", show_col_types = FALSE) |> filter(GEO_ID == 3710740) |> pull(sf_homes)
denom <- tibble(city = c("Montgomery Co., MD", "Cary, NC"), sf_homes = c(mo_sf, cary_sf))

counts <- kept |> mutate(yr = year(date_used)) |> count(city, yr, host_class) |> pivot_wider(names_from = host_class, values_from = n, values_fill = 0)
rates <- kept |> filter(host_class == "existing_home_adu", year(date_used) %in% 2020:2025) |> mutate(yr = year(date_used)) |>
  count(city, yr, name = "permits") |> left_join(denom, by = "city") |>
  mutate(per_1k_sf = round(1000 * permits / sf_homes, 3), sf_homes = format(round(sf_homes), big.mark = ","))
fmt <- \(d) c(paste0("| ", paste(names(d), collapse = " | "), " |"), paste0("|", strrep("---|", ncol(d))),
              apply(d, 1, \(r) paste0("| ", paste(r, collapse = " | "), " |")))
writeLines(c("# Suburban donor candidates: Montgomery County, MD and Cary, NC (exploratory screen)", "",
  "Generated by `screen_suburb_donors.R`. Not in the training panel. Counts are the first ADU-related permit per address after the filters below.", "",
  "## First-ADU-per-address permits by year (all years kept)", "", fmt(counts |> arrange(city, yr)), "",
  "## Existing-home ADU permits per 1,000 single-family homes (2020-2025, complete years)", "",
  "Denominators are observed ACS 2020-24 1-unit homes: Montgomery County minus Rockville, Gaithersburg and Takoma Park (which permit separately and are not in the feed); Cary place. No zoning or lot screen, so rates are lower bounds.", "",
  fmt(rates), "",
  "## How the permits were classified", "",
  "- Montgomery: description names an ADU / accessory dwelling / accessory apartment; permits stating 'not approved for ADU', 'non-ADU' or similar are dropped unless the county's boilerplate 'This is an Accessory Dwelling Unit' appears. Use codes kept: single-family dwelling, residential accessory structure, garage.",
  "- Cary: single-family residential permit classes only, address in Cary, rejected / expired / administratively closed permits dropped.",
  "- Both: first permit per address kept, so revisions and later unrelated permits at the same address are not counted again.", "",
  "## Weaknesses", "",
  "- Montgomery's feed carries no parcel ID, and the boilerplate phrase appears to be a property-level note that also lands on unrelated permits (for example a porch addition at a house that already has an ADU). First-per-address reduces but cannot remove this; many permits are legalizations of existing basement units, which are real ADU additions to the licensed stock but are not new construction.",
  "- Montgomery's county ADU licensing (DHCA) is separate from permits, so counts here are building permits that mention an ADU, not licenses.",
  "- Cary's 2020 'accessory use / utility dwelling' zoning approvals are filed under MISC OTHER and are excluded here, so 2020 shows no Cary ADUs even though about 8 such approvals exist; counts are single digits a year, so rates swing with one permit.",
  "- Place denominators are not zoning-adjusted as the existing panel cities' denominators are."),
  file.path(OUT, "suburb_donor_adu_screen.md"))
cat(readLines(file.path(OUT, "suburb_donor_adu_screen.md")), sep = "\n")
