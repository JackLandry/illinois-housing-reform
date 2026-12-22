# STATUS: EXPLORATORY. Not run by scripts/rebuild.sh; nothing in the live ADU model reads it.
# Purpose: Screen four more candidate donors (Greensboro NC, Wake County NC unincorporated, Boise ID, Albuquerque NM) down to ADUs added to
#   EXISTING single-family homes, place them in Census tracts with traits, and compare observed uptake with what the live six-donor
#   Illinois model would predict (same method as pnw_validation.R). Tucson is counted but not modeled (see report).
# Inputs: collect_more_donors.R output; ACS tract files (acs_{nc,id,nm,az}_tracts_2024.csv); TIGER tracts/places; NLCD 2024; challenge_panel.rds.
# Method per place: (1) ADU = place-specific rule (documented below; text rules are searches of the permit description).
#   (2) Paired = a new-house permit on the same parcel (Greensboro AdSakey, Wake PIN) or the same normalised address (Boise, Albuquerque)
#   within 365 days; paired ADUs are screened out. (3) Points are assigned to 2024 tracts. (4) Exposure = ACS single-family homes x the
#   tract's area share inside the permitting city (Wake County: outside all incorporated places, an approximation). (5) Prediction =
#   live model, mature rate, traits clipped to donor 1-99%. Window 2021-2024 (Albuquerque's layer ends in January 2025).
# Outputs: output/more_donors_validation.md, more_donors_tracts.csv, more_donors_bands.csv. Run from the repository root.
suppressPackageStartupMessages({library(mgcv);library(tidyverse);library(sf);library(terra);library(lubridate)})
sf_use_s2(FALSE)
base <- "prototypes/adu_uptake_benchmarks"; out <- file.path(base,"output"); cache <- "data/cache/adu_benchmarks"; raw <- "data/raw/adu_benchmarks"
YEARS <- 2021:2024; PAIR_DAYS <- 365; CLIP <- c(.01,.99)
newest <- \(dir,pat) sort(list.files(file.path(raw,dir),pattern=pat,full.names=TRUE),decreasing=TRUE)[1]
rd <- \(dir,pat) read_csv(newest(dir,pat),show_col_types=FALSE,guess_max=1e5)
ms <- \(x) as_date(as_datetime(as.numeric(x)/1000))
adu_text <- regex("\\bD?ADU\\b|accessory dwelling|accessory apartment|granny|casita",ignore_case=TRUE)
norm_addr <- \(x) x |> toupper() |> str_replace_all("[^A-Z0-9 ]"," ") |> str_squish()

# 1. Permit sets: columns place, key, date, kind in {adu, house}, lon, lat ----------------------------------------------------------
gs <- rd("greensboro","^greensboro_residential_2.*csv$") |> mutate(across(c(ApplicationType,OccupancyDesc),str_trim),date=ms(IssuedDate)) |>
  transmute(place="Greensboro",key=as.character(AdSakey),date,
            kind=case_when(str_detect(Description,adu_text)&!str_detect(Description,regex("no adu|not an adu",ignore_case=TRUE))&
                             !(ApplicationType=="New Construction"&OccupancyDesc=="One Family Residence") ~ "adu",
                           ApplicationType=="New Construction"&OccupancyDesc=="One Family Residence" ~ "house",TRUE~"other"),
            lon=XCoord,lat=YCoord,geo_lon,geo_lat)
wk <- rd("wake","^wake_residential_2.*csv$") |> mutate(date=ms(ISSUE_DATE),txt=str_detect(DESCRIPTION,adu_text)&!str_detect(DESCRIPTION,regex("no adu|not an adu",ignore_case=TRUE))) |>
  transmute(place="Wake",key=as.character(PIN),date,
            kind=case_when(PERMIT_TYPE=="Residential Accessory Building Structure"&WORK_CLASS %in% c("Accessory Building","Addition","Alteration")&txt ~ "adu",
                           PERMIT_TYPE=="Residential Building"&WORK_CLASS=="New One- and Two-Family Dwelling" ~ "house",TRUE~"other"),
            lon=geo_lon,lat=geo_lat)
bo <- rd("boise","^boise_new_residential_2.*csv$") |> mutate(date=as_date(IssuedDate)) |>
  filter(IsIssued %in% c(TRUE,"TRUE","Yes",1,"1") | !is.na(date)) |>
  transmute(place="Boise",key=norm_addr(PropertyAddress),date,
            kind=case_when(LivingUnits=="ADU" ~ "adu",LivingUnits=="Single Family"&ResidentialType=="Single family" ~ "house",TRUE~"other"),lon=geo_lon,lat=geo_lat)
ab <- rd("albuquerque","^albuquerque_residential_2.*csv$") |> mutate(date=ms(DateIssued),txt=str_detect(WorkDescription,adu_text)) |>
  transmute(place="Albuquerque",key=norm_addr(coalesce(CalculatedAddress,FreeFormAddress)),date,
            kind=case_when(txt&TypeofWork %in% c("New Building","Addition","Alterations","New Building Reissue") ~ "adu",
                           TypeofWork %in% c("New Building","New Building Reissue","RESIDENTIAL BUILDING NEW","RESIDENTIAL NEW REISSUE")&
                             TypeofStructure %in% c("Single Family","RESIDENCE","Not Specified") ~ "house",TRUE~"other"),lon=geo_lon,lat=geo_lat)
