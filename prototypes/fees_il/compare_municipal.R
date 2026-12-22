# compare_municipal.R -- OPTIONAL (not in stage_fees). Uses municipal_lib.R to split each county/type baseline across
#   places and asks whether local (town) assumptions change the statewide total. Does not change the main estimate.
# Compare local and county assumptions without changing county/type baselines.
# Run after build_alt_values.R and run_fees.R; see README.md.
suppressPackageStartupMessages(library(tidyverse))
root <- "prototypes/fees_il"
source(file.path(root, "fees_lib.R"))
source(file.path(root, "passthrough_lib.R"))
source(file.path(root, "municipal_lib.R"))
a <- yaml::read_yaml(file.path(root, "assumptions.yml"))
pro <- yaml::read_yaml("prototypes/fee_proforma/assumptions.yml")
rent <- yaml::read_yaml("prototypes/tod_il/assumptions.yml")$rental
fee <- pro$fees$total_per_unit
cut <- pro$fees$cut_share
cache <- "data/cache/fees_il"
out <- file.path(root, "output")
source("prototypes/completion_timing/timing_lib.R")
fee_types <- mutate(build_times(), type = recode(type, one = "single")) |>
  filter(type %in% c("single", "multi"))
timing <- ramp_shares_by_type(unlist(a$timing$cases[[a$timing$central]]), fee_types)
pace <- map_dbl(timing, "permit_share")

counties <- read_csv(file.path(out, "land_by_county.csv"), col_types = cols(county = "c"), show_col_types = FALSE) |>
  transmute(county, type, county_base = base, county_value = value,
            county_share = share, demo_rate)
lots <- read_csv(file.path(cache, "lot_gaps.csv"), col_types = cols(county = "c", tier = "c"), show_col_types = FALSE) |>
  filter(!houselike)
weights <- read_csv(file.path(cache, "permit_weights.csv"), col_types = cols(county = "c", tier = "c"), show_col_types = FALSE)
cost <- normal_lot_cost(lots$gap, lots$county)
local_shares <- lots |> mutate(share = gap_share(gap - cost, fee * cut)) |>
  area_shares(weights, a$passthrough$min_town_sales, a$passthrough$min_county_sales)
places <- municipal_inputs(counties, local_shares)

sales <- read_csv(file.path(cache, "town_sale_values.csv"), col_types = cols(county = "c"), show_col_types = FALSE) |>
  transmute(county, town, region, sale_value = value, sale_source = source)
stopifnot(!anyDuplicated(sales[c("county", "town", "region")]))
places <- places |> left_join(sales, by = c("county", "town", "region"), relationship = "many-to-one")
stopifnot(!anyNA(places$sale_value[places$type == "single"]))

# The parking model allocates each municipality's permits to tract pieces using
# recent address growth. Chicago remains one municipality in this comparison.
place_names <- read_csv("prototypes/parking_il/output/permits_by_place.csv",
                        col_types = cols(county = "c", place_key = "c"), show_col_types = FALSE) |>
  transmute(county, place_key, town = name_key(place)) |> distinct()
stopifnot(!anyDuplicated(place_names[c("county", "place_key")]),
          !anyDuplicated(place_names[c("county", "town")]))
place_lookup <- place_names |> distinct(place_key, town)
stopifnot(!anyDuplicated(place_lookup$place_key))
parking <- read_csv("prototypes/parking_il/output/il_tract_parking.csv",
  col_types = cols_only(part = "c", county = "c", place_key = "c", geoid = "c", type = "c", units_here = "d"),
  show_col_types = FALSE) |> filter(part == "outside", type != "one", units_here > 0) |>
  left_join(place_lookup, by = "place_key", relationship = "many-to-one")
stopifnot(!anyNA(parking$town))
rentals <- read_csv("prototypes/tod_il/output/il_tract_tod_screen.csv",
                    col_types = cols(county = "c", geoid = "c"), show_col_types = FALSE) |>
  mutate(income = est_new_rent * 12 * (1 - rent$vacancy) * (1 - rent$non_tax_opex_share),
         tract_value = income / (a$cap_rate + eff_tax_rate)) |>
  select(geoid, tract_value)
apartment_values <- parking |> left_join(rentals, by = "geoid", relationship = "many-to-one") |>
  filter(is.finite(tract_value), tract_value > 0) |>
  summarise(apartment_value = weighted.mean(tract_value, units_here), .by = place_key) |>
  inner_join(place_names, by = "place_key", relationship = "one-to-many") |>
  select(county, town, apartment_value)
places <- places |> left_join(apartment_values, by = c("county", "town"), relationship = "many-to-one") |>
  mutate(raw_value = if_else(type == "single", sale_value, apartment_value))
places$local_value <- calibrate_local(places, places$raw_value, places$county_value)
places$local_share <- places$share
shares_check <- places |> summarise(local = weighted.mean(local_share, base),
                                    target = first(county_share), .by = c(county, type))
