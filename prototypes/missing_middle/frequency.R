# EXPLORATORY / ILLUSTRATIVE — outside the canonical rebuild; supports linked research notes.
# Purpose: Compare suburban development frequency and housing mix under alternative assumed site-activation rates.
# Inputs (observed/estimated/assumed): Observed local frequency/mix inputs; modeled rates and mix are assumptions.
# Outputs: Frequency estimates and mix CSVs.
# Pipeline position: no automatic rebuild stage; run manually to reproduce the linked exploratory analysis.
# Documentation: options.md; see prototypes/missing_middle/README.md for dependencies and order.
# Run from repository root: Rscript prototypes/missing_middle/frequency.R

# Run from root after chicago.R, permit_anchor.R and suburban.py.
suppressPackageStartupMessages({library(tidyverse);library(fixest)})
setFixest_notes(FALSE)
root <- "prototypes/missing_middle/"
read <- function(name) read_csv(paste0(root,name,".csv"),show_col_types=FALSE)
city <- read_csv("data/cache/il_middle_blocks.csv",col_types=cols_only(GEOID20="c",place_key="c",HOUSING20="d",ALAND20="d")) |>
  filter(place_key=="14000",HOUSING20>0,ALAND20>0) |> select(block=GEOID20)
lots <- readRDS("data/cache/tod_il/chicago_lots.rds") |> semi_join(city,by="block") |>
  filter(use %in% c("single-family","vacant"),
         (zone_group=="RS"&allowed==1)|(zone_group=="RT"&allowed>=2)) |>
  mutate(rt=as.integer(zone_group=="RT"))
compare <- function(d,y) {
  d <- d |> mutate(active=as.integer(.data[[y]]>0)) |>
    group_by(tract) |> filter(n_distinct(rt)==2,sum(active)>0) |> ungroup()
  fit <- fepois(active~rt+log(lot_sf)|tract,data=d,cluster=~tract)
  ci <- exp(as.numeric(confint(fit)["rt",]))
  tibble(pathway=y,tracts=n_distinct(d$tract),rs_active=sum(d$active*(1-d$rt)),
         rt_active=sum(d$active*d$rt),ratio=exp(coef(fit)[["rt"]]),lo=ci[1],hi=ci[2])
}
est <- lots |> group_by(use) |> group_modify(\(x,k) map_dfr(c("units_byright","units_all"),\(y) compare(x,y))) |> ungroup()
print(est,width=Inf)
ref <- read("chicago_checks") |> filter(sample=="city",outcome=="active")
stopifnot(abs(est$ratio[1]-ref$ratio)<1e-7)
# Preserve the 5% fixed-site scenario; independently vary the fraction
# of the Chicago frequency difference that carries over to suburban sites.
p <- read_csv(paste0(root,"illinois/places.csv"),col_types=cols(place_key="c",county="c"))
rev <- read("illinois/collar_update") |> filter(case=="reference",county!="Illinois")
other <- p |> filter(county %in% c("17031","17097","17111","17093"),place_key!="14000")
n <- function(x) summarise(x,across(c(one,residential,infill),sum))
base <- bind_rows(Chicago=n(filter(p,place_key=="14000")),
                  Suburbs=n(bind_rows(n(other),n(rev))),.id="area")
anchor <- read("anchor_summary") |> filter(region=="Illinois",scenario=="All sites")
sizes <- read("anchor_sizes")
sub <- read("suburban_results") |> filter(market=="Suburbs") |> distinct(one,chicago_gain)
stopifnot(nrow(sub)==1,sub$one==base$one[2])
r <- filter(est,pathway=="units_byright")
rh <- r$ratio[r$use=="single-family"]-1
rv <- r$ratio[r$use=="vacant"]-1
house <- sizes$extra[sizes$use=="single-family"]
vacant <- sizes$extra[sizes$use=="vacant"]
cases <- crossing(base,frequency_share=c(0,.05,.1,.25,.5,1)) |>
  mutate(fixed=if_else(area=="Suburbs",.05*sub$chicago_gain,
                       house*residential+vacant*(one-residential)),
         replacements=residential*rh*frequency_share,
         new_infill=infill*rv*frequency_share,
         demolished=replacements,
         new_units=if_else(area=="Suburbs",2*(replacements+new_infill),
                           (1+house)*replacements+(1+vacant)*new_infill),
         extra=new_units-demolished,
         fixed_permits=fixed*anchor$permits/anchor$net,
         activity_permits=extra*anchor$permits/anchor$net,
         permits=fixed_permits+activity_permits,
         finished=(fixed+extra)*anchor$finished/anchor$net)
stopifnot(all(cases$extra[cases$frequency_share==0]==0),
          all(cases$finished<=cases$permits),all(cases$extra>=0))
write_csv(est,paste0(root,"frequency_estimates.csv"))
write_csv(cases,paste0(root,"frequency_cases.csv"))
print(select(cases,area,frequency_share,fixed_permits,activity_permits,permits,finished),width=Inf)
# Empirical candidate sizes among active RT lots with 2-6 permitted homes.
# Exclude >6 rather than treating them as evidence for six-home projects.
mix <- lots |> filter(rt==1,between(units_byright,2,6)) |>
  count(units_byright) |> complete(units_byright=2:6,fill=list(n=0L)) |>
  mutate(weight=n/sum(n))
write_csv(mix,paste0(root,"frequency_mix.csv"))
print(mix)
