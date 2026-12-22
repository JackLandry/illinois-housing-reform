# Diagnostic only. From the repository root run
# Rscript prototypes/missing_middle/statewide/compare_choices.R
source("prototypes/missing_middle/statewide/simple.R")
dir <- "prototypes/missing_middle/statewide"
d <- simple_inputs()
reference <- simple_case(d)
# Recreate Chicago price points, which the primary workflow excludes.
raw <- "data/raw/new_construction_values_il"
source("prototypes/new_construction_values_il/values.R")
city <- map_dfr(paste0("sales", 2021:2025, ".csv"), local_data) |>
  sales_data() |> filter(new, usable, type == "B", region == "Chicago")
stopifnot(nrow(city) == 2106)
prices <- bind_rows(d$prices, tibble(county = "Chicago", point = 1:20,
                    price = as.numeric(quantile(city$value, (1:20 - .5)/20))))
p <- d$config$scenario
# Each lot fits up to a maximum size. This preserves the original fit rates
# and lets a single lot be evaluated at all sizes without being counted twice.
lots <- d$fit |> transmute(cap = size, mass = fit_share - lead(fit_share, default = 0))
stopifnot(all(lots$mass >= 0), sum(lots$mass) <= 1)
mix <- d$local_validation |>
  transmute(reporting_region = region, two = two/buildings, three = three/buildings,
            four = four/buildings) |>
  pivot_longer(-reporting_region) |>
  transmute(reporting_region, size = match(name, c("two","three","four")) + 1L,
            weight = value * (1 - p$five_six_project_share)) |>
  bind_rows(crossing(reporting_region = d$local_validation$region,
                     d$frequency_mix |> filter(units_byright > 4) |>
                       transmute(size = units_byright, weight)))
grid <- d$sites |>
  inner_join(prices, by = c("price_area" = "county"), relationship = "many-to-many") |>
  inner_join(mix, by = "reporting_region", relationship = "many-to-many") |>
  cross_join(lots) |>
  mutate(margin = .782 * price * (size * d$ratio$combined - 1) -
           50000 * (size - 1) - p$construction_cost_per_incremental_sqft * (1500 * size - 2000),
         exposure = one * p$eligibility_share * mass / 20 * p$suburban_uptake) |>
  filter(size <= cap, margin > 0) |>
  group_by(market, price_area, point, cap) |>
  mutate(regional = weight, smallest = as.numeric(size == min(size)),
         even = 1/n(), best = as.numeric(row_number(desc(margin)) == 1),
         conditional = weight / sum(weight)) |>
  ungroup()
choices <- grid |>
  pivot_longer(c(regional, smallest, even, best, conditional), names_to = "rule") |>
  summarise(switches = sum(value * exposure), .by = c(rule, market, reporting_region, size))
simulate <- function(x) {
  projects <- x |> transmute(market, reporting_region, project_size = size,
          annual_projects_full_pace = switches/5, mechanism = "planned_switch",
          site_type = "planned", demolition_share = 0, source = "diagnostic")
  simulate_project_flows(projects, d, parameters_from_config(d$config),
                         load_statewide_timing(d))$annual_flows
}
flows <- map_dfr(unique(choices$rule), function(key) {
  simulate(filter(choices, rule == key)) |> mutate(rule = key)
}) |> bind_rows(mutate(reference$simulation$annual_flows, rule = "current"))
out <- flows |> mutate(chicago = market == "Chicago") |>
  summarise(switched = sum(projects_permit_year), permits = sum(net_permit_change),
            finished = sum(net_finished_homes_by_2031),
            six_share = sum(projects_permit_year[project_size == 6])/switched,
            .by = c(rule, chicago))
stopifnot(abs(diff(filter(out, !chicago, rule %in% c("current","regional"))$finished)) < 1e-6)
write_csv(out, file.path(dir,"output/choice_comparison.csv"))
print(out)

# Isolate the larger city denominator and the change in choice rule.
city_sites <- filter(d$sites, market == "Chicago")
same_sites <- (city_sites$residential + city_sites$infill) / city_sites$one
comparison <- out |> group_by(rule) |>
  summarise(city = finished[chicago], elsewhere = finished[!chicago],
            statewide = sum(finished), switched_elsewhere = switched[!chicago]) |>
  mutate(hold_city = elsewhere + city[rule == "current"],
         hold_city_and_switch_count = city[rule == "current"] +
           elsewhere * switched_elsewhere[rule == "current"] / switched_elsewhere)
print(as.data.frame(comparison))
cat("Regional rule on same city base:", same_sites * comparison$city[comparison$rule == "regional"], "\n")
