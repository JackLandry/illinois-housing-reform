# Purpose: Assemble the original six-market (optional Thurston comparison) tract-period training panel for the ADU challenge estimate.
# Inputs: Observed classified permits, ACS characteristics, zoning and Chicago project/eligible-site files; screening and phase assignments are model choices.
# Outputs: data/cache/adu_benchmarks/challenge_panel.rds and validation panels.
# Pipeline: scripts/rebuild.sh adu stage, second step after model_non_ca_adus.R.
# Supports: prototypes/adu_uptake_benchmarks/README.md and output/statewide_scenarios.md.
# Run: Rscript prototypes/adu_uptake_benchmarks/challenge_multilevel.R from the repository root.
# Housing Challenge panel. Run from repo root after model_non_ca_adus.R.
suppressPackageStartupMessages({
  library(data.table)
  library(sf)
  library(tigris)
  library(tidyverse)
})
options(tigris_use_cache=TRUE)
sf_use_s2(FALSE)
base <- "prototypes/adu_uptake_benchmarks"
source(file.path(base,"benchmark_helpers.R"))

# 1. Reconcile observed permit classifications against the city panels before pooling.
out <- file.path(base,"output")
raw <- "data/raw/adu_benchmarks"
panel <- readRDS("data/cache/adu_benchmarks/validation.rds")
il_base <- "prototypes/adu_uptake_il"
places_csv <- tempfile(fileext=".csv")
# Use existing ACS definitions and full-precision place data, avoiding rounded report inputs.
py <- "import sys,tomllib,pandas as pd; sys.path.insert(0,'prototypes/adu_uptake_ca'); from build_tract_panel import covariates; a=tomllib.load(open('prototypes/adu_uptake_il/assumptions.toml','rb')); lp=a['legal_places']; b=a['baseline']; pp=b.get('place_pct',{}); names={'Chicago':lp['chicago'],**lp['others']}; raw=covariates('17','160'); rows=[(k,'17'+v,1.0,pp.get(k,b['others_pct'])/100) for k,v in lp['others'].items()]; chi=[('Chicago','17'+lp['chicago'],b['chicago_unrestricted_share'],b['chicago_unrestricted_pct']/100),('Chicago','17'+lp['chicago'],b['chicago_restricted_share'],b['chicago_restricted_pct']/100)]; all_rows=chi+rows; d=raw.loc[[r[1] for r in all_rows]].copy(); d['place']=[r[0] for r in all_rows]; d['share']=[r[2] for r in all_rows]; d['baseline']=[r[3] for r in all_rows]; d.to_csv(sys.argv[1],index=False)"
stopifnot(system2(".venv/bin/python",c("-c",shQuote(py),places_csv))==0)
local <- read_csv(places_csv,show_col_types=FALSE) |> mutate(log_value=log(median_value),sf_homes_elig=sf_homes)
# Use the same dated classifications and eligible tracts as the city benchmarks.
cities <- c("Bend","Durham","Raleigh","Minneapolis","Portland")
permits <- read_csv(file.path(out,"sf_adu_permits_classified.csv"),
  col_types=cols(.default=col_character(),issue_date=col_date(),year=col_integer())) |>
  filter(city %in% cities)
expected <- bind_rows(panel[cities]) |> select(city,tract,year,adu_sf,adu_new_home)
check <- permits |> summarise(existing=sum(adu_category=="existing_sf_adu"),
                              paired=sum(adu_category=="new_home_sf_adu"),.by=c(city,tract,year))
audit <- full_join(expected,check,by=c("city","tract","year"))
stopifnot(all(audit$adu_sf==coalesce(audit$existing,0L)),
          all(audit$adu_new_home==coalesce(audit$paired,0L)),
          all(year(permits$issue_date)==permits$year))
# Calendar panels omit the reform-year stubs. Apply the same city filters to those months.
tracts <- st_read(paste0("/vsizip/",normalizePath("data/raw/tiger/cb_2024_us_tract_500k.zip")),quiet=TRUE)
tracts <- st_transform(tracts[tracts$GEOID %in% expected$tract,"GEOID"],5070)
latest <- function(city,prefix) {
  paths <- list.files(file.path(raw,city),paste0("^",prefix,".*[.]csv$"),full.names=TRUE)
  stopifnot(length(paths)>0)
  tail(sort(paths),1)
}
zone <- function(path) st_make_valid(st_transform(st_read(file.path(raw,path),quiet=TRUE),5070))
early <- function(x,city_name,z,id,date_col,start,end) {
  x <- as_tibble(x) |> filter(.data[[date_col]]>=as.Date(start),.data[[date_col]]<as.Date(end))
  if(!nrow(x)) return(tibble())
  x |> st_as_sf(coords=c("X","Y"),crs=4326) |> st_transform(5070) |>
    st_filter(z) |> st_join(tracts,left=FALSE) |> st_drop_geometry() |>
    filter(GEOID %in% panel[[city_name]]$tract) |> distinct(.data[[id]],.keep_all=TRUE) |>
    transmute(city=city_name,tract=GEOID,site_id,permit_id=as.character(.data[[id]]),
              issue_date=as.Date(.data[[date_col]]),adu_category=if_else(is_new_primary,"new_home_sf_adu","existing_sf_adu"))
}
nc <- places(state="NC",cb=TRUE,year=2023,progress_bar=FALSE)
d <- fread(latest("durham","durham_building_permits_200710_"),
           colClasses=list(character=c("PARCEL_ID","PIN","PIN15","PermitNum","PID")))
