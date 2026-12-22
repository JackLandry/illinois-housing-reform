# Run from repository root after model_non_ca_adus.R.
suppressPackageStartupMessages({library(data.table); library(mgcv); library(jsonlite)})
source("prototypes/adu_uptake_benchmarks/benchmark_helpers.R")
out <- "prototypes/adu_uptake_benchmarks/output"
panels <- readRDS("data/cache/adu_benchmarks/validation.rds")
ca <- fromJSON("prototypes/adu_uptake_ca/output/ca_tract_model.json")
cols <- c("city", "year", "adu_sf", "sf_homes_elig", vars)
panels$Chicago[, `:=`(city="Chicago", adu_sf=observed)]
stopifnot(sum(panels$Chicago$adu_sf)==28, sum(panels$Chicago$sf_homes_elig)==60436,
          sum(panels$Illinois$sf_homes_elig)==3509548)
rate <- function(d) 1e4 * sum(d$adu_sf) / sum(d$sf_homes_elig)
california <- function(d) {
  eta <- unlist(ca$coef)[paste0("year_", d$year)] + ca$typical_county_effect
  for (v in vars) {
    x <- pmin(ca$clip_hi[[v]], pmax(ca$clip_lo[[v]], d[[v]]))
    eta <- eta + ca$coef[[v]] * (x-ca$mean[[v]]) / ca$sd[[v]]
  }
  1e4 * weighted.mean(exp(eta), d$sf_homes_elig)
}

# Fixed year effects and a Gaussian city intercept on the log rate.
# Typical new city has u=0 (median multiplier), never a fitted held-out effect.
fit_rate <- function(train, mixed=FALSE, slopes=vars) {
  d <- copy(train)
  d[, market := factor(city)]
  terms <- c("factor(year)", "offset(log(sf_homes_elig))")
  terms <- c(terms, slopes)
  if (mixed) terms <- c(terms, "s(market, bs='re')")
  f <- reformulate(terms, "adu_sf")
  fit <- if (mixed) gam(f, data=d, family=poisson(), method="REML") else glm(f, data=d, family=poisson())
  stopifnot(fit$converged, all(is.finite(coef(fit))))
  predict_rate <- function(target) {
    x <- copy(target)
    for (v in slopes) {
      limits <- quantile(d[[v]], c(.01,.99))
      set(x, j=v, value=pmin(limits[2],pmax(limits[1],x[[v]])))
    }
    if (mixed) {
      x[, market := factor(levels(d$market)[1], levels=levels(d$market))]
      mu <- predict(fit, x, type="response", exclude="s(market)")
    } else mu <- predict(fit, x, type="response")
    stopifnot(length(mu)==nrow(x), all(is.finite(mu)), all(mu>0))
    1e4 * sum(mu)/sum(x$sf_homes_elig)
  }
  list(predict_rate=predict_rate, coefficients=coef(fit)[slopes], sigma=if (mixed) unname(1/sqrt(fit$sp)) else NA_real_,
       effects=if (mixed) setNames(exp(tail(coef(fit), nlevels(d$market))), levels(d$market)))
}

