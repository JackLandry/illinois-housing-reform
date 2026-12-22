if ("--app" %in% commandArgs(TRUE)) stop("Use statewide_scenarios.R --app for the pooled ADU model")
# Purpose: Fit the historical multilevel Poisson benchmark model and report Illinois five-year permits, completions and sensitivities.
# Inputs: Observed/screened city panels and ACS traits; assumed donor-market transfer, first/second-year ramp and legal-place deductions are explicit in this script and the report.
# Outputs: output/challenge_multilevel.md (historical comparison only).
# Optional comparison only. Run challenge_multilevel.R --with-thurston first.
# Supports: prototypes/adu_uptake_benchmarks/README.md.
# Run: Rscript prototypes/adu_uptake_benchmarks/fit_challenge.R from repository root.
# Run after challenge_multilevel.R. Build the historical report.
suppressPackageStartupMessages({library(mgcv);library(tidyverse)})

# Named checks and units: these constants document the challenge horizon and
# fixed validation checks; changing them is a model change, not formatting.
CHALLENGE_YEARS <- 1:5
RATE_PER_10K_HOMES <- 10000
MODEL_REFERENCE_YEAR <- 2024
CLIP_PERCENTILES <- c(0.01, 0.99)
EXPECTED_COMPLETION_SHARE <- 0.947014
EXPECTED_LEGAL_PLACE_HOMES <- 451795

# 1. Load the observed training panel and validate fixed source counts.
base <- "prototypes/adu_uptake_benchmarks"
out <- file.path(base,"output")
cache <- "data/cache/adu_benchmarks"
panel <- readRDS(file.path(cache,"validation.rds"))
input <- readRDS(file.path(cache,"challenge_panel.rds"))
train <- input$train
if (!"Thurston" %in% train$city) stop("Run challenge_multilevel.R --with-thurston first")
features <- c("log_value","owner_share","share_sf_detached","share_ba_plus","median_yr_built","share_no_vehicle")
cohorts <- jsonlite::fromJSON("prototypes/adu_uptake_il/completion_cohorts.json")
weights <- colMeans(do.call(rbind,cohorts$finals_by_lag)/cohorts$permits)
stopifnot(abs(sum(weights)-EXPECTED_COMPLETION_SHARE)<1e-6,sum(distinct(input$local,place,.keep_all=TRUE)$sf_homes_elig)==EXPECTED_LEGAL_PLACE_HOMES)
# 2. Fit a Poisson count model with log eligible homes as exposure offset.
# A random city intercept partially pools city rates; excluding it gives the pooled check.
fit_scenario <- function(label,mixed=TRUE,omit="",trend=FALSE,sample_data=train,as_city="") {
  d <- sample_data |> filter(city!=omit) |>
    mutate(market=factor(city),first=as.numeric(phase==1),second=as.numeric(phase==2),
           y=events, time=calendar-MODEL_REFERENCE_YEAR)
  terms <- c("offset(log(sf_homes_elig))","first","second",features,
             if(trend) "time",if(mixed) "s(market,bs='re')")
  f <- reformulate(terms,"y")
  model <- if(mixed) gam(f,data=d,family=poisson(),method="REML") else glm(f,data=d,family=poisson())
  stopifnot(model$converged,all(is.finite(coef(model))))
  # New-market median (random effect zero). Same geography scoring for places and tracts.
  predict_mature <- function(x) {
    z <- as_tibble(x) |> mutate(first=0,second=0,time=0,market=factor(levels(d$market)[1],levels=levels(d$market)))
    for(v in features){
      bounds <- quantile(d[[v]],CLIP_PERCENTILES)
      z[[v]] <- pmax(bounds[1],pmin(bounds[2],z[[v]]))
    }
    pred <- if(mixed) predict(model,z,type="response",exclude="s(market)") else predict(model,z,type="response")
    stopifnot(all(is.finite(pred)),all(pred>0))
    # as_city applies that city's estimated random effect in place of the median market's zero.
    effect <- if(as_city=="") 0 else coef(model)[[paste0("s(market).",match(as_city,levels(d$market)))]]
    as.numeric(pred)*exp(effect)
  }
  path <- c(exp(coef(model)[c("first","second")]),1,1,1)
  gross <- sum(predict_mature(panel$Illinois))
  loc <- input$local
  deduction <- sum(loc$share*pmin(predict_mature(loc),loc$baseline*loc$sf_homes_elig))
  net <- gross-deduction
  permits <- net*path
  finished <- map_dbl(CHALLENGE_YEARS,\(i) sum(rev(permits[1:i])*weights[1:i]))
  # Same four complete anniversary years as Chicago's observed 8,9,5,5.
  chi <- panel$Chicago |> as_tibble() |> filter(year==2022)
  stopifnot(sum(chi$sf_homes_elig)==15109)
  pilot <- sum(predict_mature(chi))*sum(path[1:4])
  ratio <- NA_real_
  if(omit!=""){
    test <- sample_data |> filter(city==omit)
    ratio <- sum(predict_mature(test)*path[test$phase])/sum(test$events)
  }
  list(summary=tibble(label,rate=gross*RATE_PER_10K_HOMES/sum(panel$Illinois$sf_homes_elig),
       Y1=unname(path[1]),Y2=unname(path[2]),gross,deduction,net,permits=sum(permits),
       finished=sum(finished),pilot,ratio),
       annual=tibble(year=CHALLENGE_YEARS,share=unname(path),permits=unname(permits),finished),
       sigma=if(mixed) 1/sqrt(model$sp) else 0, coef=coef(model)[features],
       means=function(x) map_dbl(set_names(features),\(v) {
         b <- quantile(d[[v]],CLIP_PERCENTILES); weighted.mean(pmax(b[1],pmin(b[2],x[[v]])),x$sf_homes_elig) }))
}
stopifnot(setequal(unique(train$calendar[train$city=="Bend"]),2020:2024),
          setequal(unique(train$calendar[train$city=="Portland"]),2020:2025),
          all(train$phase[train$city %in% c("Bend","Portland")]==3))
