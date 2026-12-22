# EXPLORATORY / ILLUSTRATIVE — outside the canonical rebuild; supports linked research notes.
# Purpose: Compare revised Chicago development feasibility under price/cost model variants.
# Inputs (observed/estimated/assumed): Observed sales and site attributes plus estimated price/cost models; factor and masking settings are assumptions.
# Outputs: Revised comparison and screen CSVs.
# Pipeline position: no automatic rebuild stage; run manually to reproduce the linked exploratory analysis.
# Documentation: profitability/revised/README.md; see prototypes/missing_middle/README.md for dependencies and order.
# Run from repository root: Rscript prototypes/missing_middle/profitability/revised/compare.R

# Reprice all alternatives on the same original lot universe. No 2024-25
# permit is used to estimate prices, cost curves or temporal probabilities.
suppressPackageStartupMessages(library(data.table))
setDTthreads(4)
root <- "prototypes/missing_middle/profitability/"
out <- paste0(root,"revised/")
cache <- "data/cache/middle_profit/"
save_table <- function(d,name) fwrite(d,paste0(out,name,".csv"))
x <- fread(paste0(cache,"candidates.csv"),colClasses=c(pin10="character",tract="character"))
pr <- fread("data/cache/tod_il/project_lots.csv",colClasses=c(pin10="character"))[gap_m<=30]
y <- pr[,.(early=any(year<=2023),before=sum(units[year<=2023 & pathway=="by_right"]),
          after=sum(units[year>=2024 & pathway=="by_right"])),by=pin10]
