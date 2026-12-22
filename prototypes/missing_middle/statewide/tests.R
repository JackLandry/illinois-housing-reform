#!/usr/bin/env Rscript

suppressPackageStartupMessages(library(tidyverse))
source("prototypes/missing_middle/statewide/inputs.R")
source("prototypes/missing_middle/statewide/projects.R")
source("prototypes/missing_middle/statewide/timing.R")

inputs <- load_statewide_inputs(".")
timing <- load_statewide_timing(inputs)
params <- parameters_from_config(inputs$config)
reference <- run_project_case(inputs, params, timing)

near <- function(actual, expected, tolerance = 1e-8) {
  stopifnot(length(actual) == length(expected))
  stopifnot(all(abs(actual - expected) <= tolerance))
}

# Four six-home accounting cases: the baseline's planned home is displaced only
# for a switch; new replacement sites lose one existing home; vacant sites do not.
planned_house <- project_permit_accounting(1, 6, "planned_switch", "residential", 1)
planned_vacant <- project_permit_accounting(1, 6, "planned_switch", "infill", 1)
new_replacement <- project_permit_accounting(1, 6, "additional_project", "residential", 1)
new_vacant <- project_permit_accounting(1, 6, "additional_project", "infill", 1)
near(planned_house$gross_permit_change, 5)
near(planned_house$incremental_removals, 0)
near(planned_house$net_permit_change, 5)
near(planned_vacant$net_permit_change, 5)
near(new_replacement$gross_permit_change, 6)
near(new_replacement$incremental_removals, 1)
near(new_replacement$net_permit_change, 5)
near(new_vacant$net_permit_change, 6)

# Worked completion example: 100 planned triplexes and 10 new triplex
# replacements produce 330 gross additions, 100 displaced permits, 10 removals,
# 220 net permits and 141 net finished homes at the illustrative rates.
planned_example <- project_permit_accounting(100, 3, "planned_switch", "residential", 1)
new_example <- project_permit_accounting(10, 3, "additional_project", "residential", 1)
planned_finished <- project_completion_accounting(300, 0.70, 100, 0.80, 0)
new_finished <- project_completion_accounting(30, 0.70, removals = 10)
near(
  planned_example$gross_permits_added + new_example$gross_permits_added,
  330
)
near(
  planned_example$baseline_permits_displaced +
    new_example$baseline_permits_displaced,
  100
)
near(
  planned_example$net_permit_change + new_example$net_permit_change,
  220
)
near(
  planned_finished$net_finished_homes + new_finished$net_finished_homes,
  141
)

# The opportunity table has explicit place keys, correct state scaling, and all
# modeled projects respect the two-to-six-home benchmark.
near(sum(inputs$places$one_unscaled), 51404)
near(sum(inputs$places$one), 51403)
stopifnot(all(reference$projects$project_size %in% 2:6))
stopifnot(all(reference$projects$annual_projects_full_pace >= 0))
planned_counts <- reference$projects |>
  filter(.data$mechanism == "planned_switch") |>
  summarise(
    projects = sum(.data$annual_projects_full_pace),
    eligible = sum(.data$annual_eligible_opportunities),
    .by = c(market, site_type)
  )
stopifnot(all(planned_counts$projects <= planned_counts$eligible + 1e-8))
stopifnot(all(reference$simulation$annual_flows$permit_year %in% 1:5))
stopifnot(all(reference$simulation$annual_flows$calendar_year %in% 2027:2031))

# Annual permit and completion cohorts reconcile to the statewide totals.
near(
  sum(reference$simulation$annual_flows$net_permit_change),
  reference$summary$net_permit_change
)
near(
  sum(reference$simulation$annual_completions$net_stock_change),
  reference$summary$net_finished_change
)
stopifnot(all(reference$simulation$annual_completions$year %in% 2027:2031))
stopifnot(all(reference$simulation$completion_by_year$permit_year %in% 1:5))
stopifnot(all(reference$simulation$completion_by_year$completion_year %in% 1:5))

