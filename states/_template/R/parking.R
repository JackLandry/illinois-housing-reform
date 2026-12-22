# Parking Requirement Reduction: statewide five-year projection, portable version of prototypes/parking_il (same mechanics,
# coarser geography). Labels: see config.R.
#
# Same chain as Illinois (prototypes/parking_il/parking_lib.R, run_parking.R, written to be read there too):
#   1. 5-year permits by place and building size (small = 2-4 units, large = 5+ units). Houses are assumed not to respond.
#   2. Estimated baseline spaces per home -> parking builders would still choose with no minimum = baseline x (1 - cut), where the cut is an
#      S-curve in the share of commuters who do not drive (BORROWED curve fitted to seven US reform cities).
#   3. Net savings as a share of apartment value raise permits by (1 + gain)^elasticity - 1 (COST channel).
#   4. Where land is tight (tract density >= 2,000 homes/sq mi) spaces also take room, so more homes fit (DENSITY channel).
#   5. Statewide price feedback, demolition, and the response ramp / completion lags (as in the fee model).
#
# DIFFERENCES FROM ILLINOIS (each lowers precision, none changes the logic):
#   * Unit of analysis = place x building size, not block group x size. Non-driver share is a place average (ACS B08301, 2020-24),
#     so the S-curve is applied to the place, not to each tract. The room-on-lot gate uses the share of a place's homes in dense tracts.
#   * Project economics (rent over break-even rent, cost per home, cost per space, lot size) are Illinois non-Chicago averages by building
#     size (BORROWED-FROM-ILLINOIS, states/_template/borrowed/parking_borrowed.yml), not a local pro forma.
#   * No Chicago special case and no state law near transit: `outside_share` is 1 unless a state supplies exemptions (CHECK-LOCAL).
suppressPackageStartupMessages({library(tidyverse)})

parking_borrowed <- function(root = ".") {
  b <- file.path(root, "states/_template/borrowed")
  p <- yaml::read_yaml(file.path(b, "parking_borrowed.yml"))
  p$curves <- read_csv(file.path(b, "parking_curves.csv"), show_col_types = FALSE)
  p$timing <- yaml::read_yaml(file.path(b, "illinois_parameters.yml"))$timing
  p$fee_ramp <- yaml::read_yaml(file.path(b, "illinois_parameters.yml"))$timing$fee_ramp
  p$demand <- yaml::read_yaml(file.path(b, "illinois_parameters.yml"))$fees$demand_elasticity
  p
}

# ---- national inputs ------------------------------------------------------------------------------------------------------------
# Census Building Permits Survey compiled file, annual place records. place_key = 5-digit Census place code, or "county<FIPS>" for
# permits outside incorporated places (unincorporated areas, townships), which are pooled by county.
read_bps_places <- function(state_name, fips, years, root = ".", cache = NULL) {
  f <- if (!is.null(cache)) file.path(cache, sprintf("bps_places_%d_%d.rds", min(years), max(years)))
  if (!is.null(f) && file.exists(f)) return(readRDS(f))
  zip <- tail(sort(Sys.glob(file.path(root, "data/raw/bps/master_data_set/BPS_Compiled_File_*.zip"))), 1)
  if (!length(zip)) stop("No compiled BPS file; run: python scripts/download_data.py bps", call. = FALSE)
  r <- read_csv(pipe(sprintf("unzip -p %s | LC_ALL=C awk 'NR==1 || /%s/'", shQuote(zip), state_name)),
                col_types = cols(.default = "c"), progress = FALSE) |>
    filter(STATE_NAME == state_name, LOCATION_TYPE == "Place", PERIOD == "Annual", YEAR %in% years) |>
    mutate(county = paste0(fips, COUNTY_CODE), across(starts_with("UNITS_"), as.numeric),
           place_key = if_else(FIPS_PLACE_CODE %in% c("99990", "00000"), paste0("county", county), FIPS_PLACE_CODE)) |>
    summarise(place = first(PLACE_NAME), county = first(county), small = sum(UNITS_2_UNITS + UNITS_3_4_UNITS), large = sum(UNITS_5_UNITS),
              one = sum(UNITS_1_UNIT), .by = place_key) |>
    mutate(across(c(one, small, large), \(x) x * 5 / length(years)))
  if (!is.null(f)) saveRDS(r, f)
  r
}

