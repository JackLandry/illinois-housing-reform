# build_passthrough.R -- STEP 1 of scripts/rebuild.sh stage_fees. Supports docs/fee_varying_passthrough_plan.md.
# Inputs: data/raw/fees_il/vacant_lots.csv and zcta.zip (O, download_lots.R); data/raw/fhfa_land/land-prices_2024_20_june.xlsx
#   (O, FHFA land prices, used to value the same land as extra yard); prototypes/fee_proforma/assumptions.yml (A: the cut);
#   assumptions.yml `passthrough` (A: minimum sale counts, lot-cost tests, resamples).
# Outputs: data/cache/fees_il/ sale-level gaps (not published) and area pass-through results in output/.
# Method in short: gap = lot price - value of the same land as yard; normal_lot_cost() = median gap outside the Chicago
#   metro; the zoning gap = gap - normal cost; gap_share() converts that to a 0-1 share of the fee cut.
# Run: Rscript prototypes/fees_il/build_passthrough.R
# Price gap between a building lot and the same land as extra yard, for each vacant lot sale.
# Run from the repository root after download_lots.R. Writes sale-level gaps to data/cache (not published) and area results to output/.
suppressPackageStartupMessages({library(tidyverse); library(readxl)})
root <- "prototypes/fees_il"
source(file.path(root, "passthrough_lib.R"))
pro <- yaml::read_yaml("prototypes/fee_proforma/assumptions.yml")
cache <- "data/cache/fees_il"; dir.create(cache, recursive = TRUE, showWarnings = FALSE)
land <- "data/raw/fhfa_land/land-prices_2024_20_june.xlsx"
sheet <- \(name, cols) suppressMessages(read_excel(land, name, skip = 2, col_names = cols))
zip5 <- \(x) sprintf("%05d", as.integer(x))
# December CPI-U, as in new_construction_values_il/values.R. Gaps are in 2024 dollars, like the model's home values.
cpi <- c("2018" = 251.233, "2021" = 278.802, "2022" = 296.797, "2023" = 306.746, "2024" = 315.605, "2025" = 324.054)

# ---- FHFA: house values, typical lots, and the two lot-size coefficients --------------------------------------
coefs <- sheet("Standardization Parameters", c("state", "name", "county", "curve", "slope", "sqft", "age")) |>
  filter(state == "Illinois") |> transmute(county = as.character(county), across(c(curve, slope), as.numeric))
counties <- sheet("Cross-Section Counties ", c("state", "name", "county", "q", "acre", "share", "lot", "sqft", "std", "asis")) |>
  filter(state == "Illinois") |> transmute(county = as.character(county), county_lot = as.numeric(lot))
zips <- sheet("Panel ZIP Codes", c("zip", "year", "q", "acre", "share", "std", "asis")) |>
  filter(year == 2022) |> transmute(zip = zip5(zip), fhfa_house = as.numeric(asis)) |>
  full_join(sheet("Cross-Section ZIP Codes", c("zip", "q", "acre", "share", "lot", "sqft", "std", "asis")) |>
              filter(!is.na(zip)) |> transmute(zip = zip5(zip), zip_lot = as.numeric(lot)), by = "zip")
# FHFA covers few Chicago and rural ZIP codes. Fall back to the Census median home value (ACS 2020-24, centered on 2022).
acs <- read_delim(pipe("unzip -p data/raw/acs/acs5_2024_table_based/5YRData.zip data/prt01/prod/sumfile_new/output/2024/5YRData/acsdt5y2024-b25077.dat | LC_ALL=C grep -E '^(GEO_ID|860)'"),
                  delim = "|", show_col_types = FALSE, progress = FALSE) |>
  transmute(zip = str_sub(GEO_ID, -5), acs_house = if_else(B25077_E001 > 0, as.numeric(B25077_E001), NA_real_))
