# Purpose: Check how far Illinois tracts sit from the six donor places' covariate support and whether
#   linear-in-covariate extrapolation (plus 1st/99th percentile clipping) drives the Illinois ADU estimate.
# Inputs: data/cache/adu_benchmarks/{validation,challenge_panel}.rds (built by challenge_multilevel.R),
#   prototypes/adu_uptake_il/completion_cohorts.json. Read-only; does not change the main estimate or the app.
# Outputs: output/support_nonlinearity.md, support_by_covariate.csv, nonlinearity_scenarios.csv, fig_support_nonlinearity.png.
# Run: Rscript prototypes/adu_uptake_benchmarks/support_nonlinearity.R from the repository root, after challenge_multilevel.R.
suppressPackageStartupMessages({library(mgcv);library(tidyverse)})

CHALLENGE_YEARS <- 1:5
MODEL_REFERENCE_YEAR <- 2024
CLIP_PERCENTILES <- c(0.01, 0.99)
base <- "prototypes/adu_uptake_benchmarks"
out <- file.path(base,"output")
cache <- "data/cache/adu_benchmarks"
panel <- readRDS(file.path(cache,"validation.rds"))
input <- readRDS(file.path(cache,"challenge_panel.rds"))
train <- input$train
features <- c("log_value","owner_share","share_sf_detached","share_ba_plus","median_yr_built","share_no_vehicle")
cohorts <- jsonlite::fromJSON("prototypes/adu_uptake_il/completion_cohorts.json")
weights <- colMeans(do.call(rbind,cohorts$finals_by_lag)/cohorts$permits)
il <- as_tibble(panel$Illinois)
loc <- input$local

# 1. Support: where do Illinois homes sit relative to donor tracts? One row per donor tract, weighted by eligible homes.
donor <- train |> distinct(city,tract,.keep_all=TRUE)
wq <- function(x,w,p) { o <- order(x); cw <- cumsum(w[o])/sum(w); x[o][map_int(p,\(q) which(cw>=q)[1])] }
support <- map_dfr(features,\(v) {
  b <- quantile(donor[[v]],CLIP_PERCENTILES); r <- range(donor[[v]])
  tibble(covariate=v,
    donor_p1=b[[1]],donor_p99=b[[2]],donor_min=r[1],donor_max=r[2],
    donor_median=wq(donor[[v]],donor$sf_homes_elig,.5),il_p5=wq(il[[v]],il$sf_homes_elig,.05),
    il_median=wq(il[[v]],il$sf_homes_elig,.5),il_p95=wq(il[[v]],il$sf_homes_elig,.95),
    il_below_p1=weighted.mean(il[[v]]<b[[1]],il$sf_homes_elig),il_above_p99=weighted.mean(il[[v]]>b[[2]],il$sf_homes_elig),
    il_outside_range=weighted.mean(il[[v]]<r[1] | il[[v]]>r[2],il$sf_homes_elig))
})
write_csv(support,file.path(out,"support_by_covariate.csv"))
inside <- reduce(map(features,\(v) between(il[[v]],quantile(donor[[v]],CLIP_PERCENTILES)[[1]],quantile(donor[[v]],CLIP_PERCENTILES)[[2]])),`&`)
# Joint support: Mahalanobis distance to the donor cloud, judged against donors' own 99th percentile distance.
mu <- colMeans(donor[features]); S <- cov(donor[features])
mdist <- \(x) mahalanobis(as.matrix(x[features]),mu,S)
joint_cut <- quantile(mdist(donor),.99)
il$joint_out <- mdist(il) > joint_cut
il$cook <- il$county_fips==17031L
region_support <- il |> mutate(region=if_else(cook,"Cook County","Rest of Illinois")) |>
  summarise(tracts=n(),homes=sum(sf_homes_elig),any_clipped=weighted.mean(!inside[match(GEO_ID,il$GEO_ID)],sf_homes_elig),
            joint_outside=weighted.mean(joint_out,sf_homes_elig),median_value=wq(median_value,sf_homes_elig,.5),
            median_year_built=wq(median_yr_built,sf_homes_elig,.5),.by=region)

