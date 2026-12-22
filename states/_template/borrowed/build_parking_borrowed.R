# One-time export of the Illinois parking-model parameters that the portable parking module (R/parking.R) borrows.
# Reads prototypes/parking_il outputs and assumptions READ-ONLY; writes parking_borrowed.yml and parking_chicago_curves.csv here.
# Run from the repository root:  Rscript states/_template/borrowed/build_parking_borrowed.R
suppressPackageStartupMessages(library(tidyverse))
a <- yaml::read_yaml("prototypes/parking_il/assumptions.yml")
curves <- read_csv("prototypes/parking_il/output/cut_curves.csv", show_col_types = FALSE) |> filter(curve %in% c("central", "sharp", "gentle", "no_cincinnati"))
write_csv(curves, "states/_template/borrowed/parking_curves.csv")

# Per building type, the average Illinois project economics OUTSIDE Chicago, weighted by homes in scope (permits x share outside the state-law area).
t <- read_csv("prototypes/parking_il/output/il_tract_parking.csv", show_col_types = FALSE, col_types = cols(.default = col_guess(), place_key = "c")) |>
  filter(part == "outside", !in_chicago, type != "one") |>
  mutate(w = units_here * outside_share) |>
  summarise(across(c(rent, be_rent, cost, per_space, lot_sqft_per_unit, land_per_sqft), \(x) weighted.mean(x, w)), .by = type) |>
  mutate(rent_over_breakeven = rent / be_rent)
econ <- t |> select(type, rent_over_breakeven, cost_per_unit = cost, per_space, lot_sqft_per_unit, land_per_sqft) |> split(~type) |>
  map(\(r) as.list(select(r, -type)))
bt <- a$building_types
out <- list(
  # ESTIMATED in Illinois (tract-level pro forma, prototypes/cost_gap_il). Rent over break-even rent is the weakest transfer: it sets how far a
  # cheaper building moves the profit ratio. Replace with local rents and costs when available (CHECK-LOCAL).
  economics = econ,
  required_default = list(one = bt$one$required_elsewhere, small = bt$small$required_elsewhere, large = bt$large$required_elsewhere),
  parking_responds = map(bt, "parking_responds"), parking_limited_share = map(bt, "parking_limited_share"),
  demolition_share = map(bt, "demolition_share_cost"), space_uses_land = map(bt, "space_uses_land"),
  space = a$space, density_gain_min_hh_per_sqmi = a$density_gain_min_hh_per_sqmi, construction_elasticity = a$construction_elasticity,
  soft_cost_share = yaml::read_yaml("prototypes/tod_il/assumptions.yml")$rental$soft_cost_share_of_hard_and_fees,
  demand_elasticity = yaml::read_yaml("prototypes/fees_il/assumptions.yml")$feedback$demand,
  density_ramp = unlist(yaml::read_yaml("prototypes/tod_il/assumptions.yml")$extrapolation$ramp_cases[["upzonings"]]))
yaml::write_yaml(out, "states/_template/borrowed/parking_borrowed.yml")
print(t)
