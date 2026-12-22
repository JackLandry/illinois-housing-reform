# Use the earlier activity estimates only. Planned switches come from the price model.
source("prototypes/missing_middle/statewide/projects.R")

activity_projects <- function(inputs, params = parameters_from_config(inputs$config)) {
  build_project_flows(inputs, params) |>
    filter(mechanism == "additional_project")
}

# Condition on financially attractive multi-unit choices before applying uptake.
# Site acquisition and demolition are common to all building sizes on a given lot.
size_activity <- function(planned, extra) {
  if (!nrow(extra)) return(extra)
  mix <- planned$winners |>
    filter(size > 1, sites > 0) |>
    summarise(weight=sum(sites), .by=c(market,size)) |>
    mutate(share=weight/sum(weight), .by=market) |>
    select(market,project_size=size,share)
  # A market without a viable multi-unit design cannot add projects.
  stopifnot(all(extra$market %in% planned$winners$market))
  extra |>
    summarise(count=sum(annual_projects_full_pace),
      .by=c(market, reporting_region, mechanism, site_type, demolition_share)) |>
    inner_join(mix,by="market",relationship="many-to-many") |>
    mutate(annual_projects_full_pace=count*share,source="Activity counts with financial building sizes") |>
    select(-count,-share)
}

combined_case <- function(planned, inputs, extra = activity_projects(inputs), financial = TRUE) {
  if (financial) extra <- size_activity(planned,extra)
  stopifnot(all(planned$projects$mechanism == "planned_switch"),
            all(extra$mechanism == "additional_project"),
            all(extra$site_type %in% c("residential","infill")))
  projects <- bind_rows(planned$projects, extra)
  sim <- simulate_project_flows(projects, inputs, parameters_from_config(inputs$config),
                                load_statewide_timing(inputs))
  flows <- sim$annual_flows |> mutate(channel = case_when(
    mechanism == "planned_switch" ~ "Planned switches",
    site_type == "residential" ~ "Additional redevelopment",
    site_type == "infill" ~ "Additional vacant lots"))
  totals <- function(keys) flows |> summarise(
    projects = sum(projects_permit_year), gross_permits = sum(gross_permits_added),
    displaced = sum(baseline_permits_displaced), removals = sum(incremental_removals),
    permits = sum(net_permit_change), completions = sum(new_completions_by_2031),
    forgone = sum(forgone_completions_by_2031), finished = sum(net_finished_homes_by_2031),
    .by = all_of(keys))
  list(summary = summarize_project_flows(sim,inputs), channels = totals("channel"),
       markets = totals(c("market","channel")), sizes = totals(c("project_size","channel")),
       annual = sim$annual_completions, flows = flows)
}

# Price-based trial. Keep the original Chicago response by prior use and
# recompute activity outside Chicago without the tract similarity cutoff.
profit_activity <- function(planned, inputs, metric="relative", power=1, chicago_reference=NULL) {
  stopifnot(power>0)
  p <- parameters_from_config(inputs$config)
  anchor <- inputs$frequency_estimates |>
    filter(pathway=="units_byright", use %in% c("single-family","vacant")) |>
    transmute(site_type=if_else(use=="vacant","infill","residential"),
              response=(ratio-1)*p$chicago_activity_transfer)
  w <- planned$winners |> filter(sites>0) |>
    mutate(gain=if_else(size>1,pmax(surplus,0),0),
           signal=switch(metric,relative=gain/price,dollars=gain,
                         feasible=as.numeric(gain>0),stop("Unknown metric")))
  local <- w |> summarise(score=weighted.mean(signal,sites),.by=c(market,county))
  reference <- if (is.null(chicago_reference)) local$score[local$market=="Chicago"] else chicago_reference
  stopifnot(length(reference)==1,reference>0,nrow(anchor)==2)
  rates <- inputs$places |>
    summarise(across(c(residential,infill),sum),.by=c(market,county,reporting_region)) |>
    pivot_longer(c(residential,infill),names_to="site_type",values_to="exposure") |>
    filter(exposure>0) |>
    left_join(local,by=c("market","county")) |>
    left_join(anchor,by="site_type") |>
    mutate(scale=(score/reference)^power, rate=response*scale,
           count=exposure*p$eligibility_share*rate/inputs$config$baseline$years)
  stopifnot(all(is.finite(rates$count)), all(rates$count>=0))
  mix <- w |> filter(gain>0) |>
    summarise(n=sum(sites),.by=c(market,county,size)) |>
    mutate(share=n/sum(n),.by=c(market,county))
  projects <- rates |> filter(count>0) |>
    inner_join(mix,by=c("market","county"),relationship="many-to-many") |>
    summarise(annual_projects_full_pace=sum(count*share),
              .by=c(market,reporting_region,site_type,size)) |>
    rename(project_size=size) |>
    mutate(mechanism="additional_project",source=paste("Chicago scaled by",metric,power),
           demolition_share=if_else(site_type=="residential",p$additional_project_demolition_share,0))
  stopifnot(abs(sum(projects$annual_projects_full_pace)-sum(rates$count))<1e-7)
  list(projects=projects,rates=rates)
}

# Selected statewide specification. The financial mix is already county-specific.
central_activity <- function(planned, inputs, reference=NULL) {
  a <- profit_activity(planned,inputs,metric="relative",chicago_reference=reference)
  combined_case(planned,inputs,a$projects,financial=FALSE)
}