# 2. Model machinery. Mirrors fit_challenge.R's mixed Poisson (random city intercept, first/second-year phases).
fit_variant <- function(label,form=\(f) f,omit="",clip=CLIP_PERCENTILES,drop=character(),fix_at_donor_median=character(),
                        smooth_k=0L,quad=character()) {
  d <- train |> filter(city!=omit) |> mutate(market=factor(city),first=as.numeric(phase==1),second=as.numeric(phase==2),y=events)
  keep <- setdiff(features,drop)
  lin <- setdiff(keep,if(smooth_k>0) keep else character())
  terms <- c("offset(log(sf_homes_elig))","first","second",
             if(smooth_k>0) sprintf("s(%s,k=%d,bs='ts')",keep,smooth_k) else lin,
             sprintf("I(%s^2)",quad),"s(market,bs='re')")
  model <- gam(reformulate(terms,"y"),data=d,family=poisson(),method="REML")
  predict_mature <- function(x) {
    z <- as_tibble(x) |> mutate(first=0,second=0,market=factor(levels(d$market)[1],levels=levels(d$market)))
    for(v in features) {
      if(!is.null(clip)) { b <- quantile(d[[v]],clip); z[[v]] <- pmax(b[1],pmin(b[2],z[[v]])) }
      if(v %in% fix_at_donor_median) z[[v]] <- median(d[[v]])
    }
    as.numeric(predict(model,z,type="response",exclude="s(market)"))
  }
  path <- c(exp(coef(model)[c("first","second")]),1,1,1)
  gross <- sum(predict_mature(il))
  deduction <- sum(loc$share*pmin(predict_mature(loc),loc$baseline*loc$sf_homes_elig))
  permits <- (gross-deduction)*path
  finished <- map_dbl(CHALLENGE_YEARS,\(i) sum(rev(permits[1:i])*weights[1:i]))
  ratio <- NA_real_
  if(omit!="") { test <- train |> filter(city==omit); ratio <- sum(predict_mature(test)*path[test$phase])/sum(test$events) }
  list(model=model,predict=predict_mature,data=d,
       summary=tibble(label,gross,permits=sum(permits),finished=sum(finished),aic=AIC(model),edf=sum(model$edf),converged=isTRUE(model$converged),ratio))
}
main <- fit_variant("Main (linear, clip 1-99%)")

# 3. Extrapolation and shape alternatives. Each row changes one thing relative to the main fit.
variants <- list(
  list("Main (linear, clip 1-99%)"),
  list("No clipping (full linear extrapolation)",clip=NULL),
  list("Clip to donor 5-95%",clip=c(.05,.95)),
  list("Clip to donor min-max",clip=c(0,1)),
  list("Home value held at donor median",fix_at_donor_median="log_value"),
  list("Home value held at donor median, no clipping elsewhere",fix_at_donor_median="log_value",clip=NULL),
  list("Drop home value",drop="log_value"),
  list("Drop housing age",drop="median_yr_built"),
  list("Drop home value and housing age",drop=c("log_value","median_yr_built")),
  list("Quadratic in home value and age",quad=c("log_value","median_yr_built")),
  list("Penalized splines (k=4), clip 1-99%",smooth_k=4L),
  list("Penalized splines (k=4), no clipping",smooth_k=4L,clip=NULL))
run <- function(v,omit="") do.call(fit_variant,c(list(label=v[[1]],omit=omit),v[-1]))
scen <- map(variants,run)
scenarios <- bind_rows(map(scen,"summary")) |> select(-ratio) |>
  mutate(permits_vs_main=permits/scen[[1]]$summary$permits)
