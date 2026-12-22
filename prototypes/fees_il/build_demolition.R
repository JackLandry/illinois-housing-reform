# Existing homes demolished per extra home permitted, by part of Illinois and building type:
#   rate = Chicago teardown rate x (1 - share of new homes built on open land)
#
# 1. Chicago teardown rate (estimated from permits): homes removed by demolition permits matched to a new building
#    at the same address or parcel number, counting demolitions up to 3 years before the new permit (1 year after).
#    Demolition permits record homes removed only from 2024, so older ones are given the recent average.
# 2. Open-land share (estimated from maps): share of Census addresses added 2020-2024 that have newly developed
#    land (2014-2024) in their block. Chicago is close to zero, so its rate stands for already developed land.
#    Applying that rate to developed land elsewhere is an assumption.
#
# No parcels. Needs internet, data/raw/{addcount,nlcd,tiger,bps,decennial_pl} and about 3 GB of temporary space.
# Run from the repository root: Rscript prototypes/fees_il/build_demolition.R
suppressPackageStartupMessages({
  library(tidyverse)
  library(jsonlite)
  library(terra)
})

OUT <- "prototypes/fees_il/output"
RAW <- "data/raw"
API <- "https://data.cityofchicago.org/resource/ydr8-5enu.json"
YEARS_BEFORE <- c(3, 1, 5, 30)          # first is the main estimate; 30 means every permit since 2006
LOT_M2 <- c(1000, 500, 2000)            # new developed land one added home needs to count as open land
SMALL_GAIN <- 20                        # blocks adding this many addresses or fewer stand in for 1-unit building
COLLAR <- c("043", "089", "097", "111", "197")
MODEL_YEARS <- yaml::read_yaml("prototypes/fees_il/assumptions.yml")$permit_years

# ---- 1. Chicago teardown rate ----
# Live records change as the city revises permits. The opt-in aggregate
# reproduces the published fee scenario without freezing land or permit mix.
live_teardowns <- function() {
  fetch <- function(where) {
    url <- \(q) paste0(API, "?", q, "&$where=", URLencode(where, reserved = TRUE))
    expected <- as.integer(fromJSON(url("$select=count(*)"))$count)
    cols <- "permit_,permit_type,issue_date,street_number,street_direction,street_name,residential_unit_change,pin_list"
    x <- as_tibble(fromJSON(url(paste0("$select=", cols, "&$order=permit_&$limit=50000"))))
    stopifnot(nrow(x) == expected)
    x
  }
  permits <- bind_rows(
    fetch("permit_type='PERMIT - WRECKING/DEMOLITION'"),
    fetch("permit_type='PERMIT - NEW CONSTRUCTION' AND residential_unit_change>0 AND issue_date>='2024-01-01'")) |>
    mutate(date = as.Date(str_sub(issue_date, 1, 10)), units = as.numeric(residential_unit_change),
           address = str_squish(str_to_upper(paste(coalesce(street_number, ""), coalesce(street_direction, ""), coalesce(street_name, "")))),
           pin = map(coalesce(pin_list, ""), \(t) unique(substr(str_remove_all(str_extract_all(t, "\\d{14}|\\d{2}-\\d{2}-\\d{3}-\\d{3}")[[1]], "-"), 1, 10))))
  new <- permits |> filter(str_detect(permit_type, "NEW")) |> mutate(id = row_number(), size = if_else(units >= 5, "large", "small"))
  demo <- permits |> filter(str_detect(permit_type, "WRECK")) |> mutate(d = row_number())
  pairs <- bind_rows(
    inner_join(select(new, id, address, new_date = date), select(demo, d, address, date), by = "address", relationship = "many-to-many"),
    inner_join(unnest(select(new, id, pin, new_date = date), pin), unnest(select(demo, d, pin, date), pin), by = "pin", relationship = "many-to-many")) |>
    distinct(id, d, .keep_all = TRUE) |>
    transmute(id, d, days = as.numeric(new_date - date))

  teardown <- function(years) {
    p <- pairs |> filter(days >= -365, days <= years * 365.25) |>
      left_join(select(new, id, size, new_units = units), by = "id") |>
      left_join(transmute(demo, d, removed = -units), by = "d") |>
      mutate(weight = new_units / sum(new_units), .by = d)          # split a demolition across its new permits
    average <- p |> filter(!is.na(removed)) |> distinct(size, d, removed) |> summarise(average = mean(removed), .by = size)
    p |> left_join(average, by = "size") |>
      summarise(demolished = sum(coalesce(removed, average) * weight), .by = size) |>
      left_join(summarise(new, new_homes = sum(units), .by = size), by = "size") |>
      mutate(years_before = years, chicago_rate = demolished / new_homes)
  }
  map(YEARS_BEFORE, teardown) |> list_rbind()
}
chicago <- if (Sys.getenv("FEE_TEARDOWN_SNAPSHOT") == "1") {
  message("Using the published Chicago teardown estimates for the fee model")
  read_tsv("prototypes/fees_il/chicago_teardown_snapshot.tsv", show_col_types = FALSE)
} else {
  live_teardowns()
}
stopifnot(nrow(chicago) == 2 * length(YEARS_BEFORE),
          setequal(chicago$years_before, YEARS_BEFORE),
          setequal(chicago$size, c("small", "large")),
          !anyDuplicated(chicago[c("size", "years_before")]),
          all(abs(chicago$demolished / chicago$new_homes - chicago$chicago_rate) < 1e-10))
write_csv(chicago, file.path(OUT, "demolition_chicago.csv"))

