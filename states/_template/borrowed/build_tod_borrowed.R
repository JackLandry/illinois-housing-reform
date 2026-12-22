# One-time export of the Illinois/Chicago Transit-Oriented Density (TOD) parameters that a new state borrows.
# BORROWED-FROM-ILLINOIS. Reads prototypes/tod_il (never modifies it) and writes small CSV files next to this script,
# so a new state does not need Chicago parcels, permits or the ~10 minute lot build.
# Run from the repo root: Rscript states/_template/borrowed/build_tod_borrowed.R   (needs the Illinois TOD caches)
suppressPackageStartupMessages({library(tidyverse); library(fixest)})
source("prototypes/tod_il/lot_lib.R")
source("prototypes/tod_il/block_baseline.R")
source("prototypes/tod_il/block_places.R")
OUT <- "prototypes/tod_il/output"; CACHE <- "data/cache/tod_il"; here <- "states/_template/borrowed"
limits <- read_limits(); band_of <- \(x) case_when(x >= 5000 ~ "5,000+", x >= 2500 ~ "2,500", x >= 1000 ~ "1,000-1,350", x >= 400 ~ "400-700", .default = "300 or less")
screen <- read_csv(file.path(OUT, "il_tract_tod_screen.csv"), col_types = cols(geoid = "c", county = "c"), show_col_types = FALSE) |>
  select(tract = geoid, value = median_value_acs)
city <- filter(block_places(), place_key == "14000")
chi <- readRDS(file.path(CACHE, "chicago_block_pieces.rds")) |> filter(m2 > 50) |> semi_join(city, by = "block") |>
  mutate(tract = str_sub(block, 1, 11), band = band_of(limits$lot_sf_per_home[match(code, limits$code)]),
         low = str_detect(code, "^R[ST]"), density = homes20 / (land / 4046.86)) |> left_join(screen, by = "tract")
fit <- fit_baseline(chi)
cf <- coef(fit)
tibble(term = names(cf), estimate = unname(cf), se = unname(se(fit)), n_blocks = nobs(fit)) |>
  write_csv(file.path(here, "tod_chicago_baseline_fit.csv"))
# The fitted baseline predicts homes permitted per 5 years on residential Chicago blocks from the band, tract value and density.
file.copy(file.path(OUT, "block_vs_lot_ratios.csv"), file.path(here, "tod_chicago_density_ratios.csv"), overwrite = TRUE)
read_csv(file.path(OUT, "chicago_demolition_cases.csv"), show_col_types = FALSE) |> filter(model == "block") |>
  write_csv(file.path(here, "tod_chicago_demolition_shares.csv"))
file.copy("prototypes/tod_il/assumptions.yml", file.path(here, "tod_illinois_assumptions.yml"), overwrite = TRUE)
print(cf)