main <- fit_scenario("Multilevel")
pooled <- fit_scenario("Pooled",FALSE)
window_fit <- function(start) {
  sample_data <- bind_rows(filter(train,city!="Portland"),filter(input$extended,calendar>=start))
  fit_scenario(paste("Portland from",start),sample_data=sample_data)$summary
}
comparisons <- bind_rows(main$summary,pooled$summary,
                         map_dfr(c(2018,2019,2021,2022),window_fit),
                         fit_scenario("Bend from 2021",sample_data=filter(train,city!="Bend"|calendar>=2021))$summary,
                         fit_scenario("Linear calendar trend",trend=TRUE)$summary)
folds <- map_dfr(sort(unique(train$city)),\(x) bind_rows(
  fit_scenario(x,omit=x)$summary |> mutate(model="Mixed"),
  fit_scenario(x,FALSE,omit=x)$summary |> mutate(model="Pooled")))
score <- folds |> summarise(error=exp(mean(abs(log(ratio)))),.by=model)
print(comparisons,width=Inf)
print(main$annual)
print(folds,width=Inf)
print(score)
print(main$sigma)

# 3. Compare alternative city/window specifications; these are sensitivity checks, not confidence limits.
stopifnot(all(folds$ratio>0), nrow(folds)==14, sum(main$annual$finished)<sum(main$annual$permits),
          abs(main$summary$permits-sum(main$annual$permits))<1e-6)
