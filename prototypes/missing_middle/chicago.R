# EXPLORATORY / ILLUSTRATIVE — outside the canonical rebuild; supports linked research notes.
# Purpose: Run the Chicago site-level comparison and produce statewide replacement scenarios.
# Inputs (observed/estimated/assumed): Observed TOD tract/site and permit inputs; place classification, replacement assumptions and transfer rates are modeled choices.
# Outputs: Chicago comparison/scenario tables in this directory.
# Pipeline position: no automatic rebuild stage; run manually to reproduce the linked exploratory analysis.
# Documentation: chicago.md; see prototypes/missing_middle/README.md for dependencies and order.
# Run from repository root: Rscript prototypes/missing_middle/chicago.R

# Run from repository root after the TOD lot build and Portland longitudinal analysis.
suppressPackageStartupMessages({library(tidyverse); library(fixest)})
source("prototypes/tod_il/lot_lib.R")
source("prototypes/tod_il/block_places.R")
setFixest_notes(FALSE)
out <- "prototypes/missing_middle/"
screen <- read_csv("prototypes/tod_il/output/il_tract_tod_screen.csv",
  col_types=cols(geoid="c"), show_col_types=FALSE) |>
  select(tract=geoid, value=median_value_acs, sf_detached, area_group)
dbf <- unzip("data/raw/tiger/tl_2020_17_tabblock20.zip",
             files="tl_2020_17_tabblock20.dbf", exdir=tempdir())
blocks <- foreign::read.dbf(dbf, as.is=TRUE) |>
  transmute(block=GEOID20, land=as.numeric(ALAND20), homes=as.numeric(HOUSING20)) |>
  filter(homes>0, land>0) |> left_join(block_places(), by="block") |>
  mutate(city=place_key=="14000", tract=substr(block,1,11), density=4046.86*homes/land)
stopifnot(!anyNA(blocks$city), !anyDuplicated(blocks$block))
lots <- readRDS("data/cache/tod_il/chicago_lots.rds") |>
  filter(use=="single-family", (zone_group=="RS" & allowed==1) |
           (zone_group=="RT" & allowed>=2)) |>
  inner_join(filter(blocks,city) |> select(block,density), by="block") |>
  left_join(screen,by="tract") |>
  mutate(rt=as.integer(zone_group=="RT"), active=as.integer(units_byright>0),
         units=pmin(units_byright,6), net=units-active)
stopifnot(!anyDuplicated(lots$pin10), all(between(lots$net,0,5)))
# Same-tract Poisson comparisons per original detached lot, controlling for lot area.
compare <- function(d, sample, outcome) {
  d$y <- d[[outcome]]
  both <- d |> group_by(tract) |> filter(n_distinct(rt)==2, sum(y)>0) |> ungroup()
  tab <- tibble(sample,outcome, lots=nrow(d), rt_lots=sum(d$rt),
                rt_active=sum(d$active*d$rt), overlap_tracts=n_distinct(both$tract),
                overlap_rt_active=sum(both$active*both$rt))
  if (!any(both$y[both$rt==1]>0) || !any(both$y[both$rt==0]>0))
    return(mutate(tab,ratio=NA_real_,lo=NA_real_,hi=NA_real_))
  m <- fepois(y~rt+log(lot_sf)|tract, data=both, cluster=~tract)
  ci <- exp(as.numeric(confint(m)["rt",]))
  mutate(tab,ratio=exp(coef(m)[["rt"]]),lo=ci[1],hi=ci[2])
}
samples <- list(city=lots, near=filter(lots,near_transit), outside=filter(lots,!near_transit),
  rail_close=filter(lots,rail_m<=1609),rail_far=filter(lots,rail_m>1609),
  lower_value=filter(lots,value<=median(value,na.rm=TRUE)),
  higher_value=filter(lots,value>median(value,na.rm=TRUE)),
  lower_density=filter(lots,density<=median(density)),
  higher_density=filter(lots,density>median(density)))
