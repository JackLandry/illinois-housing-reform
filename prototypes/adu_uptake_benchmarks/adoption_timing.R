# Standalone research only. Run after model_non_ca_adus.R. Writes no model or app inputs.
suppressPackageStartupMessages({library(data.table);library(sf);library(tigris);library(jsonlite)})
options(tigris_use_cache=TRUE)
sf_use_s2(FALSE)
base <- "prototypes/adu_uptake_benchmarks"
source(file.path(base,"benchmark_helpers.R"))
raw <- "data/raw/adu_benchmarks"
panel <- readRDS("data/cache/adu_benchmarks/validation.rds")
tracts <- st_read(paste0("/vsizip/",normalizePath("data/raw/tiger/cb_2024_us_tract_500k.zip")),quiet=TRUE)
tracts <- st_transform(tracts[tracts$GEOID %in% unique(unlist(lapply(panel[c("Raleigh","Durham","Minneapolis")],function(x)x$tract))),"GEOID"],5070)
place <- function(state,id) {
  x <- places(state=state, cb=TRUE,year=2023,progress_bar=FALSE)
  st_transform(x[x$GEOID==id,],5070)
}
points <- function(x,coords=c("X","Y")) st_transform(st_as_sf(x,coords=coords,crs=4326),5070)
zone <- function(path) st_make_valid(st_transform(st_read(file.path(raw,path),quiet=TRUE),5070))
check <- function(city,dates) {
  stopifnot(!anyNA(dates))
  expected <- panel[[city]][,.(n=sum(adu_sf)),by=year]
  stopifnot(all(expected$n==sapply(expected$year,function(y)sum(year(dates)==y))))
  as.Date(dates)
}
screen <- function(city,x,id) {
  joined <- st_join(x,tracts,left=FALSE)
  stopifnot(!anyDuplicated(joined[[id]]),all(joined$GEOID %in% panel[[city]]$tract))
  check(city,joined$issue_date)
}
r <- raleigh_permits(fread(file.path(raw,"raleigh/raleigh_adu_permits.csv")),years=2020:2025)
r[,issue_date:=as.Date(substr(issueddate,1,10),"%Y/%m/%d")]
rz <- zone("raleigh/raleigh_zoning.geojson")
ral <- screen("Raleigh",st_join(points(r),rz[rz$ZONE_TYPE %in% c("R-1","R-2","R-4","R-6","R-10"),"ZONE_TYPE"],left=FALSE),"permitnum")
d <- fread(file.path(raw,"durham/durham_building_permits_201910_20261215.csv"),
           colClasses=list(character=c("PARCEL_ID","PIN","PIN15","PermitNum","PID")))
d <- durham_permits(d,place("NC","3719000"),years=2019:2025)$data
dz <- zone("durham/durham_zoning.geojson")
dur <- screen("Durham",st_join(points(d),dz[grepl("^(RR|RS-|RU-|RC)",dz$UDO_LABEL),"UDO_LABEL"],left=FALSE),"PermitNum")
m <- fread(file.path(raw,"minneapolis/minneapolis_adu_permits.csv"),colClasses=list(character=c("APN","permitNumber")))
m <- minneapolis_permits(m,place("MN","2743000"),years=2016:2025)$data
mpls <- screen("Minneapolis",points(m,c("Longitude","Latitude")),"permitNumber")
sea <- rbindlist(lapply(c("aadu","dadu"),function(kind){
  s <- as.data.table(read.csv(file.path(raw,paste0("seattle/seattle_",kind,".csv")),colClasses=c(GEOID20="character")))
  s <- s[Year.Issued %in% 2016:2025 & Zoning.Class %in% c("NR","SF") & New.Units.Permitted>=1]
  unique(s,by="Permit.Number")[substr(GEOID20,1,11) %in% panel$Seattle$tract,
                               .(date=as.Date(Issued.Date,"%m/%d/%Y"))]
}))
sea <- check("Seattle",sea$date)
stock <- fread(tail(sort(Sys.glob("chicago-adus/processed_*/property_eligibility_by_stage.csv")), 1),
               select=c("site_id","stage","area"),colClasses=c(site_id="character"))[stage=="Pilot"]
audit <- fread("data/cache/chicago_adu_project_audit.csv",colClasses=c(site_id="character"))
ch <- merge(audit[coverage=="In panel" & housing_group=="Single-family" & stage=="Pilot"],stock,by=c("site_id","stage"),all.x=TRUE)
stopifnot(!anyNA(ch$area),!anyDuplicated(stock$site_id))
north <- as.Date(ch[area %in% c("North","Northwest"), issue_date])
other <- as.Date(ch[!area %in% c("North","Northwest"), issue_date])
stopifnot(sum(year(north) %in% 2022:2025)==28)
# Half-open anniversary periods. Never treat a truncated year as zero.
count <- function(d,start,n=5,pre=0,stop_date="2026-01-01") {
  breaks <- seq(as.Date(start),by="year",length.out=n+1)
  if(pre>0) breaks <- c(rev(seq(as.Date(start),by="-1 year",length.out=pre+1)[-1]),breaks)
  stopifnot(max(breaks)<=as.Date(stop_date))
  tabulate(findInterval(d,breaks),nbins=length(breaks)-1)
}
events <- list(Raleigh=count(ral,"2020-07-22"), Durham=count(dur,"2019-10-01",6),
               Seattle=count(sea,"2019-08-08",6,3),
               Minneapolis=count(mpls,"2021-03-06",4,3),
               ChicagoNorth=count(north,"2021-05-01",4,stop_date="2026-04-01"),
               ChicagoOther=count(other,"2021-05-01",4,stop_date="2026-04-01"))
print(events)
# Check whether first-year activity is concentrated towards the end.
half <- function(d,start) {
  b <- seq(as.Date(start),by="6 months",length.out=3)
  tabulate(findInterval(d,b),nbins=2)
}
first <- list(Raleigh=half(ral,"2020-07-22"), Durham=half(dur,"2019-10-01"),
              Seattle=half(sea,"2019-08-08"), Minneapolis=half(mpls,"2021-03-06"),
              ChicagoNorth=half(north,"2021-05-01"), ChicagoOther=half(other,"2021-05-01"))
pre <- c(Raleigh=0,Durham=0,Seattle=3,Minneapolis=3,ChicagoNorth=0,ChicagoOther=0)
result <- lapply(names(events),function(k) {
  i <- seq_len(pre[[k]])
  y <- events[[k]][seq_along(events[[k]])>pre[[k]]]
  stopifnot(sum(first[[k]])==y[1])
  list(before=events[[k]][i],after=y,half_years=first[[k]])
})
names(result) <- names(events)
write_json(result,file.path(base,"output/adoption_counts.json"),pretty=TRUE)
