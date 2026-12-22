# STATUS: EXPLORATORY. Not run by scripts/rebuild.sh; nothing in the central ADU model reads it.
# Purpose: Use two Pacific Northwest places that look more like Illinois than the donors (Thurston County WA; Medford OR) as an
#   out-of-sample check: does the live Illinois ADU model (fit on the six donors only) predict their existing-home ADU permit rates,
#   especially in lower-value and less-built-out tracts?
# Inputs: raw permit layers from collect_pnw_donors.R; ACS tract traits (data/raw/adu_benchmarks/acs_{wa,or}_tracts_2024.csv);
#   TIGER tracts; NLCD 2024 land cover (data/raw/nlcd); the donor panel data/cache/adu_benchmarks/challenge_panel.rds.
# Method: (1) ADU permits are observed; ADUs issued within 365 days of a new single-family house on the same parcel are screened out.
#   (2) Each permit is assigned to a 2024 tract by its point. (3) Exposure is ACS single-family homes (Medford scaled by the tract's
#   area share inside the city). (4) The live model's mature-phase rate (random city effect at zero, traits clipped to donor 1-99%)
#   is the prediction. Pierce County and Jackson County are collected but not modeled: see the notes written to the report.
# Outputs: output/pnw_validation.md, pnw_validation_tracts.csv, pnw_validation_bands.csv. Run from the repository root.
suppressPackageStartupMessages({library(mgcv);library(tidyverse);library(sf);library(terra);library(lubridate)})
sf_use_s2(FALSE)
base <- "prototypes/adu_uptake_benchmarks"; out <- file.path(base,"output"); cache <- "data/cache/adu_benchmarks"; raw <- "data/raw/adu_benchmarks"
YEARS <- 2021:2025            # five complete permit years; Washington HB 1337 (effective mid-2025) is a possible regime change
PAIR_DAYS <- 365              # same screen as the donor panel: ADU within a year of a new house on the same parcel
CLIP <- c(.01,.99)
newest <- \(dir,pat) sort(list.files(file.path(raw,dir),pattern=pat,full.names=TRUE),decreasing=TRUE)[1]
ms <- \(x) as_datetime(x/1000)

# 1. Permits ------------------------------------------------------------------------------------------------------------------
th <- read_csv(newest("thurston","^thurston_permits_sf_adu_2.*csv$"),show_col_types=FALSE,col_types=cols(PARNUM="c",.default="?")) |>
  transmute(place="Thurston",parcel=PARNUM,date=as_date(ms(ISSUEDATE)),kind=if_else(BPTYPE_Desc=="Accessory Dwelling","adu","house"),lon,lat,
            juris=IJURIS_Desc)
md <- read_csv(newest("medford","^medford_permits_res_adu_2.*csv$"),show_col_types=FALSE,col_types=cols(SITE_APN="c",.default="?")) |>
  mutate(date=as_date(ms(ISSUED)),
         kind=case_when(PermitType=="RESIDENTIAL NEW" & PermitSubType %in% c("ADU","ADU REDUCED SDC") ~ "adu",
                        PermitType=="RESIDENTIAL NEW MASTER WITH ADU REDUCED SDC" ~ "adu_with_house",
                        PermitType %in% c("RESIDENTIAL NEW","RESIDENTIAL NEW MASTER PERMIT","RESIDENTIAL NEW DUPLEX MASTER PERMIT") &
                          PermitSubType %in% c("SFR","SFR ATTACHED","DUPLEX","ADDITIONAL") ~ "house",
                        TRUE ~ "other")) |>
  filter(kind!="other",!is.na(date)) |> transmute(place="Medford",parcel=SITE_APN,date,kind,lon,lat,juris="Medford")
permits <- bind_rows(th,md) |> filter(!is.na(parcel),!is.na(date),!is.na(lon))

# New-house screen: an ADU is "paired" if a new house was issued on the same parcel within PAIR_DAYS.
houses <- permits |> filter(kind=="house") |> select(place,parcel,hdate=date)
adus <- permits |> filter(kind %in% c("adu","adu_with_house")) |>
  mutate(id=row_number()) |>
  left_join(houses,by=c("place","parcel"),relationship="many-to-many") |>
  summarise(paired=any(abs(as.numeric(date-hdate))<=PAIR_DAYS,na.rm=TRUE)|first(kind)=="adu_with_house",.by=c(id,place,parcel,date,kind,lon,lat,juris)) |>
  mutate(year=year(date))
