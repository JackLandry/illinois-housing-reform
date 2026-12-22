# Comprehensive PTAXSIM analysis for Chicago TOD calibration & pro-forma validation:
#   1. Control for leftover-lot selection in fit_lot_model.R (homeowner exemption, FMV, exist_far, yrblt).
#   2. Verify exact Cook County non-homestead effective property tax rates vs ACS B25103/B25077.
#   3. Measure 2020 -> 2025 value and tax-bill jumps for 2021-2023 projects.
#   4. Test whether higher effective property tax rates suppress redevelopment.
#
# Run from repo root: Rscript prototypes/tod_il/analyze_ptaxsim.R
# AUDIT/EXPLORATORY: NOT in stage_transit of scripts/rebuild.sh; nothing downstream reads its output. Inputs: data/raw/cook_assessor/
#   ptaxsim.db and Chicago caches (OBSERVED). It tests (does not set) the tax-rate and selection assumptions in assumptions.yml.

suppressPackageStartupMessages({
  library(DBI)
  library(RSQLite)
  library(dplyr)
  library(readr)
  library(stringr)
  library(tidyr)
  library(fixest)
})

source("prototypes/tod_il/lot_lib.R")
setFixest_notes(FALSE)

CACHE <- "data/cache/tod_il"
OUT   <- "prototypes/tod_il/output"
DB    <- "data/raw/cook_assessor/ptaxsim.db"

con <- dbConnect(SQLite(), DB)