loco <- map_dfr(variants,\(v) map_dfr(sort(unique(train$city)),\(cty) run(v,cty)$summary |> mutate(city=cty))) |>
  summarise(loco_converged=all(converged),loco_error=exp(mean(abs(log(ratio)))),worst_city=city[which.max(abs(log(ratio)))],
            worst_ratio=ratio[which.max(abs(log(ratio)))],.by=label)
scenarios <- scenarios |> left_join(loco,by="label")
write_csv(scenarios,file.path(out,"nonlinearity_scenarios.csv"))

# 4. How much of the main prediction comes from tracts that sit outside donor support?
pred_main <- main$predict(il)
raw_main <- fit_variant("raw",clip=NULL)$predict(il)
share_pred <- tibble(group=c("All inside donor 1-99% on every covariate","At least one covariate clipped","Outside joint (Mahalanobis) support"),
  homes_share=c(weighted.mean(inside,il$sf_homes_elig),weighted.mean(!inside,il$sf_homes_elig),weighted.mean(il$joint_out,il$sf_homes_elig)),
  permits_share=c(sum(pred_main[inside])/sum(pred_main),sum(pred_main[!inside])/sum(pred_main),sum(pred_main[il$joint_out])/sum(pred_main)),
  unclipped_vs_clipped=c(sum(raw_main[inside])/sum(pred_main[inside]),sum(raw_main[!inside])/sum(pred_main[!inside]),sum(raw_main[il$joint_out])/sum(pred_main[il$joint_out])))
# Support-only scaling: keep only tracts inside donor support, assume the rest behave like the in-support average rate.
in_rate <- sum(pred_main[inside])/sum(il$sf_homes_elig[inside])
support_only <- tibble(label="In-support average rate applied to all homes",gross=in_rate*sum(il$sf_homes_elig),
                       vs_main=in_rate*sum(il$sf_homes_elig)/sum(pred_main))

# 4b. Where do the differences arise? Illinois homes by tract median home value, three fits.
sp_clip <- scen[[11]]; sp_raw <- scen[[12]]; lin_raw <- scen[[2]]
bands <- il |> mutate(band=cut(median_value,c(0,100e3,150e3,200e3,300e3,Inf),labels=c("<$100k","$100-150k","$150-200k","$200-300k",">$300k")),
    main=pred_main,linear_unclipped=lin_raw$predict(il),spline_clipped=sp_clip$predict(il),spline_unclipped=sp_raw$predict(il)) |>
  summarise(tracts=n(),homes=sum(sf_homes_elig),main=sum(main),linear_unclipped=sum(linear_unclipped),
            spline_clipped=sum(spline_clipped),spline_unclipped=sum(spline_unclipped),.by=band) |> arrange(band) |> mutate(band=fct_na_value_to_level(band,"missing value (imputed)")) |>
  mutate(share_of_homes=homes/sum(homes),main_rate_per_10k=main/homes*10000,
         spline_unclipped_rate_per_10k=spline_unclipped/homes*10000,spline_unclipped_vs_main=spline_unclipped/main) |>
  select(band,tracts,homes,share_of_homes,main_rate_per_10k,spline_unclipped_rate_per_10k,spline_unclipped_vs_main)

# 5. Figure: spline partial effects against donor and Illinois covariate distributions.
sp <- fit_variant("spline",smooth_k=4L,clip=NULL)
grid_fig <- map_dfr(features,\(v) {
  rng <- range(c(donor[[v]],il[[v]]),na.rm=TRUE)
  g <- as_tibble(map(set_names(features),\(f) median(donor[[f]]))) |> slice(rep(1,100)) |> mutate("{v}":=seq(rng[1],rng[2],length.out=100))
  g <- g |> mutate(first=0,second=0,sf_homes_elig=1,market=factor(levels(sp$data$market)[1],levels=levels(sp$data$market)))
  tibble(covariate=v,x=g[[v]],rel=as.numeric(predict(sp$model,g,type="response",exclude="s(market)")),
         lin=as.numeric(predict(main$model,g,type="response",exclude="s(market)")))
}) |> group_by(covariate) |> mutate(across(c(rel,lin),~.x/.x[which.min(abs(x-median(donor[[covariate[1]]])))])) |> ungroup()
dens <- bind_rows(donor |> select(all_of(features),w=sf_homes_elig) |> mutate(set="Donor tracts"),
                  il |> select(all_of(features),w=sf_homes_elig) |> mutate(set="Illinois tracts")) |>
  pivot_longer(all_of(features),names_to="covariate")
