# =====================================================================================================
# calibrate_chicago_tod.R -- observed Chicago building rates by feasibility and zoning (the "natural experiment")
# =====================================================================================================
# PURPOSE: Chicago already allows apartments by right in some transit tracts and not in others. Comparing five-year
#   building rates between the two gives an OBSERVED (but place-to-place, not before/after) estimate of how much
#   extra building apartment zoning is associated with. This feeds the uplift assumption in assumptions.yml.
# INPUTS: output/chicago_projects_2021_2025.csv (OBSERVED), output/il_tract_tod_screen.csv (ESTIMATED feasibility),
#   data/raw/tiger/cb_2020_17_bg_500k.zip (OBSERVED block-group shapes), zoning 2016 (OBSERVED) and the latest
#   chicago-adus/denominator_sources_*/zoning_current.geojson (OBSERVED).
# OUTPUTS (output/): chicago_tod_calibration.csv, chicago_calibration_summary.csv/.md, chicago_uplift_gaps.csv,
#   chicago_units_per_km2.csv.
# PIPELINE: 3rd script of stage_transit. Feeds extrapolate_tod_il.R and project_blocks_il.R (via assumptions.yml
#   uplift_5yr and restricted_rate_5yr, which were copied by hand from these outputs; check they still match).
# RUN: Rscript prototypes/tod_il/calibrate_chicago_tod.R
#
# Worked example of the gap: if multifamily-zoned tracts built 1.2% of their 2020 homes in five years and restricted
#   tracts 0.45%, the gap is 0.75 percentage points (the 0.0075 central uplift in assumptions.yml).
# =====================================================================================================
# Step 3 of the Hybrid TOD prototype: observed 2021-2025 building rates in Chicago transit tracts.
#
#   - Homes come from chicago_projects_2021_2025.csv (run build_chicago_projects.R first). All five years are counted.
#   - Tracts are grouped by JANUARY 2016 zoning, so a rezoning won by a project does not reclassify its own tract.
#   - Rates are shown for all projects and for by-right projects alone (no rezoning or Planned Development).
#   - `zoning_regime` (current map) is kept only so extrapolate_tod_il.R can tell what is already zoned today.
#
# Run from repo root: Rscript prototypes/tod_il/calibrate_chicago_tod.R
suppressPackageStartupMessages({library(sf); library(tidyverse)})
CRS_M <- 5070   # NAD83 / Conus Albers (equal-area, metres) so zoning areas are comparable
OUT <- "prototypes/tod_il/output"
MIN_ZONED <- 0.5        # tracts with less than half their land on the city zoning map are suburban edge tracts (ASSUMED cut-off)
BOOT <- 2000            # tract-resampling repetitions for the 95% ranges (number is a convention; seed set below)

# Below: zone_group() collapses Chicago zoning classes into 5 groups. RS = single-family, RT = two-flat/townhouse,
# RM/B/C/D = apartment-allowing or business/commercial/downtown districts ("byright_mf"), PD = Planned Development.
# zoning_shares() gives, per tract, the share of zoned land in each group, then a "regime" label: >=30% by-right
# multifamily -> byright_mf_high; >=30% multifamily-or-PD -> pd_or_mf; else rs_rt_restricted (30% is an ASSUMED
# cut-off, source not documented).
# Tracts are built by dissolving 2020 block groups of Cook County (FIPS 031).
tracts <- st_read("/vsizip/data/raw/tiger/cb_2020_17_bg_500k.zip", quiet = TRUE) |>
  filter(COUNTYFP == "031") |> mutate(geoid = substr(GEOID, 1, 11)) |> st_transform(CRS_M) |>
  group_by(geoid) |> summarise(.groups = "drop") |> mutate(tract_m2 = as.numeric(st_area(geometry)))

zone_group <- \(z) case_when(str_detect(z, "^RS") ~ "rs", str_detect(z, "^RT") ~ "rt", str_detect(z, "^(RM|B|C|D)") ~ "byright_mf",
                             str_detect(z, "^PD") ~ "pd", .default = "other")
