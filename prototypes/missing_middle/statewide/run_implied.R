# Offline price-based experiment. Keep the earlier Option B results available.
source("prototypes/missing_middle/statewide/profit.R")
d <- profit_inputs()
trial <- function(land = 1, larger = 1.05, relative = 1, method = "implied") {
  profit_case(d, larger_factor = larger, construction = method, objective = "legacy",
              land_factor = land, cost_factor = relative)
}
base <- trial()
variants <- list(
  "3-6 units +5%" = base,
  "Alternative cost per sqft -10%" = trial(relative = .9),
  "Alternative cost per sqft +10%" = trial(relative = 1.1),
  "Alternative cost per sqft -20%" = trial(relative = .8),
  "Land share -25%" = trial(land = .75),
  "Land share +25%" = trial(land = 1.25),
  "Same cost per square foot" = trial(larger = 1),
  "3-6 units +10%" = trial(larger = 1.10),
  "3-6 units +26%" = trial(larger = 1.26),
  "3-6 units +25%" = trial(larger = 1.25),
  "Relative Chicago permit curve" = trial(larger = 1, method = "implied_curve"))
out <- "prototypes/missing_middle/statewide/output"
save_result <- function(x, name) write_csv(x,file.path(out,paste0("implied_",name,".csv")))
scenarios <- imap_dfr(variants, function(x,label) {
  w <- x$winners
  x$summary |> mutate(scenario = label, outside = net_finished_change - chicago,
    excluded_share = weighted.mean(w$budget <= 0,w$sites), .before = 1)
})
save_result(scenarios,"scenarios")
flows <- base$simulation$annual_flows
totals <- function(key) flows |> summarise(projects = sum(projects_permit_year),
  permits = sum(net_permit_change), finished = sum(net_finished_homes_by_2031), .by = all_of(key))
markets <- base$winners |> summarise(eligible = sum(sites), excluded = sum(sites[budget<=0]),
  avg_price = weighted.mean(price,sites), avg_budget = weighted.mean(budget,sites),
  .by = market) |> left_join(totals("market"),by="market") |>
  mutate(across(c(projects,permits,finished), ~replace_na(.x,0)))
save_result(base$simulation$annual_completions,"annual")
save_result(markets,"markets")
save_result(totals("project_size"),"sizes")
save_result(base$winners |> select(market, county, area, point, price, cap, sites, house_sf, budget,
  site_land, size, ratio, sales, hard, surplus, switches),"choices")
print(select(scenarios,scenario,net_finished_change,chicago,outside,excluded_share),width=Inf)
print(markets,width=Inf)

source("prototypes/missing_middle/statewide/activity.R")
inputs <- load_statewide_inputs(".")
extra <- activity_projects(inputs)
combined <- combined_case(base, inputs, extra)
for (key in names(combined)) save_result(combined[[key]], paste0("combined_",key))
activity_test <- function(transfer, cutoff = 50, mix = "switching mix") {
  p <- parameters_from_config(inputs$config)
  p$chicago_activity_transfer <- p$suburban_activity_transfer <- transfer
  p$similarity_percentile <- cutoff
  p$new_project_size <- mix
  combined_case(base, inputs, activity_projects(inputs,p), financial = mix != "two homes")$summary
}
checks <- bind_rows("Planned only" = base$summary |> select(all_of(names(combined$summary))),
  "Previous size mix" = combined_case(base, inputs, extra, financial=FALSE)$summary,
  "Half association" = combined$summary,
  "Full association" = activity_test(1),
  "Broader suburban coverage" = activity_test(.5,90),
  "Additional projects all duplexes" = activity_test(.5,mix="two homes"), .id="scenario")
save_result(checks,"combined_scenarios")
print(combined$channels,width=Inf)

# Normalize both responses by their respective five-year baseline opportunities.
rates <- inputs$places |>
  summarise(planned_sites=sum(one), existing_sites=sum(residential+infill),.by=market) |>
  inner_join(combined$flows |> filter(mechanism=="additional_project") |>
    summarise(new_sites=sum(projects_permit_year),.by=market),by="market") |>
  inner_join(combined$flows |> filter(mechanism=="planned_switch") |>
    summarise(switches=sum(projects_permit_year),additional_units=sum(net_permit_change),
              .by=market),by="market") |>
  mutate(activation=new_sites/existing_sites, density_gain=additional_units/planned_sites,
         switch_rate=switches/planned_sites)
save_result(rates,"market_rates")
print(with(rates,c(pearson=cor(activation,density_gain),
                   spearman=cor(activation,density_gain,method="spearman"))))

source("prototypes/missing_middle/statewide/policy.R")
reference_gain <- activity_reference(d)
scaled <- profit_activity(base,inputs,chicago_reference=reference_gain)
scaled_case <- combined_case(base,inputs,scaled$projects,financial=FALSE)
for (key in names(scaled_case)) save_result(scaled_case[[key]],paste0("scaled_",key))
save_result(scaled$rates,"scaled_rates")
sensitivity <- function(...) {
  a <- profit_activity(base,inputs,...)
  combined_case(base,inputs,a$projects,financial=FALSE)$summary
}
comparison <- bind_rows("Geographic similarity"=combined$summary,
  "Relative surplus"=scaled_case$summary,
  "Square root of relative surplus ratio"=sensitivity(power=.5),
  "Dollar surplus"=sensitivity(metric="dollars"),
  "Share with profitable alternative"=sensitivity(metric="feasible"),.id="scenario")
save_result(comparison,"scaled_scenarios")
by_market <- function(x) x$markets |> filter(channel!="Planned switches") |>
  summarise(sites=sum(projects),net=sum(finished),.by=market)
delta <- full_join(by_market(combined),by_market(scaled_case),by="market",suffix=c("_old","_new")) |>
  mutate(across(where(is.numeric),~replace_na(.x,0)), change=net_new-net_old)
save_result(delta,"scaled_change")
print(delta)

# Recompute both site counts and project sizes for each proposed app range endpoint.
central <- scaled_case

endpoints <- bind_rows(
  "26% premium"=central_activity(variants[["3-6 units +26%"]],inputs,reference_gain)$summary,
  "5% premium"=central$summary,
  "0% premium"=central_activity(variants[["Same cost per square foot"]],inputs,reference_gain)$summary,
  .id="construction")
save_result(endpoints,"central_range")
print(select(endpoints,construction,net_permit_change,net_finished_change))
