# EXPLORATORY / ILLUSTRATIVE — outside the canonical rebuild; supports linked research notes.
# Purpose: Compare Evanston permit outcomes with assessor-record changes as a local validation check.
# Inputs (observed/estimated/assumed): Observed Evanston permit/assessor records; linkage and classification rules are assumptions.
# Outputs: Evanston comparison and validation CSVs.
# Pipeline position: no automatic rebuild stage; run manually to reproduce the linked exploratory analysis.
# Documentation: evanston_comparison.md; see prototypes/missing_middle/README.md for dependencies and order.
# Run from repository root: Rscript prototypes/missing_middle/evanston_comparison.R

# Exploratory comparison only: run from the repository root.
suppressPackageStartupMessages({
  library(tidyverse)
  library(sf)
  library(DBI)
  library(RSQLite)
  library(fixest)
})
source("prototypes/tod_il/lot_lib.R")
setFixest_notes(FALSE)

raw <- "data/raw"
out <- "prototypes/missing_middle"
zone <- st_read(file.path(raw, "tod_cook/evanston.geojson"), quiet = TRUE) |>
  filter(ZONE_CODE %in% c("R1", "R2", "R3")) |>
  st_transform(CRS_M) |> st_make_valid()
bb <- st_bbox(st_transform(zone, 4326))
con <- dbConnect(SQLite(), file.path(raw, "cook_assessor/ptaxsim.db"))
geo <- dbGetQuery(con, paste(
  "select pin10, longitude, latitude, geometry from pin_geometry_raw",
  "where 2020 between start_year and end_year",
  "and longitude between ? and ? and latitude between ? and ?"),
  params = as.list(unname(bb[c("xmin", "xmax", "ymin", "ymax")]))) |>
  distinct(pin10, .keep_all = TRUE)
stopifnot(nrow(geo) > 0)
pts <- geo |> select(-geometry) |>
  st_as_sf(coords = c("longitude", "latitude"), crs = 4326) |> st_transform(CRS_M)
hits <- st_intersects(pts, zone)
pts <- pts[lengths(hits) == 1, ] |>
  mutate(zone = zone$ZONE_CODE[unlist(hits[lengths(hits) == 1])])
dbWriteTable(con, "sample", st_drop_geometry(pts) |> select(pin10), temporary = TRUE)
classes <- dbGetQuery(con, paste(
  "select substr(pin,1,10) pin10, class from pin where year=2020",
  "and substr(pin,1,10) in (select pin10 from sample)")) |>
  group_by(pin10) |>
  summarise(house = all(class %in% c(as.character(202:209), "234", "278")),
            .groups = "drop") |> filter(house)
dbDisconnect(con)
geo <- geo |> semi_join(classes, by = "pin10") |> st_as_sf(wkt = "geometry", crs = 4326) |>
  st_transform(CRS_M) |> st_make_valid() |>
  mutate(lot_sf = as.numeric(st_area(geometry)) * SF_PER_M2) |>
  st_drop_geometry() |> arrange(desc(lot_sf)) |> distinct(pin10, .keep_all = TRUE)
pts <- pts |> inner_join(geo, by = "pin10") |> filter(lot_sf > 0)
blocks <- st_read("/vsizip/data/raw/tiger/tl_2020_17_tabblock20.zip", quiet = TRUE) |>
  filter(COUNTYFP20 == "031") |> select(GEOID20) |> st_transform(CRS_M)
bhits <- st_intersects(pts, blocks)
pts <- pts[lengths(bhits) == 1, ] |>
  mutate(tract = substr(blocks$GEOID20[unlist(bhits[lengths(bhits) == 1])], 1, 11))

# R3 needs 3,500 square feet per home; do not treat smaller R3 lots as duplex-eligible.
pts <- pts |>
  mutate(group = case_when(zone %in% c("R1", "R2") ~ "single",
                           zone == "R3" & lot_sf >= 7000 ~ "duplex",
                           .default = NA_character_)) |>
  filter(!is.na(group))
permit_pins <- read_csv(file.path(raw, "tod_cook/new_building_pins.csv"),
                        col_types = cols(pin = "c"), show_col_types = FALSE) |>
  transmute(pin10 = substr(pin, 1, 10)) |> distinct()
pts <- pts |> mutate(active = as.integer(pin10 %in% permit_pins$pin10),
                     duplex = as.integer(group == "duplex"))