# ---- 0. Tax code rates & equalization factors (2020 & 2025) --------------------------------------
eq <- dbGetQuery(con, "SELECT year, eq_factor_final FROM eq_factor WHERE year IN (2020, 2025)")
tc <- dbGetQuery(con, "
  SELECT DISTINCT year, tax_code_num, tax_code_rate
  FROM tax_code
  WHERE year IN (2020, 2025)
") |>
  left_join(eq, by = "year") |>
  mutate(
    # PTAXSIM tax_code_rate is in percent (e.g. 6.9 = 6.9%); Class 2 & 3 assessment ratio is 10%
    eff_tax_class23 = 0.10 * eq_factor_final * (tax_code_rate / 100)
  )

# ---- 1. Load Chicago lots & pull 2020 + 2025 PTAXSIM pin records -----------------------------------
limits <- read_limits()
BANDS <- c("5,000+", "2,500", "1,000-1,350", "400-700", "300 or less")
band_of <- \(x) factor(case_when(
  x >= 5000 ~ BANDS[1], x >= 2500 ~ BANDS[2], x >= 1000 ~ BANDS[3], x >= 400 ~ BANDS[4], .default = BANDS[5]
), BANDS)

lots <- readRDS(file.path(CACHE, "chicago_lots.rds")) |>
  filter(near_transit, allowed > 0, !is.na(tract), use != "unknown", lot_sf >= 500) |>
  mutate(
    code = density_code(zone_2016),
    per_home = limits$lot_sf_per_home[match(code, limits$code)],
    band = relevel(band_of(per_home), BANDS[2]),
    use = relevel(factor(use), "single-family"),
    y = units_byright
  )

cat("Querying PTAXSIM pin table for 2020 and 2025 (Chicago townships 70-77)...\n")
# Chicago townships in Cook County are 70..77; we filter in SQLite for speed, then join on pin10
pin_chi <- dbGetQuery(con, "
  SELECT year, pin, class, tax_code_num, tax_bill_total, av_clerk, exe_homeowner
  FROM pin
  WHERE year IN (2020, 2025)
    AND SUBSTR(tax_code_num, 1, 2) IN ('70','71','72','73','74','75','76','77')
")
dbDisconnect(con)

pin_chi_10 <- pin_chi |>
  mutate(
    pin10 = substr(pin, 1, 10),
    ratio = if_else(str_starts(class, "5"), 0.25, 0.10),
    fmv = av_clerk / ratio
  ) |>
  left_join(tc |> select(year, tax_code_num, eff_tax_class23), by = c("year", "tax_code_num")) |>
  summarise(
    fmv_tot = sum(fmv, na.rm = TRUE),
    tax_bill = sum(tax_bill_total, na.rm = TRUE),
    has_ho_exe = any(exe_homeowner > 0, na.rm = TRUE),
    eff_tax_rate = median(eff_tax_class23, na.rm = TRUE),
    class_main = first(class),
    .by = c(pin10, year)
  )

p20 <- pin_chi_10 |> filter(year == 2020) |> select(-year)
p25 <- pin_chi_10 |> filter(year == 2025) |> select(-year)

# ---- 2. Exact Cook County tax rates vs ACS B25103/B25077 -------------------------------------------
tod <- read_csv(file.path(OUT, "il_tract_tod_screen.csv"), col_types = cols(geoid = col_character(), .default = col_guess()))

tract_ptax <- lots |>
  select(pin10, tract) |>
  inner_join(p25, by = "pin10") |>
  summarise(
    n_lots = n(),
    ptax_eff_rate_2025 = median(eff_tax_rate, na.rm = TRUE),
    .by = tract
  ) |>
  inner_join(tod |> select(geoid, acs_eff_rate = eff_tax_rate, acs_raw_rate = raw_tax_rate), by = c("tract" = "geoid"))

tax_comp <- tract_ptax |>
  summarise(
    n_tracts = n(),
    med_ptax_2025 = round(100 * median(ptax_eff_rate_2025, na.rm = TRUE), 2),
    med_acs_adj = round(100 * median(acs_eff_rate, na.rm = TRUE), 2),
    med_acs_raw = round(100 * median(acs_raw_rate / 1.15, na.rm = TRUE), 2),
    corr_ptax_acs = round(cor(ptax_eff_rate_2025, acs_eff_rate, use = "complete.obs"), 3),
    mae_pct_pts = round(100 * median(abs(ptax_eff_rate_2025 - acs_eff_rate), na.rm = TRUE), 2)
  )
cat("\n=== Analysis 2: PTAXSIM 2025 Exact Class 2/3 Tax Rate vs ACS (Chicago Transit Tracts) ===\n")
print(tax_comp)
write_csv(tract_ptax, file.path(OUT, "ptaxsim_vs_acs_tax_rates.csv"))

# ---- 3. Before (2020) vs After (2025) FMV & Tax Bill for 2021-2023 Projects -------------------------
proj <- read_csv(file.path(CACHE, "project_lots.csv"), col_types = cols(pin10 = col_character(), .default = col_guess())) |>
  filter(year %in% 2021:2023) |>
  distinct(pin10, .keep_all = TRUE) |>
  inner_join(p20 |> rename(fmv_2020 = fmv_tot, tax_2020 = tax_bill), by = "pin10") |>
  inner_join(p25 |> rename(fmv_2025 = fmv_tot, tax_2025 = tax_bill), by = "pin10") |>
  filter(fmv_2020 > 0, fmv_2025 > 0) |>
  mutate(
    size_grp = case_when(units == 1 ~ "1 unit", units %in% 2:3 ~ "2-3 units", units %in% 4:9 ~ "4-9 units", TRUE ~ "10+ units"),
    fmv_per_new_unit = fmv_2025 / units,
    tax_per_new_unit = tax_2025 / units
  )

ba_ptax <- proj |>
  summarise(
    n = n(),
    med_fmv_2020 = round(median(fmv_2020)),
    med_fmv_2025 = round(median(fmv_2025)),
    med_tax_2020 = round(median(tax_2020)),
    med_tax_2025 = round(median(tax_2025)),
    med_fmv_per_unit_2025 = round(median(fmv_per_new_unit)),
    med_tax_per_unit_2025 = round(median(tax_per_new_unit)),
    .by = size_grp
  ) |>
  arrange(size_grp)

cat("\n=== Analysis 3: PTAXSIM 2020 -> 2025 FMV & Tax Bill Jump (2021-2023 Projects) ===\n")
print(ba_ptax)
write_csv(ba_ptax, file.path(OUT, "ptaxsim_before_after.csv"))

# ---- 4. Lot Model Controls (Selection & Tax Rate) --------------------------------------------------
b21 <- read_csv(tail(sort(Sys.glob("chicago-adus/denominator_sources_*/assessor_buildings_2021.csv")), 1),
                col_types = cols(pin = "c", char_yrblt = "d", char_bldg_sf = "d", .default = col_skip())) |>
  mutate(pin10 = substr(pin, 1, 10)) |>
  summarise(
    yrblt = suppressWarnings(min(char_yrblt, na.rm = TRUE)),
    bldg_sf = sum(char_bldg_sf, na.rm = TRUE),
    .by = pin10
  )

lots_rich <- lots |>
  inner_join(p20, by = "pin10") |>
  left_join(b21, by = "pin10") |>
  mutate(
    log_fmv = log(pmax(fmv_tot, 1000)),
    ho_exe = as.numeric(has_ho_exe),
    exist_far = coalesce(bldg_sf / lot_sf, 0),
    pre_1920 = as.numeric(is.finite(yrblt) & yrblt > 1850 & yrblt < 1920),
    tax_pct = 100 * eff_tax_rate
  )

m_base <- fepois(y ~ band + use | tract, data = lots_rich, offset = ~log(lot_sf), cluster = ~tract)
m_sel  <- fepois(y ~ band + use + ho_exe + log_fmv + exist_far + pre_1920 | tract,
                 data = lots_rich, offset = ~log(lot_sf), cluster = ~tract)
m_tax  <- fepois(y ~ band + use + ho_exe + log_fmv + exist_far + pre_1920 + tax_pct,
                 data = lots_rich, offset = ~log(lot_sf), cluster = ~tract)

extract_coefs <- function(m, name) {
  ct <- coeftable(m)
  tibble(
    model = name,
    term = rownames(ct),
    irr = round(exp(ct[, 1]), 3),
    se_log = round(ct[, 2], 4),
    pval = round(ct[, 4], 4)
  )
}

res_models <- bind_rows(
  extract_coefs(m_base, "1. Base (band + use | tract)"),
  extract_coefs(m_sel,  "2. + PTAXSIM Selection (| tract)"),
  extract_coefs(m_tax,  "3. + Tax Rate (no tract FE)")
)
write_csv(res_models, file.path(OUT, "ptaxsim_lot_model_checks.csv"))

cat("\n=== Analysis 1 & 4: Lot Model Density Ratios & Selection/Tax Coefficients ===\n")
print(res_models |> filter(str_detect(term, "band|ho_exe|log_fmv|exist_far|pre_1920|tax_pct")), n = 40)