hpi <- \(file, col) suppressMessages(read_excel(file.path("data/raw/fhfa_hpi/annual", file), col_names = FALSE, skip = 6)) |>
  select(id = all_of(col), year = all_of(col + 1), hpi = all_of(col + 3)) |>
  mutate(across(c(year, hpi), \(x) suppressWarnings(as.numeric(x)))) |> filter(year %in% 2021:2025) |>
  mutate(growth = hpi / hpi[match(2022, year)], .by = id) |> select(id, year, growth)
zip_hpi <- hpi("hpi_at_zip5.xlsx", 1) |> rename(zip = id, g_zip = growth)
county_hpi <- hpi("hpi_at_county.xlsx", 3) |> filter(str_starts(id, "17")) |> rename(county = id, g_county = growth)
state_hpi <- county_hpi |> summarise(g_state = median(g_county, na.rm = TRUE), .by = year)

# ---- sales -----------------------------------------------------------------------------------------------------
fips <- read_csv(sprintf("data/raw/bps/county/co%da.txt", 2025), skip = 3, col_names = FALSE, col_types = cols(.default = "c")) |>
  filter(X2 == "17") |> transmute(county = paste0(X2, X3), key = str_to_lower(X6) |> str_remove("county") |> str_remove_all("[^a-z]"))
sales <- read_csv("data/raw/fees_il/vacant_lots.csv", col_types = cols(.default = "c"))
stopifnot(nrow(sales) > 1000, nrow(sales) < 50000, !anyDuplicated(sales$declaration_id))
lots <- sales |>
  transmute(year = as.integer(str_sub(date_recorded, 1, 4)), key = str_remove_all(str_to_lower(line_1_county), "[^a-z]"),
            town = name_key(line_1_city), zip = str_sub(line_1_zip_code, 1, 5),
            lot = lot_sqft(line_1_lot_size_or_acreage), price = as.numeric(line_13_net_consideration)) |>
  left_join(fips, by = "key") |> left_join(coefs, by = "county") |> left_join(counties, by = "county") |>
  left_join(zips, by = "zip") |> left_join(acs, by = "zip") |>
  left_join(zip_hpi, by = c("zip", "year")) |> left_join(county_hpi, by = c("county", "year")) |> left_join(state_hpi, by = "year") |>
  mutate(region = case_when(county == "17031" & town == "chicago" ~ "Chicago", county == "17031" ~ "Suburban Cook",
                            county %in% COLLAR ~ "Collar", .default = "Other Illinois"),
         across(c(slope, curve), \(x) coalesce(x, median(coefs[[cur_column()]]))),
         typical_lot = coalesce(zip_lot, county_lot),
         house = coalesce(fhfa_house, acs_house) * coalesce(g_zip, g_county, g_state),
         yard = yard_value(house, lot, typical_lot, slope, curve),
         yard_straight = yard_value(house, lot, typical_lot, slope, 1),
         real = cpi[["2024"]] / cpi[as.character(year)],
         gap = (price - yard) * real, gap_straight = (price - yard_straight) * real)
steps <- list("Sales after the download screens" = rep(TRUE, nrow(lots)), "County recognized" = !is.na(lots$county), "Price above $1,000" = lots$price > 1000,
              "Lot size readable" = !is.na(lots$lot), "Lot between 2,000 sq ft and 2 acres" = between(lots$lot, 2000, 87120),
              "House value and typical lot available" = !is.na(lots$gap))
kept <- accumulate(steps, \(x, y) x & coalesce(y, FALSE))
lots <- lots[kept[[length(kept)]], ] |> mutate(houselike = price >= house)
clean <- filter(lots, !houselike)
funnel <- tibble(step = c(names(steps), "Priced below a typical local house"), sales = c(map_int(kept, sum), nrow(clean)))

# Chicago's permits are reported as one town, so group its ZIP codes by house value into equal thirds of sales.
cuts <- quantile(clean$house[clean$region == "Chicago"], c(1/3, 2/3))
tier_of <- \(house) as.character(cut(house, c(-Inf, cuts, Inf), labels = c("Lower-priced", "Middle", "Higher-priced")))
lots <- lots |> mutate(tier = if_else(region == "Chicago", tier_of(house), NA_character_))
clean <- filter(lots, !houselike)
deduction <- normal_lot_cost(clean$gap, clean$county)

