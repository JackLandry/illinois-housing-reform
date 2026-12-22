# =====================================================================================================
# fit_block_model.R -- the parcel-free "block" version of the lot model, plus two validation tests
# =====================================================================================================
# PURPOSE: statewide we have no parcel files, so the final model needs a unit that exists everywhere: the part of a
#   2020 Census block inside one 2016 zoning district and near transit. This script (a) checks that block-level
#   density ratios and the Chicago total match the lot-level results (Test 1) and (b) checks the block model can
#   predict building in held-out parts of the city using only statewide-available inputs (Test 2).
# INPUTS: zoning_2016_01.geojson, tl_2020_17_tabblock20.zip, cb_2020_17_bg_500k.zip (OBSERVED); act_coverage_strict.geojson,
#   il_stop_peak.csv (derived from GTFS); output/chicago_projects_2021_2025.csv; output/il_tract_tod_screen.csv (ESTIMATED);
#   output/lot_density_ratios.csv and lot_upzoning_chicago.csv (from fit_lot_model.R); block_places.R, block_baseline.R.
# OUTPUTS (output/): block_density_specs.csv, block_vs_lot_ratios.csv, block_vs_lot_totals.csv, block_holdout_areas.csv;
#   cache data/cache/tod_il/chicago_block_pieces.rds (rebuilt when inputs or code change; see cached_rds in lot_lib.R).
# PIPELINE: 7th script of stage_transit, before project_blocks_il.R. Docs: output/block_projection_summary.md.
# RUN: Rscript prototypes/tod_il/fit_block_model.R
# Worked example (Test 2): the city's tracts are grouped into 10 map areas by k-means on tract centroids; each area is
#   predicted by a model trained on the other nine. predicted/built = 1.1 would mean a 10% overestimate for that area.
# =====================================================================================================
# Parcel-free version of the lot model, and a test of whether it reproduces the lot results in Chicago.
#
# Unit: the part of a 2020 Census block that lies in one 2016 zoning district and near transit. No parcel file is read.
# Test 1: same density ratios and same Chicago total as fit_lot_model.R?
# Test 2: can today's building on low-density land be predicted in places left out of the fit, from inputs available statewide?
#
# Run from repo root: Rscript prototypes/tod_il/fit_block_model.R   (after fit_lot_model.R)
suppressPackageStartupMessages({library(sf); library(tidyverse); library(fixest)})
source("prototypes/tod_il/lot_lib.R")
OUT <- "prototypes/tod_il/output"; CACHE <- "data/cache/tod_il"; limits <- read_limits(); setFixest_notes(FALSE)
BANDS <- c("5,000+", "2,500", "1,000-1,350", "400-700", "300 or less")   # same bands and edges as fit_lot_model.R
band_of <- \(x) factor(case_when(x >= 5000 ~ BANDS[1], x >= 2500 ~ BANDS[2], x >= 1000 ~ BANDS[3], x >= 400 ~ BANDS[4], .default = BANDS[5]), BANDS)

f <- file.path(CACHE, "chicago_block_pieces.rds")
# The slow step: cut each Chicago block by 2016 zoning district and the transit area into "pieces", measure each
# piece's area (m2), rail distance, and by-right homes permitted inside it (projects within 30 m, ASSUMED tolerance).
# Cached; the key is the md5 of every input file plus this function's code, so edits trigger a rebuild.
inputs <- c(zoning = "data/raw/chicago_permits/zoning_2016_01.geojson", act = "prototypes/parking_demand/output/act_coverage_strict.geojson",
            blocks = "data/raw/tiger/tl_2020_17_tabblock20.zip", stops = "prototypes/transit_frequency_il/output/il_stop_peak.csv",
            projects = file.path(OUT, "chicago_projects_2021_2025.csv"), lib = "prototypes/tod_il/lot_lib.R")
