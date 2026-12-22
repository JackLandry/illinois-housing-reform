# Research panels for the optional pooled diagnostics.
source("prototypes/adu_uptake_benchmarks/pooled_core.R")
excluded <- c("Bellevue","Cary, NC","Montgomery Co., MD")
all_regimes <- readRDS(file.path(cache,"expanded.rds")) |> filter(!city %in% excluded)
wb <- read_csv(file.path(out,"wake_boise_panel.csv"),show_col_types=FALSE) |>
  mutate(tract=as.character(tract),log_value=log(median_value),state=if_else(city=="Wake","NC","ID"),source=city,phase=3) |>
  select(all_of(names(all_regimes))) |> drop_na()
# Open-land share (NLCD 2024): six-city and Illinois tracts from land_features.R, California/Washington from open_land_expanded.R, Wake/Boise from the panel itself.
open_lookup <- bind_rows(read_csv(file.path(cache,"tract_land_features.csv"),col_types=cols(GEO_ID="c",.default="d"),col_select=c(GEO_ID,open24)),
  read_csv(file.path(cache,"tract_open_land_expanded.csv"),col_types=cols(GEO_ID="c",.default="d"),col_select=c(GEO_ID,open24))) |> rename(tract=GEO_ID,open_share=open24)
all_regimes <- left_join(all_regimes,open_lookup,by="tract") |> filter(!is.na(open_share))
wb <- wb |> left_join(distinct(read_csv(file.path(out,"wake_boise_panel.csv"),show_col_types=FALSE) |> mutate(tract=as.character(tract)),tract,open_share),by="tract")
il <- readRDS(file.path(cache,"validation.rds"))$Illinois |> left_join(rename(open_lookup,GEO_ID=tract),by="GEO_ID") |> mutate(open_share=coalesce(open_share,median(open_share,na.rm=TRUE)))
loc <- readRDS(file.path(cache,"challenge_panel.rds"))$local
cohorts <- jsonlite::fromJSON("prototypes/adu_uptake_il/completion_cohorts.json")
loc$open_share <- weighted.mean(il$open_share,il$sf_homes_elig)   # legal places are not tracts: use the Illinois home-weighted mean (small deduction term)
lag_share <- colMeans(do.call(rbind,cohorts$finals_by_lag)/cohorts$permits)

illinois <- \(fit,label,noclip="log_value") {
  z <- \(x) mutate(x,state="IL",calendar=2024,phase=3)
  li <- lp(fit,z(il),noclip=noclip); ll <- lp(fit,z(loc),noclip=noclip)
  ramp <- c(exp(coef(fit$m)[c("first","second")]),1,1,1); if (!any(fit$d$first==1)) ramp[1] <- NA
  vc <- sd_re(fit); s_st <- unname(vc["s(st)"]); s_sl <- unname(vc["s(st):value"]); s_city <- unname(vc["s(market)"])
  s_op <- if ("s(st):open_share" %in% names(vc)) unname(vc["s(st):open_share"]) else 0; open_i <- il$open_share; open_l <- loc$open_share
  val_i <- il$log_value-log(400000); val_l <- loc$log_value-log(400000)
  tot <- \(u0,u1,u2=0) { g <- sum(exp(li+u0+u1*val_i+u2*open_i)); dd <- sum(loc$share*pmin(exp(ll+u0+u1*val_l+u2*open_l),loc$baseline*loc$sf_homes_elig)); (g-dd) }
  net0 <- tot(0,0); permits0 <- net0*sum(ramp,na.rm=TRUE)
  # Common random numbers keep identical fits comparable across scripts and run order.
  withr::local_seed(20261220)
  draws <- map_dbl(seq_len(NDRAW),\(i) tot(rnorm(1,0,s_st),rnorm(1,0,s_sl),rnorm(1,0,s_op)))*sum(ramp,na.rm=TRUE)
  draws_c <- map_dbl(seq_len(NDRAW),\(i) tot(rnorm(1,0,s_st)+rnorm(1,0,s_city),rnorm(1,0,s_sl),rnorm(1,0,s_op)))*sum(ramp,na.rm=TRUE)
  tibble(model=label,unclipped=paste(noclip,collapse="+"),cities=n_distinct(fit$d$city),events=sum(fit$d$events),
    p05_state_draw=unname(quantile(draws,.05)),p50_state_draw=median(draws),p95_state_draw=unname(quantile(draws,.95)),p05_state_city=unname(quantile(draws_c,.05)),p95_state_city=unname(quantile(draws_c,.95)),
    permits_average_state=unname(permits0),value_slope=unname(coef(fit$m)["log_value"]),sd_state=s_st,sd_state_value_slope=s_sl,sd_city=s_city,theta=fit$m$family$getTheta(TRUE))
}


ca_mature <- all_regimes |> filter(state!="CA" | between(calendar,2020,CA_LAST_YEAR))
wake <- filter(wb,city=="Wake")
boise <- filter(wb,city=="Boise")
main_label <- "+ California mature + Wake + Boise"
main_data <- bind_rows(ca_mature,wake,boise)
stopifnot(nrow(wake)>0,nrow(boise)>0,n_distinct(main_data$state)==7)