zoning_shares <- function(path) {
  z <- st_read(path, quiet = TRUE) |> rename_with(tolower, -geometry) |> st_transform(CRS_M) |> st_make_valid() |>
    transmute(g = factor(zone_group(zone_class), c("rs", "rt", "byright_mf", "pd", "other")))
  suppressWarnings(st_intersection(tracts, z)) |> mutate(m2 = as.numeric(st_area(geometry))) |> st_drop_geometry() |>
    summarise(m2 = sum(m2), .by = c(geoid, tract_m2, g)) |>
    pivot_wider(names_from = g, values_from = m2, values_fill = 0, names_expand = TRUE) |>
    mutate(zoned = rs + rt + byright_mf + pd + other, share_rs_rt = (rs + rt) / zoned, share_byright_mf = byright_mf / zoned, share_pd = pd / zoned,
           regime = case_when(share_byright_mf >= 0.30 ~ "byright_mf_high", share_byright_mf + share_pd >= 0.30 ~ "pd_or_mf", .default = "rs_rt_restricted")) |>
    filter(zoned / tract_m2 >= MIN_ZONED)
}
z16 <- zoning_shares("data/raw/chicago_permits/zoning_2016_01.geojson")
now <- zoning_shares(tail(sort(Sys.glob("chicago-adus/denominator_sources_*/zoning_current.geojson")), 1))

projects <- read_csv(file.path(OUT, "chicago_projects_2021_2025.csv"), col_types = cols(permit = "c"), show_col_types = FALSE) |>
  st_as_sf(coords = c("longitude", "latitude"), crs = 4326) |> st_transform(CRS_M) |>
  st_join(select(tracts, geoid), join = st_within) |> st_drop_geometry() |> mutate(zone_group_2016 = zone_group(zone_2016))
homes <- projects |> summarise(units_5yr_mf5plus = sum(units[units >= 5]), units_5yr_byright = sum(units[pathway == "by_right"]),
                               units_5yr = sum(units), permits_5yr_n = n(), .by = geoid)

chi <- now |> select(geoid, zoning_regime = regime, share_rs_rt, share_byright_mf, share_pd) |>
  inner_join(select(z16, geoid, zoning_regime_2016 = regime, rs_m2_2016 = rs, rt_m2_2016 = rt, mf_m2_2016 = byright_mf, pd_m2_2016 = pd), by = "geoid") |>
  left_join(read_csv(file.path(OUT, "il_tract_tod_screen.csv"), col_types = cols(geoid = "c"), show_col_types = FALSE), by = "geoid") |>
  left_join(homes, by = "geoid") |>
  mutate(across(c(units_5yr, units_5yr_mf5plus, units_5yr_byright, permits_5yr_n), \(x) coalesce(x, 0)),
         permit_rate_5yr = units_5yr / pmax(hu_2020, 1), byright_rate_5yr = units_5yr_byright / pmax(hu_2020, 1))
write_csv(chi, file.path(OUT, "chicago_tod_calibration.csv"))
cat(sprintf("Units located in kept tracts: %d of %d\n", sum(chi$units_5yr), sum(projects$units)))

# ---- rates by feasibility x 2016 zoning ---------------------------------------------------------------------------
use <- chi |> filter(hu_2020 >= 50)
cal <- use |> summarise(n_tracts = n(), hu_2020_sum = sum(hu_2020), units_5yr_sum = sum(units_5yr), units_byright_sum = sum(units_5yr_byright),
                        agg_permit_rate_5yr = sum(units_5yr) / sum(hu_2020), byright_rate_5yr = sum(units_5yr_byright) / sum(hu_2020),
                        top_tract_share = if (sum(units_5yr) > 0) max(units_5yr) / sum(units_5yr) else NA,
                        .by = c(has_transit, tod_regime, zoning_regime_2016)) |> arrange(desc(has_transit), tod_regime, zoning_regime_2016)
write_csv(cal, file.path(OUT, "chicago_calibration_summary.csv"))

# ---- gap between multifamily-zoned and restricted tracts, with tract-resampling ranges ----------------------------------
set.seed(20261214)
rate <- \(d, v) sum(d[[v]]) / sum(d$hu_2020)
gap <- function(regimes, v) {
  d <- use |> filter(has_transit, tod_regime %in% regimes)
  a <- filter(d, zoning_regime_2016 == "byright_mf_high"); b <- filter(d, zoning_regime_2016 == "rs_rt_restricted")
  boot <- replicate(BOOT, rate(a[sample(nrow(a), replace = TRUE), ], v) - rate(b[sample(nrow(b), replace = TRUE), ], v))
  no_top <- a |> slice_max(.data[[v]], n = 1, with_ties = FALSE)
  tibble(n_multifamily = nrow(a), n_restricted = nrow(b), gap = rate(a, v) - rate(b, v), lo = quantile(boot, .025), hi = quantile(boot, .975),
         gap_without_top_tract = rate(filter(a, geoid != no_top$geoid), v) - rate(b, v))
}
gaps <- expand_grid(feasibility = c("pencils", "near_cost", "infeasible", "all"), measure = c(all_projects = "units_5yr", by_right_only = "units_5yr_byright")) |>
  mutate(r = map2(feasibility, measure, \(f, v) gap(if (f == "all") c("pencils", "near_cost", "infeasible") else f, v)),
         measure = if_else(measure == "units_5yr", "all projects", "by-right only")) |> unnest(r)
