# Does the national-data footprint (EPA Smart Location Database) give the same Transit-Oriented Density answer as the GTFS footprint?
# Test on Illinois outside Chicago, where the answer is known (prototypes/tod_il/output/block_projection_il.csv).
# Step 1 re-runs the portable code on the Illinois GTFS footprint: it must reproduce the published number (checks the re-implementation).
# Step 2 swaps in the SLD footprint (naive, then calibrated in sample). Step 3 calibrates on Cook + collar and tests downstate.
# Run from the repo root: Rscript states/_template/validation/tod_illinois_check.R
suppressPackageStartupMessages({library(tidyverse); library(sf)})
for (f in c("data_census", "timing", "tod")) source(file.path("states/_template/R", paste0(f, ".R")))
source("prototypes/tod_il/lot_lib.R"); source("prototypes/tod_il/block_places.R")   # read-only: Illinois cache helper and place lookup
OUT <- "prototypes/tod_il/output"; cache <- "data/cache/states/il"; dir.create(cache, recursive = TRUE, showWarnings = FALSE)
par <- tod_borrowed()
screen <- read_csv(file.path(OUT, "il_tract_tod_screen.csv"), col_types = cols(geoid = "c"), show_col_types = FALSE) |> select(tract = geoid, value = median_value_acs)
chi <- block_places() |> filter(place_key == "14000") |> pull(block)
pub <- read_csv(file.path(OUT, "block_projection_il.csv"), show_col_types = FALSE) |> filter(!area %in% c("Chicago", "Illinois")) |>
  summarise(published_net_full_pace = sum(net_permits), .by = target)

blocks <- read_blocks("17") |> filter(!block %in% chi) |> mutate(tract = str_sub(block, 1, 11)) |> left_join(screen, by = "tract")
run <- function(d, label) {
  cells <- tod_cells(d, par)
  tod_result(cells, par) |> mutate(footprint = label, homes_in_footprint = sum(d$homes20 * pmin(1, d$m2 / pmax(d$land, 1))), .before = 1)
}

# Step 1: the Illinois GTFS footprint (block pieces already cut to the transit polygon).
gtfs <- readRDS("data/cache/tod_il/il_block_transit.rds") |> filter(!block %in% chi, m2 > 50) |> select(block, homes20, land, m2) |>
  mutate(tract = str_sub(block, 1, 11)) |> left_join(screen, by = "tract")
r_gtfs <- run(gtfs, "GTFS (Illinois pipeline)")

# Step 2: the SLD footprint, with the share of land in the footprint calibrated on Illinois itself (in sample).
sld <- read_sld("17"); b <- blocks_to_bg10(blocks, "17")
stopifnot(mean(!is.na(b$bg10)) > 0.99)
m2g <- gtfs |> select(block, m2_gtfs = m2)
shares <- fit_footprint_share(b, sld, m2g)
write_csv(shares, "states/_template/borrowed/tod_sld_footprint_share.csv")
whole_bg <- function(t) b |> left_join(sld, by = "bg10") |> filter(homes20 > 0, coalesce(d4c, 0) >= t) |> mutate(m2 = land)
r_naive <- run(whole_bg(4), "SLD naive: whole block group, D4C >= 4")
r_sld <- run(sld_footprint(b, sld, shares), "SLD calibrated share (in sample)")

# Step 3: out of sample. Calibrate on Cook and its collar counties, predict downstate, whose published answer is the benchmark.
rta <- c("17031", "17043", "17089", "17093", "17097", "17111", "17197")
in_rta <- \(x) str_sub(x, 1, 5) %in% rta
shares_rta <- fit_footprint_share(filter(b, in_rta(block)), sld, m2g)
r_hold <- run(sld_footprint(filter(b, !in_rta(block)), sld, shares_rta), "SLD calibrated on Cook + collar, tested downstate")
r_hold_gtfs <- run(filter(gtfs, !in_rta(block)), "GTFS, downstate only")

pub_ds <- read_csv(file.path(OUT, "block_projection_il.csv"), show_col_types = FALSE) |> filter(area == "Downstate") |>
  transmute(lot_sf_per_home = target, published_net_full_pace = net_permits)
all_res <- bind_rows(r_gtfs, r_naive, r_sld) |> left_join(pub, by = c("lot_sf_per_home" = "target"))
hold <- bind_rows(r_hold_gtfs, r_hold) |> left_join(pub_ds, by = "lot_sf_per_home")
res <- bind_rows(all_res, hold) |> mutate(ratio_to_published = net_full_pace / published_net_full_pace)
write_csv(res, "states/_template/validation/tod_illinois_check.csv")
options(width = 220)
print(res |> select(footprint, limit, eligible_acres, gross_full_pace, net_full_pace, published_net_full_pace, ratio_to_published), digits = 4)