x <- merge(x,y,by="pin10",all.x=TRUE)
x[is.na(early),`:=`(early=FALSE,before=0,after=0)]
s <- fread("prototypes/tod_il/output/il_tract_tod_screen.csv",colClasses=c(geoid="character"))
x <- merge(x,s[,.(tract=geoid,est_new_rent,eff_tax_rate)],by="tract",all.x=TRUE)
x[, `:=`(vacant=use=="vacant",site=assessed*adj,cap=pmin(6,allowed),area=pmin(3,far)*lot_sf)]
test <- which(!x$early)
stopifnot(!anyDuplicated(x$pin10),length(test)==321318,sum(x$after[test]>0)==570)
# Compare sales per building to nearby existing condo values. Hold out
# each matched building in turn to check the price error of candidate rules.
cs <- fread(paste0(cache,"linked_sales.csv"),colClasses=c(permit="character"))
stopifnot(!anyDuplicated(cs$doc_no))
b <- cs[,.(price=median(real),lat=median(lat),lon=median(lon),units=first(units),sales=.N),by=permit]
xy <- function(d) cbind(d$lon*83,d$lat*111)
centers <- unique(x[,.(block,lat,lon,condo)])
b[,resale:=centers$condo[FNN::get.knnx(xy(centers),xy(b),k=1)$nn.index[,1]]]
b[,ratio:=price/resale]
b[,original:=resale*1.1]
b[,pooled:=vapply(seq_len(.N),function(i) resale[i]*median(ratio[-i]),numeric(1))]
b[,curve:=vapply(seq_len(.N),function(i) {
  fit <- lm(log(price)~log(resale)+log(units),data=b[-i])
  r <- pmax(quantile(resale[-i],.05),pmin(quantile(resale[-i],.95),resale[i]))
  exp(predict(fit,newdata=data.frame(resale=r,units=units[i])))*resale[i]/r
},numeric(1))]
price_checks <- rbindlist(lapply(c("original","pooled","curve"),function(k) {
  v <- b[[k]]
  data.table(model=k,buildings=nrow(b),mae=mean(abs(v-b$price)),
     median_abs_pct=median(abs(v/b$price-1)),median_prediction=median(v),median_sale=median(b$price))
}))
print(price_checks)
save_table(price_checks,"price_checks")
save_table(b[,.(sales=sum(sales),buildings=.N,median_price=median(price),median_ratio=median(ratio)),by=units][order(units)],"sales")
price_fit <- lm(log(price)~log(resale)+log(units),data=b)
# Keep a proportional local price relationship outside the central range
# of comparables. Do not extrapolate expensive condo levels to cheap areas.
lo <- quantile(b$resale,.05); hi <- quantile(b$resale,.95)
ref <- pmin(hi,pmax(lo,x$condo))
price <- function(n) exp(predict(price_fit,newdata=data.frame(resale=ref,units=n)))*x$condo/ref
cost <- fread(paste0(out,"costs.csv"))
stopifnot(all(cost$units==1:6))
smooth <- lm(log(total)~log(units),weights=used,data=cost[units>1])
cost[,curve:=ifelse(units==1,median,exp(predict(smooth,newdata=cost))/units)]
old <- fread("prototypes/new_construction_values_il/output/cost_check.csv")[region=="Chicago" & type=="walkup_3story",hard]
cost[,original:=c(208000,rep(old,5))]
save_table(cost,"cost_curve")
print(cost)
a <- yaml::read_yaml("prototypes/tod_il/assumptions.yml")$rental
f <- yaml::read_yaml("prototypes/fee_proforma/assumptions.yml")
retain <- 1-f$for_sale$soft_cost_share_of_price-f$for_sale$profit_share_of_price
x[,rent:=12*est_new_rent*(1-a$vacancy)*(1-a$non_tax_opex_share)/(a$required_yield_on_cost+eff_tax_rate)]
profits <- function(pricing="curve",costs="curve",cost_factor=1,mask=TRUE) {
  hard <- cost[[costs]]*cost_factor+f$fees$total_per_unit
  site <- x$site+(!x$vacant)*a$teardown_demo_per_qacre
  sapply(1:6,function(n) {
    sale <- if(n==1) x$house_psf*2000 else switch(pricing,original=1.1*x$condo,
                          pooled=median(b$ratio)*x$condo,curve=price(n))
    v <- retain*sale-hard[n]
    if(n>1) v <- pmax(v,x$rent-hard[n]*(1+a$soft_cost_share_of_hard_and_fees),na.rm=TRUE)
    margin <- n*v-site
    if(mask) margin[x$cap<n | x$area<(if(n==1) 2000 else n*a$unit_sqft)] <- -Inf
    margin
  })
}
auc <- function(y,v) {
  k <- sum(y)
  (sum(frank(v,ties.method="average")[y])-k*(k+1)/2)/(k*(length(v)-k))
}
screen <- function(m,name) {
  best <- max.col(m,ties.method="first")
  score <- m[cbind(seq_len(nrow(x)),best)]
  best[!is.finite(score)] <- 0
  chosen <- ifelse(score>0,best,0)
  d <- data.table(y=x$after,score,best,chosen)[test]
  ans <- d[,.(model=name,positive=sum(score>0),hits=sum(y>0 & score>0),
     auc=auc(y>0,score),size_correct=sum(y>0 & best==y),multi_correct=sum(between(y,2,6)&best==y),
     positive_correct=sum(y>0 & chosen==y),six_wins=sum(chosen==6),five_wins=sum(chosen==5))]
  x[,(name):=score]
  ans
}
checks <- rbindlist(list(screen(profits("original","original"),"original"),
  screen(profits("curve","original"),"sales_only"),screen(profits("original","curve"),"cost_only"),
  screen(profits("pooled","curve"),"pooled"),screen(profits("curve","median"),"raw_cost"),
  screen(profits(cost_factor=1.25),"higher_cost"),screen(profits(cost_factor=.75),"lower_cost")))
m <- profits()
checks <- rbind(checks,screen(m,"revised"))
print(checks)
stopifnot(checks[model=="original",positive]==52121,checks[model=="original",size_correct]==321)
save_table(checks,"comparisons")
saveRDS(list(x=x,m=m),paste0(cache,"revised.rds"))

# Preserve site economics before applying alternative zoning limits.
saveRDS(profits(mask=FALSE),paste0(cache,"unmasked.rds"))
