# EXPLORATORY / ILLUSTRATIVE — outside the canonical rebuild; supports linked research notes.
# Purpose: Anchor the illustrative Illinois scenario to observed one-unit permits and housing removals.
# Inputs (observed/estimated/assumed): Observed permit/removal inputs and place-level baseline tables; treatment shares, vacancy and other scenario quantities are assumptions.
# Outputs: Permit-anchor scenario tables and output CSVs.
# Pipeline position: no automatic rebuild stage; run manually to reproduce the linked exploratory analysis.
# Documentation: permit_anchor.md; see prototypes/missing_middle/README.md for dependencies and order.
# Run from repository root: Rscript prototypes/missing_middle/permit_anchor.R

# Run from repository root after statewide_tod.R and illinois/estimates.py.
suppressPackageStartupMessages({library(tidyverse); library(fixest)})
source("prototypes/completion_timing/timing_lib.R")
setFixest_notes(FALSE)
root <- "prototypes/missing_middle/"
read <- function(path) read_csv(path,show_col_types=FALSE,progress=FALSE,
  col_types=cols(.default=col_guess()),guess_max=1000000)
by_place <- function(path) read_csv(path,show_col_types=FALSE,
  col_types=cols(place_key="c",county="c"))
p <- by_place(paste0(root,"illinois/places.csv"))
bps <- by_place("prototypes/parking_il/output/permits_by_place.csv") |> filter(one>0)
stopifnot(!anyDuplicated(p$place_key),sum(p$one)==51404,nrow(p)==nrow(bps),
          !nrow(anti_join(p,bps,by=c("place_key","one","county"))),
          all(abs(with(p,one-residential-infill-greenfield-other))<.001))
# Remove rounding drift in the site allocations.
p <- p |> mutate(other=one-residential-infill-greenfield)
ex <- yaml::read_yaml("prototypes/tod_il/assumptions.yml")$extrapolation
bt <- filter(build_times(),type=="multi")
timing <- ramp_shares(unlist(ex$ramp_cases[[ex$ramp_case]]),bt$months,bt$ever_completed)
# Per-location mix of density bands, weighted by address growth as in estimates.py.
# This allocates permits, never scales up the permit total using acreage.
acs <- read_csv("prototypes/parking_il/output/tract_homes_by_size.csv",col_types=cols(geoid="c"),
                show_col_types=FALSE) |>
  transmute(tract=geoid,w=coalesce(since2020_one/(since2020_one+since2020_small+since2020_large),
                                 all_one/(all_one+all_small+all_large),.5))
mix <- read_csv("data/cache/il_middle_blocks.csv",show_col_types=FALSE,
                col_types=cols(GEOID20="c",place_key="c")) |>
  filter(ALAND20>0,gain>0) |> mutate(tract=substr(GEOID20,1,11)) |>
  left_join(acs,by="tract") |>
  mutate(weight=pmin(gain,40)*coalesce(w,.5),
         sf=.75*ALAND20*10.7639/if_else(HOUSING20>0,HOUSING20,gain),
         large_share=pmin(1,pmax(0,(sf-2500)/2500))) |>
  summarise(large_share=weighted.mean(large_share,weight),.by=place_key)
d <- read(paste0(root,"statewide_detail.csv")) |> filter(model=="six")
# The denominator is one-unit permits. Do not impute any additional baseline
# multifamily permits, or include the BPS small and large columns.
rate <- d |> distinct(band,ratio) |> arrange(band)
stopifnot(identical(rate$band,c("2,500","5,000+")))
demo <- read("prototypes/tod_il/output/chicago_demolition_cases.csv") |>
  filter(model=="block",case==ex$demolition_case,target==ex$moderate_target)
rate <- left_join(rate,demo,by=c("band"="current")) |>
  mutate(gross=ratio-1,net=ratio*(1-share_new)-(1-share_now))
res_demo <- read("prototypes/tod_il/output/chicago_demolition_cases.csv") |>
  filter(model=="block",case=="homes_only",target==ex$moderate_target)
rate <- rate |> left_join(select(res_demo,current,res_now=share_now,res_new=share_new),
                         by=c("band"="current")) |>
  mutate(res_net=ratio*(1-res_new)-(1-res_now))
chicago <- filter(d,area=="Chicago",scope!="empty")
p <- p |> left_join(mix,by="place_key") |>
  mutate(fallback=is.na(large_share),
         large_share=case_when(place_key=="14000"~weighted.mean(chicago$band=="5,000+",chicago$single),
                               fallback~.5,.default=large_share))