# The alternate removal timing places demolitions in the completion cohort but
# preserves the same statewide permit and stock accounting identities.
completion_year_params <- params
completion_year_params$demolition_timing <- "completion_year"
completion_year_result <- run_project_case(inputs, completion_year_params, timing)
near(
  sum(completion_year_result$simulation$annual_flows$net_permit_change),
  completion_year_result$summary$net_permit_change
)
near(
  sum(completion_year_result$simulation$annual_completions$net_stock_change),
  completion_year_result$summary$net_finished_change
)
stopifnot(any(completion_year_result$simulation$annual_completions$demolitions > 0))

# Zero eligibility and a fully switched-off response produce exactly the
# current-law baseline. Setting suburban uptake to zero does not remove the
# independently modeled additional-project channel.
zero_eligibility <- params
zero_eligibility$eligibility_share <- 0
zero_result <- run_project_case(inputs, zero_eligibility, timing)$summary
near(zero_result$net_permit_change, 0)
near(zero_result$net_finished_change, 0)
stopifnot(zero_result$net_permit_change == 0)
near(zero_result$scenario_net_finished, inputs$config$baseline$net_finished)

responses_off <- params
responses_off$chicago_size_transfer <- 0
responses_off$chicago_activity_transfer <- 0
responses_off$suburban_activity_transfer <- 0
responses_off$suburban_uptake <- 0
responses_off$rest_method <- "no_response"
off_result <- run_project_case(inputs, responses_off, timing)$summary
near(off_result$net_permit_change, 0)
near(off_result$net_finished_change, 0)

no_uptake <- params
no_uptake$suburban_uptake <- 0
no_uptake_projects <- build_project_flows(inputs, no_uptake)
reference_activity <- reference$projects |>
  filter(.data$mechanism == "additional_project") |>
  arrange(.data$market, .data$site_type, .data$project_size)
no_uptake_activity <- no_uptake_projects |>
  filter(.data$mechanism == "additional_project") |>
  arrange(.data$market, .data$site_type, .data$project_size)
near(
  reference_activity$annual_projects_full_pace,
  no_uptake_activity$annual_projects_full_pace
)

# The legacy calculation preserves the previously reported seven-suburb range.
legacy <- legacy_reproduction_check(inputs, params)
near(legacy$planned_net_permits[legacy$coverage_case == "matched"], 3308,
     tolerance = 0.51)
near(legacy$planned_net_permits[legacy$coverage_case == "available"], 7679,
     tolerance = 0.51)
near(legacy$planned_finished[legacy$coverage_case == "matched"], 1594,
     tolerance = 0.51)
near(legacy$planned_finished[legacy$coverage_case == "available"], 3700,
     tolerance = 0.51)

# Greenfield response changes only planned subdivision switches.
no_subdivision <- params
no_subdivision$subdivision_response <- 0
no_sub <- run_project_case(inputs, no_subdivision, timing)
retained <- reference$simulation$annual_flows |> filter(site_type != "greenfield")
near(no_sub$summary$net_finished_change, sum(retained$net_finished_homes_by_2031))
near(no_sub$summary$net_permit_change, sum(retained$net_permit_change))

# The alternative size applies to Chicago as well as the suburban counties.
two <- params
two$new_project_size <- "two homes"
only_two <- build_project_flows(inputs, two) |> filter(mechanism == "additional_project")
stopifnot("Chicago" %in% only_two$market, all(only_two$project_size == 2))
near(sum(only_two$annual_projects_full_pace), sum(reference_activity$annual_projects_full_pace))
for (m in setdiff(unique(reference_activity$market), "Chicago")) {
  by_size <- reference$projects |> filter(market == m) |>
    summarise(n = sum(annual_projects_full_pace), .by = c(mechanism, project_size)) |>
    pivot_wider(names_from = mechanism, values_from = n)
  near(by_size$planned_switch / sum(by_size$planned_switch),
       by_size$additional_project / sum(by_size$additional_project))
}
wider <- params
wider$similarity_percentile <- 95
stopifnot(run_project_case(inputs, wider, timing)$summary$net_finished_change >
            reference$summary$net_finished_change)