checks <- imap_dfr(samples, \(d,n) map_dfr(c("units","active"), \(y) compare(d,n,y)))
print(checks,width=Inf)
write_csv(checks,paste0(out,"chicago_checks.csv"))

# Project replacement activity per detached house. Allocate ACS stock by block
# housing shares before excluding Chicago, including tracts split at the boundary.
rs <- filter(lots,rt==0)
fit <- fepois(active~log(value)+log(density), data=filter(rs,value>0))
bound <- function(x, ref) {
  q <- quantile(ref,c(.05,.95),na.rm=TRUE)
  pmin(q[2],pmax(q[1],x))
}
rest <- blocks |> mutate(weight=homes/sum(homes),.by=tract) |>
  filter(!city) |> left_join(screen, by="tract") |>
  mutate(stock=weight*sf_detached, sf_home=.75*land*SF_PER_M2/homes,
         eligible=sf_home>=2500,
         similar=coalesce(value>median(lots$value,na.rm=TRUE) & density>median(lots$density),FALSE),
         value=bound(coalesce(value,median(screen$value,na.rm=TRUE)),rs$value),
         density=bound(density,rs$density))
print(summarise(rest,missing=sum(is.na(stock)),stock=sum(stock,na.rm=TRUE)))
rest <- filter(rest,stock>0,eligible)
rest$sites <- rest$stock*predict(fit,newdata=rest,type="response")
stopifnot(all(is.finite(rest$sites)),all(rest$sites<=rest$stock))
base <- bind_rows(tibble(area_group="Chicago",similar=TRUE,stock=nrow(rs),sites=sum(rs$active)),
  summarise(rest,stock=sum(stock),sites=sum(sites),.by=c(area_group,similar)))
print(base)
# Independent before/after comparison on Portland demolition-linked sites.
p <- read_csv("data/raw/portland_rip/site_year.csv",show_col_types=FALSE) |>
  filter(use=="SFR",replacement,between(year,2019,2025),between(units,1,6)) |>
  mutate(after=year>=2021) |> summarise(size=mean(units),.by=after)
before <- p$size[!p$after]; after <- p$size[p$after]
stopifnot(length(before)==1,length(after)==1)
activity <- checks$ratio[2]
size <- sum(rs$units)/sum(rs$active)
new_size <- min(6,size*checks$ratio[1]/activity)
print(c(size=size,new_size=new_size,portland_delta=after-before))
scenarios <- tribble(
  ~model,~pace,~gain,
  "Chicago", activity, new_size-size,
  "Chicago fixed activity",1,new_size-size,
  "Portland fixed activity",1,after-before)
source("prototypes/completion_timing/timing_lib.R")
small <- filter(build_times(),type=="small")
w <- unlist(yaml::read_yaml("prototypes/tod_il/assumptions.yml")$extrapolation$ramp_cases$upzonings)
ramp <- ramp_shares(w,small$months,small$ever_completed)
result <- crossing(base,scenarios,eligible_share=c(.25,.5,1),scope=c("all","higher value and density","city only")) |>
  mutate(n=sites*if_else(area_group=="Chicago",1,eligible_share*
            (scope=="all" | (scope=="higher value and density" & similar))),
         gross=n*(pace*(size+gain)-size),loss=n*(pace-1),net=gross-loss) |>
  summarise(across(c(n,gross,loss,net),sum),.by=c(model,scope,eligible_share)) |>
  mutate(finished=net*small$ever_completed*(60-small$months)/60,
         ramp_net=net*ramp[["permit_share"]], ramp_finished=net*ramp[["finished_share"]])
stopifnot(all(result$ramp_finished < result$finished),all(result$net>=0),all(result$net<=5*(result$n+result$loss)),
          all(abs(result$gross-result$net-result$loss)<1e-7))
print(filter(result,eligible_share==.5),width=Inf)
write_csv(result,paste0(out,"chicago_scenarios.csv"))
