# How close are the parcel-free Voronoi lots (lot_features.py) to true SCAG single-family parcels, by tract?
#
# The Illinois model can only use the Voronoi proxy (no parcels in Illinois), so this measures the proxy's error where
# truth exists: the six SCAG counties. Tract-level, because the model uses tract-level features.
#
# Truth:  data/raw/scag_parcels/scag_sf_parcels_<svc>.gpkg (scag_parcels.R): LU24 single-family parcels, area from
#         ACRES, tract = first 11 digits of GEOID20 (2020 block).
# Proxy:  data/cache/footprint_features/<county>.csv (lot_features.py, street right-of-way removed).
# Compared: number of single-family lots (parcels vs house-sized buildings) and median lot size.
#
# Run (repo root): Rscript prototypes/adu_uptake_ca/compare_parcel_lots.R
# Out: prototypes/adu_uptake_ca/output/ca_parcel_vs_voronoi.md, data/cache/scag_parcel_tract_lots.csv
suppressPackageStartupMessages({library(dplyr); library(purrr); library(readr); library(tidyr); library(sf)})
sf_use_s2(FALSE)

SVCS <- c(LA = "06037", OR = "06059", RV = "06065", SB = "06071", VN = "06111", IM = "06025")
SQFT <- 10.7639
MIN_LOTS <- 20

gpkgs <- sprintf("data/raw/scag_parcels/scag_sf_parcels_%s.gpkg", names(SVCS))
have <- file.exists(gpkgs)
if (!all(have)) message("missing parcels for: ", paste(names(SVCS)[!have], collapse = ", "))

parcel_tracts <- map(gpkgs[have], \(g) {
  st_read(g, quiet = TRUE, query = sprintf("SELECT GEOID20, ACRES, STACK, LU24 FROM %s", sub("\\.gpkg$", "", basename(g)))) |>
    st_drop_geometry() |>
    filter(!is.na(GEOID20), ACRES > 0) |>
    mutate(tract = substr(GEOID20, 1, 11), lot_m2 = ACRES * 4046.86) |>
    summarise(pc_n_lots = n(), pc_lot_med = median(lot_m2), pc_lot_p25 = quantile(lot_m2, 0.25),
              pc_lot_p75 = quantile(lot_m2, 0.75), .by = tract)
}) |> bind_rows()
write_csv(parcel_tracts, "data/cache/scag_parcel_tract_lots.csv")

proxy <- map(SVCS[have], \(c) read_csv(sprintf("data/cache/footprint_features/%s.csv", c), col_types = cols(tract = "c"),
                                       show_col_types = FALSE)) |>
  bind_rows() |>
  select(tract, fp_n_house, fp_lot_med)

d <- inner_join(parcel_tracts, proxy, by = "tract") |>
  filter(pc_n_lots >= MIN_LOTS, fp_n_house >= MIN_LOTS) |>
  mutate(county = substr(tract, 1, 5), ratio = fp_lot_med / pc_lot_med, count_ratio = fp_n_house / pc_n_lots)

summ <- function(x) x |> summarise(
  tracts = n(),
  parcel_lot_sqft = median(pc_lot_med) * SQFT,
  voronoi_lot_sqft = median(fp_lot_med) * SQFT,
  median_ratio = median(ratio),
  ratio_p10 = quantile(ratio, 0.1), ratio_p90 = quantile(ratio, 0.9),
  corr_log_lot = cor(log(fp_lot_med), log(pc_lot_med)),
  slope_log = unname(coef(lm(log(fp_lot_med) ~ log(pc_lot_med)))[2]),
  count_ratio = sum(fp_n_house) / sum(pc_n_lots),
  corr_count = cor(fp_n_house, pc_n_lots))

by_county <- d |> group_by(county) |> summ() |> ungroup()
all <- d |> summ() |> mutate(county = "all")
tab <- bind_rows(by_county, all)

fmt <- function(x, k = 2) formatC(x, format = "f", digits = k, big.mark = ",")
lines <- c(
  "# Voronoi lot proxy against SCAG single-family parcels (tract level)\n",
  sprintf("Tracts with >= %d single-family parcels and >= %d house-sized buildings in both sources: %s. ",
          MIN_LOTS, MIN_LOTS, format(nrow(d), big.mark = ",")),
  "Parcels: SCAG 2024 land use, single-family codes 1110-1113 and 1150, area from ACRES. Proxy: lot_features.py, ",
  "street right-of-way removed. Ratio = Voronoi median lot / parcel median lot, per tract.\n",
  "| County | Tracts | Parcel median lot (sq ft) | Voronoi median lot (sq ft) | Median ratio | Ratio p10-p90 | Corr (log lot) | Slope (log-log) | Lots: buildings / parcels | Corr (counts) |",
  "|---|---|---|---|---|---|---|---|---|---|",
  pmap_chr(tab, \(county, tracts, parcel_lot_sqft, voronoi_lot_sqft, median_ratio, ratio_p10, ratio_p90, corr_log_lot,
                  slope_log, count_ratio, corr_count) sprintf(
    "| %s | %s | %s | %s | %s | %s-%s | %s | %s | %s | %s |", county, format(tracts, big.mark = ","),
    fmt(parcel_lot_sqft, 0), fmt(voronoi_lot_sqft, 0), fmt(median_ratio), fmt(ratio_p10), fmt(ratio_p90),
    fmt(corr_log_lot), fmt(slope_log), fmt(count_ratio), fmt(corr_count))),
  "",
  "A slope near 1 and a high correlation mean the proxy ranks tracts correctly even if its level is off; a constant",
  "level bias is absorbed by standardisation in the model. A slope below 1 means the proxy compresses differences",
  "between tracts, which would shrink its coefficient.\n")
writeLines(lines, "prototypes/adu_uptake_ca/output/ca_parcel_vs_voronoi.md")
cat(lines, sep = "\n")