# County weights conserve the opportunity pool. Equivalent donor costs preserve
# the revenue hurdle including fixed fees. A cheaper market cannot raise rates.
detail <- attr(reference$projects, "county_rates")
near(sum(distinct(detail, county, one)$one), 17255 * 51403 / 51404)
near((detail$equivalent_cost + detail$fee_per_sqft) * detail$ratio,
     params$construction_cost_per_incremental_sqft + detail$fee_per_sqft)
stopifnot(all(detail$feasible >= 0 & detail$feasible <= 1),
          all(detail$low >= detail$mid - 1e-8 & detail$mid >= detail$high - 1e-8))
flat <- params
flat$rest_method <- "flat_one_percent"
flat_rows <- build_project_flows(inputs, flat) |>
  filter(market %in% c("Madison and St. Clair", "Rest of Illinois"))
near(sum(flat_rows$annual_projects_full_pace),
     17255 * 51403 / 51404 / 5 * params$eligibility_share * 0.01)
old <- flat
old$eligibility_share <- 0.5
old$new_project_size <- "regional mix"
old_result <- run_project_case(inputs, old, timing)$summary
near(old_result$net_permit_change, 4035.98771, 0.001)
near(old_result$net_finished_change, 1542.26049, 0.001)

message("Statewide Missing Middle checks passed.")

# Primary model. Check the ACS adjustment once, the permit ledger and the
# distinction between a smaller number of planned sites and new development.
source("prototypes/missing_middle/statewide/simple.R")
local({
  d <- simple_inputs()
  fit <- simple_case(d)
  near(d$ratio$combined, d$ratio$size_only * d$ratio$same_rooms)
  near(sum(fit$detail$opportunities),
       (51403 - sum(with(filter(d$sites, market == "Chicago"), one - residential - infill))) *
         d$config$scenario$eligibility_share)
  near(fit$summary$incremental_removals, 0)
  near(fit$summary$net_finished_change, sum(fit$simulation$annual_completions$net_stock_change))
  near(fit$summary$net_permit_change,
       sum(with(fit$detail, switches * (size - 1))) * mean(unlist(d$config$response$schedule)))
  near(simple_case(d, eligibility = 0)$summary$net_finished_change, 0)
  city <- fit$simulation$annual_flows |> filter(market == "Chicago")
  near(simple_case(d, uptake = 0)$summary$net_finished_change, sum(city$net_finished_homes_by_2031))
  low <- simple_case(d, ratio = .9 * d$ratio$combined)
  high <- simple_case(d, ratio = 1.1 * d$ratio$combined)
  stopifnot(low$summary$net_finished_change < fit$summary$net_finished_change,
            high$summary$net_finished_change > fit$summary$net_finished_change,
            simple_case(d, subdivisions = 0)$summary$net_finished_change < fit$summary$net_finished_change,
            simple_case(d, lot_screen = FALSE)$summary$net_finished_change > fit$summary$net_finished_change)
})
message("Simplified ACS model checks passed.")

