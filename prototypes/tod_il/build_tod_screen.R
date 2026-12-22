# =====================================================================================================
# build_tod_screen.R  --  tract-level rental pro forma: where would apartments near transit "pencil"?
# =====================================================================================================
# PURPOSE (plain English)
#   For every Illinois census tract, (1) measure how much of it is close to useful transit, and (2) ask whether a
#   new apartment building there would earn enough rent to cover its cost. Each tract is labelled
#     "pencils"     expected new-build rent >= break-even rent (rent_ratio >= 1)
#     "near_cost"   rent_ratio between near_cost_threshold (0.85) and 1
#     "infeasible"  rent_ratio below 0.85          ("missing_rent" if the tract has no ACS rent)
#   This is a FEASIBILITY SCREEN, not a forecast. It sorts tracts so the Chicago calibration
#   (calibrate_chicago_tod.R) can ask whether building rates differ by feasibility. In the final model it is a
#   cross-check; the headline comes from the lot/block scripts.
#
# INPUTS
#   prototypes/parking_demand/output/il_bg_act_coverage.csv     OBSERVED/derived: share of each block group inside the
#                                                               People-Over-Parking transit geography (from GTFS)
#   prototypes/transit_frequency_il/output/il_bg2020_transit.csv OBSERVED/derived: rail within 1/4 mi, peak bus frequency
#   prototypes/cost_gap_il/output/il_tract_cost_gap.csv         ESTIMATED: land value per quarter acre, labor factor,
#                                                               2020 and 2026 housing units
#   data/raw/acs/acs5_2024_table_based/5YRData.zip              OBSERVED: ACS 2020-24 B25111 (rent), B25103 (RE tax),
#                                                               B25077 (home value)
#   prototypes/tod_il/data/cook_ptaxsim_tract_tax_2025.csv      OBSERVED/derived: Cook effective tax rates (optional)
#   prototypes/tod_il/assumptions.yml                           ASSUMED: every pro-forma parameter (see `rental:`)
# OUTPUTS (prototypes/tod_il/output/)
#   il_tract_tod_screen.csv, tod_regime_summary.csv, tod_sensitivity.csv, tod_teardown_sensitivity.csv, summary.md
# PIPELINE POSITION
#   First script of stage_transit in scripts/rebuild.sh. Read by calibrate_chicago_tod.R, extrapolate_tod_il.R,
#   fit_lot_model.R and others. Docs: prototypes/tod_il/README.md, docs/transit_policy_and_evidence.md.
# HOW TO RUN (repo root):  Rscript prototypes/tod_il/build_tod_screen.R
#
# WORKED EXAMPLE of the pro forma (round numbers; Cook County tract, 3-story walk-up)
#   hard cost  = 850 sq ft x $195/sq ft x labor_factor 1.15              = $190,600 per unit
#   fees       = $5,000 ; parking = $0 ; soft = 18% x (hard + fees)       = $35,200 ; land ~ $40,000 (illustrative)
#   total cost ~ $270,800 per unit
#   break-even rent per month = total cost x (required yield 6.5% + local tax rate 2%) / (12 x (1-vacancy 5%) x (1-opex 24%))
#                             = 270,800 x 0.085 / 8.664  = about $2,660 a month
#   expected new rent = tract median gross rent x regional new-build premium (Cook 1.22). A $1,800 tract -> $2,196.
#   rent_ratio = 2,196 / 2,660 = 0.83 -> "infeasible" (below 0.85). All inputs are in assumptions.yml.
# =====================================================================================================

suppressPackageStartupMessages({
  library(dplyr)
  library(readr)
  library(stringr)
  library(tidyr)
  library(yaml)
})

OUT <- "prototypes/tod_il/output"
dir.create(OUT, showWarnings = FALSE, recursive = TRUE)

# Constants set here rather than in assumptions.yml (changing them changes outputs).
RAIL_BG_SHARE_MIN <- 0.10   # a tract is "rail" tier if >= 10% of its households sit in block groups within 1/4 mi of
                            # a rail stop; ASSUMED cut-off, source not documented. Only labels the tier; no downstream effect.
FALLBACK_TAX_RATE <- 0.022  # last-resort effective property tax rate (2.2% of value) when a tract and its county have
                            # no ACS tax data; ASSUMED, source not documented. Clamped to the yaml floor/cap afterwards.
PENCILS_RATIO <- 1.0        # rent_ratio >= 1 means expected rent covers break-even rent (definition, not a judgment)

