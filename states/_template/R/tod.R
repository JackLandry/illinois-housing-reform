# Transit-Oriented Density (TOD): statewide five-year projection from national data plus borrowed Chicago behavior.
# Same definitions as prototypes/tod_il (headline = one home per 400 sq ft of lot, about 4-5 stories; comparison = one per 1,000 sq ft),
# same block-level method (prototypes/tod_il/project_blocks_il.R, "parcel-free" projection), re-implemented here with no Illinois-only
# inputs. Labels: see config.R.
#
# What is NATIONAL (works for any state):  2020 blocks (TIGER), tract home values (ACS), EPA Smart Location Database (transit service).
# What is BORROWED-FROM-ILLINOIS:          the Chicago building-rate model, density multipliers, demolition shares, response ramp.
# What is STATE-INPUT / CHECK-LOCAL:       which land is ALREADY zoned for apartments near transit. Illinois outside Chicago has no
#                                          zoning map either, so it is inferred from how much land each existing home uses; a state
#                                          with zoning data should replace `infer_current_band()`.
suppressPackageStartupMessages({library(tidyverse); library(sf)})

SF_PER_M2 <- 10.7639
M2_PER_ACRE <- 4046.86
TOD_BANDS <- c("5,000+", "2,500", "1,000-1,350", "400-700", "300 or less")
TOD_TARGETS <- c(moderate = "1,000-1,350", strong = "400-700")   # lot sq ft per home: about 3-4 stories, about 4-5 stories

tod_borrowed <- function(root = ".") {
  b <- file.path(root, "states/_template/borrowed")
  fit <- read_csv(file.path(b, "tod_chicago_baseline_fit.csv"), show_col_types = FALSE)
  rr <- read_csv(file.path(b, "tod_chicago_density_ratios.csv"), show_col_types = FALSE)
  list(
    coef = set_names(fit$estimate, fit$term),
    # log building rate relative to the 2,500 sq ft band; the SE is recovered from the published 95% interval
    logr = c("2,500" = 0, set_names(log(rr$block), rr$band)),
    se = c("2,500" = 0, set_names(log(rr$block_hi / rr$block_lo) / 3.92, rr$band)),
    demo = read_csv(file.path(b, "tod_chicago_demolition_shares.csv"), show_col_types = FALSE),
    ill = yaml::read_yaml(file.path(b, "tod_illinois_assumptions.yml")),
    timing = yaml::read_yaml(file.path(b, "illinois_parameters.yml"))$timing)
}

# ---- national inputs ------------------------------------------------------------------------------------------------------------
# TIGER 2020 blocks: homes (HOUSING20), land area, internal point. Download: see states/README.md.
read_blocks <- function(fips, root = ".") {
  zip <- file.path(root, sprintf("data/raw/tiger/tl_2020_%s_tabblock20.zip", fips))
  tmp <- tempfile(fileext = ".dbf"); on.exit(unlink(tmp))
  system2("unzip", c("-p", shQuote(zip), sprintf("tl_2020_%s_tabblock20.dbf", fips)), stdout = tmp)
  foreign::read.dbf(tmp, as.is = TRUE) |> as_tibble() |>
    transmute(block = GEOID20, homes20 = HOUSING20, land = ALAND20, lat = as.numeric(INTPTLAT20), lon = as.numeric(INTPTLON20))
}

# EPA Smart Location Database v3: one row per 2010 block group. D4C = peak transit trips per hour within 1/4 mile
# (each route once, at its busier direction -- matches prototypes/transit_frequency_il `d4c_route_maxdir`; -99999 = none/no GTFS).
read_sld <- function(fips, root = ".") {
  d <- read_csv(file.path(root, "data/raw/sld/EPA_SmartLocationDatabase_V3_Jan_2021_Final.csv"),
                col_select = c(STATEFP, COUNTYFP, TRACTCE, BLKGRPCE, TotPop, Ac_Land, D4A, D4C), show_col_types = FALSE) |>
    filter(STATEFP == as.integer(fips))
  d |> transmute(bg10 = sprintf("%02d%03d%06d%d", STATEFP, COUNTYFP, TRACTCE, BLKGRPCE), pop = TotPop, acres = Ac_Land,
                 d4c = if_else(D4C < 0, 0, D4C), d4a_m = if_else(D4A < 0, NA_real_, D4A))
}