# 4. Build the readable report and optional app serialization from the same fitted objects.
# Example (illustrative mechanics only): 100 net permits in year 1 with a 50% ramp yields 50 permits;
# each completion-lag share then moves part of that cohort into its observed completion year.
md <- function(x) {
  row <- function(z) paste0("| ",paste(z,collapse=" | ")," |")
  x <- x |> mutate(across(where(is.double),~format(round(.x,3),trim=TRUE,scientific=FALSE)))
  c(row(names(x)),row(rep("---",ncol(x))),apply(as.data.frame(x),1,row),"")
}
audit <- train |> summarise(before=sum(all_events),after=sum(events),.by=c(city,period)) |>
  arrange(city,period) |> summarise(existing=sum(after),paired_excluded=sum(before-after),
    counts=paste(after,collapse=", "),.by=city)
report <- c("# Illinois Housing Challenge ADU estimate","",
  sprintf("With one policy and no separate regulatory adjustment, the multilevel fit projects **%.0f additional permits and %.0f completions** in five years. This replaces the five-city fit and is what the app shows. All other fits below are sensitivity checks. The [former Illinois projections](../../adu_uptake_il/output/summary.md) are deprecated.",main$summary$permits,main$summary$finished),"",
  "## Which examples fit the challenge?","",
  "The [handbook](../../../project%20rules/Participant%20Handbook.md) allows one ADU on parcels with existing single-family buildings. Detached and semi-detached options must allow at least 600 square feet and require no extra parking. The size provision defines what must be allowed. Counting all projects smaller than 600 square feet as ineligible would misread that provision.","",
  "I use a regulatory multiplier of **1.0** as a neutral modeling choice. The benchmarks contain both narrower and broader permissions, and the net direction is unclear. This does not establish that local rules have zero effect. The tests below change which examples enter the simulation, without assigning invented premiums or discounts to their individual provisions.","",
  "- Raleigh supplies timing and levels. Its [ADU guidance](https://raleighnc.gov/permits/services/building-accessory-dwelling-unit-adu/adu-faqs) and [size standards](https://udo.raleighnc.gov/sec-362-accessory-dwelling) make it a useful comparison. Permissions can vary by location. Current guidance cannot establish identical coverage throughout the sample.",
  "- Durham supplies timing and levels. It [expanded existing rights](https://www.durhamnc.gov/DocumentCenter/View/53660/Expanding-Housing-Choices-Final-Report-PDF). Some projects could already proceed. That can overstate early activity due to reform. [Parking rules changed](https://www.durhamnc.gov/DocumentCenter/View/55200/TC2400001-Omnibus-19-PDF) during the period.",
  "- Minneapolis supplies a Midwestern level check. [Attached and detached occupancy provisions](https://lims.minneapolismn.gov/Download/FileV2/23290/Owner-Occupancy-Accessory-Dwelling-Units-Ordinance.pdf) and [parking reform](https://www.minneapolismn.gov/media/-www-content-assets/documents/2021-Zoning-Board-of-Adjustment-Annual-Report.pdf) make it relevant. Stricter internal conversion rules and low volumes complicate comparison.",
  "- Portland supplies a level check. [Its rules](https://www.portland.gov/ppd/zoning-land-use/zoning-code-overview/adu-zoning) allow a second ADU in some cases and link size limits to the primary house. Both differences matter. Seattle stays outside estimation because of multiple units and substantial paired construction.","",
  "- Chicago's North and Northwest pilot areas supply the one Illinois level: 28 permits at existing single-family sites, 2022-25. Those areas had no owner-occupancy rule or block cap. The other pilot areas had tighter rules and stay out. The row that omits Chicago below is the local check: it predicts Chicago without using its permits.",
  "- Thurston County, WA (2021-25) supplies a mixed urban-suburban-rural countywide check (Olympia, Lacey, Tumwater, Yelm, Tenino and unincorporated areas; 124 first-per-parcel existing-home permits across 61 tracts and 89,144 SF homes). Ordinance 15952 (adopted Dec 15, 2020) legalized rural ADUs with no parking mandate and no family-only restriction; the county's HB 1337 update (Ordinance 16575) passed Dec 16, 2025, after the estimation window.","",
  "## Permit screening","",
  "Raleigh and Durham use full years after July 22, 2020 and October 1, 2019 respectively. Established comparison years are 2022–25 for Minneapolis, 2020–25 for Portland and 2020–24 for Bend. The model reads the [cleaned benchmark classifications](non_ca_adu_summary.md) and checks both categories against the updated tract exposures and permit counts. The first observed ADU per city and site is retained across the full available history. New-house pairs are tracked separately and excluded from every fit. Internal conversions and possible legalizations remain. A permit does not guarantee a physical addition.","",
  "For the months before the calendar panels start, the model uses Raleigh’s 2020 permits and Durham’s expanded history beginning in 2007. The pre-December Raleigh search found an ambiguous basement in-law suite (BLDR-042980-2020), excluded for lack of evidence of an independent dwelling. Durham permit 19104303 describes only deck and porch work and is excluded. Counts below follow the estimation periods in chronological order.","",
  md(audit),
  sprintf("The seven-place fit uses %d existing-home permits. Bend, Chicago, Portland and Thurston inform the annual rate. Only Raleigh and Durham identify early adoption.",sum(train$events)),"",
  "## Choosing the Oregon years","",
  "The [ordinance history](../ordinance_timelines.md) places Bend’s one-ADU, no-extra-parking period in 2020–24. Earlier records lack consistent descriptions. The state change took effect in January 2020, local updates followed in October, and Bend allowed two ADUs in July 2025. The 2021 start sensitivity drops the transition year.","",
  "Portland changed its development-charge waiver on August 1, 2018. The new short-term rental covenant depended on intake date. In the classified sample, record creation is a proxy for intake. Many permits issued in 2019 still predate the change by that measure. By 2020 few do, and the statewide parking restriction also applies. Start in 2020 to include more of the one-ADU period before Portland expanded permissions in August 2021. Later projects still face the one-per-site and single-family screens.","",
  "Classified counts precede the historical site check. Prior rules counts records created before the waiver change, without verifying waiver receipt. Retained counts exclude sites with an earlier observed ADU, using records back to 1995. All Portland start-year comparisons include Bend and use identical site screening.","",
  md(input$intake),
  "## Model and timing","",
  "The Poisson model includes log eligible homes as an offset, six ACS tract characteristics, a Gaussian random city intercept and indicators for the first and second years. Raleigh and Durham identify timing. Year three onward is the reference period by assumption. The main fit omits calendar effects. The trend check adds a common linear log-rate trend using the year containing the period midpoint and evaluates it at 2024. Calendar shocks and reform timing are hard to separate with two rollouts.","",
  sprintf("The estimated city log-rate SD is %.3f, a factor of %.2f per SD. Illinois uses the median market effect, zero on the log scale. Tract and place characteristics are clipped to donor 1st and 99th percentiles. The same model scores both. No California coefficients or timing enter.",main$sigma,exp(main$sigma)),"",
  "Gross and net are annual permits at the later pace. Rate is gross per 10,000 single-family homes. The existing-law deduction uses the prior 12-place list, Chicago's split unrestricted and restricted expansion tiers, and suburban baselines (Evanston/Oak Park local counts; restricted baseline elsewhere) capped at predicted production. Both first-year and second-year shares apply to the net increment. Completions use the existing [four-city closeout data](../../adu_uptake_il/completion_cohorts.json). Pilot is predicted Chicago permits over four years against 28 observed in 2022-25. Chicago is now in the fit, so this is no longer an outside check; see the leave-one-out table.","",
  md(comparisons |> select(-ratio)),
  "### Multilevel annual path","",md(main$annual),
  "## Leave one city out","",
  "Each row omits the named city entirely, refits the model and projects Illinois again. Ratio divides the omitted city’s predicted total by its actual count. Error is the geometric mean absolute error factor across the six places. Removing a city changes its market, measurement and regulatory mix together. These are sensitivity tests, with no probability assigned to the endpoints.","",
  md(folds |> select(label,model,rate,Y1,Y2,permits,finished,ratio)),md(score),
  "Rebuild from the repository root with `Rscript prototypes/adu_uptake_benchmarks/model_non_ca_adus.R`, `Rscript prototypes/adu_uptake_benchmarks/challenge_multilevel.R` and then `Rscript prototypes/adu_uptake_benchmarks/fit_challenge.R`. The first script uses local permit snapshots, the existing benchmark cache and the project Python environment for ACS places.")