points <- read_tsv(pipe("unzip -p data/raw/fees_il/zcta.zip"), col_types = cols(.default = "c"), name_repair = str_squish) |>
  transmute(zip = GEOID, lat = as.numeric(INTPTLAT), lon = as.numeric(INTPTLONG)) |> filter(between(lat, 36.9, 42.6), between(lon, -91.6, -87))
miles <- \(lat1, lon1, lat2, lon2) 69.05 * sqrt((lat1 - lat2)^2 + ((lon1 - lon2) * cos(41.9 * pi / 180))^2)
lots <- lots |> left_join(points, by = "zip") |> mutate(miles_out = miles(lat, lon, 41.8819, -87.6278))   # ZIP code center to downtown
clean <- filter(lots, !houselike)

# ---- where homes are permitted ------------------------------------------------------------------------------------
zip_values <- full_join(zips, acs, by = "zip") |> transmute(zip, house = coalesce(fhfa_house, acs_house))
projects <- read_csv("prototypes/tod_il/output/chicago_projects_2021_2025.csv", show_col_types = FALSE)
near <- points |> filter(str_starts(zip, "606|607|608")) |> inner_join(filter(zip_values, !is.na(house)), by = "zip")
projects$zip <- map2_chr(projects$latitude, projects$longitude, \(y, x) near$zip[which.min(miles(y, x, near$lat, near$lon))])
chicago <- projects |> left_join(zip_values, by = "zip") |>
  mutate(tier = tier_of(house), type = if_else(units == 1, "single", "multi")) |>
  summarise(project_units = sum(units), .by = c(tier, type)) |> mutate(part = project_units / sum(project_units), .by = type)
places <- read_csv("prototypes/parking_il/output/permits_by_place.csv", col_types = cols(county = "c", place_key = "c"), show_col_types = FALSE) |>
  transmute(county, town = name_key(place), single = one, multi = small + large) |>
  pivot_longer(c(single, multi), names_to = "type", values_to = "units") |>
  mutate(region = case_when(town == "chicago" & county == "17031" ~ "Chicago", county == "17031" ~ "Suburban Cook",
                            county %in% COLLAR ~ "Collar", .default = "Other Illinois"))
permits <- bind_rows(filter(places, region != "Chicago"),
  filter(places, region == "Chicago") |> inner_join(select(chicago, tier, type, part), by = "type", relationship = "many-to-many") |>
    mutate(units = units * part) |> select(-part)) |>
  mutate(tier = if ("tier" %in% names(pick(everything()))) tier else NA_character_)
stopifnot(near(sum(permits$units), sum(places$units)))
write_csv(lots |> select(year, county, region, town, zip, tier, lot, price, house, gap, gap_straight, houselike, miles_out), file.path(cache, "lot_gaps.csv"))
write_csv(permits, file.path(cache, "permit_weights.csv"))

# ---- compare with Gyourko and Krimmel (2021), Table 2. Same measure: no deduction, per quarter acre, 2018 dollars ------------
rings <- clean |> filter(county %in% CHICAGO_METRO) |> filter(!is.na(miles_out)) |>
  mutate(ring = cut(miles_out, c(-1, 15, 30, Inf), labels = c("Under 15 miles", "15-30 miles", "Over 30 miles")),
         qacre = gap * cpi[["2018"]] / cpi[["2024"]] / lot * 10890) |>
  summarise(sales = n(), p25 = quantile(qacre, .25), median = median(qacre), p75 = quantile(qacre, .75), .by = ring) |> arrange(ring) |>
  mutate(paper_sales = c(15, 55, 169), paper = c(402566, 24929, 4125))