# Puts each 2020 block in the 2010 block group (the SLD's geography) that contains its internal point.
blocks_to_bg10 <- function(blocks, fips, root = ".") {
  zip <- file.path(root, sprintf("data/raw/tiger/gz_2010_%s_150_00_500k.zip", fips))
  bg <- st_read(paste0("/vsizip/", zip), quiet = TRUE) |>
    transmute(bg10 = paste0(STATE, COUNTY, TRACT, BLKGRP)) |> st_transform(4326) |> st_make_valid()
  pts <- blocks |> st_as_sf(coords = c("lon", "lat"), crs = 4326)
  suppressMessages(sf_use_s2(FALSE)); on.exit(suppressMessages(sf_use_s2(TRUE)))
  j <- st_join(pts, bg, join = st_within) |> st_drop_geometry()
  blocks |> mutate(bg10 = j$bg10)
}

tract_values <- function(fips, cache, root = ".") {
  read_acs5("b25077", fips, "1400000US", cache, root) |>
    transmute(tract = str_remove(GEO_ID, "^1400000US"), value = B25077_E001)
}

# ---- footprint -----------------------------------------------------------------------------------------------------------------
# STATE-ASSUMPTION: Illinois' footprint is GTFS-based ("strict_with_bus_hubs": 1/2 mi from rail or major bus hubs, 1/8 mi from a bus
# corridor with 4+ trips an hour at the peak). The SLD is by 2010 block group and cannot tell rail from bus or locate the corridor inside
# the group, so flagging whole groups overstates the footprint about 2.6x (see validation/). Instead each block's land is scaled by the
# share of land that the Illinois GTFS footprint actually covered in groups with the same SLD frequency (D4C) and group size.
FOOTPRINT_BREAKS <- list(d4c = c(-1, 0, 2, 4, 6, 10, 20, Inf), acres = c(0, 500, 2000, Inf))
footprint_cell <- function(d4c, acres) paste(cut(d4c, FOOTPRINT_BREAKS$d4c, labels = FALSE), cut(acres, FOOTPRINT_BREAKS$acres, labels = FALSE))

# BORROWED-FROM-ILLINOIS: fit on Illinois outside Chicago, where both the GTFS footprint (`m2_gtfs`) and the SLD are known.
fit_footprint_share <- function(blocks_bg, sld, m2_gtfs) {
  blocks_bg |> left_join(m2_gtfs, by = "block") |> mutate(m2_gtfs = coalesce(m2_gtfs, 0)) |> filter(homes20 > 0) |>
    left_join(sld, by = "bg10") |> mutate(cell = footprint_cell(coalesce(d4c, 0), coalesce(acres, 0))) |>
    summarise(share = sum(m2_gtfs) / sum(land), blocks = n(), .by = cell)
}

sld_footprint <- function(blocks_bg, sld, shares) {
  blocks_bg |> filter(homes20 > 0) |> left_join(sld, by = "bg10") |>
    mutate(cell = footprint_cell(coalesce(d4c, 0), coalesce(acres, 0))) |> left_join(shares, by = "cell") |>
    mutate(m2 = land * coalesce(share, 0))
}

# ---- projection ----------------------------------------------------------------------------------------------------------------
# STATE-ASSUMPTION / CHECK-LOCAL: current zoning is unknown outside Chicago, so each block's current lot size is inferred from land per
# existing home (75% of block land is lots rather than streets, a judgment varied in Illinois). Blocks already denser than one home
# per 2,500 sq ft are treated as already zoned for apartments and left out. Replace with real zoning where it exists.
infer_current_band <- function(d, net = 0.75) {
  d |> mutate(sf_home = net * land * SF_PER_M2 / homes20) |> filter(sf_home >= 2500)
}