# All pro-forma parameters (costs, vacancy, yield, rent premia) live in assumptions.yml so mechanics stay separate from assumptions.
a <- yaml::read_yaml("prototypes/tod_il/assumptions.yml")

# ---- 1. Transit coverage rolled up from 2020 block groups to tracts --------------------------------
# Why: transit coverage is measured per block group, but the cost and rent data are per tract. Each tract's share is
# the household-weighted average of its block groups (weight w = households, at least 1 so empty groups don't vanish).
# Example: block groups with 300 and 100 households and coverage 1.0 and 0.0 give a tract share of 0.75.
bg_cov <- read_csv(
  "prototypes/parking_demand/output/il_bg_act_coverage.csv",
  col_types = cols(
    GEOID = col_character(),
    county = col_character(),
    region = col_character(),
    .default = col_double()
  )
)

bg_freq <- read_csv(
  "prototypes/transit_frequency_il/output/il_bg2020_transit.csv",
  col_types = cols(
    GEOID = col_character(),
    rail_qtr = col_logical(),
    feeds = col_character(),
    no_feed_county = col_logical(),
    .default = col_double()
  )
) |>
  select(GEOID, rail_qtr, best_route_am_tph, best_route_pm_tph, d4c_gtfs)

tract_transit <- bg_cov |>
  left_join(bg_freq, by = "GEOID") |>
  mutate(
    geoid = substr(GEOID, 1, 11),
    w = pmax(hh, 1)
  ) |>
  summarise(
    county = first(county),
    region = first(region),
    hh_bg_sum = sum(hh, na.rm = TRUE),
    renter_hh_bg_sum = sum(renter_hh, na.rm = TRUE),
    transit_share_strict = weighted.mean(strict_with_bus_hubs, w, na.rm = TRUE),
    transit_share_loose = weighted.mean(loose_with_bus_hubs, w, na.rm = TRUE),
    transit_share_rail_corr = weighted.mean(strict_rail_corridor, w, na.rm = TRUE),
    transit_share_rta = weighted.mean(rta_map, w, na.rm = TRUE),
    rail_bg_share = weighted.mean(as.numeric(coalesce(rail_qtr, FALSE)), w, na.rm = TRUE),
    max_route_pm_tph = max(coalesce(best_route_pm_tph, 0), na.rm = TRUE),
    .by = geoid
  ) |>
  mutate(
    across(starts_with("transit_share_"), \(x) pmin(pmax(x, 0), 1)),
    # Pick the coverage definition named in assumptions.yml (default "strict"); fall back to strict if the name is unknown.
    transit_share = .data[[paste0("transit_share_", sub("_with_bus_hubs$", "", a$transit$coverage_col))]] %||%
      transit_share_strict,
    has_transit = transit_share >= a$transit$min_tract_share,
    transit_tier = case_when(
      !has_transit ~ "none",
      rail_bg_share >= RAIL_BG_SHARE_MIN ~ "rail",
      TRUE ~ "bus_only"
    )
  )

# ---- 2. Cost-gap inputs (land, labor factor, housing stock & growth) -------------------------------
cost_gap <- read_csv(
  "prototypes/cost_gap_il/output/il_tract_cost_gap.csv",
  col_types = cols(
    GEO_ID = col_character(),
    county = col_character(),
    price_source = col_character(),
    regime = col_character(),
    regime_fee = col_character(),
    .default = col_double()
  )
) |>
  rename(geoid = GEO_ID) |>
  select(
    geoid, hu_acs, sf_detached, value_new_acs, median_value_acs, land_qacre_2024,
    labor_factor, hu_2020, hu_2026, hu_growth_2020_26
  )

# ---- 3. ACS 2020-24 Median Gross Rent (B25064 / B25111) & Property Taxes (B25103 / B25077) -------
# OBSERVED survey data. read_acs_il() streams one table out of the zip (unzip -p, so nothing is unpacked to disk),
# keeps Illinois tracts (GEO_ID prefix 1400000US17), and turns zero/negative codes (ACS suppression flags) into NA.
acs_zip <- "data/raw/acs/acs5_2024_table_based/5YRData.zip"

read_acs_il <- function(tbl, cols_keep) {
  member <- sprintf("data/prt01/prod/sumfile_new/output/2024/5YRData/acsdt5y2024-%s.dat", tbl)
  read_delim(
    pipe(sprintf("unzip -p '%s' '%s'", acs_zip, member)),
    delim = "|",
    col_types = cols(.default = col_character()),
    show_col_types = FALSE
  ) |>
    filter(str_starts(GEO_ID, "1400000US17")) |>
    transmute(
      geoid = str_remove(GEO_ID, "^1400000US"),
      across(all_of(cols_keep), \(x) {
        v <- suppressWarnings(as.numeric(x))
        if_else(v > 0, v, NA_real_)
      })
    )
}