# Share of workers who do not drive to work, remote workers left out (same definition as prototypes/parking_il/calibrate_curve.R):
# noncar_pct = 100 * (1 - car / (all - remote)). Keys match BPS place_key.
read_noncar <- function(fips, cache, root = ".") {
  rd <- \(prefix) read_acs5("b08301", fips, prefix, cache, root) |>
    transmute(GEO_ID, noncar_pct = if_else(B08301_E001 > B08301_E021, 100 * (1 - B08301_E002 / (B08301_E001 - B08301_E021)), NA_real_))
  bind_rows(rd("1600000US") |> transmute(place_key = str_sub(GEO_ID, -5), noncar_pct),
            rd("0500000US") |> transmute(place_key = paste0("county", str_sub(GEO_ID, -5)), noncar_pct))
}

# Share of each place's homes that sit in tracts with at least `min_hh_per_sqmi` homes per square mile (the room-on-lot gate).
# Needs the 2020 blocks (TIGER tabblock20) and the place boundaries (tl_2024_<fips>_place.zip). Blocks outside any place go to their county.
read_dense_share <- function(fips, root = ".", min_hh_per_sqmi = 2000) {
  suppressPackageStartupMessages(library(sf))
  b <- read_blocks(fips, root) |> mutate(tract = substr(block, 1, 11), county_key = paste0("county", substr(block, 1, 5)))
  dense <- b |> summarise(hh_sqmi = sum(homes20) / (sum(land) / 2589988), .by = tract) |> mutate(dense = hh_sqmi >= min_hh_per_sqmi)
  pl <- st_read(paste0("/vsizip/", file.path(root, sprintf("data/raw/tiger/tl_2024_%s_place.zip", fips))), quiet = TRUE) |>
    transmute(place_key = PLACEFP) |> st_transform(4326) |> st_make_valid()
  suppressMessages(sf_use_s2(FALSE)); on.exit(suppressMessages(sf_use_s2(TRUE)))
  j <- st_join(st_as_sf(b, coords = c("lon", "lat"), crs = 4326), pl, join = st_within) |> st_drop_geometry()
  b |> mutate(place_key = coalesce(j$place_key, county_key)) |> left_join(select(dense, tract, dense), by = "tract") |>
    summarise(dense_share = sum(homes20 * dense) / sum(homes20), .by = place_key)
}

# ---- state-specific rules -------------------------------------------------------------------------------------------------------
# STATE-INPUT / CHECK-LOCAL: optional states/<abbr>/local_data/parking_minimums.csv with columns place_key, spaces_per_unit (the minimum
# now required per home in buildings of 2+ units; 0 = already removed) and optional outside_share (share of the place's homes
# not already exempt, e.g. near transit under a state law). Only zero rules exclude a place.
read_local_rules <- function(cfg) {
  f <- file.path(cfg$dir, "local_data", "parking_minimums.csv")
  if (!file.exists(f)) return(tibble(place_key = character(), spaces_per_unit = numeric(), outside_share = numeric()))
  r <- read_csv(f, col_types = cols(place_key = "c", .default = col_guess()))
  if (!"outside_share" %in% names(r)) r$outside_share <- 1
  r |> mutate(outside_share = coalesce(outside_share, 1))
}