# Sensitivity only: the share of permitted ADUs that add a home. The estimate counts all of them (100%);
# the lower values are assumed, not estimated from Illinois data.
adds_home <- tibble(share=c(1,.8,.65,.55,.5)) |>
  transmute(`Share that adds a home`=paste0(100*share,"%"),
            `New homes permitted, years 1-5`=round(share*sum(main$annual$permits[1:5])),
            `New homes finished by year five`=round(share*sum(main$annual$finished[1:5])))
report <- c(report,"","## Share of ADUs that add a home","",
  "Some permitted ADUs become offices, guest rooms or short-term rentals, or make an existing unit legal. The estimate counts every permit (100%) because there is no Illinois evidence on this share. The lower rows are assumptions to test, informed by [owner surveys elsewhere](../../../docs/MODEL_AND_ASSUMPTIONS.md#share-of-adus-that-add-a-home).","",
  md(adds_home))
# If Illinois behaved like one city: the central model with that city's random effect. The observed rate is
# the city's own permits per 10,000 eligible single-family homes a year, from year three of its rules on.
cities <- train |> filter(phase==3) |>
  summarise(observed=RATE_PER_10K_HOMES*sum(events)/sum(sf_homes_elig), count=sum(events), years=n_distinct(period), .by=city) |>
  mutate(fit=map(city,\(x) fit_scenario(x,as_city=x)$summary)) |> unnest(fit) |> arrange(rate)