tract_rent <- read_acs_il("b25111", c(
  median_gross_rent = "B25111_E001",
  rent_2020plus = "B25111_E002"
))

tract_tax <- read_acs_il("b25103", c(med_re_tax = "B25103_E001")) |>
  left_join(read_acs_il("b25077", c(acs_med_val = "B25077_E001")), by = "geoid")

# ---- 4. Multi-typology tract-level rental pro forma ------------------------------------------------
# eval_typology(): cost and break-even rent per unit for ONE building type (walk-up or podium) in every tract.
#   units: dollars per unit; be_rent is dollars per month. hard_mult / req_yield are the sensitivity levers.
#   egi_mult converts a monthly rent into net-of-vacancy-and-opex annual income per dollar of rent.
eval_typology <- function(df, typo, a, hard_mult = 1.0, req_yield = a$rental$required_yield_on_cost) {
  r <- a$rental
  egi_mult <- 12 * (1 - r$vacancy) * (1 - r$non_tax_opex_share)

  hard_unit <- r$unit_sqft * typo$hard_cost_per_sqft * coalesce(df$labor_factor, 1.0) * hard_mult
  # Teardown / infill lot acquisition: max(raw land, discounted existing home + demo)
  teardown_lot <- coalesce(df$median_value_acs, 0) * r$teardown_median_val_share + r$teardown_demo_per_qacre
  lot_acq <- pmax(coalesce(df$land_qacre_2024, 0), teardown_lot)
  land_unit <- pmin(pmax(lot_acq / typo$units_per_qacre, r$land_floor_per_unit), r$land_cap_per_unit)

  fees_unit <- r$fees_per_unit
  soft_unit <- r$soft_cost_share_of_hard_and_fees * (hard_unit + fees_unit + r$parking_cost_per_unit)
  total_cost <- hard_unit + land_unit + fees_unit + r$parking_cost_per_unit + soft_unit

  # Break-even rent covers required yield on cost PLUS local effective property tax rate on stabilized value
  be_rent <- total_cost * (req_yield + df$eff_tax_rate) / egi_mult
  tibble(
    hard_unit = hard_unit,
    land_unit = land_unit,
    total_cost = total_cost,
    be_rent = be_rent,
    rent_ratio = df$est_new_rent / be_rent
  )
}

# compute_tract_proforma(): runs both typologies and keeps, per tract, whichever has the higher rent_ratio
#   (the developer would build the more feasible type). rent_mult scales the regional new-build rent premium.
compute_tract_proforma <- function(df, a, rent_mult = 1.0, hard_mult = 1.0,
                                   req_yield = a$rental$required_yield_on_cost) {
  r <- a$rental
  prem_map <- unlist(r$rent_premium_by_region)

  d <- df |>
    mutate(
      reg_rent_premium = unname(prem_map[area_group]) * rent_mult,
      est_new_rent = median_gross_rent * reg_rent_premium
    )

  w3 <- eval_typology(d, r$typologies$walkup_3story, a, hard_mult, req_yield)
  p5 <- eval_typology(d, r$typologies$podium_5over1, a, hard_mult, req_yield)

  use_podium <- p5$rent_ratio > w3$rent_ratio

  d |>
    mutate(
      be_rent_walkup = w3$be_rent,
      be_rent_podium = p5$be_rent,
      best_typology = if_else(use_podium, "podium_5over1", "walkup_3story"),
      hard_cost_unit = if_else(use_podium, p5$hard_unit, w3$hard_unit),
      land_unit = if_else(use_podium, p5$land_unit, w3$land_unit),
      total_cost_unit = if_else(use_podium, p5$total_cost, w3$total_cost),
      break_even_rent = if_else(use_podium, p5$be_rent, w3$be_rent),
      rent_ratio = if_else(use_podium, p5$rent_ratio, w3$rent_ratio),
      tod_regime = case_when(
        is.na(rent_ratio) ~ "missing_rent",
        rent_ratio >= PENCILS_RATIO ~ "pencils",
        rent_ratio >= r$near_cost_threshold ~ "near_cost",
        TRUE ~ "infeasible"
      )
    )
}