screen_tab <- adus |> filter(year %in% YEARS) |> summarise(candidates=n(),paired_new_house=sum(paired),existing_home=sum(!paired),.by=place)

# 2. Tracts, exposure and traits ----------------------------------------------------------------------------------------------
tr <- st_read("/vsizip/data/raw/tiger/cb_2024_us_tract_500k.zip",quiet=TRUE) |> select(GEOID,STATEFP,COUNTYFP)
acs <- bind_rows(read_csv(file.path(raw,"acs_wa_tracts_2024.csv"),show_col_types=FALSE,col_types=cols(GEO_ID="c",county_fips="c",.default="d")),
                 read_csv(file.path(raw,"acs_or_tracts_2024.csv"),show_col_types=FALSE,col_types=cols(GEO_ID="c",county_fips="c",.default="d")))
medford_pl <- tigris::places("OR",year=2024,cb=TRUE,progress_bar=FALSE) |> filter(NAME=="Medford") |> st_transform(5070)
th_tr <- tr |> filter(STATEFP=="53",COUNTYFP=="067") |> mutate(place="Thurston",share=1)
jc_tr <- tr |> filter(STATEFP=="41",COUNTYFP=="029") |> st_transform(5070)
md_tr <- jc_tr |> mutate(a0=as.numeric(st_area(geometry))) |>
  st_intersection(st_geometry(medford_pl)) |> st_collection_extract("POLYGON") |> mutate(share=as.numeric(st_area(geometry))/a0,place="Medford") |> filter(share>=.05) |>
  select(GEOID,STATEFP,COUNTYFP,place,share) |> st_transform(st_crs(tr))
cells <- bind_rows(th_tr |> select(GEOID,place,share),md_tr |> select(GEOID,place,share)) |> left_join(acs,by=c("GEOID"="GEO_ID")) |>
  filter(!is.na(median_value),sf_homes>0) |> mutate(homes=sf_homes*share,log_value=log(median_value))

# Land cover: developed and open share (same classes as land_features.R) for these tracts only.
nlcd <- rast("/vsizip/data/raw/nlcd/Annual_NLCD_LndCov_2024_CU_C1V1.zip/Annual_NLCD_LndCov_2024_CU_C1V1.tif")
cov <- map_dfr(split(cells,cells$place),\(g) {
  v <- project(vect(g),crs(nlcd)); r <- crop(nlcd,ext(v))
  ex <- \(l) terra::extract(l,v,fun=mean,na.rm=TRUE)[[2]]
  land <- ex(classify(r,cbind(11,0),others=1))
  tibble(GEOID=g$GEOID,place=g$place,open_share=ex(classify(r,cbind(c(41,42,43,52,71,81,82),1),others=0))/land,
         dev_share=ex(classify(r,cbind(21:24,1),others=0))/land)
})
cells <- left_join(cells,cov,by=c("GEOID","place"))

# ADU points to tracts (Medford: only points inside the city limits).
pts <- adus |> filter(year %in% YEARS) |> st_as_sf(coords=c("lon","lat"),crs=4326)
pts <- st_join(pts,tr |> st_transform(4326) |> select(GEOID),left=TRUE)
inside_md <- lengths(st_intersects(st_transform(pts,5070),medford_pl))>0
pts <- pts |> filter(place=="Thurston" | inside_md)
obs <- pts |> st_drop_geometry() |> filter(!paired) |> count(place,GEOID,name="adu_permits")
tracts <- cells |> st_drop_geometry() |> left_join(obs,by=c("place","GEOID")) |> mutate(adu_permits=replace_na(adu_permits,0))
stopifnot(sum(tracts$adu_permits[tracts$place=="Thurston"])<=screen_tab$existing_home[screen_tab$place=="Thurston"])

# 3. Live-model prediction ----------------------------------------------------------------------------------------------------
input <- readRDS(file.path(cache,"challenge_panel.rds"))
features <- c("log_value","owner_share","share_sf_detached","share_ba_plus","median_yr_built","share_no_vehicle")
d <- input$train |> mutate(market=factor(city),first=as.numeric(phase==1),second=as.numeric(phase==2),y=events)
m <- gam(reformulate(c("offset(log(sf_homes_elig))","first","second",features,"s(market,bs='re')"),"y"),data=d,family=poisson(),method="REML")
predict_rate <- function(x,clip=TRUE) {
  z <- x |> mutate(first=0,second=0,market=factor(levels(d$market)[1],levels=levels(d$market)),sf_homes_elig=1)
  if(clip) for(v in features){ b <- quantile(d[[v]],CLIP); z[[v]] <- pmax(b[1],pmin(b[2],z[[v]])) }
  as.numeric(predict(m,z,type="response",exclude="s(market)"))
}
tracts <- tracts |> mutate(pred_rate=predict_rate(tracts),pred_rate_unclipped=predict_rate(tracts,FALSE),
  pred=pred_rate*homes*length(YEARS),pred_unclipped=pred_rate_unclipped*homes*length(YEARS),
  value_band=cut(median_value,c(0,250e3,350e3,450e3,Inf),labels=c("<$250k","$250-350k","$350-450k",">$450k")),
  open_band=cut(open_share,c(-Inf,.05,.2,.5,Inf),labels=c("<5% open","5-20%","20-50%",">50% open")))
