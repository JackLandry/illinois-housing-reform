# Exploratory only. Run from repo root after the regional and suburban permit screens.
suppressPackageStartupMessages({library(tidyverse); library(sf)})
source("prototypes/adu_uptake_benchmarks/benchmark_helpers.R")
out <- "prototypes/adu_uptake_benchmarks/output/"
cache <- "data/cache/adu_benchmarks/"
raw <- "data/raw/adu_benchmarks/"
tacoma_start <- as.Date("2019-05-01")
tacoma_years <- 5L
tacoma_boundaries <- seq(tacoma_start, by="year", length.out=tacoma_years + 1L)
fetch <- function(url,path) {
  if (!file.exists(path)) download.file(url,path,mode="wb")
  path
}
read_data <- function(path) as_tibble(data.table::fread(path,colClasses="character",na.strings=c("","NA")))
shape <- function(path) st_read(paste0("/vsizip/",normalizePath(path)),quiet=TRUE)
features <- c("log_value","owner_share","share_sf_detached","share_ba_plus","median_yr_built","share_no_vehicle")
base <- readRDS(paste0(cache,"challenge_panel.rds"))$train |>
  mutate(state=recode(city,Raleigh="NC",Durham="NC",Chicago="IL",Minneapolis="MN",Portland="OR",Bend="OR"),
         tract=as.character(tract),source="Original")
fields <- c("city","state","source","tract","calendar","phase","events","sf_homes_elig",features)
stock <- function(d) d |> mutate(across(c(sf_homes,median_value,all_of(features[-1])),as.numeric),
   log_value=log(median_value),sf_homes_elig=sf_homes) |>
   filter(sf_homes>0,if_all(all_of(features),is.finite))
ca <- read_data("data/cache/ca_tract_adu_panel.csv") |>
  filter(year=="2020",in_scag_region=="True"|in_bay_area=="True") |> stock() |>
  mutate(source=if_else(in_bay_area=="True","OBI","SCAG"),state="CA")
local <- map_dfr(c("wa","nc","md"),function(s)
  read_data(paste0(cache,"acs_",s,"_tracts_2024.csv")) |>
    rename(tract=GEO_ID) |> mutate(state=toupper(s),source="Suburban")) |>
  filter(substr(tract,1,5) %in% c("53033","53053","37183","37063","37037","24031")) |> stock()
homes <- bind_rows(ca,local) |> select(tract,source,state,sf_homes_elig,all_of(features))
tracts <- shape("data/raw/tiger/cb_2024_us_tract_500k.zip") |>
  select(tract=GEOID) |> inner_join(homes,by="tract") |> st_transform(5070)
# Assign whole tracts to one city using a point on the surface, including zero-event tracts.
stock_geo <- map_dfr(c("06","37","53","24"),function(id){
  file <- paste0("tl_2024_",id,"_place.zip")
  places <- shape(fetch(paste0("https://www2.census.gov/geo/tiger/TIGER2024/PLACE/",file),paste0("data/raw/tiger/",file))) |>
    filter(CLASSFP %in% c("C1","C2","C5","C6","C7","C8","C9")) |> select(NAME) |> st_transform(5070)
  t <- tracts |> filter(substr(tract,1,2)==id)
  pt <- st_point_on_surface(st_geometry(t))
  t$place <- places$NAME[map_int(st_intersects(pt,places),~.x[1])]
  t
}) |> mutate(city=case_when(
  state=="CA"~paste("CA",coalesce(place,paste("county",substr(tract,1,5)))),
  state=="MD" & !place %in% c("Rockville","Gaithersburg","Takoma Park")~"Montgomery Co., MD",
  place %in% c("Bellevue","Tacoma")~place, place=="Cary"~"Cary, NC")) |> drop_na(city)
saveRDS(stock_geo,paste0(cache,"expanded_geo.rds"))
# First observed screened event per parcel, including 2018-19 lookback.
cal_events <- map_dfr(c("obi","scag"),function(region)
  read_data(paste0("data/cache/ca_adu_events_",region,"_no_sfd_match.csv")) |>
    transmute(tract,calendar=as.integer(year),bp,CNTY_NAME,JURIS_NAME,
              key=str_remove_all(toupper(APN),"[^A-Z0-9]"))) |>
  arrange(bp) |> distinct(CNTY_NAME,JURIS_NAME,key,.keep_all=TRUE) |>
  filter(calendar>=2020) |> count(tract,calendar,name="events")