# Property tax rate for each tract: Cook uses the PTAXSIM-based rate (extract_cook_tract_tax.R) when available; other
# tracts use ACS median tax / median value x non-homestead multiplier; then the county median; then FALLBACK_TAX_RATE.
# coalesce() takes the first non-missing in that order. The result is clamped to the yaml floor and cap.
cook_tax_path <- "prototypes/tod_il/data/cook_ptaxsim_tract_tax_2025.csv"
cook_ptax <- if (file.exists(cook_tax_path)) {
  read_csv(cook_tax_path, col_types = cols(geoid = col_character(), ptax_eff_tax_2025 = col_double(), .default = col_skip()))
} else {
  tibble(geoid = character(), ptax_eff_tax_2025 = double())
}

tod_base <- tract_transit |>
  left_join(cost_gap, by = "geoid") |>
  left_join(tract_rent, by = "geoid") |>
  left_join(tract_tax, by = "geoid") |>
  left_join(cook_ptax, by = "geoid") |>
  mutate(
    area_group = case_when(
      county == "17031" ~ "Cook (incl. Chicago)",
      region == "RTA six counties" ~ "Collar Counties",
      TRUE ~ "Downstate"
    ),
    raw_tax_rate = med_re_tax / acs_med_val * a$rental$tax_non_homestead_mult
  ) |>
  mutate(
    cnty_med_tax = median(raw_tax_rate, na.rm = TRUE),
    .by = county
  ) |>
  mutate(
    eff_tax_rate = pmin(
      pmax(coalesce(ptax_eff_tax_2025, raw_tax_rate, cnty_med_tax, FALLBACK_TAX_RATE), a$rental$tax_rate_floor),
      a$rental$tax_rate_cap
    )
  )

tod_tracts <- compute_tract_proforma(tod_base, a)
write_csv(tod_tracts, file.path(OUT, "il_tract_tod_screen.csv"))

# ---- 5. Summary & sensitivity tables ---------------------------------------------------------------
# The sensitivity grid reruns the pro forma for every combination of rent premium x hard cost x required yield
# (ranges in assumptions.yml `sensitivity:`) and counts how many transit tracts "pencil", showing how fragile the sorting is.
regime_summary <- tod_tracts |>
  filter(has_transit) |>
  summarise(
    n_tracts = n(),
    hh = round(sum(hh_bg_sum, na.rm = TRUE)),
    covered_hh = round(sum(hh_bg_sum * transit_share, na.rm = TRUE)),
    median_rent = round(median(median_gross_rent, na.rm = TRUE)),
    median_be_rent = round(median(break_even_rent, na.rm = TRUE)),
    median_eff_tax = median(eff_tax_rate, na.rm = TRUE),
    share_podium = mean(best_typology == "podium_5over1", na.rm = TRUE),
    .by = c(area_group, tod_regime)
  ) |>
  arrange(area_group, tod_regime)

write_csv(regime_summary, file.path(OUT, "tod_regime_summary.csv"))

sens_grid <- expand_grid(
  rent_mult = a$sensitivity$rent_premium_mult,
  hard_mult = a$sensitivity$hard_cost_mult,
  req_yield = a$sensitivity$required_yield_on_cost
) |>
  mutate(
    res = purrr::pmap(
      list(rent_mult, hard_mult, req_yield),
      \(rm, hm, ry) {
        d <- compute_tract_proforma(tod_base |> filter(has_transit), a, rm, hm, ry)
        tibble(
          tracts_pencils = sum(d$tod_regime == "pencils", na.rm = TRUE),
          tracts_near = sum(d$tod_regime == "near_cost", na.rm = TRUE),
          covered_hh_pencils = round(sum(d$hh_bg_sum[d$tod_regime == "pencils"] *
                                           d$transit_share[d$tod_regime == "pencils"], na.rm = TRUE))
        )
      }
    )
  ) |>
  unnest(res)

write_csv(sens_grid, file.path(OUT, "tod_sensitivity.csv"))

# ---- 6. Teardown diagnostic ------------------------------------------------------------------------
# Asks: if the lot being replaced holds 1, 2 or 3 existing homes (grid in assumptions.yml), how many tracts pencil?
# More existing units means a pricier site (valued by capitalized income) but also fewer NET new homes per lot.
# Diagnostic only; it does not feed the headline. Land per unit is capped at 2x the normal cap (see land_cap_per_unit).
# Multi-unit teardown diagnostic: 1-unit SFH vs 2-flat / 3-flat valued by capitalized income
r_par <- a$rental
egi_mult <- 12 * (1 - r_par$vacancy) * (1 - r_par$non_tax_opex_share)
prem_map <- unlist(r_par$rent_premium_by_region)