d <- durham_permits(d,city_poly=st_transform(nc[nc$GEOID=="3719000",],5070),years=2019L)
d <- bind_rows(d$data,d$new_home_adus) |> filter(PermitNum!="19104303") # deck/porch work only
dz <- zone("durham/durham_zoning.geojson")
dur <- early(d,"Durham",dz[grepl("^(RR|RS-|RU-|RC)",dz$UDO_LABEL),],"PermitNum","issue_date","2019-10-01","2020-01-01")
ral_read <- function(file) fread(file,colClasses=list(character=c("pin","permitnum")))
r <- ral_read(file.path(raw,"raleigh/raleigh_adu_permits.csv"))
rs <- ral_read(latest("raleigh","raleigh_new_sfd_permits_201901_"))
rn <- ral_read(latest("raleigh","raleigh_non_sf_permits_201901_"))
# Include all years for the parcel-pair join, then retain only the reform-year stub.
r <- raleigh_permits(r,rs,rn,years=2020:2025,sfd_window_days=365L)
r <- bind_rows(r,attr(r,"screen")$new_home_adus)
# The earlier candidate search covers pre-December 2020. No confirmed new ADU
# in that interval. Fail for review if the underlying records change.
prior <- fread(latest("raleigh","raleigh_pre2021_adu_candidates_"))
prior <- prior[parse_ms_date(issueddate)>=as.Date("2020-07-22")]
stopifnot(identical(prior$permitnum,"BLDR-042980-2020")) # ambiguous in-law suite
rz <- zone("raleigh/raleigh_zoning.geojson")
ral <- early(r,"Raleigh",rz[rz$ZONE_TYPE %in% c("R-1","R-2","R-4","R-6","R-10"),],"permitnum","adu_date","2020-07-22","2021-01-01")
print(bind_rows(ral,dur))
# Use prior permits (including paired projects) to prevent counting a second ADU.
history <- bind_rows(permits,ral,dur) |> arrange(issue_date,permit_id)
stopifnot(all(!is.na(history$site_id) & nzchar(history$site_id)),!anyNA(history$issue_date))
# Earlier Portland permits establish prior ADUs without contributing exposure.
pdx <- as.data.table(read.csv(file.path(raw,"portland/portland_adu_permits.csv")))
prior_sites <- portland_permits(pdx,years=1995:2017)$pre_screen |>
  as_tibble() |> filter(!is_non_sf_host, nzchar(site_id)) |> pull(site_id)
first <- history |> distinct(city,site_id,.keep_all=TRUE) |>
  filter(city!="Portland" | !site_id %in% prior_sites)
# Record creation approximates intake. Keep issue dates for counting outcomes.
intake <- permits |> filter(city=="Portland",adu_category=="existing_sf_adu") |>
  left_join(as_tibble(pdx) |> select(APPLICATION,CREATE_DATE),
            by=c("permit_id"="APPLICATION"),relationship="many-to-one") |>
  mutate(created=as.Date(substr(CREATE_DATE,1,10))) |>
  summarise(classified=n(),prior_rules=sum(created<as.Date("2018-08-01")),
            retained=sum(permit_id %in% first$permit_id[first$city=="Portland"]),.by=year) |>
  arrange(year)
stopifnot(!anyNA(intake))
grid_counts <- function(name,start,n) {
  dates <- seq(as.Date(start),by="year",length.out=n+1)
  stock <- panel[[name]] |> as_tibble() |> distinct(tract,.keep_all=TRUE) |>
    select(tract,sf_homes_elig,all_of(vars))
  counts <- first |> filter(city==name) |> mutate(period=findInterval(issue_date,dates)) |>
    filter(between(period,1,n)) |>
    summarise(all_events=n(),events=sum(adu_category=="existing_sf_adu"),.by=c(tract,period))
  crossing(stock,period=seq_len(n)) |> left_join(counts,by=c("tract","period")) |>
    mutate(across(c(events,all_events),~replace_na(.x,0L)),city=name,
           phase=if_else(city %in% c("Portland","Minneapolis","Bend"),3L,pmin(period,3L)),
           calendar=as.integer(format(dates[period]+182,"%Y")))
}
extended <- grid_counts("Portland","2018-01-01",8)
bend <- grid_counts("Bend","2020-01-01",5)
train <- bind_rows(grid_counts("Raleigh","2020-07-22",5),grid_counts("Durham","2019-10-01",6),
                   filter(extended,calendar>=2020),grid_counts("Minneapolis","2022-01-01",4),bend)