# Option B. Reproduce the original experiment and check choices at eligible
# sites independently of the size frequencies in either comparison model.
source("prototypes/missing_middle/statewide/profit.R")
local({
  d <- profit_inputs()
  b <- profit_case(d)
  initial <- profit_case(d, valuation = "flat", construction = "flat", objective = "legacy")
  near(initial$summary$net_finished_change, 11605.617, .01)
  near(initial$summary$below_cap, 0)
  annual_switch_share <- b$simulation$annual_flows |>
    summarise(
      share = weighted.mean(.data$builder_switch_share, .data$projects_permit_year),
      .by = "calendar_year"
    )
  near(annual_switch_share$share, c(.50, .60, .70, .80, .90))
  for (starting_share in c(.25, .75)) {
    varied <- profit_case(d, uptake = starting_share)
    annual_share <- varied$simulation$annual_flows |>
      summarise(
        share = weighted.mean(.data$builder_switch_share, .data$projects_permit_year),
        .by = "calendar_year"
      )
    expected_share <- pmin(1, starting_share *
      unlist(d$config$response$builder_switch_multipliers))
    near(annual_share$share, expected_share)
  }
  picked <- filter(b$winners, size > 1)
  stopifnot(all(picked$profit > picked$house_profit), all(picked$surplus >= 0),
            all(picked$size <= picked$cap), all(picked$size <= 6),
            !anyDuplicated(select(b$winners, market, county, point, cap)),
            any(picked$chicago), any(!picked$chicago), any(picked$size < picked$cap))
  near(sum(b$winners$sites), 51403 * d$config$scenario$eligibility_share)
  near(b$summary$net_finished_change, sum(b$simulation$annual_completions$net_stock_change))
  near(
    b$summary$net_permit_change,
    sum(picked$sites * (picked$size - 1) / d$config$baseline$years) *
      sum(unlist(d$config$response$schedule) *
            pmin(1, d$config$scenario$suburban_uptake *
                   unlist(d$config$response$builder_switch_multipliers)))
  )
  near(profit_case(d, uptake = 0)$summary$net_finished_change, 0)
  near(profit_case(d, eligibility = 0)$summary$net_permit_change, 0)
  roi <- profit_case(d, objective = "roi")
  roi_picked <- filter(roi$winners, size > 1)
  stopifnot(all(roi_picked$roi > roi_picked$house_profit / roi_picked$house_capital),
            all(roi_picked$surplus >= 0))
  # The two objectives must win on their respective measures over the same sites.
  paired <- inner_join(b$winners, roi$winners, by = c("market","county","point","cap"),
                       relationship = "one-to-one")
  stopifnot(nrow(paired) == nrow(b$winners), all(paired$profit.x >= paired$profit.y - 1e-7),
            all(paired$roi.y >= paired$roi.x - 1e-9))
  d$frequency_mix$weight <- NA_real_
  d$local_validation <- NULL
  near(profit_case(d)$summary$net_finished_change, b$summary$net_finished_change)
})
message("Profit-maximizing model checks passed.")

local({
  d <- profit_inputs()
  x <- profit_case(d, construction = "implied", objective = "legacy")
  w <- x$winners
  valid <- filter(w, budget > 0)
  alt <- filter(w, size > 1)
  near(valid$house_profit, .11 * valid$price)
  near(alt$hard, alt$size * 1500 / alt$house_sf * alt$budget * if_else(alt$size >= 3, 1.05, 1))
  near(alt$surplus, .782 * (alt$sales - alt$price) -
       (alt$hard - alt$budget))
  stopifnot(all(alt$surplus > 0), all(alt$budget > 0), all(alt$size <= alt$cap))
  near(x$summary$net_finished_change, sum(x$simulation$annual_completions$net_stock_change))
  near(x$summary$net_finished_change, 3815.546, .01)
  near(profit_case(d, construction = "implied", objective = "legacy", larger_factor = 1)$summary$net_finished_change, 4618.830, .01)
  near(w$budget, .782 * w$price - w$site_land)
  near(w$house_sf, case_when(w$market=="Chicago" ~ 2506.5,
                            w$market=="Suburban Cook" ~ 3286, TRUE ~ 2158))
  d$cost$curve[] <- NA_real_
  near(profit_case(d, construction = "implied", objective = "legacy")$summary$net_finished_change,
       x$summary$net_finished_change)
})
message("Price-based construction checks passed.")

