# 01_calibrate.R -- OPTIONAL research step (not in stage_fees). Recovers county elasticities from the Baum-Snow & Han
#   tract coefficients, checks they average back to the frozen regional values in fees_il/assumptions.yml, audits the
#   26 counties with predictions, and allocates historical stock and authorizations to tracts for the tract model.
# Needs the manual files in data/raw/baum_snow_han (see supply_elasticity/elasticity_il.R), the Census county housing
#   estimates (hu-est00int-tot.csv, same folder) and BPS county files 2001-2010 (data/raw/bps/county).
# Run from the repository root: Rscript prototypes/fees_il/elasticity_geography/01_calibrate.R
# Writes: output/county_elasticities.csv, output/regional_check.csv, output/tract_audit.csv (summaries),
#   data/cache/fees_il/elasticity_geography/tract_allocation.csv (tract-level; local only, gitignored).
suppressPackageStartupMessages(library(tidyverse))
source("prototypes/fees_il/fees_lib.R")
source("prototypes/fees_il/passthrough_lib.R")
source("prototypes/fees_il/elasticity_geography/geography_lib.R")
root <- "prototypes/fees_il/elasticity_geography"
out <- file.path(root, "output"); cache <- "data/cache/fees_il/elasticity_geography"
dir.create(out, showWarnings = FALSE); dir.create(cache, recursive = TRUE, showWarnings = FALSE)
EXTREME <- 5          # county elasticity above this is flagged and tested as a sensitivity (ASSUMED threshold; the largest regional value is 2.39)
COVERAGE <- .8        # the existing coverage screen in supply_elasticity/check_census.R
area_of <- \(x) case_when(x == "17031" ~ "Cook", x %in% COLLAR ~ "Collar", .default = "Other")
read_bsh <- \(file, ...) haven::read_dta(paste0("data/raw/baum_snow_han/", file, ".dta"), ...)

# ---- 1. Tract inputs (same sample and split-metro weights as check_census.R) ----
g <- read_bsh("gammas_hat_all", col_select = c(region_all, ctracts2000, wgt, occhu0, gamma01a_newunits_FMM, gamma01b_newunits_FMM))
h <- read_bsh("hs_data_analyze", col_select = c(region_all, ctracts2000, new_acs_0010))
x <- left_join(g, h, by = c("region_all", "ctracts2000"), relationship = "one-to-one") |>
  filter(startsWith(ctracts2000, "17")) |>
  mutate(county = substr(ctracts2000, 1, 5), weight = occhu0 * wgt)
stopifnot(all(is.finite(x$weight)), all(x$wgt > 0), all(x$new_acs_0010 >= 0, na.rm = TRUE))
hu <- read_csv("data/raw/baum_snow_han/hu-est00int-tot.csv", col_types = cols_only(SUMLEV = "c", STATE = "c", COUNTY = "c", HUESTBASE2000 = "d")) |>
  filter(SUMLEV == "050", STATE == "17") |> transmute(county = paste0(STATE, COUNTY), initial = HUESTBASE2000)
permits <- map_dfr(2001:2010, \(y) mutate(read_county_units(y), year = y)) |>
  summarise(years = n_distinct(year), authorized = sum(units), name = first(name), .by = county)

# A tract listed under two metros appears twice with half weights: combine once, keeping the weighted coefficient.
tracts <- x |> summarise(county = first(county), regions = n(), stock = sum(weight),
    coef_linear = weighted.mean(gamma01a_newunits_FMM, weight), coef_quadratic = weighted.mean(gamma01b_newunits_FMM, weight),
    acs_built = sum(wgt * new_acs_0010), acs_missing = anyNA(new_acs_0010), .by = ctracts2000)
stopifnot(!anyDuplicated(tracts$ctracts2000), sum(tracts$stock) == sum(x$weight))

# ---- 2. County elasticities and their audit ----
a <- yaml::read_yaml("prototypes/fees_il/assumptions.yml")$census_permits
counties <- tracts |> summarise(tract_count = n(), occupied = sum(stock), acs_built = sum(acs_built),
    linear = weighted.mean(coef_linear, stock), quadratic = weighted.mean(coef_quadratic, stock), .by = county) |>
  left_join(hu, by = "county") |> left_join(permits, by = "county") |> arrange(county) |>
  mutate(area = area_of(county), coverage = occupied / initial,
         rate_linear = county_elasticity(linear, initial, authorized), rate_quadratic = county_elasticity(quadratic, initial, authorized),
         valid = years == 10 & authorized > 0 & initial > 0 & is.finite(rate_linear) & is.finite(rate_quadratic) & rate_linear >= 0 & rate_quadratic >= 0,
         extreme = valid & (rate_linear > EXTREME | rate_quadratic > EXTREME), covered = coverage >= COVERAGE)
