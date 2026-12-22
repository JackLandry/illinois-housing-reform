# Run after expanded_panel.R. Standalone comparison, no production writes.
suppressPackageStartupMessages({library(mgcv); library(tidyverse)})
cache <- "data/cache/adu_benchmarks/"
out <- "prototypes/adu_uptake_benchmarks/output/"
# Preserve the full input for explicit inclusion sensitivities only.
all_regimes <- readRDS(paste0(cache,"expanded.rds"))
excluded_regimes <- c("Bellevue","Cary, NC","Montgomery Co., MD")
panel <- filter(all_regimes,!city %in% excluded_regimes)
stopifnot(all(excluded_regimes %in% all_regimes$city),
          !any(panel$city %in% excluded_regimes),
          all(c("Tacoma","Chicago","Raleigh","Durham","Portland","Bend","Minneapolis") %in% panel$city),
          all(c("SCAG","OBI") %in% panel$source))
il <- readRDS(paste0(cache,"validation.rds"))$Illinois
loc <- readRDS(paste0(cache,"challenge_panel.rds"))$local
cohorts <- jsonlite::fromJSON("prototypes/adu_uptake_il/completion_cohorts.json")
lag_share <- colMeans(do.call(rbind,cohorts$finals_by_lag)/cohorts$permits)
features <- c("log_value","owner_share","share_sf_detached","share_ba_plus","median_yr_built","share_no_vehicle")
specs <- c("Original","Expanded","City","Hierarchy","Policy","Slope","Balanced","NegBin")
# Normalize likelihood weights to mean one within each training fold.
observation_weights <- function(d,scheme){
  ca <- d$state=="CA"
  share <- mean(ca)
  cap <- switch(scheme,cap50=.50,cap25=.25,1)
  if(scheme %in% c("state","city")){
    group <- d[[scheme]]
    w <- nrow(d)/n_distinct(group)/as.numeric(table(group)[as.character(group)])
  } else if(share>cap && share<1){
    w <- ifelse(ca,cap/share,(1-cap)/(1-share))
  } else {
    stopifnot(scheme %in% c("uniform","cap50","cap25"))
    w <- rep(1,nrow(d))
  }
  stopifnot(all(w>0),abs(mean(w)-1)<1e-9)
  w
}
fit_one <- function(k,kind="full",omit="",sample_panel=panel,first_fallback=NA_real_,weighting=if(k==7)"state" else "uniform"){
  pool <- sample_panel |> filter(k>2 | state!="CA")
  test <- switch(kind,state=pool$state==omit,city=pool$city==omit,
                 fold=pool$city %in% folds[[as.integer(omit)]],full=rep(FALSE,nrow(pool)))
  if(kind!="full" && !any(test)) return(NULL)
  d <- pool[!test,] |> filter(k!=1 | source=="Original") |> mutate(market=factor(city),st=factor(state),yr=factor(calendar),
    first=as.numeric(phase==1),second=as.numeric(phase==2),
    ca23=as.numeric(state=="CA" & calendar>=2023),ca25=as.numeric(state=="CA" & calendar>=2025),
    value=log_value-log(400000),wt=1)
  d$wt <- observation_weights(d,weighting)
  re <- c("s(market,bs='re')",if(k>=4)"s(st,bs='re')",if(k>=6)"s(st,by=value,bs='re')")
  terms <- c("offset(log(sf_homes_elig))",features,if(any(d$first==1))"first","second",
             if(k>=4)"yr",if(k>=5 && any(d$ca23==1))c("ca23","ca25"),re)
  f <- reformulate(terms,"events")
  m <- if(k<=2) gam(f,data=d,family=poisson(),method="REML") else
    bam(f,data=d,weights=wt,family=if(k==8)nb() else poisson(),discrete=TRUE,method="fREML",nthreads=1)
  stopifnot(all(is.finite(coef(m))),isTRUE(m$converged))
  bounds <- lapply(d[features],quantile,c(.01,.99))
  score <- function(z,known=FALSE){
    for(v in features) z[[v]] <- pmax(bounds[[v]][1],pmin(bounds[[v]][2],z[[v]]))
    z$market <- factor(levels(d$market)[1],levels=levels(d$market))
    z$yr <- factor(z$calendar,levels=levels(d$yr))
    z$first <- as.numeric(z$phase==1)
    z$second <- as.numeric(z$phase==2)
    z$value <- z$log_value-log(400000)
    z$ca23 <- as.numeric(z$state=="CA" & z$calendar>=2023)
    z$ca25 <- as.numeric(z$state=="CA" & z$calendar>=2025)
    use_state <- known && all(z$state %in% levels(d$st))
    z$st <- factor(if(use_state)z$state else levels(d$st)[1],levels=levels(d$st))
    exclude <- vapply(m$smooth,function(s)s$label,character(1))
    if(use_state) exclude <- exclude[1]
    p <- as.numeric(predict(m,z,type="response",exclude=exclude))
    stopifnot(all(is.finite(p)),all(p>0))
    p
  }
  if(kind!="full"){
    z <- pool[test,] |> filter(phase==3)
    z$pred <- score(z,kind %in% c("city","fold"))
    return(z |> group_by(state,city) |> summarise(model=specs[k],holdout=kind,actual=sum(events),
      predicted=sum(pred),homes=sum(sf_homes_elig),.groups="drop"))
  }
  mature <- function(x) score(mutate(x,state="IL",calendar=2024,phase=3))
  gross <- sum(mature(il))
  deduction <- sum(loc$share*pmin(mature(loc),loc$baseline*loc$sf_homes_elig))
  ramp <- c(exp(coef(m)[c("first","second")]),1,1,1)
  if(!any(d$first==1)) ramp[1] <- first_fallback
  stopifnot(all(is.finite(ramp)))
  permits <- (gross-deduction)*ramp
  finished <- sapply(1:5,function(i)sum(rev(permits[1:i])*lag_share[1:i]))
  tibble(model=specs[k],markets=n_distinct(d$city),events=sum(d$events),gross,deduction,
    Y1=ramp[1],Y2=ramp[2],permits=sum(permits),completions=sum(finished),
    log_value=coef(m)[["log_value"]],theta=if(k==8)m$family$getTheta(TRUE) else NA_real_)
}
# Exact leave-one-out outside CA. Hold CA cities out in groups to bound runtime.
ca_cities <- sort(unique(panel$city[panel$state=="CA"]))
folds <- split(ca_cities,rep(1:10,length.out=length(ca_cities)))
run_comparison <- function(){
  full <- map_dfr(seq_along(specs),fit_one)
  stopifnot(round(full$permits[1])==2771,round(full$completions[1])==1916)
  write_csv(full,paste0(out,"screened_estimates.csv"))
  jobs <- bind_rows(tibble(kind="state",omit=unique(panel$state)),
                    tibble(kind="city",omit=unique(panel$city[panel$state!="CA"])),
                    tibble(kind="fold",omit=names(folds))) |> crossing(k=seq_along(specs))
  workers <- parallel::makeCluster(4)
  on.exit(parallel::stopCluster(workers))
  parallel::clusterEvalQ(workers,source("prototypes/adu_uptake_benchmarks/compare_expanded.R"))
  parallel::clusterExport(workers,"jobs",envir=environment())
  res <- parallel::parLapplyLB(workers,seq_len(nrow(jobs)),function(i){
    j <- jobs[i,]
    fit_one(j$k,j$kind,j$omit)
  })
  stopifnot(!any(map_lgl(res,inherits,"try-error")))
  cv <- bind_rows(res) |> mutate(error=1000*abs(actual-predicted)/homes)
  check_cv(cv)
  write_csv(cv,paste0(out,"screened_holdouts.csv"))
  print(cv |> filter(state!="CA") |> group_by(model,holdout) |>
    summarise(common=mean(error[city %in% unique(panel$city[panel$source=="Original"])]),
      all_markets=mean(error),.groups="drop"))
}
check_cv <- function(cv){
  stopifnot(nrow(cv)==2*(2*7+6*303),!anyNA(cv),!any(cv$city %in% excluded_regimes),
    !anyDuplicated(cv[c("model","holdout","city")]),
    all(table(cv$model[cv$holdout=="city"])==7))
}
if(sys.nframe()==0) run_comparison()
