# Check: does the portable parking module (place-level, borrowed economics) reproduce the published Illinois result?
# Published central, current law (prototypes/parking_il/output/sensitivity.csv): 49.4 permits, 31.5 finished, range 13-162.
# Differences tested here: place-level (not tract-level) non-driver share and density gate; averaged (not tract-level) project economics.
# Illinois-only inputs are supplied the way a state would supply local rules: the municipal-minimums survey and the share of each
# place outside the state-law area (read from the Illinois run's output).
# Run from the repository root:  Rscript states/_template/validation/parking_illinois_check.R
for (f in c("config", "data_census", "timing", "baseline", "tod", "parking_vehicles", "parking")) source(file.path("states/_template/R", paste0(f, ".R")))
cfg <- list(root = ".", state_name = "Illinois", state_fips = "17", cache = "data/cache/states/il", dir = "states/_template/validation",
            bps_years = 2021:2025, acs1_years = 2023:2025)
a <- yaml::read_yaml("prototypes/parking_il/assumptions.yml")
survey <- read_csv("prototypes/parking_il/il_municipal_parking_minimums.csv", col_types = cols(fips_place = "c", .default = col_guess())) |>
  filter(!is.na(rep_spaces_per_unit)) |> select(place_key = fips_place, spaces_per_unit = rep_spaces_per_unit)
local <- tibble(place_key = names(a$local_rule_now), spaces_per_unit = unlist(a$local_rule_now))
rules <- bind_rows(local, survey, tibble(place_key = "14000", spaces_per_unit = 1)) |> distinct(place_key, .keep_all = TRUE)   # Chicago 1.0 (published central)
tracts <- read_csv("prototypes/parking_il/output/il_tract_parking.csv", show_col_types = FALSE, col_types = cols(.default = col_guess(), place_key = "c", county = "c")) |>
  filter(part == "outside")
values <- tracts |> filter(type != "one", units_here > 0) |>
  summarise(type = "multi", value = weighted.mean(home_value, units_here), base = sum(units_here), .by = county)
outside <- tracts |> summarise(outside_share = sum(units_here * outside_share) / sum(units_here), .by = c(place_key, type))
d <- parking_inputs(cfg, values = values, rules = rules |> mutate(outside_share = NA_real_)) |> select(-outside_share) |>
  left_join(outside, by = c("place_key", "type")) |> mutate(outside_share = coalesce(outside_share, 1))
source("prototypes/fees_il/passthrough_lib.R")
rates <- yaml::read_yaml("prototypes/fees_il/assumptions.yml")$census_permits
cfg$elasticity <- list(central = unname(unlist(rates[[a$response]])[permit_region(d$county)]))
res <- run_parking(cfg, d)
published <- read_csv("prototypes/parking_il/output/sensitivity.csv", show_col_types = FALSE)
cmp <- res$sens |> select(case, permits_5yr, finished_5yr) |>
  left_join(published |> transmute(case = test, published_permits = permits_5yr, published_finished = completions_5yr), by = "case") |>
  mutate(ratio_permits = permits_5yr / published_permits)
print(as.data.frame(mutate(cmp, across(where(is.numeric), \(x) round(x, 2)))))
print(res$total)
write_csv(cmp, "states/_template/validation/parking_illinois_check.csv")