# One row per place and building size (small, large) with everything the projection needs.
parking_inputs <- function(cfg, rules = read_local_rules(cfg), b = parking_borrowed(cfg$root), values = fee_inputs(cfg)) {
  # STATE-INPUT (optional): local_data/place_crosswalk.csv (bps_key, census_key) for places whose Census Bureau permit code differs from
  # the Census place code (Indianapolis is 36000 in the permit file and 36003 in the place boundaries and ACS).
  xf <- file.path(cfg$dir, "local_data", "place_crosswalk.csv")
  xw <- if (file.exists(xf)) read_csv(xf, col_types = "cc", progress = FALSE) else tibble(bps_key = character(), census_key = character())
  permits <- read_bps_places(cfg$state_name, cfg$state_fips, cfg$bps_years, cfg$root, cfg$cache) |>
    mutate(permit_key = place_key, place_key = coalesce(xw$census_key[match(place_key, xw$bps_key)], place_key)) |>
    pivot_longer(c(small, large), names_to = "type", values_to = "units") |> filter(units > 0)
  nc <- read_noncar(cfg$state_fips, cfg$cache, cfg$root)
  dn <- read_dense_share(cfg$state_fips, cfg$root, b$density_gain_min_hh_per_sqmi)
  med <- \(x) median(x, na.rm = TRUE)
  inputs <- permits |> mutate(county_key = paste0("county", county)) |>
    left_join(nc, by = "place_key") |> left_join(rename(nc, county_noncar = noncar_pct), by = c("county_key" = "place_key")) |>
    left_join(dn, by = "place_key") |> left_join(rename(dn, county_dense = dense_share), by = c("county_key" = "place_key")) |>
    left_join(rules, by = "place_key") |>
    mutate(noncar_pct = coalesce(noncar_pct, county_noncar, med(nc$noncar_pct)),
           dense_share = coalesce(dense_share, county_dense, 0),
           eligible = coalesce(spaces_per_unit, 1) > 0,
           outside_share = coalesce(outside_share, 1)) |>
    select(place_key, place, county, type, units, noncar_pct, dense_share, eligible, outside_share)
  inputs <- parking_vehicle_inputs(inputs, read_parking_vehicles(cfg$state_fips, cfg$cache, cfg$root))
  stopifnot(all(is.finite(inputs$renter_vehicles_per_hh)), all(inputs$renter_vehicles_per_hh >= 0))
  apartments <- values |> filter(type == "multi", is.finite(value), value > 0)
  stopifnot(nrow(apartments) > 0)
  inputs |> left_join(select(apartments, county, home_value = value), by = "county", relationship = "many-to-one") |>
    mutate(home_value = coalesce(home_value, weighted.mean(apartments$value, apartments$base)),
           required = if_else(eligible, b$spaces_per_renter_vehicle * renter_vehicles_per_hh, 0))
}

# ---- mechanics (functions copy prototypes/parking_il/parking_lib.R; the originals are untouched) -----------------------------------
parking_cut <- function(noncar_pct, max_cut, steepness, midpoint) max_cut * plogis(steepness * (noncar_pct - midpoint))
density_gain <- function(required, voluntary, lot_sqft, sqft) (lot_sqft + sqft * required) / (lot_sqft + sqft * voluntary) - 1

# Cost and density channels for each row, with full-pace five-year permits (before price feedback and the ramp).
parking_rows <- function(d, p, curve = "central", elasticity = p$construction_elasticity, limited = unlist(p$parking_limited_share),
                         required_scale = NULL, space_scale = 1, value_share = p$space$value_share, flat_cut = NULL) {
  cv <- p$curves[p$curves$curve == curve, ]
  e <- \(k) unname(map_dbl(p$economics, k)[d$type])
  req <- if (is.null(required_scale)) d$required else ifelse(d$eligible, required_scale, 0)
  d |> mutate(
    required = req,
    voluntary = required * (1 - (flat_cut %||% parking_cut(noncar_pct, cv$max_cut, cv$steepness, cv$midpoint))),
    per_space = e("per_space") * space_scale,
    gain = (required - voluntary) * per_space * (1 - value_share) / home_value,
    demo = unname(unlist(p$demolition_share)[type]),
    cost_gross_5yr = units * outside_share * ((1 + gain)^elasticity - 1),
    demolished_5yr = cost_gross_5yr * demo, cost_5yr = cost_gross_5yr - demolished_5yr,
    density_5yr = units * outside_share * unname(limited[type]) * dense_share *
      if_else(gain > 0, density_gain(required, voluntary, e("lot_sqft_per_unit"), p$space$sqft), 0))
}