# Chicago's North and Northwest pilot areas (no owner-occupancy rule or block cap), full years 2022-25.
# The pilot began May 2021; like Minneapolis, all four years count as the later pace.
chicago <- as_tibble(panel$Chicago) |> filter(year %in% 2022:2025) |>
  transmute(tract, period=year-2021L, sf_homes_elig, across(all_of(vars)),
            events=as.integer(observed), all_events=as.integer(observed),
            city="Chicago", phase=3L, calendar=as.integer(year))
stopifnot(sum(chicago$events)==28, sum(chicago$sf_homes_elig)==60436)
# Thurston is only needed to reproduce the historical comparison.
thurston <- NULL
if ("--with-thurston" %in% commandArgs(TRUE)) {
  # Thurston County, WA (2021-25): countywide layer covering Olympia, Lacey, Tumwater, Yelm, Tenino
  # and unincorporated Thurston County (Ordinance 15952, Dec 15, 2020; WA HB 1337 / Ord. 16575 adopted Dec 16, 2025).
  th_file <- latest("thurston","thurston_permits_sf_adu_2")
  th_raw <- fread(th_file, colClasses=list(character="PARNUM")) |> as_tibble() |>
    transmute(parcel=PARNUM, date=as.Date(as.POSIXct(ISSUEDATE/1000, origin="1970-01-01", tz="UTC")),
              kind=if_else(BPTYPE_Desc=="Accessory Dwelling","adu","house"), lon, lat,
              permit_id=as.character(row_number())) |>
    filter(!is.na(parcel), nzchar(parcel), !is.na(date), !is.na(lon), !is.na(lat))
  th_houses <- th_raw |> filter(kind=="house") |> select(parcel, hdate=date)
  th_adus <- th_raw |> filter(kind=="adu") |>
    left_join(th_houses, by="parcel", relationship="many-to-many") |>
    summarise(paired=any(abs(as.numeric(date-hdate))<=365, na.rm=TRUE), .by=c(permit_id,parcel,date,lon,lat)) |>
    arrange(date, permit_id) |>
    distinct(parcel, .keep_all=TRUE) |>
    mutate(calendar=as.integer(format(date,"%Y"))) |>
    filter(calendar %in% 2021:2025)
  th_tracts <- st_read(paste0("/vsizip/",normalizePath("data/raw/tiger/cb_2024_us_tract_500k.zip")),quiet=TRUE) |>
    filter(STATEFP=="53", COUNTYFP=="067") |> select(GEOID) |> st_transform(4326)
  th_acs <- read_csv(file.path(raw,"acs_wa_tracts_2024.csv"), show_col_types=FALSE,
                     col_types=cols(GEO_ID="c", county_fips="c", .default="d")) |>
    filter(str_starts(GEO_ID,"53067"), !is.na(median_value), sf_homes>0) |>
    mutate(log_value=log(median_value), sf_homes_elig=sf_homes)
  th_pts <- th_adus |> st_as_sf(coords=c("lon","lat"), crs=4326) |>
    st_join(th_tracts, left=TRUE) |> st_drop_geometry()
  stopifnot(!anyNA(th_pts$GEOID), all(th_pts$GEOID %in% th_acs$GEO_ID))
  th_counts <- th_pts |> summarise(all_events=n(), events=sum(!paired), .by=c(GEOID, calendar))
  thurston <- crossing(th_acs |> select(tract=GEO_ID, sf_homes_elig, all_of(vars)), calendar=2021:2025) |>
    left_join(th_counts, by=c("tract"="GEOID","calendar")) |>
    mutate(across(c(events, all_events), ~replace_na(.x, 0L)),
           city="Thurston", period=calendar-2020L, phase=3L)
  stopifnot(sum(thurston$events)==124, nrow(th_acs)==61, sum(th_acs$sf_homes)==89144)
}
# 2. Add Chicago pilot tracts and Thurston County to the training panel.
train <- bind_rows(train, chicago, thurston)
stopifnot(all(train$sf_homes_elig>0), all(train$events<=train$all_events),
          !anyDuplicated(train[c("city","tract","period")]),
          identical(sort(unique(train$city)),sort(c(cities,"Chicago",if (!is.null(thurston)) "Thurston"))),
          sum(extended$events)==sum(intake$retained))
print(intake)
print(train |> summarise(existing=sum(events),paired=sum(all_events-events),.by=c(city,period)),n=Inf)
# 3. Save the assembled observed panel; model fitting and statewide projections happen in statewide_scenarios.R.
saveRDS(list(train=train,local=local,extended=extended,intake=intake),"data/cache/adu_benchmarks/challenge_panel.rds")