cached_rds(f, inputs, function() {
  zone <- st_read("data/raw/chicago_permits/zoning_2016_01.geojson", quiet = TRUE) |> rename_with(tolower, -geometry) |> st_transform(CRS_M) |> st_make_valid() |>
    mutate(code = density_code(zone_class)) |> filter(!is.na(code)) |> select(code)
  act <- st_read("prototypes/parking_demand/output/act_coverage_strict.geojson", quiet = TRUE) |> st_transform(CRS_M) |> st_make_valid() |> st_union()
  block <- st_read("/vsizip/data/raw/tiger/tl_2020_17_tabblock20.zip", quiet = TRUE) |> filter(COUNTYFP20 == "031", HOUSING20 > 0) |> st_transform(CRS_M) |>
    select(block = GEOID20, homes20 = HOUSING20, land = ALAND20) |> st_filter(st_as_sfc(st_bbox(zone)))
  st_agr(block) <- st_agr(zone) <- "constant"
  piece <- st_intersection(block, zone)
  inside <- lengths(st_within(piece, act)) > 0; touch <- lengths(st_intersects(piece, act)) > 0
  part <- st_intersection(piece[touch & !inside, ], act)
  piece <- bind_rows(piece[inside, ], part) |> mutate(m2 = as.numeric(st_area(geometry)))
  rail <- read_csv("prototypes/transit_frequency_il/output/il_stop_peak.csv", show_col_types = FALSE) |> filter(rail, near_il) |> st_as_sf(coords = c("lon", "lat"), crs = 4326) |> st_transform(CRS_M)
  ctr <- st_centroid(st_geometry(piece))
  piece$rail_m <- as.numeric(st_distance(ctr, st_geometry(rail)[st_nearest_feature(ctr, rail)], by_element = TRUE))
  proj <- read_csv(file.path(OUT, "chicago_projects_2021_2025.csv"), show_col_types = FALSE) |> filter(pathway == "by_right") |> st_as_sf(coords = c("longitude", "latitude"), crs = 4326) |> st_transform(CRS_M)
  i <- st_nearest_feature(proj, piece); d <- as.numeric(st_distance(proj, piece[i, ], by_element = TRUE))
  hit <- tibble(i, d, u = proj$units) |> filter(d <= 30) |> summarise(y = sum(u), .by = i)
  piece$y <- 0; piece$y[hit$i] <- hit$y
  piece |> st_drop_geometry() |> summarise(rail_m = weighted.mean(rail_m, m2), m2 = sum(m2), y = sum(y), .by = c(block, homes20, land, code))
})
screen <- read_csv(file.path(OUT, "il_tract_tod_screen.csv"), col_types = cols(geoid = "c"), show_col_types = FALSE) |> select(tract = geoid, rent = median_gross_rent, value = median_value_acs)
source("prototypes/tod_il/block_places.R", local = TRUE)
city_blocks <- block_places() |> filter(place_key == "14000")
b <- readRDS(f) |> filter(m2 > 50) |> semi_join(city_blocks, by = "block") |>
  mutate(tract = str_sub(block, 1, 11), band = relevel(band_of(limits$lot_sf_per_home[match(code, limits$code)]), BANDS[2]), low = str_detect(code, "^R[ST]"), density = homes20 / (land / 4046.86)) |>
  left_join(screen, by = "tract")