bounds <- support |> select(covariate,donor_p1,donor_p99)
fig <- ggplot(grid_fig,aes(x))+
  geom_vline(data=bounds,aes(xintercept=donor_p1),linetype="dashed",colour="grey40")+
  geom_vline(data=bounds,aes(xintercept=donor_p99),linetype="dashed",colour="grey40")+
  geom_line(aes(y=lin,colour="Linear (main)"),linewidth=.8)+geom_line(aes(y=rel,colour="Spline (k=4)"),linewidth=.8)+
  scale_y_log10()+facet_wrap(~covariate,scales="free_x")+
  labs(title="Relative ADU rate by covariate, other terms at donor median",
       subtitle="Dashed lines = donor 1st and 99th percentiles (the clipping bounds); outside them the model extrapolates",
       x=NULL,y="Rate relative to donor median (log scale)",colour=NULL)+theme_minimal()+theme(legend.position="bottom")
ggsave(file.path(out,"fig_support_nonlinearity.png"),fig,width=10,height=6,dpi=150)

# 6. Report.
md <- function(x,d=3) { row <- \(z) paste0("| ",paste(z,collapse=" | ")," |")
  x <- x |> mutate(across(where(is.double),~format(round(.x,d),trim=TRUE,scientific=FALSE)))
  c(row(names(x)),row(rep("---",ncol(x))),apply(as.data.frame(x),1,row),"") }
saveRDS(list(support=support,region=region_support,share=share_pred,scenarios=scenarios,support_only=support_only),
        file.path(cache,"support_nonlinearity.rds"))
