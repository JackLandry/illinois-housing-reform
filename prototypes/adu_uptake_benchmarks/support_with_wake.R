# STATUS: EXPLORATORY. Not run by scripts/rebuild.sh; the live model and app do not read it.
# Purpose: How much of Illinois sits outside donor support, and how much does adding Wake County (and Boise) fill that gap?
# Three support measures, each computed with donors = six live cities, + Wake, + Wake + Boise (donor panels from wake_boise_donors.R):
#   (a) any of the six traits outside the donor 1st-99th percentile (the live model's clip rule);
#   (b) joint Mahalanobis distance above the donors' own 99th percentile;
#   (c) nearest-donor-tract distance in standardised traits, judged against a fixed yardstick: how far six-donor tracts sit from the nearest tract
#       of a different city (90th percentile) (so "has an equivalent" means as close as donors typically are to each other across cities).
# Also: share of Illinois homes and of the live model's predicted permits in each group, by value band.
# Inputs: challenge_panel.rds, validation.rds, output/wake_boise_panel.csv. Output: output/support_with_wake.md. Run from repo root.
suppressPackageStartupMessages({library(mgcv);library(tidyverse)})
base <- "prototypes/adu_uptake_benchmarks"; out <- file.path(base,"output"); cache <- "data/cache/adu_benchmarks"
features <- c("log_value","owner_share","share_sf_detached","share_ba_plus","median_yr_built","share_no_vehicle")
CLIP <- c(.01,.99)
il <- as_tibble(readRDS(file.path(cache,"validation.rds"))$Illinois); input <- readRDS(file.path(cache,"challenge_panel.rds"))
new <- read_csv(file.path(out,"wake_boise_panel.csv"),show_col_types=FALSE) |> mutate(log_value=log(median_value))
tract_of <- \(x) x |> distinct(city,tract,.keep_all=TRUE) |> mutate(tract=as.character(tract)) |> select(city,tract,sf_homes_elig,all_of(features))
six <- tract_of(input$train); wake <- tract_of(filter(new,city=="Wake")); boise <- tract_of(filter(new,city=="Boise"))
sets <- list("Six live donors"=six,"+ Wake"=bind_rows(six,wake),"+ Wake + Boise"=bind_rows(six,wake,boise))

# Live-model prediction (six donors) as the weight for "share of predicted permits".
d <- input$train |> mutate(market=factor(city),first=as.numeric(phase==1),second=as.numeric(phase==2),y=events)
m <- gam(reformulate(c("offset(log(sf_homes_elig))","first","second",features,"s(market,bs='re')"),"y"),data=d,family=poisson(),method="REML")
z <- il |> mutate(first=0,second=0,market=factor(levels(d$market)[1],levels=levels(d$market)))
for(v in features){ b <- quantile(d[[v]],CLIP); z[[v]] <- pmax(b[1],pmin(b[2],z[[v]])) }
il$pred <- as.numeric(predict(m,z,type="response",exclude="s(market)"))
il$value_band <- cut(il$median_value,c(0,150e3,187e3,250e3,400e3,Inf),labels=c("<$150k","$150-187k","$187-250k","$250-400k",">$400k"))

sd6 <- apply(six[features],2,sd)   # scaling fixed at the six-donor spread so the yardstick does not move between sets
nn_dist <- \(x,donors) { sdv <- sd6; A <- scale(as.matrix(x[features]),center=FALSE,scale=sdv); B <- scale(as.matrix(donors[features]),center=FALSE,scale=sdv)
  map_dbl(seq_len(nrow(A)),\(i) sqrt(min(colSums((t(B)-A[i,])^2)))) }
# Yardstick (fixed): 90th percentile of the distance from a six-donor tract to the nearest tract of a different donor city.
Dn6 <- scale(as.matrix(six[features]),center=FALSE,scale=sd6)
CROSS_CUT <- quantile(map_dbl(seq_len(nrow(Dn6)),\(i) { o <- six$city!=six$city[i]; sqrt(min(colSums((t(Dn6[o,])-Dn6[i,])^2))) }),.9)
flags <- \(donors) {
  inside <- reduce(map(features,\(v) between(il[[v]],quantile(donors[[v]],CLIP)[[1]],quantile(donors[[v]],CLIP)[[2]])),`&`)
  mu <- colMeans(donors[features]); S <- cov(donors[features]); md <- \(x) mahalanobis(as.matrix(x[features]),mu,S)
  # Cross-city nearest distance among donors: the yardstick for "has an equivalent".
  tibble(outside_clip=!inside,outside_joint=md(il)>quantile(md(donors),.99),no_equivalent=nn_dist(il,donors)>CROSS_CUT) }
res <- imap(sets,\(dn,nm) bind_cols(il |> select(GEO_ID,sf_homes_elig,pred,value_band,county_fips),flags(dn)) |> mutate(set=nm))
all <- bind_rows(res)
tot <- all |> summarise(across(c(outside_clip,outside_joint,no_equivalent),list(homes=\(x) weighted.mean(x,sf_homes_elig),permits=\(x) sum(pred[x])/sum(pred))),.by=set) |>
  mutate(across(-set,\(x) round(100*x,1))) |> rename_with(\(n) str_replace_all(n,c("outside_clip"="clipped","outside_joint"="joint out","no_equivalent"="no equivalent")))
by_val <- all |> filter(set!="+ Wake + Boise") |> summarise(homes_share=sum(sf_homes_elig),.by=c(set,value_band,no_equivalent)) |>
  group_by(set,value_band) |> mutate(pct_without_equivalent=round(100*sum(homes_share[no_equivalent])/sum(homes_share),1),homes=round(sum(homes_share))) |>
  ungroup() |> distinct(set,value_band,homes,pct_without_equivalent) |> arrange(value_band,set)
wake_rng <- tibble(trait=features,wake_min=map_dbl(features,\(v) min(wake[[v]])),wake_max=map_dbl(features,\(v) max(wake[[v]])),
  six_p1=map_dbl(features,\(v) quantile(six[[v]],.01)),six_p99=map_dbl(features,\(v) quantile(six[[v]],.99)),il_p5=map_dbl(features,\(v) quantile(il[[v]],.05)))
k <- \(x,dg=1) knitr::kable(x,digits=dg,format="pipe")
writeLines(c("# Illinois support with Wake County (and Boise) added as donors","","Generated by support_with_wake.R. Diagnostic only; the live model and app are unchanged.","",
 "Entries are percent of Illinois single-family homes (\"homes\") and of the live model's predicted permits (\"permits\") in tracts flagged by each measure.","",
 k(tot),"","## Share of homes with no donor equivalent, by Illinois home-value band",k(by_val),"","## Wake trait ranges vs the six donors",k(wake_rng,3)),
 file.path(out,"support_with_wake.md"))
print(tot,width=Inf); print(by_val,n=30); print(wake_rng)
