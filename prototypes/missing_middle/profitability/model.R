# EXPLORATORY / ILLUSTRATIVE — outside the canonical rebuild; supports linked research notes.
# Purpose: Estimate whether one-to-six-home redevelopment is financially feasible on sampled Chicago lots.
# Inputs (observed/estimated/assumed): Observed transaction/assessor inputs and estimated costs/prices; feasibility choices are model assumptions.
# Outputs: Profitability screen, sensitivity and validation CSVs.
# Pipeline position: no automatic rebuild stage; run manually to reproduce the linked exploratory analysis.
# Documentation: profitability/README.md; see prototypes/missing_middle/README.md for dependencies and order.
# Run from repository root: Rscript prototypes/missing_middle/profitability/model.R

# Retrospective economic screen. No development has zero incremental surplus.
suppressPackageStartupMessages(library(data.table))
setDTthreads(4)
out <- "prototypes/missing_middle/profitability/"
cache <- "data/cache/middle_profit/"
write_result <- function(t,name) fwrite(t,paste0(out,name,".csv"))
x <- fread(paste0(cache,"candidates.csv"),colClasses=c(pin10="character",tract="character"))
pr <- fread("data/cache/tod_il/project_lots.csv",colClasses=c(pin10="character"))[gap_m<=30]
outcomes <- pr[,.(early=any(year<=2023),observed=sum(units[year>=2024 & pathway=="by_right"]),
                 all_units=sum(units[year>=2024])),by=pin10]
x <- merge(x,outcomes,by="pin10",all.x=TRUE)
x[is.na(early),`:=`(early=FALSE,observed=0,all_units=0)]
s <- fread("prototypes/tod_il/output/il_tract_tod_screen.csv",colClasses=c(geoid="character"))
x <- merge(x,s[,.(tract=geoid,est_new_rent,eff_tax_rate)],by="tract",all.x=TRUE)
cat("Before excluding prior permits:",nrow(x),"earlier permits:",sum(x$early),"\n")
x <- x[early==FALSE]
x[, `:=`(vacant=use=="vacant",active=as.integer(observed>0),
        site=assessed*adj,capacity=pmin(6,allowed),
        local=house_km<=5 & condo_km<=5)]
stopifnot(!anyDuplicated(x$pin10),all(is.finite(x$site)),all(x$capacity>=1))
a <- yaml::read_yaml("prototypes/tod_il/assumptions.yml")$rental
fees <- yaml::read_yaml("prototypes/fee_proforma/assumptions.yml")
retain <- 1-fees$for_sale$soft_cost_share_of_price-fees$for_sale$profit_share_of_price
hard <- fread("prototypes/new_construction_values_il/output/cost_check.csv")[region=="Chicago" & type=="walkup_3story",hard]
stopifnot(length(hard)==1)
x[,rent_value:=12*est_new_rent*(1-a$vacancy)*(1-a$non_tax_opex_share)/(a$required_yield_on_cost+eff_tax_rate)]
cat("No rent option:",sum(!is.finite(x$rent_value)),"\n")
# Dollar surplus after normal developer return, land and demolition.
# 2,000 sf house at the prior $104/sf benchmark. Walk-up costs from the
# project's local prototype, per 850 sf unit. Ignore parking and assemblies.
evaluate <- function(cost=1,fee=fees$fees$total_per_unit,house_price=1,condo_price=1.1,
                     acquisition=1,rent=TRUE,reform=FALSE,export=FALSE) {
  site <- x$site*acquisition+(!x$vacant)*a$teardown_demo_per_qacre
  house <- retain*x$house_psf*2000*house_price-(104*2000*cost+fee)
  sale <- retain*x$condo*condo_price-(hard*cost+fee)
  lease <- if(rent) x$rent_value-(hard*cost+fee)*(1+a$soft_cost_share_of_hard_and_fees) else -Inf
  multi <- pmax(sale,lease,na.rm=TRUE)
  limit <- x$capacity
  floor_area <- pmin(3,x$far)*x$lot_sf
  if(reform) {
    eligible <- x$allowed==1 & x$zone_group=="RS"
    limit[eligible] <- 6
    floor_area[eligible] <- 3*x$lot_sf[eligible]
  }
  margins <- sapply(1:6,function(n) {
    v <- if(n==1) house else n*multi
    area <- if(n==1) pmin(3,x$far)*x$lot_sf else floor_area
    v[n>limit | area<(if(n==1) 2000 else n*a$unit_sqft)] <- -Inf
    v-site
  })
  best <- max.col(margins,ties.method="first")
  profit <- margins[cbind(seq_len(nrow(x)),best)]
  stopifnot(!anyNA(profit))
  best[!is.finite(profit)] <- 0L
  chosen <- ifelse(profit>0,best,0L)
  if(export) {
    colnames(margins) <- paste0("surplus_",1:6)
    fwrite(cbind(x[,.(pin10,use,allowed,observed)],no_build=0,as.data.table(margins),chosen),
           paste0(cache,if(reform)"reform" else "existing",".csv"))
    write_result(rbindlist(lapply(1:6,function(n){
      keep <- is.finite(margins[,n])
      data.table(homes=n,feasible=sum(keep),positive=sum(margins[,n]>0),
                 median_surplus=median(margins[keep,n]),wins=sum(chosen==n))
    })),if(reform)"options_reform" else "options")
  }
  data.table(profit,best,chosen)
}
auc <- function(y,p) {
  n <- sum(y)
  (sum(frank(p,ties.method="average")[y==1])-n*(n+1)/2)/(n*(length(y)-n))
}
metrics <- function(y,p) {
  k <- floor(length(y)*.1)
  data.table(lots=length(y),active=sum(y),auc=auc(y,p),
             top_tenth=sum(y[frank(-p,ties.method="average")<=k])/sum(y))
}
base <- evaluate(export=TRUE)
x[, `:=`(profit=base$profit,best=base$best,chosen=base$chosen)]
print(x[,.(lots=.N,active=sum(active),homes=sum(observed),positive=sum(chosen>0),
            hit=sum(chosen>0 & active==1),no_fit=sum(!is.finite(profit))),by=use])
print(table(x$chosen,pmin(x$observed,7)))
cases <- list(central=list(),cost_up=list(cost=1.25),cost_down=list(cost=.75),
              house_discount=list(house_price=.8),higher_condo=list(condo_price=1.4),
              low_fee=list(fee=5000),acquisition_up=list(acquisition=1.25),
              acquisition_down=list(acquisition=.75),sales_only=list(rent=FALSE))
stress <- rbindlist(lapply(names(cases),function(k){
  d <- if(k=="central") base else do.call(evaluate,cases[[k]])
  data.table(scenario=k,positive=sum(d$chosen>0),homes=sum(d$chosen),
             active_positive=sum(x$active*(d$chosen>0)),auc=auc(x$active,d$profit),
             size_correct=mean(d$best[x$active==1]==x$observed[x$active==1]))
}))
print(stress)
write_result(stress,"sensitivity")
