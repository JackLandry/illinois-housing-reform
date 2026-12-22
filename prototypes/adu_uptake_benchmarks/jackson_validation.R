# STATUS: EXPLORATORY. Not run by scripts/rebuild.sh.
# Purpose: Third out-of-sample check of the live Illinois ADU model: unincorporated Jackson County OR (rural/exurban, around Medford).
# Inputs: collect_pnw_donors.R output (Jackson permits, with lat/lon and tax-lot id in LOCDESC); ACS OR tracts; TIGER tracts/places; NLCD 2024.
# Method: ADU = structural permit whose description mentions ADU/accessory dwelling; paired = new dwelling permit on the same tax lot
#   within 365 days (screened out). Only points outside incorporated places are used, and exposure is ACS single-family homes times the
#   share of each tract outside incorporated places (approximate: homes are assumed evenly spread across the tract).
#   Prediction: live six-donor model, mature rate, traits clipped to donor 1-99%.
# Outputs: output/jackson_validation.md, jackson_validation_tracts.csv. Run from the repository root.
suppressPackageStartupMessages({library(mgcv);library(tidyverse);library(sf);library(terra);library(lubridate)})
sf_use_s2(FALSE)
base <- "prototypes/adu_uptake_benchmarks"; out <- file.path(base,"output"); cache <- "data/cache/adu_benchmarks"; raw <- "data/raw/adu_benchmarks"
YEARS <- 2021:2025; PAIR_DAYS <- 365; CLIP <- c(.01,.99)
f <- sort(list.files(file.path(raw,"jackson_or"),pattern="^jackson_permits_adu_and_new_dwellings_2.*csv$",full.names=TRUE),decreasing=TRUE)[1]
jk <- read_csv(f,show_col_types=FALSE,col_types=cols(.default="c")) |>
  mutate(date=as_date(as_datetime(as.numeric(APPROVEDT)/1000)),lon=as.numeric(lon),lat=as.numeric(lat),desc=toupper(PERMITDESC),
         suffix=str_extract(PERMITID,"[A-Z]+$"))
print(count(jk,suffix,sort=TRUE))
jk <- jk |> filter(PERMITTYPE=="Residential",!is.na(date),!is.na(lon)) |>
  mutate(kind=case_when(str_detect(desc,"\\bADU\\b|ACCESSORY DWELLING|ACCESSORY RESIDENTIAL") & !str_detect(desc,"^(ELECTRICAL|PLUMBING|MECHANICAL)") ~ "adu",
                        str_detect(desc,"NEW (SINGLE FAMILY|MANUFACTURED|TWO BATH|DWELLING)|SINGLE FAMILY DWELLING BUILDING|NEW MANUFACTURED") ~ "house",
                        TRUE ~ "other"))
# Keep one permit per ADU project: the main (structural) permit, identified by the BLD number in the description or the first suffix seen.
adu0 <- jk |> filter(kind=="adu")
houses <- jk |> filter(kind=="house") |> select(LOCDESC,hdate=date)
adus <- adu0 |> left_join(houses,by="LOCDESC",relationship="many-to-many") |>
  summarise(paired=any(abs(as.numeric(date-hdate))<=PAIR_DAYS,na.rm=TRUE),.by=c(PERMITID,LOCDESC,date,lon,lat,suffix,desc)) |>
  mutate(year=year(date))
cat("ADU rows by suffix:\n"); print(count(adus,suffix,sort=TRUE))
# Collapse trade sub-permits: one ADU per tax lot per year, preferring the building-type permit.
adus <- adus |> arrange(LOCDESC,year,desc(suffix %in% c("STR","BLD","RES"))) |> distinct(LOCDESC,year,.keep_all=TRUE)

tr <- st_read("/vsizip/data/raw/tiger/cb_2024_us_tract_500k.zip",quiet=TRUE) |> filter(STATEFP=="41",COUNTYFP=="029") |> select(GEOID)
pl <- tigris::places("OR",year=2024,cb=TRUE,progress_bar=FALSE) |> st_transform(5070) |> st_union()
trp <- st_transform(tr,5070); a0 <- as.numeric(st_area(trp))
inside <- st_intersection(trp |> mutate(row=row_number()) |> select(row),st_sf(geometry=pl)) |> st_collection_extract("POLYGON")
a_in <- tapply(as.numeric(st_area(inside)),inside$row,sum)
trp$share_out <- 1 - replace_na(as.numeric(a_in[as.character(seq_len(nrow(trp)))]),0)/a0
acs <- read_csv(file.path(raw,"acs_or_tracts_2024.csv"),show_col_types=FALSE,col_types=cols(GEO_ID="c",county_fips="c",.default="d"))
cells <- trp |> st_drop_geometry() |> left_join(acs,by=c("GEOID"="GEO_ID")) |> filter(!is.na(median_value),sf_homes>0,share_out>.2) |>
  mutate(homes=sf_homes*share_out,log_value=log(median_value))
