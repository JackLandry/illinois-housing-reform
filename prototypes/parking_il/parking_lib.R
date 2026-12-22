# =====================================================================================================================
# parking_lib.R  --  the core arithmetic of the parking-requirement scenario (functions only; nothing runs when sourced)
# =====================================================================================================================
# PURPOSE (plain English)
#   Pure functions that answer: "if a tract's parking minimum ended, how many spaces would builders drop, how much
#   cheaper/more profitable does building become, and how many extra homes follow?" Keeping them here, apart from the
#   data wrangling in run_parking.R and the numbers in assumptions.yml, lets tests/test-parking.R check them one by one.
#
# NO FILE INPUTS OR OUTPUTS. Every assumption arrives through the argument `a` (= assumptions.yml read by yaml::read_yaml).
# USED BY   run_parking.R (the model), calibrate_voluntary.R / calibrate_curve.R (parking_cut, car_share), test_placement*.R.
# WHERE     scripts/rebuild.sh -> stage_parking (sourced by four scripts). Supports docs/parking_model_explained.md.
# TESTS     Rscript -e 'testthat::test_file("prototypes/parking_il/tests/test-parking.R")'
#
# UNITS     rents and costs in dollars per month / dollars per unit; parking in spaces per home; areas in square feet;
#           `noncar_pct` in percent (0-100); shares as 0-1. Five-year permits are homes, not buildings.
# HOW THE PIECES FIT (one building type in one tract):
#   1. rule(d) or parking_cut() gives the spaces builders would still choose with no minimum ("voluntary").
#   2. dropped = required - voluntary spaces; each costs `per_space` (space_cost()) and each is worth something to renters.
#   3. Divide the net saving by the capitalized rental value per apartment.
#   4. Apply the same regional response as fees, (price ratio + gain)^elasticity - 1.
#   5. density channel: homes fit on the same lot when each needs fewer spaces (density_gain()).
#   6. parking_feedback() lets a lower price clear the statewide market (so extra supply partly crowds out other supply);
#      ramp_parking() applies the slow response and completion lags.
# =====================================================================================================================

# Cost to the developer of one space: the cheaper of a surface space (build + land) or a garage space (build only).
# Soft costs apply to construction, not land, as in tod_il.
space_cost <- function(land_per_sqft, a, soft) {
  surface <- a$space$surface_build_cost * (1 + soft) + land_per_sqft * a$space$sqft
  pmin(surface, a$space$garage_build_cost * (1 + soft))
}

# Share of required parking that developers drop when the minimum ends: an S curve in the % of commuters who do not drive.
# max_cut = ceiling (0-1); steepness = how fast it rises per percentage point; midpoint = non-driver % where half the ceiling is reached.
# Fitted in calibrate_curve.R (max_cut, midpoint); steepness is a judgment in assumptions.yml.
parking_cut <- function(noncar_pct, max_cut, steepness, midpoint) max_cut * plogis(steepness * (noncar_pct - midpoint))

# Alternative: parking cuts are larger where households own fewer vehicles.
parking_cut_from_cars <- function(cars_per_hh, max_cut, steepness, midpoint)
  max_cut * plogis(-steepness * (cars_per_hh - midpoint))

# Hypothetical example: k = 0.86 up to at = 0.55 vehicles per adult, full_at = 1.0 -> at 0.775 vehicles per adult the share is 0.86 + 0.14 * 0.5 = 0.93.
# Chicago-based rule, used for the existing-law line and as a test. Share of renter vehicles that get a space with no minimum. Chicago's share k applies up to Chicago's cars per adult (at);
# it rises in a straight line to 1 at full_at. full_at = Inf applies Chicago's share everywhere.
car_share <- function(veh_per_adult, k, at, full_at) k + (1 - k) * pmin(1, pmax(0, (veh_per_adult - at) / (full_at - at)))

# Rent / break-even rent with `spaces` per unit. Break-even rent scales with total cost (same yield and tax rate).
# `dropped` spaces lower the achievable rent.
feasibility <- function(rent, be_rent, cost, spaces, per_space, dropped, rent_loss) {
  (rent - dropped * rent_loss) / (be_rent * (cost + spaces * per_space) / cost)
}