d <- st_drop_geometry(pts)
stopifnot(!anyDuplicated(d$pin10), all(is.finite(d$lot_sf)))

summarize_groups <- function(x, sample) {
  x |> summarise(lots = n(), active = sum(active),
                 rate_per_1000 = 1000 * active / lots,
                 median_lot_sf = median(lot_sf),
                 .by = group) |> mutate(sample = sample, .before = 1)
}
overlap <- d |> group_by(tract) |> filter(n_distinct(group) == 2) |> ungroup()
events <- overlap |> group_by(tract) |> filter(sum(active) > 0) |> ungroup()
near <- pts |> filter(between(lot_sf, 7000, 12000))
other <- st_is_within_distance(near, near, dist = 200)
near$matched <- map_lgl(seq_len(nrow(near)), \(i)
  any(near$duplex[other[[i]]] != near$duplex[i] & near$tract[other[[i]]] == near$tract[i]))
near <- near |> filter(matched) |> st_drop_geometry()
counts <- bind_rows(summarize_groups(d, "all"),
                    summarize_groups(overlap, "same-tract overlap"),
                    summarize_groups(events, "model tracts"),
                    summarize_groups(near, "within 200m, 7000-12000 sqft"))
write_csv(counts, file.path(out, "evanston_counts.csv"))
cat("\nCounts:\n"); print(as_tibble(counts), n = Inf)
cat("\nOverlapping tracts:", n_distinct(overlap$tract),
    "; model tracts:", n_distinct(events$tract), "\n")
if (n_distinct(events$group[events$active == 1]) == 2) {
  fit <- fepois(active ~ duplex + log(lot_sf) | tract, data = events, cluster = ~tract)
  ci <- as.numeric(confint(fit)["duplex", ])
  result <- tibble(sample = "same-tract, area-adjusted", outcome = "new-building permit flag",
                   tracts = n_distinct(events$tract), lots = nrow(events),
                   active_single = sum(events$active[events$duplex == 0]),
                   active_duplex = sum(events$active[events$duplex == 1]),
                   ratio = exp(coef(fit)[["duplex"]]), lo = exp(ci[1]), hi = exp(ci[2]))
} else {
  result <- tibble(sample = "same-tract, area-adjusted", outcome = "new-building permit flag",
                   tracts = n_distinct(events$tract), lots = nrow(events),
                   active_single = sum(events$active[events$duplex == 0]),
                   active_duplex = sum(events$active[events$duplex == 1]),
                   ratio = NA_real_, lo = NA_real_, hi = NA_real_)
}
write_csv(result, file.path(out, "evanston_fit.csv"))
print(result, width = Inf)

# Independent check: recent assessor year built is not a permit or a complete
# inventory of multifamily buildings and may refer to a different parcel vintage.
assessor <- read_csv(file.path(raw, "cook_assessor/cook_residential_characteristics_2026.csv"),
  col_types = cols(pin = "c", char_yrblt = "d", char_use = "c", .default = col_skip()),
  show_col_types = FALSE) |>
  mutate(pin10 = substr(pin, 1, 10)) |>
  semi_join(d |> select(pin10), by = "pin10") |>
  summarise(assessed = TRUE,
            recent = any(between(char_yrblt, 2021, 2025), na.rm = TRUE),
            recent_single = any(between(char_yrblt, 2021, 2025) & char_use == "Single-Family", na.rm = TRUE),
            recent_multi = any(between(char_yrblt, 2021, 2025) & char_use == "Multi-Family", na.rm = TRUE),
            .by = pin10)
check_groups <- function(x, sample) {
  x |> left_join(assessor, by = "pin10") |>
    mutate(across(c(assessed, recent, recent_single, recent_multi), \(x) coalesce(x, FALSE))) |>
    summarise(lots = n(), assessed = sum(assessed), recent = sum(recent),
              recent_single = sum(recent_single), recent_multi = sum(recent_multi),
              permit = sum(active), both = sum(active & recent), .by = group) |>
    mutate(sample = sample, .before = 1)
}
check <- bind_rows(check_groups(d, "all"),
                   check_groups(near, "within 200m, 7000-12000 sqft"))
write_csv(check, file.path(out, "evanston_assessor_check.csv"))
cat("\nAssessor cross-check:\n"); print(as_tibble(check))