validate <- function(end, grouped=FALSE) {
  yrs <- 2022:end
  cities <- c("Raleigh","Durham","Portland","Minneapolis",if(end==2024) "Bend")
  panel <- lapply(panels[c(cities,"Chicago","Seattle")], function(d) d[year %in% yrs, ..cols])
  stopifnot(all(vapply(panel, function(x) setequal(x$year,yrs) && all(x$sf_homes_elig>0), logical(1))))
  il <- rbindlist(lapply(yrs, function(y) copy(panels$Illinois)[, year:=y]))
  targets <- c(panel[cities],list(Chicago=panel$Chicago,Illinois=il))
  single <- lapply(panel[c(cities,"Seattle")], fit_rate)
  folds <- rbindlist(lapply(names(targets), function(target) {
    donors <- setdiff(cities,target)
    if (grouped && target %in% c("Raleigh","Durham"))
      donors <- setdiff(donors,c("Raleigh","Durham"))
    training <- rbindlist(panel[donors])
    stopifnot(!target %in% training$city)
    test <- targets[[target]]
    mixed <- fit_rate(training,TRUE)
    intercept <- fit_rate(training,TRUE,NULL)
    pooled <- fit_rate(training)
    compact <- c("log_value","median_yr_built")
    standalone <- setdiff(names(single),target)
    if (grouped) standalone <- intersect(standalone,c(donors,"Seattle"))
    pred <- c(Compact=fit_rate(training,FALSE,compact)$predict_rate(test),
              CompactMixed=fit_rate(training,TRUE,compact)$predict_rate(test),
              Median=median(vapply(panel[donors],rate,numeric(1))),
              Aggregate=rate(training), Pooled=pooled$predict_rate(test),
              Intercepts=intercept$predict_rate(test), Multilevel=mixed$predict_rate(test),
              California=california(test),
              vapply(single[standalone],function(m) m$predict_rate(test),numeric(1)))
    if (target!="Chicago") {
      # Test whether scaling a model by Chicago's actual/predicted ratio travels.
      pred <- c(pred, LocalPooled=unname(pred["Pooled"])*rate(panel$Chicago)/pooled$predict_rate(panel$Chicago),
                LocalMixed=unname(pred["Multilevel"])*rate(panel$Chicago)/mixed$predict_rate(panel$Chicago))
    }
    data.table(end=end, held_out=target, method=names(pred), predicted=unname(pred),
               observed=if(target=="Illinois") NA_real_ else rate(test),
               exposure=sum(test$sf_homes_elig), il_pooled=pooled$predict_rate(il),
               il_mixed=mixed$predict_rate(il), sigma=mixed$sigma, sigma_raw=intercept$sigma)
  }))
  folds[, ratio:=predicted/observed]
  scores <- folds[held_out %in% cities, .(n=.N, factor_error=exp(mean(abs(log(ratio)))),
                mae=mean(abs(predicted-observed)), bias=exp(mean(log(ratio))),
                worst=max(pmax(ratio,1/ratio))), by=.(end,method)][order(factor_error)]
  full <- fit_rate(rbindlist(panel[cities]), TRUE)
  training <- rbindlist(panel[cities])
  pooled <- fit_rate(training)
  outside <- sapply(vars, function(v) {
    q <- quantile(training[[v]], c(.01,.99))
    weighted.mean(il[[v]] < q[1] | il[[v]] > q[2], il$sf_homes_elig)
  })
  stopifnot(all(folds$predicted>0), !anyDuplicated(folds, by=c("held_out","method")),
            !any(folds$held_out==folds$method), all(is.finite(scores$factor_error)))
  list(folds=folds,scores=scores,effects=full$effects, cities=cities,
       slopes=data.table(variable=vars, pooled=pooled$coefficients, mixed=full$coefficients,
                         outside=outside, training_sd=sapply(training[, ..vars],sd)))
}
primary <- validate(2025)
alternate <- validate(2024)
regional <- validate(2025,TRUE)

# Keep intermediate estimates machine-readable for the Illinois pipeline.
extract_rates <- function(x) {
  r <- x$folds[held_out=="Illinois"]
  setNames(as.list(r$predicted),r$method)
}
stopifnot(primary$scores[method=="Pooled",n]==4, alternate$scores[method=="Pooled",n]==5,
          abs(primary$folds[held_out=="Chicago" & method=="California",predicted*exposure/1e4]-113.3)<.1)
export <- list(years=2022:2025, cities=primary$cities, rates=extract_rates(primary),
               factor_error=primary$scores[method=="Pooled",factor_error],
               sigma=primary$folds[held_out=="Illinois",sigma[1]],
               alternate_rates=extract_rates(alternate))
write_json(export,file.path(out,"market_calibration.json"),pretty=TRUE,auto_unbox=TRUE,digits=12)

