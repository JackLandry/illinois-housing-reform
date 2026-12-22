# EXPLORATORY / ILLUSTRATIVE — outside the canonical rebuild; supports linked research notes.
# Purpose: Summarize profitability-screen diagnostics by site group.
# Inputs (observed/estimated/assumed): Previously prepared observed/estimated Chicago site and break-even inputs.
# Outputs: Diagnostic tables in profitability/.
# Pipeline position: no automatic rebuild stage; run manually to reproduce the linked exploratory analysis.
# Documentation: profitability/README.md; see prototypes/missing_middle/README.md for dependencies and order.
# Run from repository root: Rscript prototypes/missing_middle/profitability/diagnostics.R

# For actual permit sites, price needed for the permitted for-sale building
# to beat both no development and, for 2-6, the single-home alternative.
suppressPackageStartupMessages(library(data.table))
root <- "prototypes/missing_middle/profitability/"
cache <- "data/cache/middle_profit/"
d <- fread(paste0(cache,"existing.csv"),colClasses=c(pin10="character"))
x <- fread(paste0(cache,"candidates.csv"),colClasses=c(pin10="character"),
  select=c("pin10","assessed","adj","house_psf","condo","lot_sf","far"))
d <- merge(d,x,by="pin10")
a <- yaml::read_yaml("prototypes/tod_il/assumptions.yml")$rental
f <- yaml::read_yaml("prototypes/fee_proforma/assumptions.yml")
retain <- 1-f$for_sale$soft_cost_share_of_price-f$for_sale$profit_share_of_price
hard <- fread("prototypes/new_construction_values_il/output/cost_check.csv")[region=="Chicago" & type=="walkup_3story",hard]
d[,site:=assessed*adj+(use!="vacant")*a$teardown_demo_per_qacre]
stopifnot(nrow(d)==321318,!anyDuplicated(d$pin10))
p <- d[between(observed,1,6) & observed<=allowed &
       pmin(3,far)*lot_sf>=ifelse(observed==1,2000,observed*a$unit_sqft)]
p[, `:=`(price=ifelse(observed==1,2000*house_psf,1.1*condo),
         build=ifelse(observed==1,104*2000,hard)+f$fees$total_per_unit)]
p[, `:=`(break_even=(build+site/observed)/retain,
         beat_house=(build+(site+ifelse(observed>1,pmax(0,surplus_1),0))/observed)/retain)]
calc <- function(x) x[,.(lots=.N,median_price=median(price),median_needed=median(break_even),
          median_to_beat_house=median(beat_house),median_gap=median(beat_house-price),
          covers_cost=sum(price>=break_even),beats_house=sum(price>=beat_house))]
result <- rbindlist(list(One=calc(p[observed==1]),Two_to_six=calc(p[observed>=2]),
                         Three=calc(p[observed==3])),idcol="size")
stopifnot(nrow(p)==fread(paste0(root,"size_accuracy.csv"))[sample=="all",within_limits])
print(result)
fwrite(result,paste0(root,"break_even.csv"))
# Example from a currently one-home RS parcel. No parcel identifiers exported.
r <- fread(paste0(cache,"reform.csv"),colClasses=c(pin10="character"))
r <- merge(d[use=="single-family" & allowed==1 & is.finite(surplus_1),
             .(pin10,site,lot_sf,house_psf,condo)],r,by="pin10")
r <- r[is.finite(surplus_6) & between(lot_sf,3000,3300)]
v <- c("site","house_psf","condo")
r[,distance:=rowSums(sapply(.SD,function(x) abs(log(x/median(x))))),.SDcols=v]
eg <- r[which.min(distance)]
print(eg[,c("site","lot_sf","house_psf","condo","chosen"),with=FALSE])
example <- data.table(homes=0:6,incremental_surplus=round(as.numeric(unlist(eg[,c("no_build",paste0("surplus_",1:6)),with=FALSE]))))
print(example)
fwrite(example,paste0(root,"example.csv"))
