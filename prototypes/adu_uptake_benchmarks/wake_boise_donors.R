# STATUS: EXPLORATORY. Not run by scripts/rebuild.sh; the live model and app do not read it.
# Purpose: Refine Wake County NC and Boise ID as candidate training donors. Builds tract-year panels (2021-2025 full years),
#   checks them against the live six-donor model, then refits the live model with them added and reports the Illinois effect.
# Refinements over more_donors_validation.R: (1) Wake's jurisdiction comes from the permit layer's DISTRICT field (Wake County plus the
#   four towns the county permits for) instead of "outside all towns"; (2) a wider Wake text rule is shown as a sensitivity;
#   (3) 2025 is included; (4) output is a tract-year panel in the live model's format, treated as mature (phase 3) years.
# Inputs: collect_more_donors.R output; ACS tract files (nc, id); TIGER tracts/places; NLCD 2024; challenge_panel.rds; validation.rds.
# Outputs: output/wake_boise_donors.md, wake_boise_panel.csv. Run from the repository root.
suppressPackageStartupMessages({library(mgcv);library(tidyverse);library(sf);library(terra);library(lubridate)})
sf_use_s2(FALSE)
base <- "prototypes/adu_uptake_benchmarks"; out <- file.path(base,"output"); cache <- "data/cache/adu_benchmarks"; raw <- "data/raw/adu_benchmarks"
YEARS <- 2021:2025; PAIR_DAYS <- 365; CLIP <- c(.01,.99); CHALLENGE_YEARS <- 1:5
WAKE_PERMIT_DISTRICTS <- c("Wake County","Wendell","Knightdale","Rolesville","Zebulon")
newest <- \(dir,pat) sort(list.files(file.path(raw,dir),pattern=pat,full.names=TRUE),decreasing=TRUE)[1]
rd <- \(dir,pat) read_csv(newest(dir,pat),show_col_types=FALSE,guess_max=1e5)
ms <- \(x) as_date(as_datetime(as.numeric(x)/1000))
adu_narrow <- regex("\\bD?ADU\\b|accessory dwelling|accessory apartment|granny|casita",ignore_case=TRUE)
adu_wide <- regex("\\bD?ADU\\b|accessory dwelling|accessory apartment|granny|casita|in.?law|garage apartment|guest house|carriage house",ignore_case=TRUE)
no_adu <- regex("no adu|not an adu",ignore_case=TRUE)
norm_addr <- \(x) x |> toupper() |> str_replace_all("[^A-Z0-9 ]"," ") |> str_squish()
accessory <- c("Accessory Building","Addition","Alteration")

# 1. Permits ---------------------------------------------------------------------------------------------------------------------
wk_raw <- rd("wake","^wake_residential_2.*csv$") |> mutate(date=ms(ISSUE_DATE))
wk <- \(rule) wk_raw |> transmute(place="Wake",key=as.character(PIN),date,district=DISTRICT,
  kind=case_when(PERMIT_TYPE=="Residential Accessory Building Structure"&WORK_CLASS %in% accessory&str_detect(DESCRIPTION,rule)&!str_detect(DESCRIPTION,no_adu) ~ "adu",
                 PERMIT_TYPE=="Residential Building"&WORK_CLASS=="New One- and Two-Family Dwelling" ~ "house",TRUE~"other"),lon=geo_lon,lat=geo_lat)
bo <- rd("boise","^boise_new_residential_2.*csv$") |> mutate(date=as_date(IssuedDate)) |> filter(!is.na(date)) |>
  transmute(place="Boise",key=norm_addr(PropertyAddress),date,district=NA_character_,
            kind=case_when(LivingUnits=="ADU" ~ "adu",LivingUnits=="Single Family"&ResidentialType=="Single family" ~ "house",TRUE~"other"),lon=geo_lon,lat=geo_lat)
screen <- \(p) {
  p <- p |> filter(kind!="other",!is.na(date),!is.na(key),!is.na(lon),!is.na(lat))
  houses <- p |> filter(kind=="house") |> select(place,key,hdate=date)
  p |> filter(kind=="adu") |> mutate(id=row_number()) |> left_join(houses,by=c("place","key"),relationship="many-to-many") |>
    summarise(paired=any(abs(as.numeric(date-hdate))<=PAIR_DAYS,na.rm=TRUE),.by=c(id,place,key,date,district,lon,lat)) |>
    arrange(place,key,date) |> mutate(year=year(date)) |> distinct(place,key,year,.keep_all=TRUE)
}
adus_wake <- screen(wk(adu_narrow)); adus_wake_wide <- screen(wk(adu_wide)); adus_boise <- screen(bo)