# Greensboro's layer has no geometry; XCoord/YCoord are NC State Plane feet (EPSG:2264).
gs_ll <- gs |> filter(!is.na(lon),!is.na(lat)) |> st_as_sf(coords=c("lon","lat"),crs=2264) |> st_transform(4326)
gs <- gs |> filter(!is.na(lon),!is.na(lat)) |> select(-lon,-lat,-geo_lon,-geo_lat) |> mutate(lon=st_coordinates(gs_ll)[,1],lat=st_coordinates(gs_ll)[,2])
permits <- bind_rows(gs,wk,bo,ab) |>
  filter(kind!="other",!is.na(date),!is.na(key),!is.na(lon),!is.na(lat))
# Albuquerque: a new house with ADU wording in its own description is a house, not an ADU project.
adu_n <- permits |> filter(kind=="adu") |> count(place,name="adu_rows_all_years")

houses <- permits |> filter(kind=="house") |> select(place,key,hdate=date)
adus <- permits |> filter(kind=="adu") |> mutate(id=row_number()) |>
  left_join(houses,by=c("place","key"),relationship="many-to-many") |>
  summarise(paired=any(abs(as.numeric(date-hdate))<=PAIR_DAYS,na.rm=TRUE),.by=c(id,place,key,date,lon,lat)) |>
  arrange(place,key,date) |> distinct(place,key,year=year(date),.keep_all=TRUE) |>   # one ADU project per parcel/address per year
  mutate(year=year(date))

# 2. Geography: tracts and the area each place permits for ------------------------------------------------------------------------
tr_all <- st_read("/vsizip/data/raw/tiger/cb_2024_us_tract_500k.zip",quiet=TRUE) |> select(GEOID,STATEFP,COUNTYFP)
pl_nc <- tigris::places("NC",year=2024,cb=TRUE,progress_bar=FALSE); pl_id <- tigris::places("ID",year=2024,cb=TRUE,progress_bar=FALSE); pl_nm <- tigris::places("NM",year=2024,cb=TRUE,progress_bar=FALSE)
spec <- tribble(~place,~st,~cnty,~mode,~poly,
  "Greensboro","37","081","inside",list(pl_nc |> filter(NAME=="Greensboro")),
  "Wake","37","183","outside",list(pl_nc),
  "Boise","16","001","inside",list(pl_id |> filter(NAME=="Boise City")),
  "Albuquerque","35","001","inside",list(pl_nm |> filter(NAME=="Albuquerque")))
acs <- bind_rows(map(c("nc","id","nm"),\(s) read_csv(file.path(cache,sprintf("acs_%s_tracts_2024.csv",s)),show_col_types=FALSE,col_types=cols(GEO_ID="c",county_fips="c",.default="d"))))
if(!"GEO_ID" %in% names(acs)) stop("ACS GEO_ID missing")
polys <- map(seq_len(nrow(spec)),\(i) st_union(st_transform(spec$poly[[i]][[1]],5070)))
cells <- map_dfr(seq_len(nrow(spec)),\(i) {
  t <- tr_all |> filter(STATEFP==spec$st[i],COUNTYFP==spec$cnty[i]) |> st_transform(5070)
  a0 <- as.numeric(st_area(t)); ins <- st_intersection(t |> mutate(row=row_number()) |> select(row),st_sf(geometry=polys[[i]])) |> st_collection_extract("POLYGON")
  a_in <- tapply(as.numeric(st_area(ins)),ins$row,sum); sh <- replace_na(as.numeric(a_in[as.character(seq_len(nrow(t)))]),0)/a0
  t |> mutate(place=spec$place[i],share=if(spec$mode[i]=="inside") sh else 1-sh) |> filter(share>=.1)
})
cells <- cells |> left_join(acs,by=c("GEOID"="GEO_ID")) |> filter(!is.na(median_value),sf_homes>0) |> mutate(homes=sf_homes*share,log_value=log(median_value))
nlcd <- rast("/vsizip/data/raw/nlcd/Annual_NLCD_LndCov_2024_CU_C1V1.zip/Annual_NLCD_LndCov_2024_CU_C1V1.tif")
land <- map_dfr(split(cells,cells$place),\(g) {
  v <- project(vect(st_transform(g,4326)),crs(nlcd)); r <- crop(nlcd,ext(v))
  ex <- \(l) terra::extract(l,v,fun=mean,na.rm=TRUE)[[2]]
  tibble(place=g$place,GEOID=g$GEOID,open_share=ex(classify(r,cbind(c(41,42,43,52,71,81,82),1),others=0))/ex(classify(r,cbind(11,0),others=1)))
})
cells <- left_join(cells,land,by=c("place","GEOID")) |> st_drop_geometry()

