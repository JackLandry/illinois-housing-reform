# Run from the repository root using shipped aggregate inputs.
source("prototypes/missing_middle/statewide/profit.R")
source("prototypes/missing_middle/statewide/activity.R")
source("prototypes/missing_middle/statewide/policy.R")
d <- profit_inputs()
inputs <- d
inputs$frequency_estimates <- read_input(".", "prototypes/missing_middle/frequency_estimates.csv")
cases <- list(central=list(),premium0=list(larger_factor=1),premium26=list(larger_factor=1.26),
  eligible50=list(eligibility=.5),eligible100=list(eligibility=1),
  uptake25=list(uptake=.25),uptake75=list(uptake=.75),
  activity0=list(transfer=0),activity100=list(transfer=1),
  land75=list(land_factor=.75),land125=list(land_factor=1.25),
  prices90=list(price_factor=.9),prices110=list(price_factor=1.1),
  no_screen=list(lots="none"),city_lots=list(lots="local"),
  three_stories=list(lots="height"),three_stories_local=list(lots="height_local"),
  slow=list(ramp="slow"),fast=list(ramp="fast"),small_timing=list(timing="small_building"),
  own_anchor=list(anchor="own"),
  low_both=list(price_factor=.9,larger_factor=1.26),high_both=list(price_factor=1.1,larger_factor=1))
save_policy <- function(x,name) write_csv(x,file.path("prototypes/missing_middle/statewide/output",
                                                     paste0("policy_",name,".csv")))
# Permits by year follow both the policy rollout and rising builder uptake, so save them beside annual completions.
with_permits <- function(x) mutate(x$annual, net_permit_change = map_dbl(year, function(y)
  sum(x$flows$net_permit_change[x$flows$calendar_year == y])))
reference_gain <- activity_reference(d)
runs <- map(cases, function(args) do.call(policy_family,c(list(d,inputs,reference=reference_gain),args)))
# The combined outcomes stage also reads the central six-home summary.
write_csv(runs$central[["6"]]$summary,
          "prototypes/missing_middle/statewide/output/implied_scaled_summary.csv")
for (key in c("summary","channels","annual","sizes","markets")) {
  rows <- imap_dfr(runs,function(group,label) imap_dfr(group,function(x,cap)
    mutate(if(key=="annual") with_permits(x) else x[[key]],scenario=label,max_units=as.integer(cap),.before=1)))
  if(key=="summary") summary_rows <- rows
  save_policy(rows,key)
}
# Four and six homes: move sale price and the construction premium together. Duplexes: builder uptake,
# because the premium applies only to 3–6 homes.
headline <- summary_rows |>
  filter(scenario=="central" | (max_units==2 & scenario %in% c("uptake25","uptake75")) |
           (max_units>2 & scenario %in% c("low_both","high_both"))) |>
  mutate(endpoint=case_when(scenario=="central"~"central",
    scenario %in% c("uptake25","low_both")~"low",TRUE~"high")) |>
  arrange(max_units,net_finished_change)
save_policy(headline,"range")
print(select(headline,max_units,endpoint,net_permit_change,net_finished_change))