# Ramp shares by building size: the cost channel follows the fee ramp, the density channel the transit/upzoning ramp.
parking_timing <- function(p) {
  bt <- tibble(type = c("small", "large"), months = p$timing$multi$months, ever_completed = p$timing$multi$ever_completed)
  s <- \(w) ramp_shares_by_type(w, bt)
  sc <- s(unlist(p$fee_ramp)); sd <- s(unlist(p$density_ramp))
  list(cost_permits = map_dbl(sc, "permit_share"), cost_finished = map_dbl(sc, "finished_share"),
       density_permits = map_dbl(sd, "permit_share"), density_finished = map_dbl(sd, "finished_share"),
       immediate = map_dbl(s(rep(1, 5)), "finished_share"))
}

# Statewide price feedback (copy of parking_feedback()): lower prices reduce building elsewhere until demand equals net additions.
parking_feedback <- function(d, p, tm, stock, elasticity = p$construction_elasticity) {
  demand <- p$demand; el <- elasticity
  finish <- tm$cost_finished[d$type]; fd <- tm$density_finished[d$type]
  fixed <- sum(d$cost_5yr * finish + d$density_5yr * fd)
  lost_at <- function(q) d$units * (d$outside_share * ((1 + d$gain)^el - (q + d$gain)^el) +
    (1 - d$outside_share) * (1 - q^el))
  gap <- function(q) fixed - sum(lost_at(q) * (1 - d$demo) * finish) - stock * expm1(-demand * log(q))
  price <- uniroot(gap, c((1 + fixed / stock)^(-1 / demand) * (1 - 1e-12), 1), tol = 1e-14)$root
  d |> mutate(price_ratio_market = price, lost = lost_at(price), cost_gross_5yr = cost_gross_5yr - lost,
              demolished_5yr = cost_gross_5yr * demo, cost_5yr = cost_gross_5yr - demolished_5yr)
}

parking_total <- function(d, p, stock, ..., feedback = TRUE, tm = parking_timing(p),
                          elasticity = p$construction_elasticity) {
  r <- parking_rows(d, p, ..., elasticity = elasticity)
  if (feedback) r <- parking_feedback(r, p, tm, stock, elasticity)
  pc <- tm$cost_permits[r$type]; pd <- tm$density_permits[r$type]
  fc <- tm$cost_finished[r$type]; fd <- tm$density_finished[r$type]
  r |> mutate(cost_5yr = cost_5yr * pc, density_5yr = density_5yr * pd, cost_gross_5yr = cost_gross_5yr * pc,
              demolished_5yr = demolished_5yr * pc, finished_5yr = cost_5yr * fc / pc + density_5yr * fd / pd,
              permits_5yr = cost_5yr + density_5yr)
}

parking_sum <- \(r) r |> summarise(cost_channel = sum(cost_5yr), density_channel = sum(density_5yr), permits_5yr = sum(permits_5yr),
                                   finished_5yr = sum(finished_5yr), homes_in_scope = sum(units * outside_share))

# STATE-ASSUMPTION ranges, one change at a time (same list as the Illinois tests that matter, prototypes/parking_il/run_parking.R section 9).
parking_cases <- function(d, p, stock, extra = list()) {
  lim <- \(x) c(one = 0, small = x, large = x)
  tests <- c(list(
    "Central" = list(),
    "Fixed prices (no statewide price feedback)" = list(feedback = FALSE),
    "Sharper curve (fits the seven cities best)" = list(curve = "sharp"),
    "Gentler curve" = list(curve = "gentle"),
    "Curve fitted without Cincinnati" = list(curve = "no_cincinnati"),
    "Every place cuts parking 10%" = list(flat_cut = 0.1),
    "Elasticity 0.5" = list(elasticity = 0.5), "Elasticity 3" = list(elasticity = 3),
    "Parking never limits unit count" = list(limited = lim(0)),
    "Parking limits unit count in a third of projects" = list(limited = lim(1 / 3)),
    "Parking always limits unit count" = list(limited = lim(1)),
    "Dropped spaces worth a quarter of their cost" = list(value_share = 0.25),
    "Dropped spaces worth three quarters of their cost" = list(value_share = 0.75),
    "Cost per space 25% lower" = list(space_scale = 0.75), "Cost per space 25% higher" = list(space_scale = 1.25),
    "1.0 spaces per renter vehicle" = list(required_scale = d$renter_vehicles_per_hh),
    "1.5 spaces per renter vehicle" = list(required_scale = 1.5 * d$renter_vehicles_per_hh),
    "Flat 1.60 spaces per apartment" = list(required_scale = 1.6),
    "Range low: sharper curve, elasticity 0.5" = list(curve = "sharp", elasticity = 0.5),
    "Range high: gentler curve, elasticity 3" = list(curve = "gentle", elasticity = 3),
    "High: gentler curve, elasticity 3, always limits units" = list(curve = "gentle", elasticity = 3, limited = lim(1))), extra)
  imap_dfr(tests, \(a, nm) {
    dd <- if (!is.null(a$change)) a$change(d) else d
    a$change <- NULL
    do.call(parking_total, c(list(dd, p, stock), a)) |> parking_sum() |> mutate(case = nm, .before = 1)
  })
}