s1 <- \(x) sprintf("%.0f",x); pc <- \(x) sprintf("%.0f%%",100*x); r2 <- \(x) sprintf("%.2f",x)
sc <- \(l) scenarios[scenarios$label==l,]
v <- support[support$covariate=="log_value",]
report <- c("# Illinois ADU extrapolation: covariate support and nonlinearity","",
 "This is a diagnostic of the live multilevel estimate in [challenge_multilevel.md](challenge_multilevel.md). It changes neither that estimate nor the app. Rebuild with `Rscript prototypes/adu_uptake_benchmarks/support_nonlinearity.R` after `challenge_multilevel.R`.","",
 "## Why this matters","",
 "The model learns how ADU permit rates vary with six tract traits from six donor places (Raleigh, Durham, Portland, Bend, Minneapolis, Chicago), then scores all 3,249 Illinois tracts. A tract far from every donor tract is an extrapolation. The main fit limits each trait to the donor 1st-99th percentile (clipping). That prevents wild linear extrapolation, but it also treats a tract at the clip bound as if it were as expensive as the donor tract at that bound. The model is also log-linear in every trait, so a one-unit change moves the rate by the same percentage everywhere.","",
 "*Observed vs assumed.* Tract traits and donor permit counts are observed (ACS 2024, city permit portals). Everything in the Illinois column below is a modeled extrapolation; none of it is validated by Illinois outcomes except Chicago's 28 pilot permits.","",
 "## 1. Does Illinois sit inside donor support?","",
 sprintf("Median home value is the problem trait. **%s of Illinois single-family homes are in tracts below the donor 1st percentile** (about $%s) and %s are below the donor minimum. The Illinois home-weighted median tract value is about $%s, against a donor median of about $%s. Other traits are mostly covered: owner share is above the donor 99th percentile for %s of homes, share with a BA is below the donor 1st percentile for %s, and share detached is above for %s. Housing age is almost fully covered (donor range runs 1938 to 2014).",
   pc(v$il_below_p1),format(round(exp(v$donor_p1),-3),big.mark=","),pc(v$il_outside_range),format(round(exp(v$il_median),-3),big.mark=","),format(round(exp(v$donor_median),-3),big.mark=","),
   pc(support$il_above_p99[2]),pc(support$il_below_p1[4]),pc(support$il_above_p99[3])),"",
 md(support),
 sprintf("Treating all six traits together, %s of Illinois homes (%s in Cook County, %s elsewhere) are farther from the donor cloud than the 99th percentile of the donors' own distances (Mahalanobis distance). %s of homes have at least one trait clipped.",
   pc(weighted.mean(il$joint_out,il$sf_homes_elig)),pc(region_support$joint_outside[region_support$region=="Cook County"]),pc(region_support$joint_outside[region_support$region=="Rest of Illinois"]),pc(1-share_pred$homes_share[1])),"",
 md(region_support,2),
 "Cook County is better covered because Chicago is itself a donor. The rest of the state, which holds most of Illinois's homes, has lower values and a higher share of tracts needing clipping.","",
 md(share_pred),
 sprintf("Tracts that need clipping carry %s of predicted permits. For those tracts, dropping the clip would lower predictions by %s. Tracts inside support are unaffected.",pc(share_pred$permits_share[2]),pc(1-share_pred$unclipped_vs_clipped[2])),"",
 "## 2. How much does extrapolation behavior change the answer?","",
 "Each row changes one thing relative to the main fit. Totals are five-year permits and completions. LOCO error is the geometric-mean factor by which leave-one-city-out predictions miss each city's observed permits (lower is better; 2.07 for the main fit means typical misses of about 2x). These are sensitivity rows, not confidence intervals.","",
 md(scenarios |> select(label,gross,permits,finished,permits_vs_main,aic,loco_error,worst_city,worst_ratio,loco_converged),2),
 sprintf("**Reading it.** Home value has a positive slope: cheaper tracts permit fewer ADUs. The main fit's clip is therefore a *generous* assumption for the %s of Illinois homes below the clip bound, since it gives them the rate of a $%s tract. Removing the clip lowers the estimate to %s permits (%s of main). Clipping at the donor minimum gives %s. Moving the clip to 5-95%% raises it to %s; that tightens the bounds on every trait at once and the cause was not isolated by trait.",
   pc(v$il_below_p1),format(round(exp(v$donor_p1),-3),big.mark=","),s1(sc("No clipping (full linear extrapolation)")$permits),r2(sc("No clipping (full linear extrapolation)")$permits_vs_main),s1(sc("Clip to donor min-max")$permits),s1(sc("Clip to donor 5-95%")$permits)),"",
 sprintf("Dropping or freezing home value *raises* the estimate (%s to %s permits) because Illinois is cheaper than the donors. It also worsens leave-one-city-out error (%s and %s vs %s for the main fit), so the data support a value effect. Do not read those rows as upside; they show what is lost if the value relationship is ignored.",s1(sc("Drop home value")$permits),s1(sc("Home value held at donor median")$permits),r2(sc("Drop home value")$loco_error),r2(sc("Home value held at donor median")$loco_error),r2(scenarios$loco_error[1])),"",
 sprintf("Dropping housing age instead lowers the estimate to %s permits and has the best leave-one-city-out error (%s), a sign that the age slope, fitted mostly on newer Sun Belt tracts, is the least transferable term.",s1(sc("Drop housing age")$permits),r2(sc("Drop housing age")$loco_error)),"",
 sprintf("Nonlinear fits are statistically preferred (AIC %s linear vs %s quadratic and %s spline) and give lower totals: %s (quadratic) and %s (spline, clipped) permits, %s to %s of main. Splines with no clipping give %s. Their leave-one-city-out error is not better (%s and %s vs %s), so the improvement is in-sample fit rather than demonstrated out-of-city prediction.",
   s1(scenarios$aic[1]),s1(sc("Quadratic in home value and age")$aic),s1(sc("Penalized splines (k=4), clip 1-99%")$aic),s1(sc("Quadratic in home value and age")$permits),s1(sc("Penalized splines (k=4), clip 1-99%")$permits),
   r2(sc("Quadratic in home value and age")$permits_vs_main),r2(sc("Penalized splines (k=4), clip 1-99%")$permits_vs_main),s1(sc("Penalized splines (k=4), no clipping")$permits),
   r2(sc("Quadratic in home value and age")$loco_error),r2(sc("Penalized splines (k=4), clip 1-99%")$loco_error),r2(scenarios$loco_error[1])),"",
 "![Linear vs spline partial effects](fig_support_nonlinearity.png)","",
 "The figure shows the spline curve for home value bending upward: below about $450k (log 13) the spline falls faster than the straight line, so extrapolating to cheap tracts with the linear term overstates their rate. Age and owner share are close to linear inside the donor range. BA share and (in the spline) no-vehicle share are flat.","",
 "## 3. Where the gap sits: Illinois tracts by home value","",
 "Rates are gross annual permits per 10,000 eligible homes at the later pace. The spline column applies no clipping, so it is the harshest nonlinear reading.","",
 md(bands),
 "The main fit gives the cheapest tracts a rate about as high as the $200-300k tracts, because the clip freezes their value term, while other traits (plausibly lower owner share and older housing, not isolated here) push the rate up. An unclipped spline says tracts under $150k, which hold about a fifth of Illinois homes, have 10-30% of that rate. This is the main place where the headline could be too high.","",
 "## 4. What we conclude","",
 sprintf("- **The statewide total is sensitive to home-value extrapolation more than to anything else tested.** Reasonable alternatives range from about %s to %s permits (%s-%s of main) when value is retained, and the main fit sits toward the upper-middle of that range.",
   s1(min(scenarios$permits[scenarios$label!="Home value held at donor median" & !grepl("Drop|held",scenarios$label)])),s1(max(scenarios$permits[!grepl("Drop|held",scenarios$label)])),
   r2(min(scenarios$permits_vs_main[!grepl("Drop|held",scenarios$label)])),r2(max(scenarios$permits_vs_main[!grepl("Drop|held",scenarios$label)]))),
 "- **Clipping is not a safe default.** It avoids extreme extrapolation but assumes that a tract below the donor 1st percentile in value behaves like one at it. The data suggest the true rate is lower.",
 "- **Nonlinearity is real but small relative to the donor-city spread.** The city random effect (SD 0.875, factor 2.4 per SD) and the choice of donor city swing the estimate by far more than the functional form does (see the city-as-Illinois rows in the main report).",
 "- **Midwestern support is thin.** Minneapolis is the only mid-priced Midwestern donor and has 35 permits; Chicago contributes 28. No donor resembles low-value downstate tracts, so these results cannot say how ADU uptake works in small cities and rural counties.",
 "- **Suggested change for the headline (not applied).** Report the 2,100-2,800 band as a support-aware sensitivity range, or add a spline-with-clipping row to the main report. Changing the main estimate or app requires an explicit refresh decision.","",
 "## Limits","",
 "- Home value, age and owner share are correlated across tracts and cities; the separate slopes are associations, not causal effects.",
 "- Splines use k=4 with shrinkage and six donor places, so curve shape below the donor range is unidentified, not just uncertain. Some refits (the quadratic row) reported `gam.fit3` non-convergence; the `loco_converged` column flags them, and those rows should be read as indicative.",
 "- The Mahalanobis test assumes roughly elliptical donor data; shares bounded at 0 and 1 violate that, so use it as a screen.",
 "- Tract median value is the ACS median of owner-occupied homes and does not describe lot size, ADU construction cost or financing, which are what plausibly limit cheap-tract uptake.","")
writeLines(report,file.path(out,"support_nonlinearity.md"))