source("prototypes/missing_middle/statewide/activity.R")
local({
  planned <- profit_case(profit_inputs(), construction="implied", objective="legacy")
  extra <- activity_projects(inputs)
  x <- combined_case(planned,inputs,extra)
  a <- filter(x$flows, mechanism=="additional_project")
  old <- filter(reference$simulation$annual_flows, mechanism=="additional_project")
  for (site in c("residential","infill")) {
    current <- filter(a,site_type==site)
    earlier <- filter(old,site_type==site,market %in% planned$winners$market[planned$winners$size>1 & planned$winners$sites>0])
    counts <- function(z) z |> summarise(n=sum(projects_permit_year),.by=market) |> arrange(market)
    stopifnot(identical(counts(current)$market,counts(earlier)$market))
    near(counts(current)$n, counts(earlier)$n)
    near(sum(current$incremental_removals),if(site=="residential") sum(current$projects_permit_year) else 0)
  }
  stopifnot(all(a$baseline_permits_displaced==0),all(a$forgone_completions_by_2031==0))
  near(x$summary$net_finished_change, sum(x$annual$net_stock_change))
  near(combined_case(planned,inputs,extra,financial=FALSE)$summary$net_finished_change,4038.202,.01)
  near(x$summary$net_finished_change,4214.271,.01)
  shares <- x$flows |> summarise(n=sum(projects_permit_year),.by=c(market,site_type,project_size)) |>
    mutate(share=n/sum(n),.by=c(market,site_type)) |>
    pivot_wider(id_cols=c(market,project_size),names_from=site_type,values_from=share,values_fill=0) |>
    filter(market %in% a$market)
  near(shares$residential,shares$planned)
  near(shares$infill,shares$planned)
  near(x$summary$net_permit_change, sum(x$channels$permits))
  near(combined_case(planned,inputs,extra[0,])$summary$net_finished_change,planned$summary$net_finished_change)
})
message("Combined activity checks passed.")

local({
  planned <- profit_case(profit_inputs(), construction="implied", objective="legacy")
  scaled <- profit_activity(planned,inputs)
  x <- central_activity(planned,inputs)
  prior <- combined_case(planned,inputs)
  city <- function(z) z$markets |> filter(market=="Chicago") |> arrange(channel)
  near(city(x)$projects,city(prior)$projects)
  near(city(x)$finished,city(prior)$finished)
  near(x$channels$finished[x$channels$channel=="Planned switches"],planned$summary$net_finished_change)
  near(x$summary$net_finished_change,sum(x$annual$net_stock_change))
  near(x$summary$net_finished_change,4595.773,.01)
  near(x$summary$incremental_removals,x$channels$projects[x$channels$channel=="Additional redevelopment"])
  stopifnot(all(scaled$rates$rate[scaled$rates$score==0]==0))
  no_gain <- planned
  no_gain$winners <- mutate(planned$winners,surplus=if_else(chicago,surplus,0))
  stopifnot(all(profit_activity(no_gain,inputs)$projects$market=="Chicago"))
})
message("Chicago profitability scaling checks passed.")

source("prototypes/missing_middle/statewide/policy.R")
local({
  d <- profit_inputs()
  results <- policy_family(d,inputs,limits=c(1,2,4,6))
  near(map_dbl(results,~.x$summary$net_finished_change),c(0,643.607,3503.737,5483.327),.01)
  uniform <- d
  uniform$areas$house_sf <- 2000
  near(policy_family(uniform,inputs,limits=6)[[1]]$summary$net_finished_change,1043.011,.01)
  near(policy_family(d,inputs,limits=2,larger_factor=1.1)[[1]]$summary$net_finished_change,
       results[["2"]]$summary$net_finished_change)
  near(policy_family(d,inputs,limits=6,eligibility=0)[[1]]$summary$net_finished_change,0)
  for(x in results) {
    near(x$summary$net_finished_change,sum(x$channels$finished))
    near(x$summary$net_permit_change,sum(x$flows$gross_permits_added-
          x$flows$baseline_permits_displaced-x$flows$incremental_removals))
  }
})
message("Policy cap and zero-reform checks passed.")
