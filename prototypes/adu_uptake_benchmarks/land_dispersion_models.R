# Purpose: Test whether land availability (undeveloped share), density and within-tract home-value dispersion help explain donor ADU
#   uptake, whether they change the home-value effect, and what they do to the Illinois extrapolation.
# Inputs: data/cache/adu_benchmarks/{validation,challenge_panel}.rds, tract_land_features.csv (built by land_features.R),
#   prototypes/adu_uptake_il/completion_cohorts.json.
# Outputs: output/land_dispersion_models.csv, output/land_dispersion_models.md, output/land_dispersion_bands.csv (Illinois gross permits by land band).
# Supports: docs/adu_support_nonlinearity.md. Diagnostic only; does not change the headline or the app.
# Run: Rscript prototypes/adu_uptake_benchmarks/land_features.R, then this script, from the repository root.
suppressPackageStartupMessages({library(mgcv);library(tidyverse)})
base <- "prototypes/adu_uptake_benchmarks"; out <- file.path(base,"output"); cache <- "data/cache/adu_benchmarks"
CLIP <- c(0.01,0.99); YEARS <- 1:5
input <- readRDS(file.path(cache,"challenge_panel.rds")); panel <- readRDS(file.path(cache,"validation.rds"))
feat <- read_csv(file.path(cache,"tract_land_features.csv"),col_types=cols(GEO_ID="c",.default="d")) |>
  mutate(log_density=log(hu_per_km2),open_share=open24,dev_share=dev24) |> select(GEO_ID,dev_share,open_share,dev_growth,log_density,value_sd_log)
base_features <- c("log_value","owner_share","share_sf_detached","share_ba_plus","median_yr_built","share_no_vehicle")
train <- input$train |> left_join(feat,by=c("tract"="GEO_ID"))
il <- as_tibble(panel$Illinois) |> left_join(feat,by="GEO_ID")
# Eight tracts lack a dispersion value (no owner-occupied homes in brackets); fill with the donor median so no tract is dropped.
fill <- median(train$value_sd_log,na.rm=TRUE)
train <- mutate(train,value_sd_log=coalesce(value_sd_log,fill)); il <- mutate(il,value_sd_log=coalesce(value_sd_log,fill))
cohorts <- jsonlite::fromJSON("prototypes/adu_uptake_il/completion_cohorts.json")
weights <- colMeans(do.call(rbind,cohorts$finals_by_lag)/cohorts$permits)

fit <- function(label,extra=character(),drop=character(),omit="",clip_extra=TRUE) {
  feats <- c(setdiff(base_features,drop),extra)
  d <- train |> filter(city!=omit) |> mutate(market=factor(city),first=as.numeric(phase==1),second=as.numeric(phase==2),y=events)
  m <- gam(reformulate(c("offset(log(sf_homes_elig))","first","second",feats,"s(market,bs='re')"),"y"),data=d,family=poisson(),method="REML")
  pred <- function(x) {
    z <- as_tibble(x) |> mutate(first=0,second=0,market=factor(levels(d$market)[1],levels=levels(d$market)))
    for(v in feats){ b <- quantile(d[[v]],CLIP); z[[v]] <- pmax(b[1],pmin(b[2],z[[v]])) }
    as.numeric(predict(m,z,type="response",exclude="s(market)"))
  }
  path <- c(exp(coef(m)[c("first","second")]),1,1,1)
  ratio <- NA_real_
  if(omit!=""){ t <- train |> filter(city==omit); ratio <- sum(pred(t)*path[t$phase])/sum(t$events) }
  b <- coef(m); se <- sqrt(diag(vcov(m)))
  list(model=m,pred=pred,coef=tibble(label,term=names(b),est=b,se=se) |> filter(term %in% feats),
       summary=tibble(label,gross=sum(pred(il)),aic=AIC(m),ratio,
                      share_il_any_clipped=weighted.mean(reduce(map(feats,\(v) il[[v]]<quantile(d[[v]],CLIP[1])|il[[v]]>quantile(d[[v]],CLIP[2])),`|`,.init=FALSE),il$sf_homes_elig)))
}
variants <- list(
  list("Main (6 traits)"),
  list("+ developed share",extra="dev_share"),
  list("+ undeveloped (open) share",extra="open_share"),
  list("+ recent developed growth (2014-24)",extra="dev_growth"),
  list("+ log housing-unit density",extra="log_density"),
  list("+ within-tract value dispersion",extra="value_sd_log"),
  list("+ open share and density",extra=c("open_share","log_density")),
  list("+ all five",extra=c("dev_share","open_share","dev_growth","log_density","value_sd_log")),
  list("+ open share and density, drop home value",extra=c("open_share","log_density"),drop="log_value"))
