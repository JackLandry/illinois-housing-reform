# =====================================================================================================
# comparison_weights.R -- AUDIT: does counting business-district (BC) building change the density ratios and the headline?
# =====================================================================================================
# PURPOSE: business/commercial zoning (BC) mostly sits on corridors, which may be good sites anyway. This refits the density
#   ratios while giving BC pieces a weight of 0, 0.25, ... 1 (weight 1 = headline) and reports (a) the statewide net gain
#   at each weight, split by rail / bus-crossing / bus-corridor land, and (b) a 10-fold, tract-grouped out-of-sample test of
#   which weight best predicts where 4-5 story-band building occurs.
# INPUTS: runs project_blocks_il.R in memory; data/cache/tod_il/scope_weights.rds (from run_transit_scopes.R).
# OUTPUTS: output/comparison_weights.csv, output/comparison_validation.csv.
# CHECKS built in: weight 1 must reproduce the headline log ratios; the three footprints must sum to the full strong scenario.
# Magic numbers: 804.672 = 0.5 mile in metres (rail distance cut-off); 10 folds; weights seq(0,1,.25) are exploratory choices.
# PIPELINE: NOT in scripts/rebuild.sh. Needs transit_scopes.rds, so run run_transit_scopes.R first.
# RUN: Rscript prototypes/tod_il/comparison_weights.R
# =====================================================================================================
# Reuse unchanged projection inputs and demolition accounting.
invisible(capture.output(source("prototypes/tod_il/project_blocks_il.R", local=TRUE)))
library(fixest)
setFixest_notes(FALSE)
w <- readRDS("data/cache/tod_il/scope_weights.rds")
base <- bind_rows(real,rest) |> left_join(w,by="block")
stopifnot(!anyNA(base$rail),all(base$rail<=base$hubs+1e-6))
b <- chi |> mutate(band=relevel(factor(band,BANDS),BANDS[2]), business=str_starts(code,"BC"))
# Keep whole tracts together.
b$fold <- ntile(sort(unique(b$tract)),10)[match(b$tract,sort(unique(b$tract)))]
fit_rates <- function(z,weight) {
  z <- z |> mutate(wt=if_else(business,weight,1)) |> filter(wt>0)
  v <- coef(fepois(y ~ band | tract,data=z,offset=~log(m2),weights=~wt))
  c("2,500"=0,setNames(v,sub("^band","",names(v))))
}
stopifnot(max(abs(fit_rates(b,1)[names(logr)]-logr))<.001)
b <- filter(b,business|str_starts(code,"R"))
results <- map_dfr(seq(0,1,.25),function(weight){
  lr <- fit_rates(b,weight)
  project <- function(s) extra_net(summarise(mutate(base,scaled=now*s),now=sum(scaled),.by=band),ok[2],lr)
  tibble(weight, moderate=extra_net(all_cells,ok[1],lr),rail=project(base$rail),
    crossings=project(base$hubs-base$rail),corridor=project(1-base$hubs),strong=extra_net(all_cells,ok[2],lr))
})
print(results)
stopifnot(all(abs(with(results,rail+crossings+corridor-strong))<.01))
write_csv(results,file.path(OUT,"comparison_weights.csv"))
# Conditional prediction given total permits on RS and target land in a tract and transit class.
scores <- map_dfr(1:10,function(i){
  train <- filter(b,fold!=i)
  map_dfr(c(FALSE,TRUE),function(bc){
    test <- b |> filter(fold==i,str_starts(code,"RS") | (band==ok[2] & business==bc)) |>
      transmute(tract,rail=rail_m,band,area=m2,homes=y) 
    test <- test |> mutate(near=rail<=804.672) |>
      summarise(area=sum(area),homes=sum(homes),.by=c(tract,near,band)) |>
      group_by(tract,near) |> filter(any(band==ok[2]),any(band!=ok[2]),sum(homes)>0)
    map_dfr(results$weight,function(weight){
      lr <- fit_rates(train,weight)
      test |> mutate(rate=area*exp(lr[as.character(band)]),p=sum(rate[band==ok[2]])/sum(rate)) |>
        summarise(total=sum(homes),actual=sum(homes[band==ok[2]]),pred=first(p)*total,
          loss=-dbinom(actual,total,first(p),log=TRUE),.groups="drop") |> mutate(weight,bc)
    })
  })
})
report <- scores |> summarise(n=n(),mae=mean(abs(pred-actual)),actual=sum(actual),pred=sum(pred),loss=sum(loss),.by=c(bc,near,weight)) |> arrange(bc,near,weight)
print(report,n=20)
write_csv(report,file.path(OUT,"comparison_validation.csv"))