# Extra homes per home already being built when each needs fewer spaces on the same lot.
# Each home uses its lot share plus its spaces (330 sq ft each in the central assumptions). Hypothetical example: lot 2,000 sq ft per home,
# required 1.75 and voluntary 0.9 spaces -> (2000 + 330*1.75) / (2000 + 330*0.9) - 1 = 2577.5 / 2297 - 1 = 12.2% more homes.
density_gain <- function(required, voluntary, lot_sqft_per_unit, a)
  (lot_sqft_per_unit + a$space$sqft * required) / (lot_sqft_per_unit + a$space$sqft * voluntary) - 1

# The same tracts, but counting the part INSIDE the state-law area, with Chicago's own minimum there.
# chicago_required: named list, one value per building type.
inside_law <- function(d, chicago_required) d |>
  mutate(outside_share = 1 - outside_share, required = if_else(in_chicago, unname(unlist(chicago_required)[type]), required))

# Put each area's permits into its tracts, in proportion to homes of the same kind already there.
# d: rows with `by` (the area), type, weight (homes of that kind) and hu (all homes, used where the area has none of that kind).
# permits: columns named by `by`, type, permit_units. Stops if any permits have nowhere to go.
spread_units <- function(d, permits, by) {
  out <- d |> left_join(permits, by = c(by, "type")) |>
    mutate(w = if (sum(weight) > 0) weight else hu, units_here = coalesce(permit_units, 0) * w / sum(w), .by = all_of(c(by, "type"))) |>
    select(-permit_units, -w)
  stopifnot(isTRUE(all.equal(sum(out$units_here), sum(permits$permit_units))))
  out
}

# rule: function of d giving spaces per unit with no minimum; capped at the old requirement.
# d: one row per building type in each tract (split by municipality), with rent, be_rent, cost, land_per_sqft, lot_sqft_per_unit, required,
#    units_here (five-year permits), outside_share, rent_to_price, plus whatever `rule` reads.
#    For houses, rent is the sale price and be_rent the price needed to cover cost; rent_to_price turns lost rent into lost price.
# Two channels, each applied to homes being built outside the state-law area:
#   cost_5yr     a better rent-to-cost ratio, times the construction elasticity (same method as the fee scenario)
#   density_5yr  more homes on the same lot, where parking limits the count
run_parking <- function(d, a, rule, soft) {
  t <- \(name) unname(map_dbl(a$building_types, name)[d$type])
  # Room on the lot counts only in tracts dense enough for land to be tight.
  dense <- if (!"hh_per_sqmi" %in% names(d)) TRUE else d$hh_per_sqmi >= a$density_gain_min_hh_per_sqmi
  e <- a$construction_elasticity
  if (length(e) > 1) e <- unname(e[d$region])
  stopifnot(length(e) > 0, all(is.finite(e)), is.finite(a$rent_multiple))
  d |> mutate(voluntary = if_else(t("parking_responds") == 1, pmin(required, rule(d)), required),
      # A house lot keeps its size, so dropping a space saves building it but no land.
      per_space = if_else(t("space_uses_land") == 1, space_cost(land_per_sqft, a, soft), a$space$house_space_cost * (1 + soft)),
      dropped = required - voluntary,
      ratio_before = feasibility(rent, be_rent, cost, required, per_space, 0, 0),
      # As in estimate_fees(), express the net dollar saving as a share of home value.
      home_value = if_else(type == "one", rent, rent * a$rent_multiple),
      lost_value = if (is.null(a$space$value_share)) a$space$rent_loss_per_month *
        if_else(type == "one", rent_to_price, a$rent_multiple) else per_space * a$space$value_share,
      gain = dropped * pmax(0, per_space - lost_value) / home_value,
      elasticity = .env$e,
      ratio_after = ratio_before * (1 + gain),
      cost_gross_5yr = units_here * outside_share * ((1 + gain)^elasticity - 1),
      demolished_5yr = cost_gross_5yr * t("demolition_share_cost"),
      cost_5yr = cost_gross_5yr - demolished_5yr,
      density_5yr = units_here * outside_share * t("parking_limited_share") * dense *
        if_else(ratio_after > ratio_before, density_gain(required, voluntary, lot_sqft_per_unit, a), 0))
}

