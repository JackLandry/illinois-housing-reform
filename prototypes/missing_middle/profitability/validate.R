# EXPLORATORY / ILLUSTRATIVE — outside the canonical rebuild; supports linked research notes.
# Purpose: Validate predicted development feasibility against observed site outcomes.
# Inputs (observed/estimated/assumed): Observed project/permit outcomes and estimated model predictions; grouping and comparison metrics are specified in code.
# Outputs: Validation and size-accuracy tables.
# Pipeline position: no automatic rebuild stage; run manually to reproduce the linked exploratory analysis.
# Documentation: profitability/README.md; see prototypes/missing_middle/README.md for dependencies and order.
# Run from repository root: Rscript prototypes/missing_middle/profitability/validate.R

# Run after prepare.R. All input and output paths relative to repository root.
source("prototypes/missing_middle/profitability/model.R")
# Alternative condo sale proxy from newly appearing small condo parcels.
# Use nearby existing condo values at the new sales' locations as denominator.
cs <- fread(paste0(cache,"recent_condos.csv"),colClasses=c(pin10="character"))
xy <- function(d) cbind(d$lon*83,d$lat*111)
centers <- unique(x[,.(block,lon,lat,condo)])
cs[,near_resale:=centers$condo[FNN::get.knnx(xy(centers),xy(cs),k=1)$nn.index[,1]]]
premium <- median(cs$real/cs$near_resale)
cat("Small condo check:",nrow(cs),uniqueN(cs$pin10),median(cs$real),premium,"\n")
alt <- evaluate(condo_price=premium)
reform <- evaluate(reform=TRUE,export=TRUE)
stopifnot(all(reform$profit>=base$profit),all(reform$chosen<=6),
          all(reform$profit[x$allowed>1]==base$profit[x$allowed>1]))
x[, `:=`(alt_profit=alt$profit,alt_best=alt$best,alt_chosen=alt$chosen,
    reform_choice=reform$chosen,rs1=zone_group=="RS" & allowed==1)]
write_result(x[rs1==TRUE,.N,by=.(use,chosen,reform_choice)],"reform_screen")
# Conditional size test. A model which cannot fit a project gets no credit.
x[!is.finite(profit),best:=0L]
x[!is.finite(alt_profit),alt_best:=0L]
x[,fits:=observed<=capacity & fifelse(observed==1,2000,observed*a$unit_sqft)<=pmin(3,far)*lot_sf]
sizes <- function(d) d[observed>0,.(sites=.N,units=sum(observed),within_limits=sum(fits),
   single=sum(observed==1),economic=sum(best==observed),alternative=sum(alt_best==observed),
   capacity_only=sum(capacity==observed),positive=sum(chosen>0),
   positive_correct=sum(chosen==observed),multi_wins=sum(chosen>=2))]
size <- rbindlist(list(all=sizes(x),one_to_six=sizes(x[observed<=6]),within_limits=sizes(x[fits==TRUE]),
                       multi_allowed=sizes(x[capacity>1 & observed<=6]),
                       multifamily=sizes(x[between(observed,2,6)])),idcol="sample")
print(size)
write_result(size,"size_accuracy")
write_result(x[observed>0,.N,by=.(observed=pmin(7,observed),best,chosen,alt_best)],"size_counts")
# Held-out tracts. Logistic comparisons use identical rows and folds.
# Fold labels come from a fixed random partition of tracts, not outcomes.
set.seed(20261218)
tr <- sort(unique(x$tract))
x[,fold:=sample(rep(1:5,length.out=length(tr)))[match(tract,tr)]]
stopifnot(x[,uniqueN(fold),by=tract][,all(V1==1)])
x[, `:=`(p_basic=0.,p_value=0.,p_profit=0.,p_alt=0.,p_full=0.)]
term <- function(v) asinh(pmax(-2e6,pmin(2e6,v))/1e5)
x[, `:=`(score=term(profit),alt_score=term(alt_profit))]
for(f in 1:5) {
  train <- x[fold!=f]
  test <- x[fold==f]
  formulas <- list(p_basic=active~vacant+log(lot_sf)+factor(capacity),
     p_value=active~vacant+log(lot_sf)+factor(capacity)+log(site),
     p_profit=active~vacant+log(lot_sf)+factor(capacity)+score,
     p_alt=active~vacant+log(lot_sf)+factor(capacity)+alt_score,
     p_full=active~vacant+log(lot_sf)+factor(capacity)+log(site)+score)
  for(n in names(formulas)) {
    fit <- glm(formulas[[n]],family=binomial(),data=train)
    stopifnot(fit$converged)
    x[fold==f,(n):=as.numeric(predict(fit,newdata=test,type="response"))]
  }
}
validation <- function(d) {
  rbindlist(lapply(c("profit","alt_profit","p_basic","p_value","p_profit","p_alt","p_full"),function(k) {
    p <- d[[k]]; y <- d$active
    ans <- metrics(y,p)
    if(startsWith(k,"p_")) {
      stopifnot(all(p>0 & p<1))
      ans[, `:=`(expected=sum(p),logloss=-sum(y*log(p)+(1-y)*log1p(-p)))]
    }
    ans[,model:=k]
  }),fill=TRUE)
}
v <- rbindlist(list(all=validation(x),vacant=validation(x[vacant==TRUE]),
                     house=validation(x[vacant==FALSE]),local=validation(x[local==TRUE]),
                     multi_allowed=validation(x[capacity>1])),idcol="sample")
