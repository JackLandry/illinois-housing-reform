# Keep the Chicago activity benchmark fixed at the zero-fee 2,000 sf
# reference used for the size comparison. Project choices use local sizes.
activity_reference <- function(d) {
  d$areas$house_sf <- 2000
  chicago_gain(profit_case(d, construction="implied", objective="legacy"))
}

# Shared economic inputs for all legal limits. Never truncate a winning project after selection.
chicago_gain <- function(full) {
  with(filter(full$winners,chicago),weighted.mean(if_else(size>1,pmax(surplus,0)/price,0),sites))
}

policy_family <- function(d, inputs, limits=c(2L,4L,6L), eligibility=d$config$scenario$eligibility_share, uptake=d$config$scenario$suburban_uptake,
                          transfer=d$config$scenario$chicago_activity_transfer, ramp="upzonings", lots="standard", timing="standard_multi",
                          anchor="six", reference=NULL, ...) {
  stopifnot(anchor %in% c("six","own"), transfer>=0, transfer<=1,
            lots %in% c("standard","none","local","height","height_local"))
  if (is.null(reference)) reference <- activity_reference(d)
  inputs$config$scenario$eligibility_share <- eligibility
  inputs$config$scenario$chicago_activity_transfer <- transfer
  inputs$config$scenario$timing_case <- timing
  ramps <- read_input(".", "prototypes/tod_il/assumptions.yml")$extrapolation$ramp_cases
  inputs$config$response$schedule <- ramps[[ramp]]
  stopifnot(length(inputs$config$response$schedule)==5)
  if (lots=="none") d$fit$fit_share <- 1
  if (lots %in% c("height","height_local")) {
    h <- read_input(".", "prototypes/missing_middle/statewide/height_fit.csv")
    stopifnot(all(h$size==d$fit$size))
    d$fit$fit_share <- h$suburban
    d$local_fit$fit_share <- h$chicago
  }
  choose <- function(limit) profit_case(d,construction="implied",objective="legacy",
    eligibility=eligibility,uptake=uptake,max_units=limit,city_lots=lots %in% c("local","height_local"),...)
  full <- choose(6L)
  # Calibrate once, independently of the tested cap, costs, or lot distribution.


  map(set_names(limits),function(limit) {
    plan <- if(limit==6) full else choose(limit)
    if(eligibility==0 || limit==1 || transfer==0) {
      extra <- plan$projects[0,]
    } else {
      extra <- profit_activity(plan,inputs,chicago_reference=if(anchor=="six") reference else NULL)$projects
    }
    result <- combined_case(plan,inputs,extra,financial=FALSE)
    stopifnot(all(result$flows$project_size<=limit),
      abs(sum(result$annual$net_stock_change)-result$summary$net_finished_change)<1e-6,
      abs(sum(result$markets$permits)-result$summary$net_permit_change)<1e-6,
      abs(sum(result$sizes$finished)-result$summary$net_finished_change)<1e-6)
    result
  })
}