table_md <- function(x) {
  vals <- lapply(x,function(z) if(is.integer(z)) as.character(z) else if(is.numeric(z)) sprintf("%.3f",z) else z)
  if ("end" %in% names(x)) vals$end <- as.character(x$end)
  row <- function(z) paste0("| ",paste(z,collapse=" | ")," |")
  c(row(names(x)),row(rep("---",ncol(x))),apply(as.data.frame(vals),1,row),"")
}
report <- c("# Deprecated four-city ADU validation", "",
 "Use the [five-city model](challenge_multilevel.md) for Illinois. In this earlier comparison the pooled model had the lowest average multiplicative error in both windows. It underpredicted Chicago and overpredicted Minneapolis. The multilevel fit came closer to Chicago, but its estimated variation depends strongly on Minneapolis. See the [Illinois scenarios](../../adu_uptake_il/output/summary.md) for the resulting permit and completion paths.","",
 "All rates are annual permit events per 10,000 eligible single-family homes. The [source panels](../README.md) include zero-event tract-years. Each fold drops every year of the test city before estimating coefficients and clipping bounds. Exposure is the sum of eligible home-years. These tests measure geographic transfer in the same years, not future adoption or the effect of legislation.","",
 "## Reading the comparisons","",
 "The primary score gives cities equal weight. Factor error is exp(mean(abs(log(predicted / observed)))). A perfect score is 1. MAE is mean absolute error in rates. Bias is the geometric mean ratio, above one for overprediction. Worst is the largest error factor in either direction. Single-city sources skip their own test, so compare their scores with care.","",
 "Median uses the middle donor rate. Aggregate divides all donor events by all donor exposure. Pooled fits a common Poisson regression with year effects, an exposure offset and six tract characteristics. Multilevel adds a Gaussian city intercept estimated by REML using mgcv. A new city gets zero on the log scale, the median market multiplier. Intercepts drops the six predictors. Compact and CompactMixed keep home value and housing age only. Target characteristics are clipped at the training 1st and 99th percentiles.","",
 "LocalPooled and LocalMixed multiply each prediction by the Chicago pilot observed/predicted ratio from that fold. They use Chicago outcomes, so Chicago cannot validate them. Other methods exclude Chicago from training. Named cities use standalone Poisson models refit for each window. Seattle is a multiple-ADU comparison only. California uses the existing 15-county model and matching calendar years. Its Illinois average differs from the app’s frozen 2025 rate.","",
 "Illinois projections average the same years on a fixed statewide housing stock. Interpreting this as a mature rate is an assumption. Model comparisons are exploratory and the best score was selected on these folds. The two windows overlap. Few markets, differing permit definitions and geographic mismatch limit inference.","")
for (res in list(primary,alternate)) {
  f <- res$folds
  s <- res$scores
  detail <- dcast(f,held_out+observed~method,value.var="predicted")
  held_out_index <- which(f$held_out=="Illinois")[1]
  sensitivity <- f[held_out %in% res$cities & method=="Pooled",
                   .(omitted=held_out,il_pooled,il_mixed,sigma)]
  report <- c(report,paste0("## 2022–",s$end[1]),"", table_md(s[,!"end"]),
    "### Observed and predicted rates","", "NA indicates an unavailable or in-sample comparison. Illinois has no observed statewide reform rate.","",
    table_md(detail[, .(held_out, observed, Pooled, Multilevel, LocalMixed, Median, California)]),
    "#### Other transfer rules","",table_md(detail[, .(held_out, observed, Aggregate, Intercepts, Compact, CompactMixed, LocalPooled)]),
    "#### Standalone city fits","",table_md(detail[,c("held_out","observed",res$cities,"Seattle"),with=FALSE]),
    "### Illinois sensitivity when each donor is removed","",table_md(sensitivity),
    "### Estimated market variation","",
    sprintf("The log-rate SD with neighborhood controls is %.3f (one SD multiplies the rate by %.2f). Without controls it is %.3f. These describe model variation across cities, not an Illinois confidence interval.",
      f$sigma[held_out_index], exp(f$sigma[held_out_index]),f$sigma_raw[held_out_index]),"",
    table_md(data.table(city=names(res$effects),conditional_multiplier=unname(res$effects))),
    "### Slopes and Illinois support","",
    "Log-rate coefficients use raw units. Outside is the share of Illinois homes beyond either training clipping bound before clipping. Training SD uses tract-years.","",
    table_md(res$slopes))
}
report <- c(report,"## Regional sensitivity, 2022–2025","",
 "For Raleigh and Durham tests, omit both cities from the donor pool to reduce dependence on a nearby market. Other folds are unchanged. Each city still gets one vote.","",
 table_md(regional$scores[method %in% c("Pooled","Median","Aggregate","Multilevel","LocalMixed","LocalPooled")]))
writeLines(report,file.path(out,"market_validation.md"))