# 2. Tracts, exposure and land ---------------------------------------------------------------------------------------------------
tr_all <- st_read("/vsizip/data/raw/tiger/cb_2024_us_tract_500k.zip",quiet=TRUE) |> select(GEOID,STATEFP,COUNTYFP)
pl_nc <- tigris::places("NC",year=2024,cb=TRUE,progress_bar=FALSE); pl_id <- tigris::places("ID",year=2024,cb=TRUE,progress_bar=FALSE)
other_towns <- pl_nc |> filter(!NAME %in% WAKE_PERMIT_DISTRICTS) |> st_transform(5070)
share_in <- \(t,poly) { a0 <- as.numeric(st_area(t)); ins <- st_intersection(t |> mutate(row=row_number()) |> select(row),st_sf(geometry=st_union(poly))) |> st_collection_extract("POLYGON")
  a <- tapply(as.numeric(st_area(ins)),ins$row,sum); replace_na(as.numeric(a[as.character(seq_len(nrow(t)))]),0)/a0 }
tw <- tr_all |> filter(STATEFP=="37",COUNTYFP=="183") |> st_transform(5070)
tb <- tr_all |> filter(STATEFP=="16",COUNTYFP=="001") |> st_transform(5070)
cells <- bind_rows(tw |> mutate(place="Wake",share=1-share_in(tw,other_towns)),
                   tb |> mutate(place="Boise",share=share_in(tb,st_transform(pl_id |> filter(NAME=="Boise City"),5070)))) |> filter(share>=.1)
acs <- bind_rows(map(c("nc","id"),\(s) read_csv(file.path(cache,sprintf("acs_%s_tracts_2024.csv",s)),show_col_types=FALSE,col_types=cols(GEO_ID="c",county_fips="c",.default="d"))))
cells <- cells |> left_join(acs,by=c("GEOID"="GEO_ID")) |> filter(!is.na(median_value),sf_homes>0) |> mutate(sf_homes_elig=sf_homes*share,log_value=log(median_value))
nlcd <- rast("/vsizip/data/raw/nlcd/Annual_NLCD_LndCov_2024_CU_C1V1.zip/Annual_NLCD_LndCov_2024_CU_C1V1.tif")
land <- map_dfr(split(cells,cells$place),\(g) { v <- project(vect(st_transform(g,4326)),crs(nlcd)); r <- crop(nlcd,ext(v))
  ex <- \(l) terra::extract(l,v,fun=mean,na.rm=TRUE)[[2]]
  tibble(place=g$place,GEOID=g$GEOID,open_share=ex(classify(r,cbind(c(41,42,43,52,71,81,82),1),others=0))/ex(classify(r,cbind(11,0),others=1))) })
cells <- left_join(cells,land,by=c("place","GEOID")) |> st_drop_geometry()

# 3. Tract-year counts -----------------------------------------------------------------------------------------------------------
count_adus <- \(a,keep=\(x) rep(TRUE,nrow(x))) {
  p <- a |> filter(year %in% YEARS,!paired) |> filter(keep(pick(everything())))
  p |> st_as_sf(coords=c("lon","lat"),crs=4326) |> st_transform(st_crs(tr_all)) |> st_join(tr_all |> select(GEOID)) |> st_drop_geometry() |>
    count(place,GEOID,year,name="events") }
ev_wake <- count_adus(adus_wake,\(x) x$district %in% WAKE_PERMIT_DISTRICTS)
ev_wake_wide <- count_adus(adus_wake_wide,\(x) x$district %in% WAKE_PERMIT_DISTRICTS)
ev_boise <- count_adus(adus_boise)
panel_of <- \(ev,pl) cells |> filter(place==pl) |> cross_join(tibble(calendar=YEARS)) |> left_join(ev |> rename(calendar=year),by=c("place","GEOID","calendar")) |>
  mutate(events=replace_na(events,0),city=place,phase=3,tract=GEOID)
# Main Wake series uses only the narrow rule (explicit ADU / accessory dwelling / casita wording), the ones we are confident are ADUs;
# the wider in-law / guest-house rule is kept as a sensitivity.
panel <- bind_rows(panel_of(ev_wake,"Wake"),panel_of(ev_boise,"Boise")); panel_wide <- bind_rows(panel_of(ev_wake_wide,"Wake"),panel_of(ev_boise,"Boise"))
write_csv(panel |> select(city,tract,calendar,phase,events,sf_homes_elig,median_value,open_share,share_no_vehicle,share_ba_plus,owner_share,share_sf_detached,median_yr_built),file.path(out,"wake_boise_panel.csv"))

