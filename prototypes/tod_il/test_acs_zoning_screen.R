# =====================================================================================================
# test_acs_zoning_screen.R -- EXPLORATORY (not in stage_transit; feeds nothing). Inputs: Chicago block pieces cache, ACS 2020-2024 B25024 (OBSERVED).
# Outputs: output/acs_zoning_screen*.csv. Constants: NET = 0.75 land-to-lot factor (same judgment as project_blocks_il.R), SF_PER_M2, 2,500 sq ft cutoff.
# =====================================================================================================
# Exploratory: can ACS units-in-structure (tract level) sharpen the density rule that stands in for zoning outside Chicago?
# Chicago's real 2016 zoning is the answer key. The current rule credits a block if 0.75 x land / homes is at least 2,500 sq ft per home.
# Here we add the tract's share of homes in 5+ unit buildings (ACS 2020-2024, B25024) and ask whether it removes blocks that are
# already zoned for more (or built denser) without dropping many that are truly low-density.
# Nothing here feeds the projection. Run from repo root: Rscript prototypes/tod_il/test_acs_zoning_screen.R
suppressPackageStartupMessages(library(tidyverse))
source("prototypes/tod_il/lot_lib.R")
OUT <- "prototypes/tod_il/output"; CACHE <- "data/cache/tod_il"; limits <- read_limits()
NET <- 0.75; SF_PER_M2 <- 10.7639
BANDS <- c("5,000+", "2,500", "1,000-1,350", "400-700", "300 or less")
band_of <- \(x) case_when(x >= 5000 ~ BANDS[1], x >= 2500 ~ BANDS[2], x >= 1000 ~ BANDS[3], x >= 400 ~ BANDS[4], .default = BANDS[5])

acs_table <- \(t) read_delim(pipe(sprintf("unzip -p data/raw/acs/acs5_2024_table_based/5YRData.zip data/prt01/prod/sumfile_new/output/2024/5YRData/acsdt5y2024-%s.dat | LC_ALL=C grep -E '^(GEO_ID|1400000US17)'", t)),
  delim = "|", col_types = cols(GEO_ID = "c", .default = "d"), progress = FALSE) |> mutate(tract = str_remove(GEO_ID, "^1400000US")) |> select(-GEO_ID)
tr <- acs_table("b25024") |> transmute(tract, total = B25024_E001, large = (B25024_E006 + B25024_E007 + B25024_E008 + B25024_E009) / pmax(B25024_E001, 1),
                                       small = (B25024_E004 + B25024_E005) / pmax(B25024_E001, 1), one = (B25024_E002 + B25024_E003) / pmax(B25024_E001, 1))

chi <- readRDS(file.path(CACHE, "chicago_block_pieces.rds")) |> filter(m2 > 50) |>
  mutate(tract = str_sub(block, 1, 11), real_sf = limits$lot_sf_per_home[match(code, limits$code)], real_low = band_of(real_sf) %in% BANDS[1:2],
         sf_home = NET * land * SF_PER_M2 / homes20, dens_low = sf_home >= 2500) |>
  filter(!is.na(real_sf), !str_starts(code, "D")) |> left_join(tr, by = "tract")

# Share of land credited by the density rule that is truly low-density (precision), and truly low-density land that is kept (recall).
score <- \(d, keep) tibble(credited_acres = sum(d$m2[keep]) / 4046.86, truly_low_share = sum(d$m2[keep & d$real_low]) / sum(d$m2[keep]),
                           low_land_kept = sum(d$m2[keep & d$real_low]) / sum(d$m2[d$real_low]))
cuts <- c(Inf, 0.6, 0.5, 0.4, 0.3, 0.2)
res <- map_dfr(cuts, \(k) score(chi, chi$dens_low & chi$large < k) |> mutate(rule = if (is.infinite(k)) "density only (current)" else sprintf("density + tract 5+ unit share < %.0f%%", 100 * k)))
res <- bind_rows(res, tibble(rule = "reference: all Chicago land", credited_acres = sum(chi$m2) / 4046.86, truly_low_share = sum(chi$m2[chi$real_low]) / sum(chi$m2), low_land_kept = 1))
write_csv(res, file.path(OUT, "acs_zoning_screen.csv"))
print(res, width = 200)

# Out-of-fold check that the ACS share adds information beyond density (tract-grouped, 5 folds).
set.seed(1); folds <- tibble(tract = unique(chi$tract)) |> mutate(fold = sample(rep(1:5, length.out = n())))
d <- left_join(chi, folds, by = "tract") |> mutate(lsf = log(sf_home), w = m2)
auc <- \(p, y, w) { o <- order(p); y <- y[o]; w <- w[o]; neg <- cumsum(w * !y); sum(w[y] * neg[y]) / (sum(w[y]) * sum(w[!y])) }
cv <- map_dfr(1:5, \(i) {
  tr_d <- filter(d, fold != i); te <- filter(d, fold == i)
  m0 <- glm(real_low ~ lsf, binomial, tr_d, weights = w); m1 <- glm(real_low ~ lsf + large + small, binomial, tr_d, weights = w)
  tibble(fold = i, auc_density = auc(predict(m0, te), te$real_low, te$w), auc_density_acs = auc(predict(m1, te), te$real_low, te$w))
}) |> suppressWarnings()
write_csv(cv, file.path(OUT, "acs_zoning_screen_cv.csv"))
print(summarise(cv, across(starts_with("auc"), mean)))

# How much non-Chicago land the screen would drop. Land is the 2020-2024 transit-covered block area the projection credits (2,500+ sq ft per home).
source("prototypes/tod_il/block_places.R"); chi_blocks <- filter(block_places(), place_key == "14000")$block
sub <- readRDS(file.path(CACHE, "il_block_transit.rds")) |> filter(m2 > 50, !block %in% chi_blocks) |>
  mutate(tract = str_sub(block, 1, 11), dens_low = NET * land * SF_PER_M2 / homes20 >= 2500) |> filter(dens_low) |> left_join(tr, by = "tract")
out <- map_dfr(c(0.5, 0.4, 0.3), \(k) tibble(cut = k, dropped_acre_share = sum(sub$m2[coalesce(sub$large, 0) >= k]) / sum(sub$m2), tract_missing_share = sum(sub$m2[is.na(sub$large)]) / sum(sub$m2)))
write_csv(out, file.path(OUT, "acs_zoning_screen_suburbs.csv")); print(out)