# ---- 2. Open-land share by area ----
addresses <- function(year, stamp) {
  read_delim(sprintf("%s/addcount/%s/17_Illinois_AddressBlockCountList_%s.txt", RAW, year, stamp), "|",
             col_types = cols(.default = "c")) |>
    rename_with(\(x) str_replace_all(x, " ", "_")) |>
    filter(nchar(BLOCK_GEOID) == 15) |>
    transmute(id = BLOCK_GEOID, n = as.numeric(TOTAL_HOUSING_UNITS))
}
tmp <- tempfile("demolition")
dir.create(tmp)
unzip(file.path(RAW, "decennial_pl/il2020.pl.zip"), "ilgeo2020.pl", exdir = tmp)
geo <- str_split(read_lines(file.path(tmp, "ilgeo2020.pl"), locale = locale(encoding = "latin1")), fixed("|"))
geo <- geo[map_chr(geo, 3) == "750"]                              # block records
geo <- tibble(id = map_chr(geo, 10), place = map_chr(geo, 30))
gains <- full_join(addresses(2020, "062022"), addresses(2024, "072024"), by = "id", suffix = c("_2020", "_2024")) |>
  mutate(gain = coalesce(n_2024, 0) - coalesce(n_2020, 0), county = substr(id, 3, 5)) |>
  filter(gain > 0) |>
  left_join(geo, by = "id")

unzip(file.path(RAW, "tiger/tl_2020_17_tabblock20.zip"), exdir = tmp)
walk(c(2014, 2024), \(y) {
  zip <- sprintf("%s/nlcd/Annual_NLCD_LndCov_%d_CU_C1V1.zip", RAW, y)
  unzip(zip, str_subset(unzip(zip, list = TRUE)$Name, "tif$"), exdir = tmp)
})
blocks <- vect(file.path(tmp, "tl_2020_17_tabblock20.shp"))
blocks <- blocks[blocks$GEOID20 %in% gains$id, "GEOID20"]
land <- map(c(2014, 2024), \(y) rast(list.files(tmp, sprintf("%d.*tif$", y), full.names = TRUE)))
blocks <- project(blocks, crs(land[[1]]))
# Crop the national maps to Illinois before reclassifying: developed cover is NLCD classes 21-24.
developed <- map(land, \(r) classify(crop(r, ext(blocks)), cbind(21:24, 1), others = 0))
new_developed <- developed[[1]] == 0 & developed[[2]] == 1
cells <- extract(new_developed, blocks, fun = sum, na.rm = TRUE)
gains <- gains |> left_join(tibble(id = blocks$GEOID20, cells = cells[[2]]), by = "id") |> mutate(cells = coalesce(cells, 0))
unlink(tmp, recursive = TRUE)

share_open <- \(x, lot) sum(pmin(x$gain, x$cells * 900 / lot)) / sum(x$gain)   # a map cell is 900 square meters
by_area <- gains |> mutate(area = case_when(county == "031" ~ "Cook", county %in% COLLAR ~ "Collar counties", .default = "Other Illinois"))
# Chicago and suburban Cook are shown for reference; the fee model works by county, so it uses all of Cook.
reference <- gains |> filter(county == "031") |> mutate(area = if_else(place == "14000", "Chicago", "Suburban Cook"))
open <- expand_grid(type = c("single", "multi"), lot_m2 = LOT_M2) |>
  pmap(\(type, lot_m2) bind_rows(by_area, reference) |>
         filter(type == "multi" | gain <= SMALL_GAIN) |>
         group_by(area) |>
         group_modify(\(x, key) tibble(added = sum(x$gain), open_share = share_open(x, lot_m2))) |>
         ungroup() |>
         mutate(type = type, lot_m2 = lot_m2)) |>
  list_rbind()
write_csv(open, file.path(OUT, "demolition_open_land.csv"))

# ---- 3. 2-4 unit share of the fee model's 2+ unit permits ----
mix <- map(MODEL_YEARS, \(y) read_csv(sprintf("%s/bps/county/co%da.txt", RAW, y), skip = 3, col_names = FALSE,
                                      col_types = cols(.default = "c")) |> filter(X2 == "17")) |>
  list_rbind() |>
  mutate(area = case_when(X3 == "031" ~ "Cook", X3 %in% COLLAR ~ "Collar counties", .default = "Other Illinois"),
         two_to_four = as.numeric(X11) + as.numeric(X14), multi = two_to_four + as.numeric(X17)) |>
  summarise(share_2_4 = sum(two_to_four) / sum(multi), .by = area)

# ---- 4. rates for the fee model, one row per area, type and test ----
rates <- open |>
  filter(area %in% mix$area) |>
  cross_join(tibble(years_before = YEARS_BEFORE)) |>
  left_join(select(chicago, size, years_before, chicago_rate) |> pivot_wider(names_from = size, values_from = chicago_rate),
            by = "years_before") |>
  left_join(mix, by = "area") |>
  mutate(chicago_rate = if_else(type == "single", small, share_2_4 * small + (1 - share_2_4) * large),
         rate = chicago_rate * (1 - open_share)) |>
  select(area, type, years_before, lot_m2, share_2_4, chicago_rate, open_share, rate)
stopifnot(all(between(rates$rate, 0, 1)))
write_csv(rates, file.path(OUT, "demolition_rates.csv"))
print(as.data.frame(chicago), digits = 3)
print(as.data.frame(filter(open, lot_m2 == LOT_M2[1])), digits = 3)
print(as.data.frame(filter(rates, years_before == YEARS_BEFORE[1], lot_m2 == LOT_M2[1])), digits = 3)
