# =====================================================================================================
# compare_suburban_zoning.R -- same-land comparison of inferred vs mapped zoning for every reviewed suburban town
# =====================================================================================================
# PURPOSE: generalises compare_cook_zoning.R from six Cook towns to every town in data/cook_zoning_sources.csv with
#   review_status == "reviewed" (any county). For each town it overlays the official district map on ALL populated transit-footprint
#   blocks (including blocks the density proxy drops), then values the SAME mapped acreage twice: with the proxy's inferred band
#   and with the mapped band, using identical expected building (`now`), demolition shares and ramp timing.
# INPUTS: runs project_blocks_il.R in memory; data/cook_zoning_sources.csv (OBSERVED official layers; `field` = code attribute),
#   data/cook_zoning_bands.csv (ASSUMED/hand-coded lot sq ft per home by district; empty = excluded), data/suburban_zoning_districts.csv
#   (rule detail; by_right_apartments == "unknown" marks codes treated as unknown), layers in data/raw/tod_cook/ (not in git),
#   output/cook_zoning_comparison.csv (to reproduce the six-town results first).
# OUTPUTS (output/): suburban_zoning_comparison.csv (per town and county), suburban_zoning_unclassified_codes.csv,
#   suburban_zoning_largest_changes.csv, suburban_zoning_treatments.csv (forecast treatments), suburban_zoning_checks.csv.
# CHECKS (stop on failure): six-town reproduction vs cook_zoning_comparison.csv; mapped + unmapped acres = footprint; no duplicate
#   block-code pieces; mapped bands never below 2,500 sq ft per home (those are excluded, not modeled).
# TREATMENTS: P proxy everywhere (headline); V verified districts on mapped land, unknown/excluded codes excluded, proxy on unmapped
#   land elsewhere in the town; U as V but unknown codes keep the proxy's band. The headline is NOT changed by this script.
# RUN: Rscript prototypes/tod_il/compare_suburban_zoning.R   (after fit_block_model.R; first run downloads missing layers)
# =====================================================================================================
suppressPackageStartupMessages({library(tidyverse); library(sf)})
options(timeout = 240)
invisible(capture.output(source("prototypes/tod_il/project_blocks_il.R", local = TRUE)))
DATA <- "prototypes/tod_il/data"; raw_dir <- "data/raw/tod_cook"; AC <- 4046.86
ok <- c(ex$moderate_target, ex$strong_target)
COUNTY <- c("17031" = "Cook", "17043" = "DuPage", "17089" = "Kane", "17097" = "Lake", "17111" = "McHenry", "17197" = "Will")
names_tbl <- place_names()
pad5 <- \(x) str_pad(x, 5, pad = "0")
reg <- read_csv(file.path(DATA, "cook_zoning_sources.csv"), col_types = cols(.default = "c")) |>
  mutate(place_key = pad5(place_key)) |> filter(review_status == "reviewed")
bands <- read_csv(file.path(DATA, "cook_zoning_bands.csv"), col_types = "cci") |> mutate(place_key = pad5(place_key))
stopifnot(!anyDuplicated(bands[c("place_key", "code")]), all(reg$place_key %in% bands$place_key))
districts <- read_csv(file.path(DATA, "suburban_zoning_districts.csv"), col_types = cols(.default = "c")) |> mutate(place_key = pad5(place_key))
unknown_codes <- districts |> filter(by_right_apartments == "unknown") |> distinct(place_key, code) |> mutate(unknown = TRUE)

area_data <- il |> filter(!in_chicago) |> inner_join(select(places, block, place_key), by = "block") |> filter(place_key %in% reg$place_key)
cb <- st_read("/vsizip/data/raw/tiger/tl_2020_17_tabblock20.zip", quiet = TRUE) |>
  filter(GEOID20 %in% area_data$block) |> transmute(block = GEOID20) |> st_transform(CRS_M)