eval_mu_teardown <- function(d, typo, ex_units) {
  hard_u <- r_par$unit_sqft * typo$hard_cost_per_sqft * coalesce(d$labor_factor, 1.0)
  net_units <- typo$units_per_qacre - ex_units
  income_val <- ex_units * d$median_gross_rent * egi_mult / (r_par$required_yield_on_cost + d$eff_tax_rate)
  td_lot <- if (ex_units == 1) {
    coalesce(d$median_value_acs, 0) * r_par$teardown_median_val_share + r_par$teardown_demo_per_qacre
  } else {
    pmax(coalesce(income_val, 0), coalesce(d$median_value_acs, 0) * r_par$teardown_median_val_share) +
      r_par$teardown_demo_per_qacre
  }
  lot_acq <- pmax(coalesce(d$land_qacre_2024, 0), td_lot)
  land_u <- pmin(pmax(lot_acq / net_units, r_par$land_floor_per_unit), r_par$land_cap_per_unit * 2)
  soft_u <- r_par$soft_cost_share_of_hard_and_fees * (hard_u + r_par$fees_per_unit + r_par$parking_cost_per_unit)
  tot_u <- hard_u + land_u + r_par$fees_per_unit + r_par$parking_cost_per_unit + soft_u
  be <- tot_u * (r_par$required_yield_on_cost + d$eff_tax_rate) / egi_mult
  (d$median_gross_rent * unname(prem_map[d$area_group])) / be
}

td_diag <- tibble(existing_units = a$extrapolation$teardown_existing_units_grid) |>
  mutate(
    res = purrr::map(existing_units, \(eu) {
      d_t <- tod_base |> filter(has_transit)
      rr <- pmax(
        eval_mu_teardown(d_t, r_par$typologies$walkup_3story, eu),
        eval_mu_teardown(d_t, r_par$typologies$podium_5over1, eu)
      )
      tibble(
        tracts_pencils = sum(rr >= 1.0, na.rm = TRUE),
        tracts_near = sum(rr >= r_par$near_cost_threshold & rr < 1.0, na.rm = TRUE),
        covered_hh_pencils = round(sum(d_t$hh_bg_sum[rr >= 1.0] * d_t$transit_share[rr >= 1.0], na.rm = TRUE))
      )
    })
  ) |>
  unnest(res)

write_csv(td_diag, file.path(OUT, "tod_teardown_sensitivity.csv"))

n_transit <- sum(tod_tracts$has_transit, na.rm = TRUE)
n_pencils <- sum(tod_tracts$has_transit & tod_tracts$tod_regime == "pencils", na.rm = TRUE)
n_near <- sum(tod_tracts$has_transit & tod_tracts$tod_regime == "near_cost", na.rm = TRUE)

md_lines <- c(
  "# Illinois Transit-Oriented Density (TOD): Tract Screen Summary",
  "",
  sprintf("- **Transit-eligible tracts (>= %.0f%% of HH in buffer):** %d of %d Illinois tracts",
          a$transit$min_tract_share * 100, n_transit, nrow(tod_tracts)),
  sprintf("- **Pencils (`rent_ratio >= 1.0`):** %d tracts (%.1f%% of transit tracts)",
          n_pencils, 100 * n_pencils / max(n_transit, 1)),
  sprintf("- **Near cost (`0.85 <= rent_ratio < 1.0`):** %d tracts (%.1f%% of transit tracts)",
          n_near, 100 * n_near / max(n_transit, 1)),
  "",
  "## By Area and Feasibility Regime (Transit-Eligible Tracts)",
  "",
  "| Area | Regime | Tracts | Total HH | Covered HH | Median ACS Rent | Median Break-Even Rent | Median Eff. Tax | Share 5-over-1 |",
  "|---|---|---:|---:|---:|---:|---:|---:|---:|",
  purrr::pmap_chr(regime_summary, \(area_group, tod_regime, n_tracts, hh, covered_hh, median_rent, median_be_rent, median_eff_tax, share_podium) {
    sprintf("| %s | %s | %d | %s | %s | $%s | $%s | %.2f%% | %.0f%% |",
            area_group, tod_regime, n_tracts,
            format(hh, big.mark = ","), format(covered_hh, big.mark = ","),
            format(median_rent, big.mark = ","), format(median_be_rent, big.mark = ","),
            100 * median_eff_tax, 100 * share_podium)
  })
)

writeLines(md_lines, file.path(OUT, "summary.md"))
cat("Wrote", file.path(OUT, "il_tract_tod_screen.csv"), "and summary.md\n")
