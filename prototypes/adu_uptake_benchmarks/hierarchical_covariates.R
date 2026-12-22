# STATUS: EXPLORATORY. Not run by scripts/rebuild.sh; the live model and app do not read it.
# Purpose: Test covariate changes on the pooled hierarchical ADU model (hierarchical_model.R): drop college and no-vehicle share, a spline for home value,
#   and a multigenerational-household proxy (share of adults living as a householder's child or other relative, ACS B09021).
# Inputs: everything hierarchical_model.R reads, plus data/cache/adu_benchmarks/tract_multigen.csv (from multigen_features.R).
# Outputs: output/hierarchical_covariates.md and hierarchical_covariates.csv.
# Run from the repository root: Rscript prototypes/adu_uptake_benchmarks/hierarchical_covariates.R
source("prototypes/adu_uptake_benchmarks/hierarchical_common.R")
mg <- read_csv(file.path(cache,"tract_multigen.csv"),col_types=cols(GEO_ID="c",.default="d"),col_select=c(GEO_ID,multigen_share)) |> rename(tract=GEO_ID)
# Keep spec A on exactly the main sample even when the optional proxy is missing.
stopifnot(!anyDuplicated(mg$tract))
main_data <- left_join(main_data,mg,by="tract")
stopifnot(!anyNA(main_data$multigen_share))
il <- left_join(il,rename(mg,GEO_ID=tract),by="GEO_ID") |> mutate(multigen_share=coalesce(multigen_share,median(multigen_share,na.rm=TRUE)))
loc$multigen_share <- weighted.mean(il$multigen_share,il$sf_homes_elig)
cat("rows:",nrow(main_data),"\n")

fit2 <- \(d,feats,spline=NULL) {
  d <- prep(d); d$wt <- cap_weights(d)
  terms <- c("offset(log(sf_homes_elig))",feats,spline,"first","second","s(market,bs='re')","s(st,bs='re')","s(st,by=value,bs='re')")
  if (!any(d$first==1)) terms <- setdiff(terms,"first")
  m <- bam(reformulate(terms,"events"),data=d,weights=wt,family=nb(),discrete=TRUE,method="fREML",nthreads=1)
  stopifnot(isTRUE(m$converged),all(is.finite(coef(m))))
  list(m=m,d=d,feats=setdiff(feats,"log_value"),bounds=lapply(d[setdiff(feats,"log_value")],quantile,CLIP))
}
six <- c("log_value","owner_share","share_sf_detached","share_ba_plus","median_yr_built","share_no_vehicle")
four <- setdiff(six,c("share_ba_plus","share_no_vehicle"))
specs <- list(
  "A. Six traits (current candidate)"=list(six,NULL),
  "B. Drop college and no-vehicle (four traits)"=list(four,NULL),
  "C. B + spline for home value (k=5)"=list(setdiff(four,"log_value"),"s(log_value,bs='cr',k=5)"),
  "D. B + multigenerational proxy"=list(c(four,"multigen_share"),NULL),
  "E. C + multigenerational proxy"=list(c(setdiff(four,"log_value"),"multigen_share"),"s(log_value,bs='cr',k=5)"))
fits <- imap(specs,\(s,nm) { message(nm); if (identical(s[[1]],base_features) && is.null(s[[2]])) fit_hier(main_data) else fit2(main_data,s[[1]],s[[2]]) })
est <- imap_dfr(fits,\(f,nm) illinois(f,nm,noclip=c("log_value","multigen_share")) |> select(model,permits_average_state,p05_state_draw,p95_state_draw,value_slope))
# Coefficients (linear terms)
coefs <- imap_dfr(fits,\(f,nm) { s <- summary(f$m)$p.table; tibble(model=nm,term=rownames(s),est=s[,1],se=s[,2],z=s[,3]) }) |>
  filter(term %in% c("log_value","owner_share","share_sf_detached","median_yr_built","share_ba_plus","share_no_vehicle","multigen_share"))
# Spline shape: relative uptake multiplier vs the linear fit, at several home values (spec C)
vals <- c(100,150,200,300,400,600,900)*1000
shape <- tibble(home_value=vals) |> mutate(log_value=log(home_value),value=log_value-log(400000),owner_share=median(main_data$owner_share),share_sf_detached=median(main_data$share_sf_detached),
  median_yr_built=median(main_data$median_yr_built),multigen_share=median(main_data$multigen_share),state="IL",phase=3,first=0,second=0,sf_homes_elig=1,market=factor(levels(fits[[3]]$d$market)[1],levels=levels(fits[[3]]$d$market)),st=factor(levels(fits[[3]]$d$st)[1],levels=levels(fits[[3]]$d$st)))
shape$spline_rel_400k <- as.numeric(predict(fits[[3]]$m,shape,type="terms",terms="s(log_value)"))
shape <- shape |> mutate(spline_multiplier=exp(spline_rel_400k-spline_rel_400k[home_value==400000]),linear_multiplier=exp(coef(fits[[2]]$m)[["log_value"]]*value),
  il_homes_below=map_dbl(home_value,\(v) weighted.mean(exp(il$log_value)<v,il$sf_homes_elig))) |> select(home_value,spline_multiplier,linear_multiplier,il_homes_below)
sm <- summary(fits[[3]]$m)$s.table
div <- main_data |> summarise(mean_multigen=weighted.mean(multigen_share,sf_homes_elig),.by=state) |> bind_rows(tibble(state="IL (all tracts)",mean_multigen=weighted.mean(il$multigen_share,il$sf_homes_elig)))
# Holdouts
holdout2 <- \(feats,spline,label) {
  pool <- prep(main_data) |> mutate(row=row_number()); non_ca <- pool |> filter(state!="CA")
  jobs <- bind_rows(tibble(kind="state",omit=unique(non_ca$state)),tibble(kind="city",omit=unique(non_ca$city)))
  pmap_dfr(jobs,\(kind,omit) { test <- if (kind=="state") pool$state==omit else pool$city==omit
    f <- fit2(select(pool[!test,],-market,-st,-first,-second,-value,-row),feats,spline)
    z <- pool[test,] |> filter(phase==3); z$pred <- exp(lp(f,z,known=(kind=="city")))
    z |> summarise(actual=sum(events),predicted=sum(pred),homes=sum(sf_homes_elig),.by=c(state,city)) |> mutate(model=label,holdout=kind,error=1000*abs(actual-predicted)/homes) })
}
message("holdouts")
hold <- imap_dfr(specs,\(s,nm) holdout2(s[[1]],s[[2]],nm))
hs <- hold |> summarise(mean_error=mean(error),.by=c(model,holdout)) |> pivot_wider(names_from=holdout,values_from=mean_error,names_prefix="error_")
write_csv(est,file.path(out,"hierarchical_covariates.csv"))
k <- \(x,dg=2) knitr::kable(x,digits=dg,format="pipe")
writeLines(c("# Covariate changes on the pooled hierarchical model","","Generated by hierarchical_covariates.R. Exploratory. Main sample includes California 2020–22, Wake and Boise.","","## Illinois 5-year permits (average state; 5th-95th percentile of state draws)",k(est,2),"",
 "## Coefficients",k(coefs,3),"","## Spline for home value (spec C): multiplier relative to a $400k tract",k(shape,3),"","Spline summary:",k(as.data.frame(sm),3),"","## Mean multigenerational proxy",k(div,3),"","## Holdout error (permits per 1,000 homes)",k(hs,3)),file.path(out,"hierarchical_covariates.md"))
cat(readLines(file.path(out,"hierarchical_covariates.md")),sep="\n")