set_parking_requirement <- function(place_keys, required_value) {
  force(place_keys); force(required_value)
  function(d) d |> mutate(required = if_else(place_key %in% .env$place_keys, .env$required_value, required))
}

parking_config_sensitivities <- function(cfg) {
  specs <- cfg$parking_sensitivities %||% list()
  map(specs, \(s) list(change = set_parking_requirement(as.character(unlist(s$place_keys)), s$required))) |>
    set_names(map_chr(specs, "label"))
}

run_parking <- function(cfg, d = parking_inputs(cfg), extra = list()) {
  p <- parking_borrowed(cfg$root)
  p$construction_elasticity <- cfg$elasticity$central
  stock <- read_acs_state_units(cfg) |> filter(year == max(year)) |> pull(units)
  central <- parking_total(d, p, stock)
  list(main = central |> summarise(across(c(units, cost_5yr, density_5yr, permits_5yr, finished_5yr), sum), .by = type),
       total = parking_sum(central),
       by_place = central |> summarise(place = first(place), homes_5yr = sum(units), noncar_pct = weighted.mean(noncar_pct, units),
                                       required = weighted.mean(required, units), permits_5yr = sum(permits_5yr), finished_5yr = sum(finished_5yr), .by = place_key) |>
         arrange(desc(permits_5yr)),
       sens = parking_cases(d, p, stock, extra), inputs = d, p = p, stock = stock)
}