write_csv(gaps, file.path(OUT, "chicago_uplift_gaps.csv"))

# ---- homes per square km of land, by the site's own 2016 zoning (no tract cutoff) ----------------------------------------
land <- use |> filter(has_transit, tod_regime != "missing_rent") |> select(geoid, tod_regime, rs = rs_m2_2016, rt = rt_m2_2016, byright_mf = mf_m2_2016, pd = pd_m2_2016) |>
  pivot_longer(rs:pd, names_to = "zone_group_2016", values_to = "m2") |> summarise(km2 = sum(m2) / 1e6, .by = c(tod_regime, zone_group_2016))
by_land <- projects |> inner_join(use |> filter(has_transit) |> select(geoid, tod_regime), by = "geoid") |>
  summarise(units_byright = sum(units[pathway == "by_right"]), units = sum(units), .by = c(tod_regime, zone_group_2016)) |>
  right_join(land, by = c("tod_regime", "zone_group_2016")) |> mutate(across(starts_with("units"), \(x) coalesce(x, 0)),
    units_per_km2 = units / km2, byright_per_km2 = units_byright / km2) |> arrange(tod_regime, zone_group_2016)
write_csv(by_land, file.path(OUT, "chicago_units_per_km2.csv"))

# ---- write-up --------------------------------------------------------------------------------------------------------------
pct <- \(x) sprintf("%.2f%%", 100 * x); pts <- \(x) sprintf("%+.2f", 100 * x); num <- \(x) format(round(x), big.mark = ",", trim = TRUE)
table_md <- \(d) c(paste0("| ", str_c(names(d), collapse = " | "), " |"), paste0("|", strrep("---|", ncol(d))), pmap_chr(d, \(...) paste0("| ", str_c(c(...), collapse = " | "), " |")))
bps <- read_csv(file.path(OUT, "chicago_units_vs_bps.csv"), show_col_types = FALSE)
writeLines(c(
  "# Chicago TOD calibration: homes permitted 2021-2025", "",
  sprintf("- **%s homes permitted**, against %s in the Census permit survey (%.0f%%). By year the ratio runs %.2f to %.2f.", num(sum(bps$units)), num(sum(bps$bps_units)),
          100 * sum(bps$units) / sum(bps$bps_units), min(bps$ratio), max(bps$ratio)),
  sprintf("- **%d tracts**, grouped by January 2016 zoning. Suburban edge tracts are excluded.", nrow(chi)),
  "- **By-right** means no zoning change since 2016 and no Planned Development. It can include Zoning Board relief.", "",
  "## Rates by feasibility and 2016 zoning (share of 2020 homes)", "",
  table_md(cal |> transmute(Transit = if_else(has_transit, "Yes", "No"), Feasibility = tod_regime, `2016 zoning` = zoning_regime_2016, Tracts = n_tracts, `2020 homes` = num(hu_2020_sum),
                            `Homes permitted` = num(units_5yr_sum), `Rate, all` = pct(agg_permit_rate_5yr), `Rate, by-right` = pct(byright_rate_5yr), `Largest tract's share` = if_else(is.na(top_tract_share), "-", sprintf("%.0f%%", 100 * top_tract_share)))), "",
  "## Gap: multifamily-zoned minus restricted tracts (percentage points over five years)", "",
  table_md(gaps |> transmute(Feasibility = feasibility, Measure = measure, Tracts = paste(n_multifamily, "vs", n_restricted), Gap = pts(gap), `95% range` = paste(pts(lo), "to", pts(hi)), `Without top tract` = pts(gap_without_top_tract))), "",
  "These gaps compare places, not before and after a reform. Multifamily-zoned tracts also differ in location and demand.", "",
  "## Homes per square km, by the site's own 2016 zoning (transit tracts)", "",
  table_md(by_land |> transmute(Feasibility = tod_regime, `2016 zoning` = zone_group_2016, `Land (km2)` = sprintf("%.1f", km2), Homes = num(units), `Homes per km2` = num(units_per_km2), `By-right homes per km2` = num(byright_per_km2)))),
  file.path(OUT, "chicago_calibration_summary.md"))