print(v[sample=="all"])
write_result(v,"validation")
report <- function(d) d[,.(lots=.N,active=sum(active),all_routes=sum(all_units>0),homes=sum(observed),
    profit_positive=sum(chosen>0),active_positive=sum(active*(chosen>0)),predicted_homes=sum(chosen),
    alternative_positive=sum(alt_chosen>0),alternative_hits=sum(active*(alt_chosen>0)),
    economic_multi=sum(chosen>1),actual_multi=sum(observed>1))]
write_result(rbindlist(list(all=report(x),vacant=report(x[vacant==TRUE]),house=report(x[vacant==FALSE]),
   local=report(x[local==TRUE]),nonlocal=report(x[local==FALSE]),rs1=report(x[rs1==TRUE])),idcol="sample"),"screen")
write_result(x[,.(lots=.N,active=sum(active),rate=mean(active),expected=sum(p_full)),by=.(use,
    margin=cut(profit,c(-Inf,-250000,-100000,0,100000,250000,Inf),include.lowest=TRUE))],"rates")
write_result(x[,.(actual=sum(active),basic=sum(p_basic),with_profit=sum(p_profit),full=sum(p_full)),by=fold],"folds")
# Restrict the house vs multifamily test to active sites where both prototypes fit.
# Compare best multi-unit surplus to the one-unit surplus before acquisition
# (the same acquisition cancels). Score on held-out tracts.
m <- fread(paste0(cache,"existing.csv"),select=c("pin10",paste0("surplus_",1:6)),colClasses=c(pin10="character"))
stopifnot(identical(m$pin10,x$pin10))
delta <- do.call(pmax,m[,paste0("surplus_",2:6),with=FALSE])-m$surplus_1
q <- x[between(observed,1,6) & is.finite(delta)]
q[, `:=`(multi=as.integer(observed>=2),advantage=term(delta[between(x$observed,1,6) & is.finite(delta)]))]
q[, `:=`(simple=0.,plus=0.)]
for(f in 1:5) {
  for(n in c("simple","plus")) {
    form <- if(n=="simple") multi~vacant+log(lot_sf)+log(capacity) else multi~vacant+log(lot_sf)+log(capacity)+advantage
    fit <- glm(form,data=q[fold!=f],family=binomial())
    stopifnot(fit$converged)
    q[fold==f,(n):=as.numeric(predict(fit,newdata=q[fold==f],type="response"))]
  }
}
compare <- rbindlist(lapply(c("simple","plus","advantage"),function(k) {
  p <- q[[k]]
  data.table(model=k,sites=nrow(q),multi=sum(q$multi),auc=auc(q$multi,p),
             correct=sum((p>if(k=="advantage") 0 else .5)==q$multi),
             logloss=if(k=="advantage") NA_real_ else -sum(q$multi*log(p)+(1-q$multi)*log1p(-p)))
}))
print(compare)
write_result(compare,"house_vs_multi")
# Block-bootstrap differences by tract, preserving held-out predictions.
# These intervals quantify sampling variation conditional on fitted scores.
set.seed(1012)
by_tract <- x[,.(improvement=sum(ifelse(active==1,log(p_full/p_value),log((1-p_full)/(1-p_value))))),by=tract]
boot <- replicate(1000,sum(sample(by_tract$improvement,replace=TRUE)))
print(quantile(boot,c(.025,.975)))
write_result(data.table(logloss_saved=sum(by_tract$improvement),lo=quantile(boot,.025),hi=quantile(boot,.975)),"increment")
stopifnot(abs(stress[scenario=="central",size_correct]-size[sample=="all",economic/sites])<1e-9,
          all(x$chosen<=x$capacity),all(reform$chosen[x$chosen==1 & !x$rs1]==1),
          all(x$chosen[x$profit<=0]==0),all(x$chosen[x$profit>0]>0))