candidates <- function(city) read_data(list.files(paste0(raw,city),"candidates.*csv$",full.names=TRUE) |> sort() |> tail(1))
wa <- read_data(paste0(out,"wa_suburb_adu_permits.csv")) |>
  filter(dup_parcel=="FALSE",date_basis=="issued",city=="Bellevue"|host_sf=="TRUE") |> rename(permit=permit_id)
ids <- candidates("bellevue") |> filter(PERMITNUMBER %in% (wa |> filter(city=="Bellevue",
    host_class=="existing_home_adu",substr(date_used,1,4) %in% 2021:2025) |> pull(permit))) |> pull(ObjectId)
bel <- st_read(fetch(paste0("https://services1.arcgis.com/EYzEZbDhXZjURPbP/arcgis/rest/services/",
 "Bellevue_Permit_Data_ADU/FeatureServer/0/query?objectIds=",paste(ids,collapse=","),
 "&outFields=PERMITNUMBER&outSR=4326&returnGeometry=true&f=geojson"),
 paste0(raw,"bellevue/issued_points.geojson")),quiet=TRUE)
coords <- bind_rows(
  tibble(city="Bellevue",permit=bel$PERMITNUMBER,lon=as.character(st_coordinates(bel)[,1]),lat=as.character(st_coordinates(bel)[,2])),
  candidates("tacoma") |> transmute(city="Tacoma",permit=permit_number,lon=longitude,lat=latitude),
  candidates("cary") |> filter(!is.na(issuedate)) |> transmute(city="Cary, NC",permit=permitnum,lon=longitude,lat=latitude),
  candidates("montgomery_md") |> filter(!is.na(issueddate)) |> transmute(city="Montgomery Co., MD",permit=permitno,lon=location.longitude,lat=location.latitude))
screen <- bind_rows(
  wa,
  read_data(paste0(out,"suburb_donor_adu_permits.csv"))) |>
  mutate(issue_date=as.Date(date_used),
         calendar=as.integer(format(issue_date,"%Y")),
         policy_year=if_else(city=="Tacoma",
                             anniversary_period(issue_date,tacoma_start,tacoma_years),
                             NA_integer_)) |>
  filter(host_class=="existing_home_adu",
         (city=="Tacoma" & !is.na(policy_year)) |
           (city!="Tacoma" & between(calendar,2020,2025) & (city!="Bellevue" | calendar>=2021))) |>
  mutate(calendar=if_else(city=="Tacoma",
                          as.integer(format(tacoma_boundaries[policy_year] + 182,"%Y")),
                          calendar))
points <- screen |> inner_join(coords,by=c("city","permit"),relationship="many-to-one") |>
  drop_na(lon,lat) |> st_as_sf(coords=c("lon","lat"),crs=4326) |> st_transform(5070)
located <- st_join(points,stock_geo |> filter(state!="CA") |> select(tract,market=city)) |>
  st_drop_geometry() |> filter(city==market) |> count(tract,calendar,name="events")
# Tacoma's calendar labels are the midpoint years of complete May-to-May policy years.
tacoma_grid <- stock_geo |> filter(city=="Tacoma") |> st_drop_geometry() |> as_tibble() |>
  crossing(calendar=2019:2023)
other_grid <- stock_geo |> filter(city!="Tacoma") |> st_drop_geometry() |> as_tibble() |>
  crossing(calendar=2020:2025) |> filter(city!="Bellevue"|calendar>=2021)
expanded <- bind_rows(tacoma_grid,other_grid) |>
  left_join(bind_rows(cal_events,located),by=c("tract","calendar")) |>
  mutate(events=replace_na(events,0L),
         phase=case_when(city=="Tacoma" & calendar==2019L ~ 1L,
                         city=="Tacoma" & calendar==2020L ~ 2L,
                         TRUE ~ 3L))
stopifnot(setequal(unique(expanded$phase[expanded$city=="Tacoma"]),1:3),
          sum(expanded$events[expanded$city=="Tacoma" & expanded$phase==1L])>0,
          sum(expanded$events[expanded$city=="Tacoma" & expanded$phase==2L])>0)
print(count(screen,city))
print(expanded |> summarise(events=sum(events),tracts=n_distinct(tract),.by=c(city,phase)))
print(expanded |> group_by(group=if_else(state=="CA",source,city)) |>
  summarise(n=n(),events=sum(events),homes=sum(sf_homes_elig[calendar==2023])))
panel <- bind_rows(select(base,all_of(fields)),select(expanded,all_of(fields)))
stopifnot(!anyNA(panel),!anyDuplicated(panel[c("city","tract","calendar")]),all(panel$sf_homes_elig>0))
saveRDS(panel,paste0(cache,"expanded.rds"))