write_csv(tracts,file.path(out,"pnw_validation_tracts.csv"))

summ <- \(g) g |> summarise(tracts=n(),homes=round(sum(homes)),observed=sum(adu_permits),predicted=sum(pred),predicted_unclipped=sum(pred_unclipped),
  obs_per_10k_yr=observed/sum(homes)/length(YEARS)*1e4,pred_per_10k_yr=predicted/sum(homes)/length(YEARS)*1e4,obs_over_pred=observed/predicted,.groups="drop")
by_place <- tracts |> group_by(place) |> summ()
by_value <- tracts |> group_by(place,value_band) |> summ()
by_open <- tracts |> group_by(place,open_band) |> summ()
pooled_value <- tracts |> group_by(value_band) |> summ()
pooled_open <- tracts |> group_by(open_band) |> summ()
write_csv(bind_rows(mutate(by_value,band_type="value",band=as.character(value_band)),mutate(by_open,band_type="open",band=as.character(open_band))) |>
  select(place,band_type,band,everything(),-value_band,-open_band),file.path(out,"pnw_validation_bands.csv"))
yearly <- adus |> filter(year>=2016,place=="Thurston"|place=="Medford") |> summarise(all=n(),existing_home=sum(!paired),.by=c(place,year)) |> arrange(place,year)

# 4. Collected-but-not-modeled sets --------------------------------------------------------------------------------------------
pc <- read_csv(newest("pierce","^pierce_permits_adu_candidates_2.*csv$"),show_col_types=FALSE) |> mutate(y=year(ms(issuedDate)))
pc_flag <- pc |> filter(housingType=="Accessory Dwelling Unit")
jk <- read_csv(newest("jackson_or","^jackson_permits_adu_and_new_dwellings_2.*csv$"),show_col_types=FALSE) |>
  filter(str_detect(toupper(PERMITDESC),"ADU|ACCESSORY DW"),str_detect(PERMITID,"STR$")) |> mutate(y=year(ms(APPROVEDT)))
fmt <- \(x,dg=2) knitr::kable(x,digits=dg,format="pipe")
writeLines(c("# Pacific Northwest check of the Illinois ADU model","",
 "Generated by pnw_validation.R. Diagnostic only; does not change the estimate or the app.","",
 sprintf("Window: permit years %s. Prediction: live six-donor model, mature phase, random city effect at zero, traits clipped to donor 1-99%%. 'obs_over_pred' above 1 means the model under-predicts.",paste(range(YEARS),collapse="-")),"",
 "## ADU screen (permits issued in the window)",fmt(screen_tab),"",
 "## Observed vs predicted by place",fmt(by_place),"","## By home value band (both places pooled)",fmt(pooled_value),"",
 "## By open-land band (both places pooled)",fmt(pooled_open),"","## By place and value band",fmt(by_value),"","## By place and open-land band",fmt(by_open),"",
 "## ADU permits per year (all, and existing-home after the new-house screen)",fmt(yearly,0),"",
 "## Collected but not modeled","",
 sprintf("- Pierce County WA: %d ADU-flagged permits (the flag only exists from %s on); %d text-matched candidates. Only unincorporated permits are in the layer, so a city-by-tract exposure cannot be built.",nrow(pc_flag),format(min(ymd(paste0(pc_flag$y,"-01-01")))),nrow(pc)),
 sprintf("- Jackson County OR: %d structural permits whose description mentions an ADU (years %s). No parcel id or permit subtype, and the layer's coverage of Medford and other cities is unclear.",nrow(jk),paste(range(jk$y,na.rm=TRUE),collapse="-"))),
 file.path(out,"pnw_validation.md"))
print(screen_tab);print(by_place);print(pooled_value);print(pooled_open);print(by_value);print(yearly,n=40)