# Interpolates expected building between the two observed Chicago endpoints (2,500 and 5,000 sq ft per home) by splitting exposure.
split_density <- function(d) {
  w <- pmin(1, (d$sf_home - 2500) / 2500)
  bind_rows(mutate(d, band = "5,000+", weight = w), mutate(d, band = "2,500", weight = 1 - w)) |>
    filter(weight > 0) |> mutate(m2 = m2 * weight)
}

# Expected homes permitted over five years on each cell WITHOUT the reform, from the Chicago-fitted Poisson model.
predict_now <- function(cells, par) {
  cf <- par$coef; band_term <- c("2,500" = 0, "5,000+" = unname(cf["band::5,000+"]))
  exp(cf["(Intercept)"] + band_term[cells$band] + cf["log(value)"] * log(cells$value) + cf["log(density)"] * log(cells$density) + log(cells$m2)) |> unname()
}

# Homes expected now x (rate at the new limit / rate now - 1), summed.
extra_gross <- function(cells, target, lr) sum(cells$now * pmax(exp(lr[[target]] - lr[cells$band]) - 1, 0))
# After demolitions on both sides (Chicago shares by density band; see build_tod_borrowed.R).
extra_net <- function(cells, target, lr, demo, case = "fixed_mix") {
  k <- demo[demo$target == target & demo$case == case, ]; i <- match(cells$band, k$current); ratio <- exp(lr[[target]] - lr[cells$band])
  stopifnot("no demolition share for a band that gains homes" = !any(ratio > 1 & is.na(i)))
  # Teardown floor, as in prototypes/tod_il: looser zoning never removes fewer homes than today.
  sum(if_else(ratio > 1, cells$now * pmin(ratio * (1 - k$share_new[i]) - (1 - k$share_now[i]), ratio - 1), 0))
}

# d: one row per block piece with block, tract, homes20, land, m2 (land inside the footprint), value (tract median home value).
tod_cells <- function(d, par, net = 0.75) {
  d <- d |> filter(m2 > 50, homes20 > 0) |> mutate(value = coalesce(value, median(value, na.rm = TRUE)), density = homes20 / (land / M2_PER_ACRE))
  cells <- d |> infer_current_band(net) |> split_density()
  cells |> mutate(now = predict_now(cells, par))
}

# Statewide result. `cells` come from tod_cells(). Outcomes: gross and net extra permits (5-year totals at full pace), then the
# Illinois headline timing ramp (Auckland / Sao Paulo average) and Midwest multifamily build time give permits and completions.
tod_result <- function(cells, par, case = "fixed_mix", seed = 20261214, ndraw = 2000) {
  ex <- par$ill$extrapolation; k <- ex$range
  w <- unlist(ex$ramp_cases[[ex$ramp_case]])
  y <- ramp_by_year(w, par$timing$multi$months, par$timing$multi$ever_completed)
  permit_share <- sum(y$permits) / 5; finished_share <- sum(y$finished) / 5
  set.seed(seed)
  draws <- map(seq_len(ndraw), \(i) set_names(rnorm(length(par$logr), par$logr, par$se), names(par$logr)))
  map_dfr(names(TOD_TARGETS), function(nm) {
    t <- TOD_TARGETS[[nm]]
    g <- extra_gross(cells, t, par$logr); n <- extra_net(cells, t, par$logr, par$demo, case)
    stat <- quantile(map_dbl(draws, \(l) extra_net(cells, t, l, par$demo, case)), c(.025, .975), names = FALSE)
    # Every block is "outside Chicago": low = bottom of the 95% Chicago range x outside_low; high = chicago_high x outside_high x central.
    lo <- stat[1] * k$outside_low; hi <- k$chicago_high * k$outside_high * n
    tibble(limit = nm, lot_sf_per_home = t, gross_full_pace = g, net_full_pace = n,
           net_permits = n * permit_share, net_permits_low = lo * permit_share, net_permits_high = hi * permit_share,
           net_finished = n * finished_share, net_finished_low = lo * finished_share, net_finished_high = hi * finished_share,
           eligible_acres = sum(cells$m2) / M2_PER_ACRE)
  })
}

