# EXPLORATORY / ILLUSTRATIVE — outside the canonical rebuild; supports linked research notes.
# Purpose: Estimate and compare predicted project sizes for candidate Chicago sites.
# Inputs (observed/estimated/assumed): Observed project sizes and estimated model coefficients; size-choice rules are assumptions.
# Outputs: Size prediction and comparison CSVs.
# Pipeline position: no automatic rebuild stage; run manually to reproduce the linked exploratory analysis.
# Documentation: profitability/revised/README.md; see prototypes/missing_middle/README.md for dependencies and order.
# Run from repository root: Rscript prototypes/missing_middle/profitability/revised/size.R

# Given activity, estimate building-size probabilities from 2021-23.
# Compare a capacity-only choice rule and a rule that also values surplus.
suppressPackageStartupMessages(library(data.table))
out <- "prototypes/missing_middle/profitability/revised/"
d <- readRDS("data/cache/middle_profit/revised.rds")
x <- d$x
m <- d$m
test <- which(!x$early)
term <- function(v) asinh(pmax(-2e6,pmin(2e6,v))/1e5)
x[,score:=term(revised)]
fit <- fread(paste0(out,"coefficients.csv"))[model=="revised"]
mm <- model.matrix(~vacant+log(lot_sf)+factor(cap)+log(site)+score,x[test])
stopifnot(identical(colnames(mm),fit$term))
prob <- 1-(1-plogis(as.numeric(mm%*%fit$estimate)))^(2/3)
stopifnot(abs(sum(prob)-fread(paste0(out,"temporal.csv"))[model=="revised" & sample=="all",expected])<1e-6)
possible <- is.finite(m)
has <- rowSums(possible)>0
train <- which(between(x$before,1,6))
train <- train[possible[cbind(train,x$before[train])]]
actual <- x$after[test]
valid <- which(between(actual,1,6))
fits <- valid[possible[cbind(test[valid],actual[valid])]]
# Conditional logit, utility relative to the best feasible option. Include an
# indicator for using all capacity and size intercepts. Reference is one unit.
room <- rowSums(possible)
choice <- function(par,idx) {
  top <- x$revised[idx]
  v <- m[idx,,drop=FALSE]
  delta <- asinh((v-top)/1e5)
  delta[!is.finite(delta)] <- 0
  u <- matrix(c(0,par[1:5]),length(idx),6,byrow=TRUE)+
       par[6]*(outer(room[idx],1:6,"=="))+if(length(par)==7) par[7]*delta else 0
  u[!possible[idx,,drop=FALSE]] <- -Inf
  a <- exp(u)
  a/pmax(rowSums(a),1e-100)
}
predict_size <- function(k) {
  obj <- function(par) {
    p <- choice(par,train)
    -sum(log(pmax(1e-20,p[cbind(seq_along(train),x$before[train])])))
  }
  est <- optim(rep(0,k),obj,method="BFGS")
  stopifnot(est$convergence==0)
  if(k==7) saveRDS(est$par,"data/cache/middle_profit/size_fit.rds")
  print(est$par)
  choice(est$par,test)
}
plain <- predict_size(6)
econ <- predict_size(7)
stopifnot(max(abs(rowSums(econ)-has[test]))<1e-7)
summary_size <- function(p) {
  top <- max.col(p,ties.method="first")
  top[!has[test]] <- 0L
  i <- which(actual>=2 & actual<=6)
  data.table(one_to_six=length(valid),correct=sum(top[valid]==actual[valid]),
      multi=length(i),multi_correct=sum(top[i]==actual[i]),within_limits=length(fits),
      loss=-sum(log(p[cbind(fits,actual[fits])])))
}
stats <- rbindlist(list(capacity=summary_size(plain),with_profit=summary_size(econ)),idcol="model")
print(stats)
fwrite(stats,paste0(out,"size_scores.csv"))
pred <- data.table(units=1:6,actual_sites=tabulate(actual,6),
                    expected_sites=colSums(prob*econ),capacity_sites=colSums(prob*plain))
print(pred)
print(c(unknown=sum(prob[!has[test]]),expected_homes=sum(pred$units*pred$expected_sites),
        actual_homes=sum(pred$units*pred$actual_sites)))
fwrite(pred,paste0(out,"size_distribution.csv"))
# Keep probability mass on infeasible designs separate rather than
# assigning them to a house. Permits for 7+ units are outside the menu.
stopifnot(abs(sum(pred$expected_sites)+sum(prob[!has[test]])-sum(prob))<1e-6)
fwrite(data.table(sites=sum(actual>0),estimated=sum(prob),outside_menu=sum(actual>6),
     unknown_design=sum(prob[!has[test]]),observed_1_6=sum(actual[valid]),
     expected_1_6=sum(pred$units*pred$expected_sites)),paste0(out,"totals.csv"))
# Direct comparability to the prior house-versus-multifamily test.
other <- fread("data/cache/middle_profit/existing.csv",colClasses=c(pin10="character"))
stopifnot(identical(other$pin10,x$pin10[test]))
idx <- valid[possible[test[valid],1] & rowSums(possible[test[valid],2:6])>0]
previous <- as.matrix(other[idx,paste0("surplus_",1:6),with=FALSE])
compare <- function(u) {
  gap <- do.call(pmax,as.data.frame(u[,2:6]))-u[,1]
  y <- actual[idx]>1
  data.table(sites=length(y),actual_multi=sum(y),multi_chosen=sum(gap>0),
             correct=sum((gap>0)==y),auc=(sum(rank(gap)[y])-sum(y)*(sum(y)+1)/2)/(sum(y)*sum(!y)))
}
mult <- rbindlist(list(original=compare(previous),revised=compare(m[test[idx],])),idcol="model")
print(mult)
fwrite(mult,paste0(out,"house_vs_multi.csv"))
hist_probs <- readRDS("data/cache/middle_profit/history_probs.rds")
combined <- rbindlist(lapply(c(list(revised=prob),hist_probs),function(p) {
  n <- colSums(p*econ)
  stopifnot(abs(sum(n)+sum(p[!has[test]])-sum(p))<1e-6)
  data.table(units=1:6,observed=tabulate(actual,6),expected=n,expected_homes=n*(1:6))
}),idcol="model")
print(combined[,.(estimated=sum(expected_homes)),by=model])
fwrite(combined,paste0(out,"combined_sizes.csv"))