print(summarise(p,one=sum(one),.by=fallback))
# Separate site-size comparison conditional on activity. Same tract and use,
# controlling for lot area. A within-tract difference requires both zoning groups.
city <- readRDS("data/cache/tod_il/block_places.rds") |> filter(place_key=="14000")
lots <- readRDS("data/cache/tod_il/chicago_lots.rds") |> semi_join(city,by="block") |>
  filter(use %in% c("single-family","vacant"),units_byright>0,
         (zone_group=="RS" & allowed==1) | (zone_group=="RT" & allowed>=2)) |>
  mutate(rt=as.integer(zone_group=="RT"),units=pmin(6,units_byright)) |>
  group_by(use,tract) |> filter(n_distinct(rt)==2) |> ungroup()
fit_size <- function(x) {
  m <- feols(units~rt+log(lot_sf)|tract,data=x,cluster=~tract)
  ci <- as.numeric(confint(m)["rt",])
  tibble(tracts=n_distinct(x$tract),rs=sum(x$rt==0),rt=sum(x$rt),
         extra=coef(m)[["rt"]],lo=ci[1],hi=ci[2])
}
sizes <- lots |> group_by(use) |> group_modify(\(x,key) fit_size(x)) |> ungroup()
print(sizes)
stopifnot(nrow(sizes)==2,all(between(sizes$extra,0,5)))
house <- sizes$extra[sizes$use=="single-family"]
vacant <- sizes$extra[sizes$use=="vacant"]
# Same 100% eligibility in every run. Vary response on sites without
# a direct Chicago counterpart and show a separate outside-Cook stress test.
fixed <- function(green,unknown=0) with(p,residential*house+(infill+green*greenfield+unknown*other)*vacant)
direct <- function(share,col) p$one*((1-share)*rate[[col]][1]+share*rate[[col]][2])
case <- function(label,net,gross=net) {
  p |> transmute(place_key,county,place,region,one,large_share,scenario=label,gross,net,
                 permits=net*timing[["permit_share"]],finished=net*timing[["finished_share"]])
}
# Apply residential demolition rates only to prior residential sites.
# Keep fixed-mix rates on unknown land and zero losses on vacant sites.
site_net <- (p$residential*direct(p$large_share,"res_net")+
             (p$greenfield+p$infill)*direct(p$large_share,"gross")+
             p$other*direct(p$large_share,"net"))/p$one
results <- bind_rows(
  case("Site-specific demolitions",site_net,direct(p$large_share,"gross")),
  case("TOD mix",direct(p$large_share,"net"),direct(p$large_share,"gross")),
  case("TOD compact",direct(0,"net"),direct(0,"gross")),
  case("TOD large lots",direct(1,"net"),direct(1,"gross")),
  case("Replacement only",p$residential*house),
  case("Replacement and infill",fixed(0)),
  case("Half greenfield",fixed(.5)),
  case("Full greenfield",fixed(1)),
  case("All sites",fixed(1,1)),
  case("Half response outside Cook",fixed(1,1)*if_else(p$county=="17031",1,.5)),
  case("Cook only",fixed(1,1)*(p$county=="17031")))
totals <- function(x) summarise(x,across(c(one,gross,net,permits,finished),sum),.by=c(scenario,region))
summary <- bind_rows(totals(mutate(results,region="Illinois")),totals(results))
il <- filter(summary,region=="Illinois")
stopifnot(all(il$one==51404),all(is.finite(results$permits)),all(results$net>=0),
          all(results$gross<=5*results$one+.001),all(results$finished<=results$permits),
          !anyDuplicated(results[c("scenario","place_key")]),
          isTRUE(all.equal(il$net,filter(summary,region!="Illinois") |>
            summarise(net=sum(net),.by=scenario) |> pull(net))),
          abs(il$net[il$scenario=="All sites"]-
              (sum(p$residential)*house+sum(p$one-p$residential)*vacant))<1e-6)
print(il,width=Inf)
write_csv(summary,paste0(root,"anchor_summary.csv"))
write_csv(sizes,paste0(root,"anchor_sizes.csv"))
write_csv(results |> select(place_key,scenario,permits,finished) |>
            pivot_wider(names_from=scenario,values_from=c(permits,finished)) |>
            left_join(p |> select(place_key,place,county,one,large_share,fallback),by="place_key") |>
            relocate(place_key,place,county,one,large_share,fallback),paste0(root,"anchor_places.csv"))
