# EXPLORATORY / ILLUSTRATIVE — outside the canonical rebuild; supports linked research notes.
# Purpose: Evaluate predicted development probabilities and calibration diagnostics.
# Inputs (observed/estimated/assumed): Observed active/inactive site labels and estimated probabilities; metrics and folds are model choices.
# Outputs: Probability and calibration diagnostic tables.
# Pipeline position: no automatic rebuild stage; run manually to reproduce the linked exploratory analysis.
# Documentation: profitability/revised/README.md; see prototypes/missing_middle/README.md for dependencies and order.
# Run from repository root: Rscript prototypes/missing_middle/profitability/revised/probability.R

suppressPackageStartupMessages(library(data.table))
setDTthreads(4)
out <- "prototypes/missing_middle/profitability/revised/"
d <- readRDS("data/cache/middle_profit/revised.rds")
x <- d$x
m <- d$m
test <- which(!x$early)
set.seed(20261218)
tr <- sort(unique(x$tract[test]))
folds <- sample(rep(1:5,length.out=length(tr)))
term <- function(v) asinh(pmax(-2e6,pmin(2e6,v))/1e5)
x[, `:=`(prior=as.integer(before>0),active=as.integer(after>0),fold=folds[match(tract,tr)],
        old=term(original),score=term(revised))]
stopifnot(!anyNA(x$fold[test]))
# Hold back all 2024-25 outcomes. The only time adjustment assumes a
# constant annual probability of first development over a 3 vs 2 year window.
specs <- list(site=prior~vacant+log(lot_sf)+factor(cap)+log(site),
    original=prior~vacant+log(lot_sf)+factor(cap)+log(site)+old,
    revised=prior~vacant+log(lot_sf)+factor(cap)+log(site)+score,
    interaction=prior~factor(cap)+vacant*(log(lot_sf)+log(site)+score))
metrics <- function(y,p) {
  n <- sum(y)
  data.table(lots=length(y),actual=n,expected=sum(p),
    auc=(sum(frank(p)[y==1])-n*(n+1)/2)/(n*(length(y)-n)),
    capture=sum(y[frank(-p)<=length(y)*.1])/n,
    loss=-sum(y*log(p)+(1-y)*log1p(-p)))
}
pred <- list()
coef_table <- list()
for(k in names(specs)) {
  fit <- glm(specs[[k]],family=binomial(),data=x)
  stopifnot(fit$converged)
  coef_table[[k]] <- data.table(term=names(coef(fit)),estimate=coef(fit))
  pred[[k]] <- 1-(1-fitted(fit)[test])^(2/3)
}
fwrite(rbindlist(coef_table,idcol="model"),paste0(out,"coefficients.csv"))
z <- x[test]
summary_scores <- function(pred) rbindlist(lapply(pred,function(p) {
  stopifnot(all(p>0 & p<1))
  rbindlist(list(all=metrics(z$active,p),house=metrics(z$active[!z$vacant],p[!z$vacant]),
                 vacant=metrics(z$active[z$vacant],p[z$vacant])),idcol="sample")
}),idcol="model")
temporal <- summary_scores(pred)
print(temporal[sample=="all"])
fwrite(temporal,paste0(out,"temporal.csv"))
z[, `:=`(prob=pred$revised,decile=ceiling(frank(pred$revised)*10/.N))]
cal <- z[,.(lots=.N,expected=sum(prob),actual=sum(active),mean_probability=mean(prob),rate=mean(active)),by=decile][order(decile)]
print(cal)
fwrite(cal,paste0(out,"calibration.csv"))
fwrite(z[,.(prob=sum(prob),actual=sum(active),rate=mean(active),lots=.N),
    by=.(use,margin=cut(revised,c(-Inf,-250000,-100000,0,100000,250000,Inf),include.lowest=TRUE))],
    paste0(out,"by_margin.csv"))
# Same geographic test as first model. Training uses the other four
# folds' 2024-25 permits, so it is separate from the forward check above.
hold <- list()
for(k in c("original","revised")) {
  pp <- numeric(nrow(z))
  for(i in 1:5) {
    fit <- glm(update(specs[[k]],active~.),family=binomial(),data=z[fold!=i])
    stopifnot(fit$converged)
    pp[z$fold==i] <- predict(fit,newdata=z[fold==i],type="response")
  }
  hold[[k]] <- pp
}
geo <- summary_scores(hold)
print(geo[sample=="all"])
fwrite(geo,paste0(out,"geographic.csv"))
prev <- fread("prototypes/missing_middle/profitability/validation.csv")[sample=="all" & model=="p_full"]
stopifnot(abs(geo[sample=="all" & model=="original",auc]-prev$auc)<1e-6)
# Compare changes in loss with a paired tract bootstrap conditional on scores.
loss <- function(p) -z$active*log(p)-(1-z$active)*log1p(-p)
check <- function(d) {
  delta <- data.table(tract=z$tract,difference=loss(d$original)-loss(d$revised))[,.(gain=sum(difference)),by=tract]
  bs <- replicate(1000,sum(sample(delta$gain,replace=TRUE)))
  data.table(saved=sum(delta$gain),lo=quantile(bs,.025),hi=quantile(bs,.975))
}
set.seed(20261218)
diffs <- rbindlist(list(temporal=check(pred),geographic=check(hold)),idcol="method")
print(diffs)
fwrite(diffs,paste0(out,"loss_change.csv"))
stopifnot(sum(cal$actual)==570,abs(sum(cal$expected)-sum(pred$revised))<1e-6)