stopifnot(nrow(cities)==7, !anyNA(cities$rate))
# What the neighborhood adjustment does: home-weighted averages, and the factor by which the two largest
# traits change each city's rate when its average is moved to Illinois's (the model clips Illinois to donor ranges).
average <- function(x,v) weighted.mean(x[[v]],x$sf_homes_elig,na.rm=TRUE)
traits <- map_dfr(c(sort(unique(train$city)),"Illinois"),\(name) {
  x <- if(name=="Illinois") as_tibble(panel$Illinois) else filter(train,city==name)
  factors <- exp(main$coef*(main$means(as_tibble(panel$Illinois))-main$means(x)))
  tibble(place=name, value=exp(average(x,"log_value")), owners=average(x,"owner_share"),
         value_factor=unname(factors["log_value"]), owner_factor=unname(factors["owner_share"]))
})
report <- c(report,"## What the neighborhood adjustment does","",
  "Home-weighted tract averages (value is a geometric mean). The factors show how much each trait alone multiplies that city's rate when its average is moved to Illinois's, holding the model's other terms fixed. A factor below one lowers the rate. Illinois values are first clipped to the range seen in the six places. These are associations in the six places' data, not proven causes.","",
  md(traits |> transmute(Place=place, `Home value ($)`=round(value), `Owner share`=owners,
                         `Home value factor`=value_factor, `Ownership factor`=owner_factor)))
report <- c(report,"","## If Illinois behaved like one city","",
  "Each row keeps the central model and applies one city's estimated random effect to Illinois, in place of the median market's zero. The effect is what is left of a city's permit rate after the six tract characteristics, and it is partly pooled toward the other cities. The observed rate is the city's own existing-home ADU permits per 10,000 eligible single-family homes a year, from year three of its rules on (all years for Bend, Chicago, Portland, Minneapolis and Thurston). These rows are candidate landmarks for the app's scale. They are not probabilities.","",
  md(cities |> transmute(City=city, `Observed permits`=count, Years=years, `Observed rate`=observed,
                         `Rate in Illinois`=rate, `Illinois permits, 5 years`=permits, `Finished`=finished)))
writeLines(report,file.path(out,"challenge_multilevel.md"))