# Ways to guess where a municipality's new homes went, one row per block group piece, method and building size.
# pieces: block group x municipality with homes, added, added_big. area: the unit whose total is being spread. size: tract homes by building size (all, since2020, since2000).
placement_evidence <- function(pieces, size, area = "place_key") {
  long <- size |> pivot_longer(-geoid, names_to = c("period", "type"), names_sep = "_") |> pivot_wider(names_from = period)
  mix <- long |> mutate(recent_share = since2000 / sum(since2000), all_share = all / sum(all), .by = geoid)
  pieces |> mutate(tract_part = homes / sum(homes), .by = geoid) |> mutate(tract_part = if_else(is.finite(tract_part), tract_part, 0)) |>
    left_join(mix, by = "geoid", relationship = "many-to-many") |> mutate(across(c(all, since2020, since2000, recent_share, all_share), \(x) coalesce(x, 0))) |>
    mutate(existing = all * tract_part, built_2020 = since2020 * tract_part, built_2000 = since2000 * tract_part,
           addresses = added, addresses_sized = if_else(type == "large", added_big, added) * recent_share) |>
    pivot_longer(c(existing, built_2020, built_2000, addresses, addresses_sized), names_to = "method", values_to = "weight") |>
    blend_evidence(area)
}

# Average of two methods, each first turned into shares of the area being filled.
blend_evidence <- function(x, area) bind_rows(x, x |> filter(method %in% c("built_2000", "addresses_sized")) |>
  mutate(weight = if (sum(weight) > 0) weight / sum(weight) else 0, .by = all_of(c("method", "type", area))) |>
  summarise(weight = sum(weight), .by = -c(weight, method)) |> mutate(method = "blend"))

# Clear statewide demand against year-five net additions. The lot capacity
# channel stays physical. Lower rents affect all apartment starts, including
# those outside the reform area. Count the baseline once across both parts.
parking_feedback <- function(d, a, stock, demand) {
  stopifnot(stock > 0, demand > 0)
  baseline <- ifelse(d$type == "one", 0, d$units_here)
  if (any(d$part == "near")) baseline <- baseline * d$outside_share
  demo <- unname(map_dbl(a$building_types, "demolition_share_cost")[d$type])
  # Homes finished by year five per full-pace permit. With a ramp (a$timing, set in run_parking.R) the two channels differ.
  finish <- unname(unlist(a$timing$cost_finished %||% a$completion_ratio)[d$type])
  finish_density <- unname(unlist(a$timing$density_finished %||% a$completion_ratio)[d$type])
  fixed <- sum(d$cost_5yr * finish + d$density_5yr * finish_density)
  # Only affected projects get the saving. All apartment starts face the price change.
  affected <- baseline * if (any(d$part == "near")) 1 else d$outside_share
  lost_at <- function(p) {
    affected * ((1 + d$gain)^d$elasticity - (p + d$gain)^d$elasticity) +
      (baseline - affected) * (1 - p^d$elasticity)
  }
  gap <- function(p) fixed - sum(lost_at(p) * (1 - demo) * finish) - stock * expm1(-demand * log(p))
  price <- uniroot(gap, c((1 + fixed / stock)^(-1 / demand) * (1 - 1e-12), 1), tol = 1e-14)$root
  stopifnot(abs(gap(price)) < 1e-5)
  d |> mutate(price_ratio_market = price, lost_gross_5yr = lost_at(price),
              cost_gross_5yr = cost_gross_5yr - lost_gross_5yr,
              demolished_5yr = cost_gross_5yr * demo, cost_5yr = cost_gross_5yr - demolished_5yr)
}

# Apply the response ramp to full-pace five-year permits (after any price feedback). Adds each row's share of its ramped
# permits finished by year five, by channel, for completions. Without a$timing nothing changes.
ramp_parking <- function(d, a) {
  if (is.null(a$timing)) return(mutate(d, cost_done = unname(unlist(a$completion_ratio)[type]), density_done = cost_done))
  by_type <- \(x) unname(unlist(a$timing[[x]])[d$type])
  pc <- by_type("cost_permits"); pd <- by_type("density_permits"); fc <- by_type("cost_finished"); fd <- by_type("density_finished")
  d |> mutate(across(any_of(c("cost_gross_5yr", "demolished_5yr", "cost_5yr")), \(x) x * pc), density_5yr = density_5yr * pd,
              cost_done = fc / pc, density_done = fd / pd)
}