stopifnot(nrow(counties) == 26, all(counties$years == 10))
# Weighting county elasticities by historical authorizations must return the frozen regional coefficients.
regional <- map_dfr(c("linear", "quadratic"), \(spec) counties |>
  summarise(specification = spec, rebuilt = sum(.data[[paste0("rate_", spec)]] * authorized) / sum(authorized), .by = area) |>
  mutate(frozen = unname(unlist(a[[spec]])[area]), difference = rebuilt - frozen))
stopifnot(all(abs(regional$difference) < 1e-9))
write_csv(regional, file.path(out, "regional_check.csv"))
# Influence: the regional rate with each county removed, and its share of the region's authorizations.
counties <- counties |> mutate(auth_share = authorized / sum(authorized), .by = area) |>
  mutate(region_without = (sum(rate_linear * authorized) - rate_linear * authorized) / (sum(authorized) - authorized), .by = area) |>
  mutate(region_without = if_else(is.finite(region_without), region_without, NA_real_)) |>
  left_join(select(permits, county, name), by = "county", suffix = c("", ".y")) |> select(-ends_with(".y"))

# ---- 3. Historical stock and authorizations by tract ----
# Authorizations are allocated by the authors' ACS count of homes built 2000-09 (a proxy for the relative distribution
# of construction), after reserving the share of county stock that is not occupied or not in the tract file (missing
# geography, which also includes vacant homes). Stock S is occupied units, the same basis as the coefficient weights.
alloc <- tracts |> inner_join(select(counties, county, authorized, coverage, valid), by = "county") |>
  mutate(permits = authorized * pmin(coverage, 1) * acs_built / sum(acs_built), .by = county) |>
  mutate(usable = valid & is.finite(coef_linear) & is.finite(coef_quadratic) & stock > 0 & permits > 0) |>
  select(tract = ctracts2000, county, stock, coef_linear, coef_quadratic, permits, acs_built, acs_missing, usable, regions)
stopifnot(all(alloc$permits >= 0), all(abs(tapply(alloc$permits, alloc$county, sum) - counties$authorized * pmin(counties$coverage, 1)) < 1e-6))
write_csv(alloc, file.path(cache, "tract_allocation.csv"))
k_central <- median(alloc$permits[alloc$usable])
cat("Provisional pooling strength k (median positive tract permits):", round(k_central, 2), "\n")
writeLines(as.character(k_central), file.path(cache, "k_central.txt"))

# ---- 4. Tract audit for the central calibration ----
rates <- counties |> transmute(county, rate = if_else(valid, rate_linear, NA_real_))
cal <- calibrate_all(alloc, rates, "linear", k_central)
audit <- cal |> summarise(tracts = n(), usable = sum(usable), no_construction = sum(acs_built == 0), missing_unit_count = sum(acs_missing),
    negative_before_floor = sum(negative, na.rm = TRUE), scale = first(scale), status = first(status),
    max_unscaled = suppressWarnings(max(floored, na.rm = TRUE)), max_final = suppressWarnings(max(rate[usable], na.rm = TRUE)),
    share_permits_fallback = sum(permits[!usable]) / sum(permits), check_mean = sum(permits * rate) / sum(permits), .by = county)
counties <- counties |> left_join(audit, by = "county")
write_csv(select(counties, county, name, area, tract_count, usable, coverage, covered, years, authorized, initial, rate_linear, rate_quadratic,
                 valid, extreme, auth_share, region_without, no_construction, negative_before_floor, scale, status, share_permits_fallback),
          file.path(out, "county_elasticities.csv"))
write_csv(audit, file.path(out, "tract_audit.csv"))
print(counties |> select(name, area, coverage, authorized, rate_linear, extreme, usable, tracts = tract_count, negative_before_floor, scale, status) |> mutate(across(where(is.double), \(v) round(v, 3))), n = 30, width = 200)
