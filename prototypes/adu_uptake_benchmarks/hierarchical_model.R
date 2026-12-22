# STATUS: EXPLORATORY. Not run by scripts/rebuild.sh; the live model and app do not read it.
# Purpose: Candidate "main" ADU model that pools all donor data (about 300 California cities plus OR, WA, NC, MN, IL, and Wake NC and Boise ID),
#   with city and state random effects, a state-varying home-value slope, a negative binomial count, and California capped at 50% of the likelihood weight.
#   No regime dummies: California is limited to its mature 2020-2022 years instead (variant: all years).
# Inputs: data/cache/adu_benchmarks/{expanded.rds,validation.rds,challenge_panel.rds}, output/wake_boise_panel.csv (from wake_boise_donors.R),
#   output/screened_holdouts.csv (six-city baseline holdout errors), prototypes/adu_uptake_il/completion_cohorts.json.
# Outputs: output/hierarchical_model.md, hierarchical_estimates.csv, hierarchical_holdouts.csv.
# Run from the repository root: Rscript prototypes/adu_uptake_benchmarks/hierarchical_model.R
source("prototypes/adu_uptake_benchmarks/hierarchical_common.R")
# 0. Six-city live model, reproduced as a check
six <- all_regimes |> filter(source=="Original",state!="CA",city %in% c("Chicago","Minneapolis","Portland","Bend","Raleigh","Durham")); stopifnot(n_distinct(six$city)==6)

# Data variants
ca_all <- all_regimes
variants <- list(
  "Non-California only"=filter(ca_mature,state!="CA"),
  "+ California, all years 2020-25"=ca_all,
  "+ California, mature 2020-22"=ca_mature,
  "+ California mature + Wake"=bind_rows(ca_mature,wake))
variants[[main_label]] <- main_data
fits <- imap(variants,\(d,nm) { message("fit: ",nm); fit_hier(d) })
main <- fits[[main_label]]   # main = California mature + Wake + Boise
fit_open <- fit_hier(main_data,"fixed"); fit_slope <- fit_hier(main_data,"slope")
# Clipping variants on the main data: which traits are clipped to the donor 1st-99th percentile when scoring Illinois.
other <- setdiff(base_features,"log_value")
clip_runs <- c(list("clip all six traits"=character(),"home value unclipped (chosen)"="log_value"),
  set_names(map(other,\(v) c("log_value",v)),paste("value +",other,"unclipped")),list("all six unclipped"=base_features))
est <- bind_rows(c(unname(imap(fits,\(f,nm) illinois(f,paste(nm,"| value unclipped")))),
  unname(imap(clip_runs,\(nc,nm) illinois(main,paste("Main data |",nm),noclip=nc))),
  list(illinois(fit_open,"Main data + open land (fixed) | value unclipped"),illinois(fit_slope,"Main data + open land (state slope) | value unclipped"))))
open_coef <- bind_rows(tibble(model="fixed",term=names(coef(fit_open$m)),est=coef(fit_open$m),se=sqrt(diag(vcov(fit_open$m)))) |> filter(term %in% c("open_share","log_value")),
  tibble(model="state slope",term=names(coef(fit_slope$m)),est=coef(fit_slope$m),se=sqrt(diag(vcov(fit_slope$m)))) |> filter(term %in% c("open_share","log_value")))
# How much of Illinois each clip touches (home-weighted), per trait.
clip_diag <- map_dfr(base_features,\(v) { b <- main$bounds[[v]]; tibble(trait=v,donor_p1=b[[1]],donor_p99=b[[2]],il_p5=quantile(il[[v]],.05,na.rm=TRUE),il_p95=quantile(il[[v]],.95,na.rm=TRUE),
  homes_below_p1=weighted.mean(il[[v]]<b[[1]],il$sf_homes_elig,na.rm=TRUE),homes_above_p99=weighted.mean(il[[v]]>b[[2]],il$sf_homes_elig,na.rm=TRUE)) })
write_csv(est,file.path(out,"hierarchical_estimates.csv"))

# Holdouts: leave one non-California state out (state effect unknown) and leave one non-California city out (state effect known).
holdout <- \(dat,label,open="none") {
  pool <- prep(dat) |> mutate(row=row_number()); non_ca <- pool |> filter(state!="CA")
  jobs <- bind_rows(tibble(kind="state",omit=unique(non_ca$state)),tibble(kind="city",omit=unique(non_ca$city)))
  pmap_dfr(jobs,\(kind,omit) {
    test <- if (kind=="state") pool$state==omit else pool$city==omit
    f <- fit_hier(select(pool[!test,],-market,-st,-first,-second,-value,-row),open)
    z <- pool[test,] |> filter(phase==3); z$pred <- exp(lp(f,z,known=(kind=="city")))
    z |> summarise(actual=sum(events),predicted=sum(pred),homes=sum(sf_homes_elig),.by=c(state,city)) |> mutate(model=label,holdout=kind,omit=omit,error=1000*abs(actual-predicted)/homes) })
}
message("holdouts"); hold <- bind_rows(holdout(ca_mature,"+ California mature"),holdout(main_data,main_label),holdout(main_data,"+ Wake + Boise + open land (fixed)","fixed"),holdout(main_data,"+ Wake + Boise + open land (state slope)","slope"))
base_hold <- read_csv(file.path(out,"screened_holdouts.csv"),show_col_types=FALSE) |> filter(model=="Original",state!="CA") |> mutate(omit=NA_character_)
write_csv(hold,file.path(out,"hierarchical_holdouts.csv"))
six_cities <- c("Chicago","Minneapolis","Portland","Bend","Raleigh","Durham")
sum_hold <- bind_rows(hold |> select(model,holdout,city,error),base_hold |> transmute(model="Six-city live model",holdout,city,error)) |>
  summarise(common_seven_error=mean(error[city %in% c(six_cities,"Tacoma")]),six_city_mean_error=mean(error[city %in% six_cities]),all_noncalifornia_mean_error=mean(error),.by=c(model,holdout)) |> arrange(holdout,model)

k <- \(x,dg=2) knitr::kable(x,digits=dg,format="pipe")
by_city <- hold |> filter(holdout=="state",model=="+ California mature") |> select(state,city,actual,predicted) |> mutate(ratio=actual/predicted)
writeLines(c("# Candidate main ADU model: pooled hierarchical fit","","Generated by hierarchical_model.R. Exploratory. Main sample includes California 2020–22, Wake and Boise. The live model and app are unchanged.","",
 "Illinois 5-year permits. 'Average state' scores Illinois at the typical state and city effect. The draw columns sample the Illinois state intercept and state home-value slope from the fitted spread (and, for the last pair, a city effect too).","",
 k(est |> mutate(across(where(is.numeric),\(x) round(x,3))),3),"","## Clipping: how much of Illinois each trait's clip touches (main data)",k(clip_diag,3),"","## Open land coefficients (log scale per unit of open share; log_value for comparison)",k(open_coef,3),"","## Holdout error (permits per 1,000 homes, lower is better)",k(sum_hold),"",
 "## Holdout state by state (California-mature model): observed / predicted",k(by_city)),file.path(out,"hierarchical_model.md"))
print(est,width=Inf)