# ---- results -------------------------------------------------------------------------------------------------------------------
cut_dollars <- pro$fees$total_per_unit * pro$fees$cut_share
shared <- clean |> mutate(share = gap_share(gap - deduction, cut_dollars))
areas <- area_shares(shared, permits)
by_region <- shared |> summarise(sales = n(), price = median(price), gap = median(gap - deduction), none = mean(share == 0), full = mean(share == 1), simple = mean(share), .by = region) |>
  left_join(areas |> summarise(share = weighted.mean(share, units), .by = c(region, type)) |> pivot_wider(names_from = type, values_from = share), by = "region") |>
  arrange(match(region, c("Chicago", "Suburban Cook", "Collar", "Other Illinois")))
tiers <- shared |> filter(region == "Chicago") |> summarise(sales = n(), low = min(house), high = max(house), share = mean(share), .by = tier) |>
  left_join(chicago |> select(tier, type, part) |> pivot_wider(names_from = type, values_from = part), by = "tier") |> arrange(low)
coverage <- areas |> summarise(units = sum(units), .by = c(source, type)) |> mutate(part = units / sum(units), .by = type)
write_csv(areas, file.path(root, "output/passthrough_areas.csv")); write_csv(rings, file.path(root, "output/passthrough_rings.csv"))
m <- scales::label_dollar(accuracy = 1); p <- scales::label_percent(accuracy = 1); n <- scales::label_comma(accuracy = 1)
src <- coverage |> select(source, type, part) |> pivot_wider(names_from = type, values_from = part, values_fill = 0)
writeLines(c("# How much of the fee cut reaches builders", "",
  sprintf("These shares come from %s sales of vacant lots for homes in 2021-2025. Dollars are 2024 dollars. See the [method](../README.md#pass-through-by-area).", n(nrow(clean))), "",
  "A lot's **gap** is its price minus its value as extra yard, minus normal lot costs. A large gap suggests zoning limits building, so builders would bid the saving into land prices.", "",
  sprintf("Normal lot costs are set to **%s**, the typical gap outside the nine-county Chicago area. This assumes zoning adds nothing to the typical lot there.", m(deduction)), "",
  "## By area", "",
  "| Area | Sales | Median lot price | Median gap | Sales where none of the saving counts | Sales where all of it counts | Simple average | Houses, weighted by permits | Apartments, weighted by permits |",
  "|---|---:|---:|---:|---:|---:|---:|---:|---:|",
  with(by_region, sprintf("| %s | %s | %s | %s | %s | %s | %s | **%s** | **%s** |", region, n(sales), m(price), m(gap), p(none), p(full), p(simple), p(single), p(multi))), "",
  "Gaps are measured only on lots for houses. Apartments borrow them.", "",
  "## Inside Chicago", "",
  "Chicago reports permits as one town. ZIP codes are grouped by typical house value, then weighted by where homes were permitted.", "",
  "| ZIP code group | Sales | House values | Share that counts | Share of one-unit permits | Share of 2+ unit permits |", "|---|---:|---:|---:|---:|---:|",
  with(tiers, sprintf("| %s | %d | %s to %s | %s | %s | %s |", tier, sales, m(low), m(high), p(share), p(single), p(multi))), "",
  "## Check against published Chicago gaps", "",
  "Same measure as Gyourko and Krimmel's Table 2: no deduction, per quarter acre, 2018 dollars. Ours cover the Illinois side of the metro only. Distance uses ZIP code centers.", "",
  "| Distance from downtown | Our sales | Our median | Our middle half | Published median | Published sales |", "|---|---:|---:|---:|---:|---:|",
  with(rings, sprintf("| %s | %s | %s | %s to %s | %s | %d |", ring, n(sales), m(median), m(p25), m(p75), m(paper), paper_sales)), "",
  "## Where each share comes from", "", "Share of permitted homes using each level of detail.", "",
  "| Level | Houses | Apartments |", "|---|---:|---:|", with(src, sprintf("| %s | %s | %s |", source, p(single), p(multi))), "",
  "## Sales kept", "", "| Step | Sales |", "|---|---:|", with(funnel, sprintf("| %s | %s |", step, n(sales)))),
  file.path(root, "output/passthrough.md"))
cat("Deduction:", deduction, "\n")