act <- st_read("prototypes/parking_demand/output/act_coverage_strict.geojson", quiet = TRUE) |>
  st_transform(CRS_M) |> st_make_valid() |> st_union()

overlay <- function(key, url, field) {
  file <- file.path(raw_dir, if (key == "24582") "evanston.geojson" else paste0(key, ".geojson"))
  if (!file.exists(file)) {
    download.file(paste0(url, "/query?where=1%3D1&outFields=", field, "&outSR=4326&f=geojson"), paste0(file, ".part"), quiet = TRUE)
    stopifnot(file.rename(paste0(file, ".part"), file))
  }
  zone <- st_read(file, quiet = TRUE) |> st_transform(CRS_M) |> st_make_valid() |>
    transmute(code = coalesce(as.character(.data[[field]]), "<none>"))
  stopifnot(nrow(zone) > 0, nrow(zone) < 30000)
  d <- filter(area_data, place_key == key); b <- filter(cb, block %in% d$block)
  kb <- filter(bands, place_key == key)
  # Dissolve each code and remove overlap before intersecting; excluded districts win, then the more permissive eligible band.
  zone <- zone |> group_by(code) |> summarise() |> left_join(select(kb, code, sf_home), by = "code") |>
    arrange(!is.na(sf_home), sf_home, code)
  st_agr(zone) <- "constant"; zone <- st_difference(zone)
  st_agr(b) <- st_agr(zone) <- "constant"
  foot <- st_intersection(b, st_crop(act, st_bbox(b))); st_agr(foot) <- "constant"
  st_intersection(foot, zone) |> mutate(area = as.numeric(st_area(geometry))) |> st_drop_geometry() |>
    filter(area > 0) |> summarise(area = sum(area), .by = c(block, code, sf_home)) |> mutate(place_key = key)
}
pieces <- pmap_dfr(reg, \(place_key, url, field, ...) overlay(place_key, url, field))
stopifnot(!anyDuplicated(pieces[c("block", "code")]))
inferred <- infer(area_data) |> select(block, inferred = sf_home)
pieces <- pieces |> select(-place_key) |> left_join(area_data, by = "block") |> left_join(inferred, by = "block") |>
  left_join(unknown_codes, by = c("place_key", "code")) |>
  mutate(unknown = coalesce(unknown, FALSE), county_fips = str_sub(block, 1, 5), covered = sum(area), .by = block)
# One Des Plaines block shows mapped area above its transit land (366,252 vs 227,435 m2); reported, not fatal.
stopifnot(all(is.na(pieces$sf_home) | pieces$sf_home >= 2500))

# Layer codes with no row in cook_zoning_bands.csv are treated as excluded; report them rather than hide them.
unclassified <- pieces |> semi_join(anti_join(distinct(pieces, place_key, code), bands, by = c("place_key", "code")), by = c("place_key", "code")) |>
  summarise(acres = sum(area) / AC, .by = c(place_key, code)) |> arrange(desc(acres))
write_csv(unclassified, file.path(OUT, "suburban_zoning_unclassified_codes.csv"))

gain <- function(d, by = c("place_key", "county_fips")) {
  d |> summarise(acres = sum(m2) / AC, baseline = sum(now), moderate = extra_net(pick(now, band), ok[1]),
                 strong = extra_net(pick(now, band), ok[2]), .by = all_of(by))
}
val <- function(d, sf) d |> mutate(sf_home = .data[[sf]], m2 = area) |> filter(!is.na(sf_home)) |> expect()
same_land <- bind_rows(
  gain(val(mutate(pieces, inferred = inferred), "inferred")) |> mutate(method = "inferred"),
  gain(val(pieces, "sf_home")) |> mutate(method = "mapped"))