nlcd <- rast("/vsizip/data/raw/nlcd/Annual_NLCD_LndCov_2024_CU_C1V1.zip/Annual_NLCD_LndCov_2024_CU_C1V1.tif")
v <- project(vect(tr |> filter(GEOID %in% cells$GEOID)),crs(nlcd)); r <- crop(nlcd,ext(v))
ex <- \(l) terra::extract(l,v,fun=mean,na.rm=TRUE)[[2]]
land <- ex(classify(r,cbind(11,0),others=1))
cov <- tibble(GEOID=v$GEOID,open_share=ex(classify(r,cbind(c(41,42,43,52,71,81,82),1),others=0))/land)
cells <- left_join(cells,cov,by="GEOID")

pts <- adus |> filter(year %in% YEARS) |> st_as_sf(coords=c("lon","lat"),crs=4326) |> st_transform(5070)
pts$outside <- lengths(st_intersects(pts,pl))==0
pts <- st_join(pts,trp |> select(GEOID),left=TRUE)
tab <- pts |> st_drop_geometry() |> summarise(adu_projects=n(),inside_city_dropped=sum(!outside),paired_new_house=sum(outside&paired),existing_home=sum(outside&!paired))
obs <- pts |> st_drop_geometry() |> filter(outside,!paired) |> count(GEOID,name="adu_permits")
tracts <- left_join(cells,obs,by="GEOID") |> mutate(adu_permits=replace_na(adu_permits,0))

input <- readRDS(file.path(cache,"challenge_panel.rds"))
features <- c("log_value","owner_share","share_sf_detached","share_ba_plus","median_yr_built","share_no_vehicle")
d <- input$train |> mutate(market=factor(city),first=as.numeric(phase==1),second=as.numeric(phase==2),y=events)
m <- gam(reformulate(c("offset(log(sf_homes_elig))","first","second",features,"s(market,bs='re')"),"y"),data=d,family=poisson(),method="REML")
z <- tracts |> mutate(first=0,second=0,market=factor(levels(d$market)[1],levels=levels(d$market)),sf_homes_elig=1)
for(vv in features){ b <- quantile(d[[vv]],CLIP); z[[vv]] <- pmax(b[1],pmin(b[2],z[[vv]])) }
tracts <- tracts |> mutate(pred_rate=as.numeric(predict(m,z,type="response",exclude="s(market)")),pred=pred_rate*homes*length(YEARS),
  value_band=cut(median_value,c(0,250e3,350e3,450e3,Inf),labels=c("<$250k","$250-350k","$350-450k",">$450k")),
  open_band=cut(open_share,c(-Inf,.05,.2,.5,Inf),labels=c("<5% open","5-20%","20-50%",">50% open")))
write_csv(tracts,file.path(out,"jackson_validation_tracts.csv"))
summ <- \(g) g |> summarise(tracts=n(),homes=round(sum(homes)),observed=sum(adu_permits),predicted=round(sum(pred),1),
  obs_per_10k_yr=observed/sum(homes)/length(YEARS)*1e4,obs_over_pred=observed/predicted,.groups="drop")
tot <- summ(tracts); bv <- tracts |> group_by(value_band) |> summ(); bo <- tracts |> group_by(open_band) |> summ()
yearly <- adus |> summarise(all=n(),existing_home=sum(!paired),.by=year) |> arrange(year)
k <- \(x,dg=2) knitr::kable(x,digits=dg,format="pipe")
writeLines(c("# Jackson County OR check of the Illinois ADU model","","Generated by jackson_validation.R. Diagnostic only.","",
 "## Screen",k(tab),"","## Total",k(tot),"","## By value band",k(bv),"","## By open-land band",k(bo),"","## ADU projects per year (all points)",k(yearly,0)),
 file.path(out,"jackson_validation.md"))
print(tab);print(tot);print(bv);print(bo);print(yearly)