run <- \(v,omit="") do.call(fit,c(list(label=v[[1]],omit=omit),v[-1]))
fits <- map(variants,run)
loco <- map_dfr(variants,\(v) map_dfr(sort(unique(train$city)),\(cty) run(v,cty)$summary |> mutate(city=cty))) |>
  summarise(loco_error=exp(mean(abs(log(ratio)))),worst_city=city[which.max(abs(log(ratio)))],.by=label)
models <- bind_rows(map(fits,"summary")) |> select(-ratio) |> left_join(loco,by="label") |> mutate(vs_main=gross/gross[1])
coefs <- bind_rows(map(fits,"coef")) |> mutate(z=est/se)
write_csv(models,file.path(out,"land_dispersion_models.csv"))

# Illinois gross annual permits by land band (main vs + open share and density), to see where the new terms move the answer.
alt <- fits[[7]]
bands <- il |> mutate(main=fits[[1]]$pred(il),alt=alt$pred(il),
    band=cut(open_share,c(-Inf,.05,.2,.5,Inf),labels=c("<5% open","5-20%","20-50%",">50% open"))) |>
  summarise(homes_share=sum(sf_homes_elig),main=sum(main),alt=sum(alt),.by=band) |>
  mutate(homes_share=homes_share/sum(homes_share),permits_share_main=main/sum(main),alt_vs_main=alt/main) |> arrange(band)
write_csv(bands,file.path(out,"land_dispersion_bands.csv"))
donor <- train |> distinct(city,tract,.keep_all=TRUE)
dsum <- donor |> summarise(across(c(dev_share,open_share,dev_growth,log_density,value_sd_log,log_value),\(x) median(x)),.by=city)
ilsum <- il |> summarise(across(c(dev_share,open_share,dev_growth,log_density,value_sd_log),\(x) median(x,na.rm=TRUE)))
# Donor uptake per 10k eligible homes by open-land quartile (raw, no model), observed.
raw <- train |> mutate(oq=ntile(open_share,4)) |> summarise(homes=sum(sf_homes_elig[period==1]),events=sum(events[phase==3]),homes3=sum(sf_homes_elig[phase==3]),.by=oq) |>
  mutate(rate_mature_per_10k=events/homes3*1e4) |> arrange(oq)
fmt <- \(x) knitr::kable(x,digits=3,format="pipe")
writeLines(c("# Land availability, density and value dispersion: model checks","",
  "Generated by land_dispersion_models.R. Diagnostic only.","","## Model comparison",fmt(models),"",
  "## Coefficients on the added/changed traits (log scale, per unit)",fmt(coefs),"",
  "## Donor city medians",fmt(dsum),"","## Illinois (tract medians)",fmt(ilsum),"",
  "## Raw donor mature-phase permits per 10k eligible homes, by open-land quartile",fmt(raw),"",
  "## Illinois gross permits by open-land band",fmt(bands)),file.path(out,"land_dispersion_models.md"))
print(models); print(coefs |> filter(!term %in% base_features[-1]) |> as.data.frame()); print(bands); print(raw); print(dsum); print(ilsum)