county_names <- function(root = ".") {
  tmp <- tempfile(fileext = ".dbf"); on.exit(unlink(tmp))
  system2("unzip", c("-p", shQuote(file.path(root, "data/raw/tiger/cb_2024_us_county_500k.zip")), "cb_2024_us_county_500k.dbf"), stdout = tmp)
  foreign::read.dbf(tmp, as.is = TRUE) |> as_tibble() |> transmute(county = GEOID, name = paste(NAME, "County"))
}

# ---- state runner --------------------------------------------------------------------------------------------------------------
# Needs, per state (all national, see states/README.md): data/raw/tiger/tl_2020_<fips>_tabblock20.zip, gz_2010_<fips>_150_00_500k.zip,
# the SLD CSV, and the ACS 5-year zip. Needs borrowed/tod_sld_footprint_share.csv (built by validation/tod_illinois_check.R).
run_tod <- function(cfg) {
  par <- tod_borrowed(cfg$root); fips <- cfg$state_fips
  f <- file.path(cfg$cache, "blocks_bg10.rds")
  if (!file.exists(f)) saveRDS(blocks_to_bg10(read_blocks(fips, cfg$root), fips, cfg$root), f)
  b <- readRDS(f); sld <- read_sld(fips, cfg$root)
  shares <- read_csv(file.path(cfg$root, "states/_template/borrowed/tod_sld_footprint_share.csv"), col_types = cols(cell = "c"), show_col_types = FALSE)
  vals <- tract_values(fips, cfg$cache, cfg$root)
  prep <- \(d) d |> mutate(tract = str_sub(block, 1, 11)) |> left_join(vals, by = "tract")
  d <- prep(sld_footprint(b, sld, shares))
  cells <- tod_cells(d, par); main <- tod_result(cells, par)
  # Sensitivities. footprint: the calibrated share x0.5 / x1.5, and the naive whole-block-group upper bound (D4C >= 4).
  scaled <- \(k) d |> mutate(m2 = pmin(land, m2 * k))
  naive <- b |> left_join(sld, by = "bg10") |> filter(homes20 > 0, coalesce(d4c, 0) >= 4) |> mutate(m2 = land) |> prep()
  sens <- bind_rows(
    tod_result(tod_cells(scaled(0.5), par), par) |> mutate(case = "Footprint share x0.5"),
    tod_result(tod_cells(scaled(1.5), par), par) |> mutate(case = "Footprint share x1.5"),
    tod_result(tod_cells(naive, par), par) |> mutate(case = "Whole block groups with D4C >= 4 (upper bound)"),
    tod_result(cells, par, case = "as_observed") |> mutate(case = "Raw Chicago demolition shares"),
    tod_result(cells, par, case = "homes_only") |> mutate(case = "Every project replaces existing homes"),
    tod_result(tod_cells(d, par, net = 0.65), par) |> mutate(case = "Lots are 65% of block land (default 75%)"),
    tod_result(tod_cells(d, par, net = 0.85), par) |> mutate(case = "Lots are 85% of block land")) |>
    relocate(case)
  by_county <- cells |> mutate(county = str_sub(block, 1, 5)) |> group_split(county) |>
    map_dfr(\(x) tibble(county = x$county[1], eligible_acres = sum(x$m2) / M2_PER_ACRE, net_full_pace_strong = extra_net(x, TOD_TARGETS[["strong"]], par$logr, par$demo))) |>
    arrange(desc(net_full_pace_strong))
  list(main = main, sens = sens, by_county = by_county,
       footprint = tibble(homes_in_footprint = sum(d$homes20 * pmin(1, d$m2 / pmax(d$land, 1))), footprint_acres = sum(d$m2) / M2_PER_ACRE,
                          homes_state = sum(b$homes20), blocks_without_bg = sum(is.na(b$bg10)),
                          eligible_acres = sum(cells$m2) / M2_PER_ACRE, eligible_homes = sum(cells$homes20 * cells$weight * pmin(1, cells$m2 / (cells$land * cells$weight)))))
}