# 4. Live-model prediction and Illinois effect of adding the donors ----------------------------------------------------------------
input <- readRDS(file.path(cache,"challenge_panel.rds")); il <- readRDS(file.path(cache,"validation.rds"))
features <- c("log_value","owner_share","share_sf_detached","share_ba_plus","median_yr_built","share_no_vehicle")
weights <- colMeans(do.call(rbind,jsonlite::fromJSON("prototypes/adu_uptake_il/completion_cohorts.json")$finals_by_lag)/jsonlite::fromJSON("prototypes/adu_uptake_il/completion_cohorts.json")$permits)
train0 <- input$train
fit_il <- \(extra=NULL,label) {
  d <- bind_rows(train0,if(!is.null(extra)) select(extra,any_of(names(train0)))) |> mutate(market=factor(city),first=as.numeric(phase==1),second=as.numeric(phase==2),y=events)
  m <- gam(reformulate(c("offset(log(sf_homes_elig))","first","second",features,"s(market,bs='re')"),"y"),data=d,family=poisson(),method="REML")
  pred <- \(x) { z <- as_tibble(x) |> mutate(first=0,second=0,market=factor(levels(d$market)[1],levels=levels(d$market)))
    for(v in features){ b <- quantile(d[[v]],CLIP); z[[v]] <- pmax(b[1],pmin(b[2],z[[v]])) }
    as.numeric(predict(m,z,type="response",exclude="s(market)")) }
  path <- c(exp(coef(m)[c("first","second")]),1,1,1); loc <- input$local
  gross <- sum(pred(il$Illinois)); net <- gross-sum(loc$share*pmin(pred(loc),loc$baseline*loc$sf_homes_elig)); permits <- net*path
  finished <- map_dbl(CHALLENGE_YEARS,\(i) sum(rev(permits[1:i])*weights[1:i]))
  sig <- 1/sqrt(m$sp); re <- coef(m)[grepl("^s\\(market\\)",names(coef(m)))]
  list(row=tibble(model=label,permits_5yr=sum(permits),completions_5yr=sum(finished),illinois_rate_per_10k=gross*1e4/sum(il$Illinois$sf_homes_elig),city_sd=sig,
                  log_value_coef=coef(m)[["log_value"]]),re=tibble(city=levels(d$market),effect=re),pred=pred)
}
base_fit <- fit_il(NULL,"Live: six donors")
fits <- list(base_fit,fit_il(filter(panel,city=="Boise"),"+ Boise"),fit_il(filter(panel,city=="Wake"),"+ Wake"),
             fit_il(panel,"+ Wake + Boise"),fit_il(panel_wide,"+ Wake (wider text rule) + Boise"))
headline <- map_dfr(fits,"row"); re_tbl <- fits[[4]]$re

# Live-model (six donors) check on the new panels, by place and year, and by value / open land
chk <- panel |> mutate(homes=sf_homes_elig,pred=base_fit$pred(pick(everything())))
by_place <- chk |> summarise(tracts=n_distinct(tract),homes=round(sum(sf_homes_elig)/length(YEARS)),observed=sum(events),predicted=round(sum(pred),1),
  obs_per_10k_yr=observed/sum(sf_homes_elig)*1e4,pred_per_10k_yr=predicted/sum(sf_homes_elig)*1e4,obs_over_pred=observed/predicted,.by=city)
by_year <- chk |> summarise(observed=sum(events),predicted=round(sum(pred),1),obs_over_pred=observed/predicted,.by=c(city,calendar)) |> arrange(city,calendar)
band <- \(g) g |> summarise(tracts=n_distinct(tract),observed=sum(events),predicted=round(sum(pred),1),obs_over_pred=observed/predicted,.groups="drop")
chk <- chk |> mutate(value_band=cut(median_value,c(0,200e3,300e3,400e3,Inf),labels=c("<$200k","$200-300k","$300-400k",">$400k")),
  open_band=cut(open_share,c(-Inf,.05,.2,.5,Inf),labels=c("<5% open","5-20%","20-50%",">50% open")))
by_value <- chk |> group_by(city,value_band) |> band(); by_open <- chk |> group_by(city,open_band) |> band()
wide_check <- tibble(rule=c("narrow, used in the main panel (ADU / accessory dwelling / casita wording)","wider, sensitivity only (adds in-law, garage apartment, guest house, carriage house)"),
  wake_adus_2021_25=c(sum(ev_wake$events),sum(ev_wake_wide$events)))
wake_dist <- adus_wake |> filter(year %in% YEARS,!paired) |> count(district,name="adus_2021_25")
k <- \(x,dg=2) knitr::kable(x,digits=dg,format="pipe")
writeLines(c("# Wake County and Boise as candidate donors","","Generated by wake_boise_donors.R. Diagnostic only; the live model and app are unchanged.","",
 sprintf("Wake ADUs use the narrow text rule. Years %s, treated as mature (phase 3). Wake = county permitting jurisdiction (DISTRICT in %s); exposure = ACS single-family homes x tract share outside other incorporated places. Boise = city limits.",
         paste(range(YEARS),collapse="-"),paste(WAKE_PERMIT_DISTRICTS,collapse=", ")),"",
 "## Live six-donor model vs the new panels",k(by_place),"","## By year",k(by_year,2),"","## By value band",k(by_value),"","## By open-land band",k(by_open),"",
 "## Wake ADU text rule sensitivity",k(wide_check,0),"","## Wake ADUs by permit district (after pairing)",k(wake_dist,0),"",
 "## Illinois effect of adding them as training donors (clipping as in the live model)",k(headline,3),"","## City random effects, + Wake + Boise fit (log scale; 0 = typical)",k(re_tbl,3)),
 file.path(out,"wake_boise_donors.md"))
print(by_place);print(by_year,n=20);print(by_value,n=20);print(by_open,n=20);print(wide_check);print(headline,width=Inf)
