# EXPLORATORY / ILLUSTRATIVE — outside the canonical rebuild; supports linked research notes.
# Purpose: Define and prepare reusable CPI, location and cost input transformations.
# Inputs (observed/estimated/assumed): Observed source inputs and published CPI series; adjustment and spatial conversion rules are explicit mechanics.
# Outputs: Shared in-memory model inputs; files are written by downstream scripts.
# Pipeline position: no automatic rebuild stage; run manually to reproduce the linked exploratory analysis.
# Documentation: profitability/revised/README.md; see prototypes/missing_middle/README.md for dependencies and order.
# Run from repository root: Rscript prototypes/missing_middle/profitability/revised/inputs.R

suppressPackageStartupMessages({library(tidyverse);library(DBI);library(RSQLite);library(data.table)})
setDTthreads(4)
source("prototypes/tod_il/chicago_units.R")
out <- "prototypes/missing_middle/profitability/revised/"
cache <- "data/cache/middle_profit/"
cpi <- function(y) 315.605/c(278.802,296.797,306.746)[y-2020]
xy <- function(d) cbind(d$lon*83,d$lat*111)
raw <- as.data.table(jsonlite::fromJSON("data/raw/chicago_permits/new_construction_2017_2026.json"))
raw <- raw[substr(issue_date,1,4)<"2024",.(permit=permit_,issued=as.IDate(substr(issue_date,1,10)),
    lat=as.numeric(latitude),lon=as.numeric(longitude),description=toupper(work_description))]
raw[,mixed:=grepl("MIXED[ -]?USE|COMMERCIAL|RETAIL|STORE[ -]?FRONT|OFFICE SPACE|FOUNDATION ONLY|CAISSON",description)]
p <- fread("prototypes/tod_il/output/chicago_projects_2021_2025.csv",colClasses=c(permit="character"))[year<=2023 & between(units,1,6)]
costs <- fread("data/raw/tod_cook/permit_sites.csv",colClasses=c(permit_="character"))
p <- merge(p,costs,by.x="permit",by.y="permit_",all.x=TRUE)
p <- merge(p,raw[,.(permit,mixed)],by="permit",all.x=TRUE)
p[,each:=reported_cost*cpi(year)/units]
p[,keep:=!mixed & between(each,50000,1000000)]
stopifnot(!anyDuplicated(p$permit),!anyNA(p$keep))
cost <- p[,.(records=.N,used=sum(keep),p25=quantile(each[keep],.25),
    median=median(each[keep]),p75=quantile(each[keep],.75),total=units[1]*median(each[keep])),by=units][order(units)]
print(cost)
fwrite(cost,paste0(out,"costs.csv"))
# Link a single arm's-length-screened condo per document and its first transfer
# in the sales window. Keep a separate parking PIN if not also class 299.
sales <- rbindlist(lapply(2021:2023,function(y) fread(paste0(cache,"cook_condos_",y,".csv"),
    colClasses=c(pin="character",doc_no="character"))))
sales <- sales[!is.na(doc_no) & nchar(pin)==14]
con <- dbConnect(SQLite(),"data/raw/cook_assessor/ptaxsim.db",flags=SQLITE_RO)
av <- as.data.table(dbGetQuery(con,"select pin,av_clerk as av from pin where year=2023 and class=299"))
old <- as.data.table(dbGetQuery(con,"select distinct substr(pin,1,10) as pin10 from pin where year=2016 and class=299"))
# Count a deed only once. Allow low-value accessory PINs on the same
# parcel, e.g. parking, when combined assessments are <=20% of the primary.
sales <- merge(sales,av,by="pin",all.x=TRUE)
sales <- sales[,if(.N==1 && num_parcels_sale[1]==1) .SD else if(.N==num_parcels_sale[1] &&
    uniqueN(substr(pin,1,10))==1 && !anyNA(av) && max(av)>0 && sum(av)<=1.2*max(av)) .SD[which.max(av)],by=doc_no]
sales[, `:=`(pin10=substr(pin,1,10),date=as.IDate(substr(sale_date,1,10)))]
sales <- unique(sales[order(date)],by="pin")
sales[,real:=sale_price*cpi(as.integer(format(date,"%Y")))]
geo <- as.data.table(dbGetQuery(con,"select pin10,longitude lon, latitude lat from pin_geometry_raw
 where 2023 between start_year and end_year and longitude between -88.02 and -87.5 and latitude between 41.63 and 42.03"))
dbDisconnect(con)
sales <- merge(sales,geo,by="pin10")
# Only parcels not already assessed as condos in 2016. A building must
# have a nearby full new-construction permit before its first linked sale.
sales <- sales[!pin10 %in% old$pin10]
raw[,units:=text_units(description)]
b <- raw[between(units,2,6) & !mixed & is.finite(lat) & is.finite(lon)]
nn <- FNN::get.knnx(xy(b),xy(sales),k=2)
i <- nn$nn.index[,1]
sales[, `:=`(distance=nn$nn.dist[,1]*1000,permit=b$permit[i],units=b$units[i],age=as.numeric(date-b$issued[i])/365)]
sales <- sales[distance<=20 & between(age,.25,4) & between(real,75000,3000000)]
sales <- sales[,if(.N<=units[1]) .SD,by=permit]
print(sales[,.(n=.N,buildings=uniqueN(permit),median=median(real),single=sum(!is_multisale)),by=units])
fwrite(sales,paste0(cache,"linked_sales.csv"))