write_tod_summary <- function(cfg, tod) {
  m <- tod$main; s <- tod$sens; fp <- tod$footprint
  base5 <- read_csv(file.path(cfg$out, "baseline.csv"), show_col_types = FALSE)$net_finished   # five-year net growth (run the baseline stage first)
  v <- read_csv(file.path(cfg$root, "states/_template/validation/tod_illinois_check.csv"), show_col_types = FALSE) |> filter(limit == "strong")
  vr <- \(pat) v$ratio_to_published[str_detect(v$footprint, pat)]
  r0 <- \(x) fmt(round(x, -1)); st <- m[m$limit == "strong", ]; md <- m[m$limit == "moderate", ]
  county <- tod$by_county |> slice_head(n = 6) |> left_join(county_names(cfg$root), by = "county") |> mutate(county = coalesce(name, county))
  lines <- c(
    sprintf("# %s: Transit-Oriented Density (first pass from national data)", cfg$state_name), "",
    sprintf("- **Headline, about 4-5 stories (one home per 400 sq ft of lot) by right near transit:** %s net extra homes permitted over five years (tested range %s to %s) and %s finished (%s to %s). That is **%s%%** of projected growth of %s homes.",
            r0(st$net_permits), r0(st$net_permits_low), r0(st$net_permits_high), r0(st$net_finished), r0(st$net_finished_low), r0(st$net_finished_high),
            formatC(100 * st$net_finished / base5, format = "f", digits = 1), fmt(base5)),
    sprintf("- **Comparison, about 3-4 stories (one home per 1,000 sq ft):** %s net permits (%s to %s), %s finished.", r0(md$net_permits), r0(md$net_permits_low), r0(md$net_permits_high), r0(md$net_finished)),
    "- Definitions are the Illinois ones (`prototypes/tod_il`). Missing Middle and Parking are separate scenarios and their results are not included here.", "",
    "**Status: first pass. Do not publish without the checks under 'What would change this'.** Every input is labeled below as observed (national data), estimated, borrowed from Illinois, or assumed.", "",
    "## How it works", "",
    "1. **Footprint (estimated from national data).** Illinois defines the transit area from current GTFS schedules. This run uses the EPA Smart Location Database (SLD) v3 (2020-era GTFS, 2010 block groups). Whole block groups are *not* flagged, because that overstated the Illinois footprint 2.6x. Each block's land is scaled by the share of land the Illinois GTFS footprint covered in block groups with the same SLD peak frequency (D4C) and size.",
    sprintf("2. **Result of that step:** %s homes (%s%% of %s's %s) are inside the footprint, on %s acres. Of those, %s acres of land already sparse enough (one home per 2,500 sq ft of lot or more) are treated as newly eligible.",
            fmt(fp$homes_in_footprint), formatC(100 * fp$homes_in_footprint / fp$homes_state, format = "f", digits = 1), cfg$state_name, fmt(fp$homes_state), fmt(fp$footprint_acres), fmt(fp$eligible_acres)),
    "3. **Behavior (borrowed from Illinois, Chicago).** Blocks build at a rate that depends on the density limit. Chicago lots in the same tract with higher density limits permitted 4.3x as many homes (95% range 2.9 to 6.3) at 400-700 sq ft per home and 2.6x (2.0 to 3.3) at 1,000-1,350, relative to the 2,500 sq ft reference. Demolition shares and the response ramp (3%, 35%, 50%, 84%, 100%; Auckland and Sao Paulo) are also Illinois-measured.",
    "4. **Timing.** Permits finish 17.2 months later (Census Midwest, 2+ units), 96.6% ever completed. Both are borrowed.", "",
    "## Does the national-data footprint work? (tested on Illinois outside Chicago)", "",
    sprintf("- The portable code, fed the Illinois GTFS footprint, returns %.1f%% of the published Illinois number. Illinois also trims land outside Chicago using a share learned from mapped suburbs (`prototypes/tod_il/project_blocks_il.R`); this code does not, so the estimate here is likely high.", 100 * vr("GTFS \\(Illinois")),
    sprintf("- With the SLD footprint, calibrated on Illinois itself, it returns %.0f%% of the published number (the SLD footprint covers about the same land, 145,000 vs 143,000 acres).", 100 * vr("in sample")),
    sprintf("- Naively flagging whole block groups with D4C >= 4 returns %.1fx the published number.", vr("naive")),
    sprintf("- Calibrated on Cook and its collar counties only, and tested downstate, the SLD footprint returns %.1fx the answer from the real GTFS footprint for downstate (small places have the weakest SLD coverage). Downstate is about 8%% of Illinois' result, so this is a caution about possible error in smaller transit markets, not a typical error.", vr("tested downstate") / vr("GTFS, downstate")),
    "", "## Sensitivities (net permits over five years at the central timing, 4-5 stories)", "",
    "| Case | Net permits | Net finished |", "|---|---:|---:|",
    s |> filter(limit == "strong") |> mutate(row = sprintf("| %s | %s | %s |", case, r0(net_permits), r0(net_finished))) |> pull(row), "",
    "## Where it comes from (full-pace net homes, 4-5 stories)", "",
    "| County | Eligible acres | Net homes at full pace |", "|---|---:|---:|",
    sprintf("| %s | %s | %s |", county$county, fmt(county$eligible_acres), r0(county$net_full_pace_strong)), "",
    "## What would change this", "",
    "- **Current zoning near transit (CHECK-LOCAL, potentially the largest unknown).** Where a state does not supply local zoning data, the model infers current density from land per existing home and treats blocks already denser than 2,500 sq ft per home as already eligible. Replace `infer_current_band()` with local zoning data when available.",
    "- **Transit service since 2020.** The SLD is a 2020-era snapshot and may miss newer service or have weak coverage in smaller transit markets. Current GTFS feeds can refine the footprint; the x0.5/x1.5 cases show the modeled effect of footprint error.",
    "- **Transfer from Chicago.** The response relationship is measured in Chicago and may not transfer to weaker or differently structured markets. The tested range varies the Chicago response; a feasibility screen with local rents and costs would add evidence.",
    "- **No pro-forma or demand check.** The model measures where builders built under looser limits in Chicago, not whether building at 4-5 stories pays in this state's markets.",
    "- **Overlap.** Do not add to the Missing Middle, Parking or ADU results.", "",
    "## What this cannot tell policymakers", "",
    "- It is not a forecast. It applies one city's observed response to a rough estimate of the affected land.",
    sprintf("- It does not say which lots or cities would build, or whether homes shift from elsewhere in %s.", cfg$state_name),
    sprintf("- A statewide transit-density law may already exist or be partly reflected in local codes; check the current law and local rules for %s.", cfg$state_name), "",
    "Note: Greenaway-McGrevy and Phillips (2023) and Anagol, Ferreira and Rexer for the timing ramp were not re-read; their numbers are carried from `prototypes/tod_il/assumptions.yml`. D4C's definition is taken from the Illinois README.")
  writeLines(lines, file.path(cfg$out, "tod_summary.md"))
}