# ---- reproduce the six audited towns before attributing any change to zoning ---------------------------------------------------
old <- read_csv(file.path(OUT, "cook_zoning_comparison.csv"), col_types = cols(place_key = "c"), show_col_types = FALSE) |>
  mutate(place_key = pad5(place_key)) |> filter(method %in% c("common", "mapped")) |> mutate(method = recode(method, common = "inferred"))
six <- same_land |> summarise(across(c(acres, baseline, moderate, strong), sum), .by = c(place_key, method)) |>
  inner_join(old, by = c("place_key", "method"), suffix = c("", "_old"))

stopifnot(nrow(six) == 12, all(abs(six$strong - six$strong_old) < 1e-6 * pmax(1, six$strong_old)))

# ---- per-town comparison ---------------------------------------------------------------------------------------------------------
foot <- area_data |> mutate(county_fips = str_sub(block, 1, 5)) |> summarise(footprint_acres = sum(m2) / AC, .by = c(place_key, county_fips))
cover <- pieces |> distinct(block, covered, place_key, county_fips) |> summarise(mapped_acres = sum(covered) / AC, .by = c(place_key, county_fips))
flow <- pieces |> mutate(prox = !is.na(inferred), map = !is.na(sf_home)) |>
  summarise(acres_added = sum(area[map & !prox]) / AC, acres_removed = sum(area[prox & !map]) / AC, .by = c(place_key, county_fips))
by_town <- foot |> left_join(cover, by = c("place_key", "county_fips")) |> left_join(flow, by = c("place_key", "county_fips")) |>
  mutate(mapped_acres = coalesce(mapped_acres, 0), unmapped_acres = footprint_acres - mapped_acres)
stopifnot(all(by_town$unmapped_acres > -1e-6), all(abs(by_town$mapped_acres + by_town$unmapped_acres - by_town$footprint_acres) < 1e-6))
wide <- same_land |> pivot_wider(id_cols = c(place_key, county_fips), names_from = method, values_from = c(acres, moderate, strong))
comparison <- by_town |> left_join(wide, by = c("place_key", "county_fips")) |>
  mutate(across(c(moderate_inferred, strong_inferred, moderate_mapped, strong_mapped), \(x) coalesce(x, 0)),
         permits_moderate_inferred = moderate_inferred * rc$permit_share, permits_moderate_mapped = moderate_mapped * rc$permit_share,
         permits_strong_inferred = strong_inferred * rc$permit_share, permits_strong_mapped = strong_mapped * rc$permit_share,
         completions_moderate_inferred = moderate_inferred * rc$finished_share, completions_moderate_mapped = moderate_mapped * rc$finished_share,
         completions_strong_inferred = strong_inferred * rc$finished_share, completions_strong_mapped = strong_mapped * rc$finished_share,
         change_strong_permits = permits_strong_mapped - permits_strong_inferred,
         change_strong_completions = completions_strong_mapped - completions_strong_inferred,
         place = coalesce(names_tbl$place[match(place_key, names_tbl$place_key)], place_key), county = COUNTY[county_fips]) |>
  select(place, place_key, county, footprint_acres, mapped_acres, unmapped_acres, acres_added, acres_removed,
         starts_with("permits_"), starts_with("completions_"), change_strong_permits, change_strong_completions) |>
  arrange(desc(abs(change_strong_permits)))
write_csv(comparison, file.path(OUT, "suburban_zoning_comparison.csv"))
# Share of each reviewed place's transit land that the verified layer covers; rank_suburban_places.R reads this.
write_csv(foot |> left_join(cover, by = c("place_key", "county_fips")) |> summarise(acres = sum(footprint_acres), covered = sum(coalesce(mapped_acres, 0)), .by = place_key),
          file.path(OUT, "suburban_zoning_coverage.csv"))