# ---- test 1 ---------------------------------------------------------------------------------------------------------------
# Same Poisson-with-tract-effects model as the lot "main" spec, on block pieces (offset = log of piece area). m2 > 50
# above drops slivers (ASSUMED cut-off). Only blocks in the city of Chicago (place 14000) are used.
# density = homes per acre in 2020 (4,046.86 m2 per acre).
m <- fepois(y ~ band | tract, data = b, offset = ~log(m2), cluster = ~tract)
# Business/commercial zoning is a proxy for corridor sites. BC has no
# 5,000+ district, so only compare its target rates against BC1 here.
res <- filter(b, str_starts(code, "R"))
bc <- filter(b, str_starts(code, "BC"))
outside_core <- filter(b, !str_starts(code, "D")) |> mutate(commercial = str_starts(code, "BC"))
alternative <- list(
  "All blocks" = m,
  "Residential only" = update(m, data = res),
  "Business and commercial only" = update(m, data = bc),
  "Rail distance" = update(m, y ~ band + log(rail_m + 100) | tract, data = b),
  "Residential with rail distance" = update(m, y ~ band + log(rail_m + 100) | tract, data = res),
  "Outside downtown" = update(m, data = outside_core),
  "Outside downtown with commercial indicator and rail distance" =
    update(m, y ~ band + commercial + log(rail_m + 100) | tract, data = outside_core)
)
block_specs <- imap_dfr(alternative, \(fit, label) {
  co <- coef(fit)
  keep <- startsWith(names(co), "band")
  tibble(model = label, band = sub("^band", "", names(co)[keep]), ratio = exp(co[keep]))
})
write_csv(block_specs, file.path(OUT, "block_density_specs.csv"))
ct <- coeftable(m)
lot <- read_csv(file.path(OUT, "lot_density_ratios.csv"), show_col_types = FALSE) |> filter(model == "+ same tract (main)")
cmp <- tibble(band = str_remove(rownames(ct), "^band"), block = exp(ct[, 1]), block_lo = exp(ct[, 1] - 1.96 * ct[, 2]), block_hi = exp(ct[, 1] + 1.96 * ct[, 2])) |>
  left_join(select(lot, band, lot = ratio, lot_lo = lo, lot_hi = hi), by = "band")
write_csv(cmp, file.path(OUT, "block_vs_lot_ratios.csv"))
base <- b |> filter(low) |> summarise(y = sum(y), .by = band)
r <- c(setNames(1, BANDS[2]), setNames(cmp$block, cmp$band))
tot <- map(BANDS[3:5], \(t) tibble(target_band = t, block = sum(base$y * pmax(r[[t]] / r[as.character(base$band)] - 1, 0)))) |> bind_rows() |>
  left_join(read_csv(file.path(OUT, "lot_upzoning_chicago.csv"), show_col_types = FALSE) |> filter(model == "+ same tract (main)") |> select(target_band, lot = extra_homes, lo, hi), by = "target_band")
write_csv(tot, file.path(OUT, "block_vs_lot_totals.csv"))

# ---- test 2: hold out whole areas of the city, in turn ------------------------------------------------------------------------
ctr <- st_read("/vsizip/data/raw/tiger/cb_2020_17_bg_500k.zip", quiet = TRUE) |> filter(COUNTYFP == "031") |> mutate(tract = substr(GEOID, 1, 11)) |> st_transform(CRS_M) |> st_centroid() |> suppressWarnings()
xy <- as_tibble(st_coordinates(ctr)) |> mutate(tract = ctr$tract) |> summarise(across(c(X, Y), mean), .by = tract) |> filter(tract %in% b$tract)
set.seed(7); xy$fold <- kmeans(scale(xy[c("X", "Y")]), 10, nstart = 20)$cluster   # 10 geographic folds; seed fixes them
source("prototypes/tod_il/block_baseline.R", local = TRUE)
h <- baseline_sample(b) |> left_join(xy, by = "tract")
stopifnot(!anyNA(h$fold))
h <- map_dfr(sort(unique(h$fold)), function(k) {
  train <- filter(h, fold != k)
  test <- filter(h, fold == k)
  mutate(test, pred = predict(fit_baseline(train), newdata = test, type = "response"),
         flat = m2 * sum(train$y) / sum(train$m2))
})
hold <- h |> summarise(built = sum(y), predicted = sum(pred), flat_rate = sum(flat), .by = fold) |>
  mutate(ratio = predicted / built) |> arrange(built)
write_csv(hold, file.path(OUT, "block_holdout_areas.csv"))
trc <- h |> summarise(built = sum(y), pred = sum(pred), flat = sum(flat), .by = tract)
options(width = 170); print(as.data.frame(cmp), digits = 3); print(as.data.frame(tot), digits = 3); print(as.data.frame(hold), digits = 3)
cat("Tract rank correlation, model:", cor(trc$built, trc$pred, method = "spearman"), " flat rate per acre:", cor(trc$built, trc$flat, method = "spearman"), "\n")
cat("Area-level mean abs error, model:", mean(abs(hold$predicted - hold$built)), " flat:", mean(abs(hold$flat_rate - hold$built)), " mean built:", mean(hold$built), "\n")
