#!/usr/bin/env Rscript
# Earlier one-alternative comparison. The older, more detailed model runs separately via detailed.R.
source("prototypes/missing_middle/statewide/simple.R")
path <- "prototypes/missing_middle/statewide"
out <- file.path(path, "output")
dir.create(out, recursive = TRUE, showWarnings = FALSE)
d <- simple_inputs()
base <- simple_case(d)
s <- base$summary
a <- d$ratio
p <- d$config$scenario
flows <- base$simulation$annual_flows
totals <- function(key) {
  flows |> summarise(switched = sum(projects_permit_year),
                     permits = sum(net_permit_change),
                     finished = sum(net_finished_homes_by_2031), .by = all_of(key))
}
markets <- totals("market")
sizes <- totals("project_size")
cases <- list(
  "Working case" = list(),
  "Eligibility 50%" = list(eligibility = .5),
  "Eligibility 100%" = list(eligibility = 1),
  "Uptake 25%" = list(uptake = .25),
  "Uptake 75%" = list(uptake = .75),
  "Attached values 10% lower" = list(ratio = a$combined * .9),
  "Attached values 10% higher" = list(ratio = a$combined * 1.1),
  "Size difference alone" = list(ratio = a$size_only),
  "Cost $79 per extra sq ft" = list(cost = 79),
  "Cost $154 per extra sq ft" = list(cost = 154),
  "Half subdivision response" = list(subdivisions = .5),
  "No subdivision response" = list(subdivisions = 0),
  "No lot screen" = list(lot_screen = FALSE),
  "No five or six outside Chicago" = list(large_share = 0)
)
results <- imap_dfr(cases, function(args, label) {
  value <- if (!length(args)) base else do.call(simple_case, c(list(d = d), args))
  value$summary |> mutate(scenario = label, .before = 1)
})
write_table <- function(x, name) write_csv(x, file.path(out, paste0("simple_", name, ".csv")))
files <- c(file.path(path, c("assumptions.yml", "county_names.csv", "acs_price_ratio.csv",
          "home_price_points.csv", "lot_fit.csv")),
          file.path("prototypes/missing_middle", c("illinois/places.csv","illinois/collar_update.csv",
          "frequency_mix.csv","local_validation.csv","anchor_sizes.csv")),
          "prototypes/tod_il/assumptions.yml","prototypes/completion_timing/output/completion_rates.csv")
write_table(tibble(file = files, md5 = unname(tools::md5sum(files))), "inputs")
write_table(results, "scenarios")
write_table(base$detail, "switches")
write_table(markets, "markets")
write_table(sizes, "sizes")
write_table(base$simulation$annual_completions, "annual")
write_table(flows, "flows")
num <- function(x) format(round(x), big.mark = ",", trim = TRUE)
pct <- function(x) paste0(round(100 * x, 1), "%")
table_lines <- function(label, permits, finished) {
  c("| Case | Additional net permits | Net finished homes |", "|---|---:|---:|",
    sprintf("| %s | %s | %s |", label, num(permits), num(finished)))
}
report <- c(
  "# Illinois Missing Middle • 2027–2031", "",
  sprintf("The simplified scenario adds **%s net finished homes** by 2031 (%s above baseline) and **%s net permits**. It asks how often a builder already planning a house would build two to six homes on that site instead.",
          num(s$net_finished_change), pct(s$net_finished_change_pct/100), num(s$net_permit_change)), "",
  "## Three steps", "",
  sprintf("1. Start with %s planned one-unit homes. Assume %s are eligible. Chicago uses the observed difference in project size on comparable active sites. Elsewhere the model considers one alternative per site using local building patterns.",
          num(d$config$baseline$one_unit_permits), pct(p$eligibility_share)),
  sprintf("2. Outside Chicago, test whether the alternative fits and earns enough at local prices. Assume builders pursue %s of options that clear both tests. The reference cost is $%s per extra square foot plus $50,000 per extra home.",
          pct(p$suburban_uptake), p$construction_cost_per_incremental_sqft),
  sprintf("3. Phase in switches and apply the shared construction schedule. About %s planned houses switch to projects containing %s homes. By 2031, %s of those homes finish. Subtract %s houses that would have finished anyway. Demolitions on the same planned sites cancel.",
          num(s$baseline_permits_displaced), num(s$gross_permits_added), num(s$new_completions), num(s$forgone_completions)), "",
  "## How much would each smaller home be worth?", "",
  sprintf("The 2022–24 American Community Survey sample includes %s attached and %s detached owner-occupied homes built since 2010 outside Chicago. Holding room count, area, construction year and survey year constant, attached homes have %s lower owner-reported values. Comparing six rooms with eight gives another factor of %s. Together they imply a smaller attached home worth %s of the larger detached home.",
          num(a$attached), num(a$detached), pct(1-a$same_rooms), pct(a$size_only), pct(a$combined)), "",
  sprintf("For a $500,000 house, that implies $%s per smaller home. This estimate includes both size and attachment. The ACS attached category includes townhouses and paired homes. Applying it to each unit in larger buildings is an assumption.", num(500000*a$combined)), "",
  "## Where the gains occur", "", table_lines(markets$market, markets$permits, markets$finished), "",
  "## What changes the estimate", "", table_lines(results$scenario, results$net_permit_change, results$net_finished_change), "",
  "These are conditional scenarios. Eligibility and builder uptake are assumptions. The price and lot tests are proxies and are assumed independent. The simple model excludes entirely new development sites and holds the number of sites fixed. Projects on planned subdivision lots are included. See the [method and limitations](../README.md) and the [earlier detailed comparison](detailed.md).",
  "", "The local ACS and transfer files were processed using selected fields. Underlying deeds, building plans and public source documentation were not independently reviewed in full."
)
writeLines(report, file.path(out, "simple.md"))
message(report[3])