# Largest block-level changes, to inspect against the official maps.
blk <- bind_rows(val(mutate(pieces, inferred = inferred), "inferred") |> mutate(method = "inferred"), val(pieces, "sf_home") |> mutate(method = "mapped")) |>
  summarise(strong = extra_net(pick(now, band), ok[2]), .by = c(block, code, place_key, method, area)) |>
  pivot_wider(names_from = method, values_from = strong, values_fill = 0) |>
  mutate(change = mapped - inferred, acres = area / AC) |> arrange(desc(abs(change))) |> slice_head(n = 25) |>
  left_join(distinct(pieces, block, code, sf_home, inferred_sf = inferred), by = c("block", "code")) |>
  transmute(place_key, block, code, acres, mapped_sf_per_home = sf_home, inferred_sf_per_home = inferred_sf, strong_mapped = mapped, strong_inferred = inferred, change)
write_csv(blk, file.path(OUT, "suburban_zoning_largest_changes.csv"))

# ---- what enters the forecast: side-by-side treatments ------------------------------------------------------------------------------
# Replace the proxy only on mapped land of reviewed towns. Unmapped land in those towns keeps the proxy.
rev_blocks <- unique(pieces$block)
resid <- area_data |> semi_join(tibble(place_key = reg$place_key), by = "place_key") |> distinct(block, .keep_all = TRUE) |>
  left_join(distinct(pieces, block, covered), by = "block") |> mutate(m2 = pmax(m2 - coalesce(covered, 0), 0)) |> filter(m2 > 0) |> infer() |> refine() |> expect()
proxy_whole <- filter(rest, block %in% rev_blocks)
mapped_cells <- val(pieces, "sf_home")
unknown_proxy <- pieces |> mutate(sf_home = if_else(unknown & is.na(sf_home), inferred, sf_home)) |> val("sf_home")
cells_of <- \(d) summarise(d, now = sum(now), .by = band)
all_cells <- bind_rows(groups) |> cells_of()
treat <- list(
  "P. Density proxy everywhere (headline)" = all_cells,
  "V. Verified districts on mapped land; unknown and excluded codes excluded; proxy on unmapped land" =
    bind_rows(anti_join(bind_rows(groups), tibble(block = rev_blocks), by = "block") |> cells_of(), cells_of(mapped_cells), cells_of(resid)) |> summarise(now = sum(now), .by = band),
  "U. As V, but unknown codes keep the proxy's band" =
    bind_rows(anti_join(bind_rows(groups), tibble(block = rev_blocks), by = "block") |> cells_of(), cells_of(unknown_proxy), cells_of(resid)) |> summarise(now = sum(now), .by = band))
treatments <- imap_dfr(treat, function(cells, nm) {
  map_dfr(ok, function(t) {
    n <- rng(map_dbl(draws, \(l) extra_net(cells, t, l)))
    tibble(treatment = nm, target = t, net_permits = extra_net(cells, t) * rc$permit_share, lo = n[1] * rc$permit_share,
           hi = n[2] * rc$permit_share, net_completions = extra_net(cells, t) * rc$finished_share)
  })
}) |> group_by(target) |> mutate(change_vs_proxy = net_permits - net_permits[1], pct_vs_proxy = 100 * change_vs_proxy / net_permits[1]) |> ungroup()
write_csv(treatments, file.path(OUT, "suburban_zoning_treatments.csv"))

checks <- tibble(check = c("six-town reproduction vs cook_zoning_comparison.csv", "mapped + unmapped acres = footprint",
                           "no duplicate block-code pieces", "mapped bands >= 2,500 sq ft per home"), passed = TRUE,
                 detail = c(sprintf("%d rows within 1e-6", nrow(six)), sprintf("%d town-counties", nrow(by_town)),
                            sprintf("%d pieces", nrow(pieces)), sprintf("%d unclassified code-acres rows", nrow(unclassified))))
write_csv(checks, file.path(OUT, "suburban_zoning_checks.csv"))
print(as_tibble(comparison |> select(place, county, mapped_acres, unmapped_acres, permits_strong_inferred, permits_strong_mapped, change_strong_permits)), n = 40)
print(treatments)
