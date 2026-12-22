# EXPLORATORY / ILLUSTRATIVE — outside the canonical rebuild; supports linked research notes.
# Purpose: Fit/check historical sales and development outcomes for the revised profitability model.
# Inputs (observed/estimated/assumed): Observed historical Chicago sales and outcomes; spatial-neighbor construction and model forms are choices.
# Outputs: Historical model diagnostics/CSV outputs.
# Pipeline position: no automatic rebuild stage; run manually to reproduce the linked exploratory analysis.
# Documentation: profitability/revised/README.md; see prototypes/missing_middle/README.md for dependencies and order.
# Run from repository root: Rscript prototypes/missing_middle/profitability/revised/history.R

# Exploratory check: does pre-period activity help beyond profit?
suppressPackageStartupMessages({library(tidyverse);library(data.table)})
source("prototypes/tod_il/chicago_units.R")
out <- "prototypes/missing_middle/profitability/revised/"
cache <- "data/cache/middle_profit/"
raw <- as.data.table(jsonlite::fromJSON("data/raw/chicago_permits/new_construction_2017_2026.json"))
h <- raw[substr(issue_date,1,4)<"2021",.(lat=as.numeric(latitude),lon=as.numeric(longitude),
       units=text_units(work_description),street_number,street_name,street_direction)]
h <- unique(h[is.finite(lat)&is.finite(lon)&between(units,1,6)],by=c("street_number","street_direction","street_name"))
print(h[,.N,by=units])
xy <- function(d) cbind(d$lon*83,d$lat*111)
d <- readRDS(paste0(cache,"revised.rds"))
x <- d$x
pts <- unique(x[,.(block,lon,lat)])
# Distance to the fifth prior permit is less sensitive to a single match.
near <- function(k) log(FNN::get.knnx(xy(k),xy(pts),k=5)$nn.dist[,5]+.05)
pts[, `:=`(one_dist=near(h[units==1]),multi_dist=near(h[units>1]))]
x[pts,on="block",`:=`(one_dist=i.one_dist,multi_dist=i.multi_dist)]
term <- function(v) asinh(pmax(-2e6,pmin(2e6,v))/1e5)
x[, `:=`(score=term(revised),prior=as.integer(before>0),active=as.integer(after>0))]
test <- which(!x$early)
forms <- list(history=prior~vacant+log(lot_sf)+factor(cap)+log(site)+one_dist+multi_dist,
              combined=prior~vacant+log(lot_sf)+factor(cap)+log(site)+one_dist+multi_dist+score)
summary <- function(y,p) {
  n <- sum(y)
  data.table(sites=length(y),actual=n,expected=sum(p),
    auc=(sum(frank(p)[y==1])-n*(n+1)/2)/(n*(length(y)-n)),
    capture=sum(y[frank(-p)<=length(y)*.1])/n,loss=-sum(y*log(p)+(1-y)*log1p(-p)))
}
results <- list()
probs <- list()
for(k in names(forms)) {
  fit <- glm(forms[[k]],data=x,family=binomial())
  stopifnot(fit$converged)
  p <- 1-(1-fitted(fit)[test])^(2/3)
  if(k=="combined") saveRDS(coef(fit),paste0(cache,"activity_fit.rds"))
  probs[[k]] <- p
  z <- x[test]
  results[[k]] <- rbindlist(list(all=summary(z$active,p),
         house=summary(z$active[!z$vacant],p[!z$vacant]),
         vacant=summary(z$active[z$vacant],p[z$vacant])),idcol="sample")
}
stats <- rbindlist(results,idcol="model")
print(stats)
fwrite(stats,paste0(out,"history.csv"))
# Conditional binary choice among active lots where either type fits.
ok <- is.finite(d$m[,1]) & rowSums(is.finite(d$m[,2:6]))>0
x[,advantage:=term(do.call(pmax,as.data.frame(d$m[,2:6]))-d$m[,1])]
z <- x[ok & !early & between(after,1,6)]
train <- x[ok & between(before,1,6)]
rules <- list(site=I(before>1)~vacant+log(lot_sf)+log(cap),
  history=I(before>1)~vacant+log(lot_sf)+log(cap)+one_dist+multi_dist,
  combined=I(before>1)~vacant+log(lot_sf)+log(cap)+one_dist+multi_dist+advantage)
choice <- rbindlist(lapply(rules,function(form) {
  model <- glm(form,family=binomial(),data=train)
  stopifnot(model$converged)
  pr <- predict(model,newdata=z,type="response")
  cbind(summary(as.integer(z$after>1),pr),correct=sum((pr>.5)==(z$after>1)))
}),idcol="model")
print(choice)
fwrite(choice,paste0(out,"history_size.csv"))
saveRDS(probs,paste0(cache,"history_probs.rds"))
set.seed(20261218)
z <- x[test]
tr <- sort(unique(z$tract))
z[,fold:=sample(rep(1:5,length.out=length(tr)))[match(tract,tr)]]
geo <- rbindlist(lapply(forms,function(form) {
  pp <- numeric(nrow(z))
  for(i in 1:5) {
    fit <- glm(update(form,active~.),family=binomial(),data=z[fold!=i])
    stopifnot(fit$converged)
    pp[z$fold==i] <- predict(fit,newdata=z[fold==i],type="response")
  }
  summary(z$active,pp)
}),idcol="model")
print(geo)
fwrite(geo,paste0(out,"history_geographic.csv"))