stopifnot(all(near(shares_check$local, shares_check$target)))
stopifnot(all(places$local_share >= 0 & places$local_share <= 1))

result <- function(value, share) {
  estimate_fees(mutate(places, value = value), fee, cut, share, a$elasticity,
                places$demo_rate, pace = unname(pace[places$type]))
}
county <- result(places$county_value, places$county_share)
price <- result(places$local_value, places$county_share)
pass <- result(places$county_value, places$local_share)
both <- result(places$local_value, places$local_share)
totals <- bind_rows(
  "County model" = fee_totals(county),
  "Local values only" = fee_totals(price),
  "Local pass-through only" = fee_totals(pass),
  "Both local" = fee_totals(both), .id = "case")
original <- read_csv(file.path(out, "land_by_county.csv"), col_types = cols(county = "c"), show_col_types = FALSE)
check <- county |> summarise(base = sum(base), gross = sum(gross), net = sum(net), .by = c(county, type)) |>
  inner_join(original |> select(county, type, original_base = base, original_gross = gross, original_net = net),
             by = c("county", "type"), relationship = "one-to-one")
stopifnot(nrow(check) == nrow(filter(original, base > 0)),
          all(near(check$base, check$original_base)), all(near(check$gross, check$original_gross)),
          all(near(check$net, check$original_net)))
types <- county |> summarise(county_net = sum(net), .by = type) |>
  left_join(both |> summarise(local_net = sum(net), .by = type), by = "type")

coverage <- places |> filter(type == "multi") |>
  summarise(missing = sum(base[!is.finite(apartment_value) | apartment_value <= 0]), base = sum(base))
single <- places |> filter(type == "single") |>
  summarise(town = sum(base[sale_source == "Town"]), county = sum(base[sale_source == "County"]),
            region = sum(base[sale_source == "Region"]), base = sum(base))
write_csv(both, file.path(out, "municipal_comparison.csv"))
write_csv(totals, file.path(out, "municipal_comparison_totals.csv"))
n <- scales::label_comma(accuracy = 0.1)
pct <- scales::label_percent(accuracy = 0.1)
writeLines(c(
  "# Fee model: municipal comparison", "",
  "This comparison varies the geography of the former land-price sensitivity only. See the [linear Census permit results](summary.md) for the main estimate.", "",
  "Each county and building type keeps exactly its original baseline. The 2021–2025 municipal permit shares split that baseline, including county unincorporated areas. The Census files include estimates for missing reports. Chicago is split into the existing house-price tiers for pass-through. Municipalities use the counties assigned in the Census place records; those assignments need not match every building's actual county. Apartment values use all of a municipality's estimated tract locations, even across a county line.", "",
  "The local-value comparison uses the same town, county and regional new-house sale medians as the existing model. For apartments, parking-model estimates allocate municipal permits to tracts using address growth, then weight neighborhood-rent-derived values; this is not observed project location outside Chicago. Chicago is one municipality, so its values are not neighborhood estimates here. Missing apartment values use the county value. Local values are rescaled within each county and type to keep the original permit-weighted mean; this preserves the original new-building rent calibration. Local pass-through shares use the existing town, county, region and Chicago-tier estimates, whose weighted county averages match the county model. The same $25,000 cut, elasticity and county/type demolition rates apply in every row.", "",
  "| Assumptions | Baseline permits | Extra permits | Demolished | Net added | Difference from county net |",
  "|---|---:|---:|---:|---:|---:|",
  with(totals, sprintf("| %s | %s | %s | %s | %s | %s |", case, n(base), n(gross), n(demolished), n(net), n(net - net[1]))), "",
  "| Structure | County net added | Both local net added | Difference |",
  "|---|---:|---:|---:|",
  with(types, sprintf("| %s | %s | %s | %s |", ifelse(type == "single", "1 unit", "2+ units"),
                      n(county_net), n(local_net), n(local_net - county_net))), "",
  sprintf("House price sources, weighted by baseline permits: town %s, county %s, region %s. Apartment baseline with no usable local tract value: %s (%s); those units use the county fallback before rescaling.", pct(single$town / single$base), pct(single$county / single$base), pct(single$region / single$base), n(coverage$missing), pct(coverage$missing / coverage$base)), "",
  "A lower home value makes the same dollar saving a larger percentage incentive, and the response is nonlinear. The joint result also reflects where low values and high pass-through coincide; the separate changes therefore do not simply add up. Different estimates do not prove which geography predicts actual reform responses better. Apartment location and price estimates, local sales samples, extrapolation of single-family lot gaps to apartments, and zero historical-permit cells remain important limitations. The baseline uses 98 counties; four missing counties still receive no separate allocation.", "",
  "This comparison relies on the existing pipelines and their source notes. See [the fee method](../README.md) and [data provenance](../../../docs/DATA_PROVENANCE.md)."
), file.path(out, "municipal_comparison.md"))
print(totals)