# 3. Points to tracts, inside/outside the permitting area --------------------------------------------------------------------------
pts <- adus |> filter(year %in% YEARS) |> st_as_sf(coords=c("lon","lat"),crs=4326) |> st_transform(5070)
pts_t <- st_join(st_transform(pts,st_crs(tr_all)),tr_all |> select(GEOID),left=TRUE) |> st_transform(5070)
pts <- pts_t
pts$in_area <- map_lgl(seq_len(nrow(pts)),\(i) { j <- match(pts$place[i],spec$place); inside <- length(st_intersects(pts[i,],polys[[j]])[[1]])>0
  if(spec$mode[j]=="inside") inside else !inside })
screen <- pts |> st_drop_geometry() |> summarise(adu_projects=n(),outside_area=sum(!in_area),paired_new_house=sum(in_area&paired),existing_home=sum(in_area&!paired),.by=place)
obs <- pts |> st_drop_geometry() |> filter(in_area,!paired) |> count(place,GEOID,name="adu_permits")
tracts <- left_join(cells,obs,by=c("place","GEOID")) |> mutate(adu_permits=replace_na(adu_permits,0))

# 4. Live-model prediction (identical fit to pnw_validation.R) ----------------------------------------------------------------------
input <- readRDS(file.path(cache,"challenge_panel.rds"))
features <- c("log_value","owner_share","share_sf_detached","share_ba_plus","median_yr_built","share_no_vehicle")
d <- input$train |> mutate(market=factor(city),first=as.numeric(phase==1),second=as.numeric(phase==2),y=events)
m <- gam(reformulate(c("offset(log(sf_homes_elig))","first","second",features,"s(market,bs='re')"),"y"),data=d,family=poisson(),method="REML")
z <- tracts |> mutate(first=0,second=0,market=factor(levels(d$market)[1],levels=levels(d$market)),sf_homes_elig=1)
for(v in features){ b <- quantile(d[[v]],CLIP); z[[v]] <- pmax(b[1],pmin(b[2],z[[v]])) }
tracts <- tracts |> mutate(pred_rate=as.numeric(predict(m,z,type="response",exclude="s(market)")),pred=pred_rate*homes*length(YEARS),
  value_band=cut(median_value,c(0,200e3,300e3,400e3,Inf),labels=c("<$200k","$200-300k","$300-400k",">$400k")),
  open_band=cut(open_share,c(-Inf,.05,.2,.5,Inf),labels=c("<5% open","5-20%","20-50%",">50% open")))
write_csv(tracts,file.path(out,"more_donors_tracts.csv"))
summ <- \(g) g |> summarise(tracts=n(),homes=round(sum(homes)),observed=sum(adu_permits),predicted=round(sum(pred),1),
  obs_per_10k_yr=observed/sum(homes)/length(YEARS)*1e4,pred_per_10k_yr=predicted/sum(homes)/length(YEARS)*1e4,obs_over_pred=observed/predicted,.groups="drop")
by_place <- tracts |> group_by(place) |> summ(); by_value <- tracts |> group_by(value_band) |> summ(); by_open <- tracts |> group_by(open_band) |> summ()
pv <- tracts |> group_by(place,value_band) |> summ(); po <- tracts |> group_by(place,open_band) |> summ()
write_csv(bind_rows(mutate(pv,band_type="value",band=as.character(value_band)) |> select(-value_band),mutate(po,band_type="open",band=as.character(open_band)) |> select(-open_band)),file.path(out,"more_donors_bands.csv"))
yearly <- adus |> filter(year>=2018) |> summarise(all=n(),existing_home=sum(!paired),.by=c(place,year)) |> arrange(place,year) |> pivot_wider(names_from=year,values_from=existing_home,values_fill=0,id_cols=place,values_fn=sum)
tuc <- rd("tucson","^tucson_new_and_adu_2.*csv$") |> filter(WORKCLASS=="Residential ADU - Casitas" | str_detect(DESCRIPTION,adu_text)) |> mutate(y=year(ms(ISSUEDATE)))
k <- \(x,dg=2) knitr::kable(x,digits=dg,format="pipe")
writeLines(c("# More donor candidates vs the live Illinois ADU model","","Generated by more_donors_validation.R. Diagnostic only; the live model and app are unchanged.","",
 sprintf("Window: permit years %s. obs_over_pred above 1 means the live model under-predicts.",paste(range(YEARS),collapse="-")),"",
 "## Screen",k(screen),"","## Observed vs predicted by place",k(by_place),"","## By value band (pooled)",k(by_value),"","## By open-land band (pooled)",k(by_open),"",
 "## By place and open-land band",k(po),"","## By place and value band",k(pv),"","## Existing-home ADU permits per year (2018+)",k(yearly,0),"",
 sprintf("## Tucson (not modeled): %d ADU-class or text-matched permits; by year %s. The official ADU class only starts in 2025.",nrow(tuc),paste(names(table(tuc$y)),table(tuc$y),sep=":",collapse=", "))),
 file.path(out,"more_donors_validation.md"))
print(adu_n);print(screen);print(by_place);print(by_value);print(by_open);print(po,n=30);print(yearly)