# Writes <out>/parking_summary.md. Needs the baseline stage to have run (reads baseline.csv).
write_parking_summary <- function(cfg, pk) {
  base5 <- read_csv(file.path(cfg$out, "baseline.csv"), show_col_types = FALSE)$net_finished
  v <- read_csv(file.path(cfg$root, "states/_template/validation/parking_illinois_check.csv"), show_col_types = FALSE) |> filter(case == "Central")
  s <- pk$sens; cen <- s |> filter(case == "Central"); lo <- s |> filter(str_detect(case, "^Range low")); hi <- s |> filter(str_detect(case, "^High:"))
  r0 <- \(x) fmt(round(x)); tot <- pk$total; inp <- pk$inputs
  top <- pk$by_place |> slice_head(n = 8)
  lines <- c(
    sprintf("# %s: Parking Requirement Reduction (first pass)", cfg$state_name), "",
    sprintf("- **Headline:** removing parking minimums statewide adds about **%s** net homes permitted over five years (tested range %s to %s; %s to %s with the extreme high case) and about %s finished. That is **%s%%** of projected growth of %s homes.",
            r0(cen$permits_5yr), r0(lo$permits_5yr), r0(s |> filter(str_detect(case, "^Range high")) |> pull(permits_5yr)), r0(lo$permits_5yr), r0(hi$permits_5yr),
            r0(cen$finished_5yr), formatC(100 * cen$finished_5yr / base5, format = "f", digits = 2), fmt(base5)),
    sprintf("- Split: %s from the **cost channel** (parking becomes cheaper, so more projects pay) and %s from the **density channel** (parking was capping the number of homes on a lot). Only 2+ unit buildings respond; houses are assumed not to.", r0(tot$cost_channel), r0(tot$density_channel)),
    sprintf("- Scope: %s homes per five years in multi-unit buildings, in %s places. Parking starts at 1.25 spaces per renter vehicle (ACS B25046 and B25003, with a county fallback). Local repeals and coverage shares come from `local_data/parking_minimums.csv` (STATE-INPUT).", fmt(round(sum(inp$units))), fmt(n_distinct(inp$place_key))), "",
    "**Status: first pass.** Every input is labeled observed, estimated, borrowed from Illinois or assumed.", "",
    "## How it works", "",
    "1. **Who responds (observed).** Multi-unit permits by place and size (Census Building Permits Survey). Houses are assumed not to respond.",
    "2. **How much parking would be dropped (estimated, borrowed).** Where minimums go, builders keep voluntary parking = baseline x (1 - cut). The cut is an S-curve in the share of workers who do not drive to work (ACS B08301), fitted to seven reform cities in the US (borrowed from Illinois). Walkable places cut more.",
    sprintf("3. **Cost channel.** Net savings as a share of apartment value from the fee model translate into extra permits with the state's estimated Baum-Snow and Han linear supply elasticity of %s (quadratic alternative %s). Missing county values use the statewide permit-weighted apartment value. Parking costs remain Illinois non-Chicago averages (BORROWED-FROM-ILLINOIS).", fmt(cfg$elasticity$central, 2), fmt(cfg$elasticity$quadratic, 2)),
    "4. **Density channel.** Where parking caps units on a lot, freed lot area allows more homes. Only dense places count (tracts of 2,000+ homes per square mile; share per place from the 2020 census blocks).",
    "5. **Price feedback and timing.** Cheaper homes lower prices a little statewide, discouraging some building elsewhere; offsets are included. Costs ramp in like the fee model and density gains like upzonings; completions lag permits by 17 months. All borrowed.", "",
    "## Does the portable version reproduce Illinois?", "",
    sprintf("Run on Illinois with place-level inputs (not tract-level), the portable code returns %s permits against the published %s (ratio %.2f) and %s vs %s finished. Check: `states/_template/validation/parking_illinois_check.R`. See the validation table for individual sensitivity comparisons.",
            r0(v$permits_5yr), r0(v$published_permits), v$ratio_permits, r0(v$finished_5yr), r0(v$published_finished)), "",
    "## Sensitivities (net permits and finished over five years)", "",
    "| Case | Net permits | Net finished |", "|---|---:|---:|",
    s |> mutate(row = sprintf("| %s | %s | %s |", case, r0(permits_5yr), r0(finished_5yr))) |> pull(row), "",
    "## Where it comes from (largest places)", "",
    "| Place | Homes per 5 yr (2+ units) | Non-driver share % | Baseline spaces/unit | Net permits |", "|---|---:|---:|---:|---:|",
    sprintf("| %s | %s | %.1f | %.2f | %s |", top$place, r0(top$homes_5yr), top$noncar_pct, top$required, r0(top$permits_5yr)), "",
    "## What would change this", "",
    sprintf("- **%s's actual minimums and state law (CHECK-LOCAL, potentially the largest input).** The model uses local rules in `local_data/parking_minimums.csv` where supplied to flag repeals and exemptions. Confirm ordinances, state preemption, exceptions and effective dates; list unresolved rules and evidence quality in `LOCAL_INPUTS.md`.", cfg$state_name),
    "- **Place mix.** A small number of high-permit or highly walkable places can dominate the result. Check the largest-place table and confirm local rules in those places before quoting the statewide estimate.",
    "- **Borrowed economics and behavior.** Project costs, rents, parking-space values and the parking response curve are Illinois or cross-city estimates. Local pro formas or observed responses could materially change the result.", "",
    "## What this cannot tell policymakers", "",
    sprintf("- It is not a forecast; it applies a reform-city pattern and Illinois project economics to %s permit counts.", cfg$state_name),
    "- It cannot say which projects would change or whether lenders and tenants demand parking regardless.",
    "- Place-level averaging hides within-city variation (tested on Illinois, where it changed the answer by about 3%).", "",
    "State-specific legal-source reading coverage and unresolved rules are recorded in `LOCAL_INPUTS.md`. Cut-curve and Illinois project-economics parameters come from `prototypes/parking_il`.")
  writeLines(lines, file.path(cfg$out, "parking_summary.md"))
}
