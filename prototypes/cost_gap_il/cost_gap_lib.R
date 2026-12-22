# =============================================================================
# cost_gap_lib.R -- the pure, testable logic of the Illinois cost-gap screen
# =============================================================================
# PURPOSE
#   Functions with no file or network access, so the tests can check them with
#   tiny hand-made numbers. cost_gap.R (the pipeline) sources this file.
#
# INPUTS   assumptions.yml (ASSUMED/ESTIMATED numbers; see that file for sources)
# OUTPUTS  none (functions only)
# PIPELINE scripts/rebuild.sh, stage_shared, via cost_gap.R. Supports
#          prototypes/cost_gap_il/README.md.
# TESTS    Rscript scripts/test-r.R   (tests/test-cost-gap.R)
# =============================================================================

library(dplyr)
library(yaml)

# Read the assumptions file. yaml::read_yaml returns a nested list, so a value
# is reached as a$cost$construction_per_sqft.
load_assumptions <- function(path = NULL) {
  if (is.null(path)) {
    here <- if (dir.exists("prototypes/cost_gap_il")) "prototypes/cost_gap_il" else ".."
    path <- file.path(here, "assumptions.yml")
  }
  read_yaml(path)
}

# Scale hard cost by local construction wages. Only the labor share of cost
# moves with wages: with labor_share = 0.4, wages 50% above the reference
# raise cost 20% (1 + 0.4 * 0.5 = 1.2).
labor_factor <- function(local_wage, reference_wage, labor_share) {
  1 + labor_share * (local_wage / reference_wage - 1)
}

# Minimum profitable production cost (MPPC) of a new single-family home, in
# dollars: the lowest sale price at which a builder breaks even and earns a
# normal margin.
#   hard cost  = sqft x construction $/sqft x labor_factor
#   land       = hard cost x basic_land_share (land with no scarcity premium)
#   MPPC       = (hard + land - cost_cut) / (1 - soft share - profit share)
# Soft costs and profit are SHARES OF PRICE, not of cost, which is why the sum
# is divided by (1 - margin) rather than multiplied by (1 + margin).
# Worked example with the default assumptions: 2,000 sq ft x $104 = $208,000
# hard; land 0.20 x 208,000 = $41,600; margin 0.108 + 0.110 = 0.218; so
# MPPC = 249,600 / 0.782 = $319,182. A $25,000 cost cut lowers MPPC by
# 25,000 / 0.782 = $31,969, more than $25,000, because less price is also
# needed to cover the margin.
mppc <- function(sqft, a, labor_factor = 1, cost_cut = 0) {
  cost <- a$cost
  hard <- sqft * cost$construction_per_sqft * labor_factor
  basic_land <- hard * cost$basic_land_share_of_construction
  margin <- cost$soft_cost_share_of_price + cost$profit_share_of_price
  (hard + basic_land - cost_cut) / (1 - margin)
}

# Turn price-to-cost ratios R into the three regimes. Boundaries belong to
# "near cost" (R == 0.90 and R == 1.25 are both "near cost"); missing R is
# "no data" so that no tract is silently dropped.
classify_regime <- function(ratio, a) {
  lo <- a$regimes$below_cost
  hi <- a$regimes$constrained
  case_when(
    is.na(ratio) ~ "no data",
    ratio < lo ~ "below cost",
    ratio > hi ~ "constrained",
    TRUE ~ "near cost"
  )
}

# Move values measured on 2010 census tracts onto 2020 tracts (tract
# boundaries were redrawn between censuses) as LAND-AREA-WEIGHTED MEANS.
#   rel     one row per overlap piece: geoid20, geoid10, area_part (land area
#           of the overlap), area20 (land area of the whole 2020 tract)
#   values  one row per 2010 tract: geoid10 plus the columns in `cols`
# Each column is averaged only over the pieces where that column has data
# (a missing value drops out of the average; it is NOT treated as zero).
# `coverage` is the share of the 2020 tract's land area lying in 2010 tracts
# with data for cols[1]. Tracts with coverage below min_coverage get NA.
# Worked example: 2020 tract A is 75% in 2010 tract x (value 100) and 25% in y
# (value 200): the mean is (0.75 * 100 + 0.25 * 200) = 125, coverage 1.
area_crosswalk <- function(rel, values, cols, min_coverage) {
  pieces <- rel |>
    inner_join(values |> select(geoid10, all_of(cols)), by = "geoid10") |>
    filter(area_part > 0)

  land20 <- rel |> distinct(geoid20, area20)

  pieces |>
    group_by(geoid20) |>
    summarise(
      # Land area in pieces with data for the first column (evaluated before
      # across() overwrites the columns with their means).
      covered_area = sum(area_part[!is.na(.data[[cols[1]]])]),
      # across() applies the same area-weighted mean to every column in `cols`;
      # weighted.mean(na.rm = TRUE) drops missing values and their weights.
      across(all_of(cols), \(v) if (all(is.na(v))) NA_real_ else weighted.mean(v, area_part, na.rm = TRUE)),
      .groups = "drop"
    ) |>
    right_join(land20, by = "geoid20") |>
    mutate(
      coverage = pmin(covered_area / area20, 1),
      # (A 2020 tract with no overlap piece at all keeps coverage NA.)
      # Below min_coverage the average rests on too little of the tract: blank it.
      across(all_of(cols), \(v) if_else(coverage < min_coverage, NA_real_, v))
    ) |>
    select(geoid20, all_of(cols), coverage)
}
