#!/usr/bin/env Rscript
# Primary Missing Middle scenario. Run from the repository root.
source("prototypes/missing_middle/statewide/profit.R")
path <- "prototypes/missing_middle/statewide"
out <- file.path(path, "output")
dir.create(out, recursive = TRUE, showWarnings = FALSE)
d <- profit_inputs()
base <- profit_case(d)
previous <- simple_case(d)
cases <- list(
  "Original B" = list(valuation = "flat", construction = "flat", objective = "legacy"),
  "B with product prices only" = list(construction = "flat", objective = "legacy"),
  "B with fitted costs only" = list(valuation = "flat", objective = "legacy"),
  "Both changes, old profit test" = list(objective = "legacy"),
  "Dollar profit even if loss is smaller" = list(margin_floor = -Inf),
  "Break even on whole project" = list(margin_floor = 0),
  "Dollar profit" = list(),
  "Return on capital" = list(objective = "roi"),
  "Recent statewide ACS only" = list(valuation = "recent"),
  "All ages pooled statewide" = list(valuation = "all_ages"),
  "Chicago lot distribution" = list(city_lots = TRUE),
  "No local labor adjustment" = list(construction = "city_cost"),
  "Alternative prices down 10%" = list(price_factor = .9),
  "Alternative prices up 10%" = list(price_factor = 1.1),
  "Construction costs down 10%" = list(cost_factor = .9),
  "Construction costs up 10%" = list(cost_factor = 1.1),
  "Cap costs at planned house budget" = list(budget_check = TRUE),
  "Half estimated land cost" = list(land_factor = .5),
  "Eligibility 50%" = list(eligibility = .5),
  "Eligibility 100%" = list(eligibility = 1),
  "Uptake 25%" = list(uptake = .25),
  "Uptake 75%" = list(uptake = .75),
  "Half subdivision response" = list(subdivision = .5),
  "No subdivision response" = list(subdivision = 0))
cases_out <- imap_dfr(cases, function(args, name) {
  x <- if (!length(args)) base else do.call(profit_case, c(list(d), args))
  x$summary |> mutate(scenario = name, .before = 1)
})
stopifnot(abs(cases_out$net_finished_change[1] - 11605.615) < .01)
flows <- base$simulation$annual_flows
totals <- function(key, x = flows) {
  x |> summarise(switched = sum(projects_permit_year),
                 permits = sum(net_permit_change),
                 finished = sum(net_finished_homes_by_2031), .by = all_of(key))
}
markets <- totals("market") |>
  left_join(totals("market", previous$simulation$annual_flows) |>
              select(market, previous = finished), by = "market") |>
  mutate(change = finished - previous)
sizes <- totals("project_size") |> arrange(project_size)
write_table <- function(x, name) write_csv(x, file.path(out, paste0("profit_",name,".csv")))
write_table(cases_out,"scenarios")
write_table(sizes,"sizes")
write_table(markets,"markets")
write_table(flows,"flows")
write_table(base$simulation$annual_completions,"annual")
write_table(base$winners |> select(market, county, area, point, price, cap, sites, size,
                                 ratio, sales, hard, land, site_land, capital, profit, roi, surplus, house_capital, house_profit, switches),
            "choices")
write_table(base$choices,"ratios")
files <- c(file.path(path, c("assumptions.yml","county_names.csv","acs_price_ratio.csv",
            "home_price_points.csv","lot_fit.csv","profit_values.csv","profit_local_cost.csv",
            "profit_chicago_prices.csv","profit_chicago_fit.csv")),
           file.path("prototypes/missing_middle",c("illinois/places.csv","illinois/collar_update.csv",
            "anchor_sizes.csv","frequency_mix.csv","local_validation.csv","profitability/revised/cost_curve.csv")),
           "prototypes/tod_il/assumptions.yml","prototypes/fee_proforma/assumptions.yml",
           "prototypes/completion_timing/output/completion_rates.csv")
write_table(tibble(file = files, md5 = unname(tools::md5sum(files))),"inputs")
num <- function(x) format(round(x), big.mark = ",", trim = TRUE)
pct <- function(x) paste0(round(100*x,1), "%")
s <- base$summary
p <- d$config$scenario
report <- c(
  "# Illinois Missing Middle | Profit-maximizing projects, 2027–31", "",
  sprintf("The working scenario adds **%s net permits** and **%s net finished homes** (%s above current-law net completions). Chicago contributes %s finished homes. These are conditional estimates.", num(s$net_permit_change),num(s$net_finished_change),pct(s$net_finished_change_pct/100),num(s$chicago)), "",
  sprintf("On each planned site, compare one through six homes. Keep the one-house plan unless a larger option fits, earns the required margin and makes more money. Assume %s eligibility and %s uptake of profitable switches in every market. The model holds the number of sites fixed.",pct(p$eligibility_share),pct(p$suburban_uptake)), "",
  sprintf("About %s planned houses switch. By 2031, %s homes in these projects finish, displacing %s baseline completions. Removals cancel on unchanged sites. Figures are rounded independently.",num(s$switched),num(s$new_completions),num(s$forgone_completions)), "",
  "## Comparison with earlier models", "",
  sprintf("The [one-alternative model](simple.md) gave %s finished homes. The first version of Option B tested every size with a common smaller-home price and constant cost per extra square foot. The first four rows below retain its ranking by surplus after the normal profit allowance. The dollar-profit case instead requires an adequate margin on the entire alternative and maximizes actual modeled profit. The return case changes only the ranking criterion.",num(previous$summary$net_finished_change)), "",
  "| Scenario | Net permits | Chicago finished | Illinois finished | Six-home share of switches |",
  "|---|---:|---:|---:|---:|",
  with(cases_out, sprintf("| %s | %s | %s | %s | %s |",scenario,num(net_permit_change),num(chicago),num(net_finished_change),pct(six_share))), "",
  "## Where the change comes from", "",
  "| Market | Prior finished | Profit model finished | Difference |", "|---|---:|---:|---:|",
  with(markets,sprintf("| %s | %s | %s | %s |",market,num(previous),num(finished),num(change))), "",
  "| Project size | Switched projects | Net permits | Net finished |", "|---|---:|---:|---:|",
  with(sizes,sprintf("| %s | %s | %s | %s |",project_size,num(switched),num(permits),num(finished))), "",
  "## Limits", "",
  sprintf("At the transferred costs, %s of eligible planned opportunities have a modeled loss on the original house. This conflicts with treating every baseline plan as viable. The working case requires the alternative to earn %s of revenue. The smaller-loss case deliberately drops that requirement to diagnose the effect.",pct(weighted.mean(base$winners$house_profit < 0,base$winners$sites)),pct(d$fees$for_sale$profit_share_of_price)), "",
  sprintf("The largest size that fits still wins for %s of switches. The common lot screen comes from three suburban counties. A Chicago-specific alternative uses sites with one by-right home and may understate stacked construction.",pct(1-s$below_cap)), "",
  "The price model uses ACS owner reports of all vintages with construction-year controls. The newer multifamily sample is concentrated in Chicago. Permit costs are declared costs without consistent unit area. Treating them as construction alone may duplicate fees or overhead. The sensitivities are scenarios, not confidence limits.", "",
  "[Method and source limitations](../README.md) · [Scenario data](profit_scenarios.csv) · [Earlier detailed model](detailed.md)")
report <- c("[Current central model and results](../implied.md) · Earlier comparison below", "", report)
writeLines(report,file.path(out,"summary.md"))
message(report[3])

source(file.path(path, "run_implied.R"))
source(file.path(path, "run_policy.R"))
