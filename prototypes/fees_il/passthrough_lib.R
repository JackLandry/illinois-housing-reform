# =====================================================================================================================
# passthrough_lib.R -- helpers for "how much of a fee cut reaches the decision to build" (library)
# =====================================================================================================================
# IDEA     If a vacant lot sells for much more than the same land would be worth as a bigger yard, zoning probably
#   limits building there, and a builder's fee saving tends to be bid into the land price. gap_share() turns each lot's
#   gap into a 0-1 share of the saving: 0 when the gap is at least the full cut (saving fully absorbed), 1 when the gap
#   is zero. Illustration with a $25,000 cut: gap $25,000 -> share 0; gap $12,500 -> .5; gap $0 -> 1.
#   Used by build_passthrough.R (builds the lot gaps), run_fees.R and municipal_lib.R. Settings: assumptions.yml `passthrough`.
# How much of a fee cut reaches the decision to build. See README.md, "Pass-through by area".
COLLAR <- c("17043", "17089", "17097", "17111", "17197")
# The parking and fee models share the same Illinois permit response regions.
permit_region <- function(county) case_when(county == "17031" ~ "Cook", county %in% COLLAR ~ "Collar", TRUE ~ "Other")
CHICAGO_METRO <- c("17031", COLLAR, "17037", "17063", "17093")   # Illinois counties of the Chicago metro area
# Normal cost of a ready-to-build lot: the typical gap outside the Chicago metro, where zoning is assumed to add nothing.
normal_lot_cost <- \(gap, county) median(gap[!county %in% CHICAGO_METRO])
name_key <- \(x) str_to_lower(x) |> str_remove(" (village|city|town)$") |> str_remove_all("[^a-z]")

# Lot sizes are typed by hand: "1/4", ".25", "50x125", "3125", "0.5 acres". Bare numbers up to 20 are read as acres.
lot_sqft <- function(text) {
  x <- str_to_lower(str_squish(text)) |> str_remove_all(",")
  dims <- str_match(x, "^([0-9.]+)[^0-9x]*x[^0-9]*([0-9.]+)")
  frac <- str_match(x, "^([0-9]+)/([0-9]+)")
  n <- as.numeric(str_extract(x, "^[0-9]*\\.?[0-9]+"))
  case_when(!is.na(dims[, 1]) ~ suppressWarnings(as.numeric(dims[, 2]) * as.numeric(dims[, 3])),
            !is.na(frac[, 1]) ~ as.numeric(frac[, 2]) / as.numeric(frac[, 3]) * 43560,
            str_detect(x, "ac") ~ n * 43560,
            str_detect(x, "sq|sf|ft") ~ n,
            n <= 20 ~ n * 43560,
            n >= 1000 ~ n,
            .default = NA_real_)
}

# Value of the lot as extra yard. `slope` = % change in house price per 1% more lot. `curve` = % change in land value per 1% more lot.
yard_value <- \(house, lot, typical_lot, slope, curve) slope * house * (lot / typical_lot)^curve

# Share of the saving that reaches the building decision, given the gap left after normal lot costs.
#   `least` (default 0) is a floor on the share (the "least_share_test" sensitivity in assumptions.yml).
gap_share <- \(gap, cut, least = 0) least + (1 - least) * pmin(1, pmax(0, 1 - gap / cut))

# One share per county and structure type.
#   lots     one row per sale: county, region, town, tier (Chicago house-price group), share
#   permits  one row per town (or Chicago tier): county, region, town, tier, type, units
# Use a town's own average with 5+ sales, then the county's with 30+, then the region's. Weight towns by permits.
area_shares <- function(lots, permits, min_town = 5, min_county = 30, weighted = TRUE) {
  avg <- \(d, by, least) d |> summarise(n = n(), share = mean(share), .by = all_of(by)) |> filter(n >= least) |> select(-n)
  region <- avg(lots, "region", 1)
  out <- permits |>
    left_join(avg(filter(lots, region == "Chicago"), "tier", min_town) |> rename(s_tier = share), by = "tier") |>
    left_join(avg(filter(lots, region != "Chicago"), c("region", "town"), min_town) |> rename(s_town = share), by = c("region", "town")) |>
    left_join(avg(filter(lots, region != "Chicago"), c("region", "county"), min_county) |> rename(s_county = share), by = c("region", "county")) |>
    left_join(rename(region, s_region = share), by = "region") |>
    mutate(source = case_when(!is.na(s_tier) ~ "Chicago house-price group", !is.na(s_town) ~ "Town", !is.na(s_county) ~ "County", .default = "Region"),
           share = if (weighted) coalesce(s_tier, s_town, s_county, s_region) else s_region)
  stopifnot(all(between(out$share, 0, 1)))
  out |> select(county, region, town, tier, type, units, source, share)
}
county_shares <- \(areas) areas |> filter(units > 0) |> summarise(share = weighted.mean(share, units), .by = c(county, type))
