# EXPLORATORY / ILLUSTRATIVE — outside the canonical rebuild; supports linked research notes.
# Purpose: Test how standard transit-oriented development screening inputs change when aggregated statewide.
# Inputs (observed/estimated/assumed): Observed TOD screen and housing/land inputs; distance bands, sparse filters and scenario multipliers are assumptions.
# Outputs: Statewide TOD comparison CSV and summary.
# Pipeline position: no automatic rebuild stage; run manually to reproduce the linked exploratory analysis.
# Documentation: statewide_tod.md; see prototypes/missing_middle/README.md for dependencies and order.
# Run from repository root: Rscript prototypes/missing_middle/statewide_tod.R

# Run from repo root after TOD and illinois/estimates.py. Keep TOD outputs read-only.
suppressPackageStartupMessages({library(tidyverse); library(sf); library(fixest)})
source("prototypes/tod_il/lot_lib.R")
source("prototypes/tod_il/block_places.R")
source("prototypes/tod_il/block_baseline.R")
source("prototypes/completion_timing/timing_lib.R")
setFixest_notes(FALSE)
out <- "prototypes/missing_middle/"
tod <- "prototypes/tod_il/output/"
read_tod <- function(file) read_csv(paste0(tod,file,".csv"),show_col_types=FALSE)
limits <- read_limits()
ex <- yaml::read_yaml("prototypes/tod_il/assumptions.yml")$extrapolation
target <- ex$moderate_target
BANDS <- c("5,000+", "2,500", "1,000-1,350", "400-700", "300 or less")
band_of <- function(x) case_when(x>=5000~BANDS[1],x>=2500~BANDS[2],x>=1000~BANDS[3],
                                 x>=400~BANDS[4],.default=BANDS[5])
places <- block_places()
city <- filter(places,place_key=="14000")
screen <- read_tod("il_tract_tod_screen") |>
  transmute(tract=as.character(geoid),value=median_value_acs,area_group)
# Recreate the original block assignment so the six-unit test changes only
# the response outcome. Match each permit in the transit footprint first.
cache <- "data/cache/tod_il/middle_assignments.rds"
inputs <- c("data/raw/chicago_permits/zoning_2016_01.geojson",
            "prototypes/parking_demand/output/act_coverage_strict.geojson",
            "data/raw/tiger/tl_2020_17_tabblock20.zip",
            file.path(tod,"chicago_projects_2021_2025.csv"),"prototypes/tod_il/lot_lib.R",
            "data/cache/tod_il/project_lots.csv")
cached_rds(cache,inputs,function(){
  zone <- st_read("data/raw/chicago_permits/zoning_2016_01.geojson", quiet = TRUE) |> rename_with(tolower, -geometry) |> st_transform(CRS_M) |> st_make_valid() |>
    mutate(code = density_code(zone_class)) |> filter(!is.na(code)) |> select(code)
  act <- st_read("prototypes/parking_demand/output/act_coverage_strict.geojson", quiet = TRUE) |> st_transform(CRS_M) |> st_make_valid() |> st_union()
  block <- st_read("/vsizip/data/raw/tiger/tl_2020_17_tabblock20.zip", quiet = TRUE) |> filter(COUNTYFP20 == "031", HOUSING20 > 0) |> st_transform(CRS_M) |>
    select(block = GEOID20, homes20 = HOUSING20, land = ALAND20) |> st_filter(st_as_sfc(st_bbox(zone)))
  st_agr(block) <- st_agr(zone) <- "constant"
  piece <- st_intersection(block, zone)
  inside <- lengths(st_within(piece, act)) > 0; touch <- lengths(st_intersects(piece, act)) > 0
  part <- st_intersection(piece[touch & !inside, ], act)
  near <- bind_rows(piece[inside,],part)
  proj <- read_csv(inputs[4],col_types=cols(permit="c"),show_col_types=FALSE) |>
    filter(pathway=="by_right") |>
    left_join(read_csv(inputs[6],col_types=cols(permit="c",pin10="c"),show_col_types=FALSE) |>
                select(permit,pin10,gap_m),by="permit",relationship="one-to-one") |>
    st_as_sf(coords=c("longitude","latitude"),crs=4326) |> st_transform(CRS_M)
  assign_piece <- function(p,g) {
    i <- st_nearest_feature(p,g)
    d <- as.numeric(st_distance(p,g[i,],by_element=TRUE))
    tibble(permit=p$permit,units=p$units,lot=if_else(coalesce(p$gap_m<=30,FALSE),
           p$pin10,paste0("project",p$permit)),block=g$block[i],code=g$code[i],ok=d<=30)
  }
  a <- assign_piece(proj,near)
  b <- assign_piece(proj[!a$ok,],piece)
  bind_rows(filter(a,ok) |> mutate(scope="near"),filter(b,ok) |> mutate(scope="outside"))
})
hits <- readRDS(cache) |> semi_join(city,by="block") |>
  mutate(capped=units*pmin(1,6/sum(units)),.by=lot)
stopifnot(!anyDuplicated(hits$permit),all(rowsum(hits$capped,hits$lot)<=6+1e-9))
near_hits <- filter(hits,scope=="near") |>
  summarise(check=sum(units),capped=sum(capped),.by=c(block,code))
chi <- readRDS("data/cache/tod_il/chicago_block_pieces.rds") |> filter(m2>50) |>
  semi_join(city,by="block") |> left_join(near_hits,by=c("block","code")) |>
  mutate(tract=substr(block,1,11),band=band_of(limits$lot_sf_per_home[match(code,limits$code)]),
         low=str_detect(code,"^R[ST]"),density=homes20*4046.86/land,capped=coalesce(capped,0)) |>
  left_join(screen,by="tract")
stopifnot(all(chi$y==coalesce(chi$check,0)))
fit <- fit_baseline(chi)
print(coef(fit))
# Hold baseline rates fixed. Apply the same ceiling to the target and
# reference samples before recomputing their relative rates.
ratios <- function(y) {
  d <- mutate(chi,homes=.data[[y]],band=relevel(factor(band,levels=BANDS),BANDS[2]))
  m <- fepois(homes~band|tract,data=d,offset=~log(m2))
  v <- coef(m)
  r <- c("2,500"=1,setNames(exp(v),sub("^band","",names(v))))
  r[target]/r[BANDS[1:2]]
}
raw <- ratios("y")
cap <- ratios("capped")
print(rbind(raw,cap))
city_now <- bind_rows(filter(chi,low) |> transmute(scope="near",band,now=y),
  filter(hits,scope=="outside",str_detect(code,"^R[ST]")) |>
    transmute(scope,band=band_of(limits$lot_sf_per_home[match(code,limits$code)]),now=units)) |>
  filter(band %in% BANDS[1:2]) |> mutate(area="Chicago",sparse=FALSE,acres=0)
dbf <- unzip(inputs[3],files="tl_2020_17_tabblock20.dbf",exdir=tempdir())
blocks <- foreign::read.dbf(dbf,as.is=TRUE) |>
  transmute(block=GEOID20,homes20=as.numeric(HOUSING20),land=as.numeric(ALAND20)) |>
  filter(homes20>0,land>50) |> anti_join(city,by="block") |>
  left_join(readRDS("data/cache/tod_il/il_block_transit.rds") |> select(block,m2),by="block") |>
  mutate(tract=substr(block,1,11),near=if_else(coalesce(m2,0)>50,m2,0),
         density=homes20*4046.86/land,sf_home=.75*land*SF_PER_M2/homes20) |>
  filter(sf_home>=2500) |> left_join(screen,by="tract") |>
  mutate(area=if_else(area_group=="Cook (incl. Chicago)","Suburban Cook",area_group),
         sparse=density<1)
fill <- readRDS("data/cache/tod_il/il_block_transit.rds") |> filter(m2>50) |>
  mutate(tract=substr(block,1,11)) |> left_join(screen,by="tract") |> pull(value) |> median(na.rm=TRUE)
stopifnot(!anyDuplicated(blocks$block),!anyNA(blocks$area),all(blocks$near<=blocks$land+.01))
cells <- blocks |> mutate(value=coalesce(value,fill),outside=pmax(0,land-near)) |>
  select(-m2) |> pivot_longer(c(near,outside),names_to="scope",values_to="m2") |>
  filter(m2>0) |> split_density()
stopifnot(isTRUE(all.equal(sum(blocks$land),sum(cells$m2))))
cells$now <- predict(fit,newdata=cells,type="response")
print(summarise(cells,now=sum(now),.by=c(area,scope,sparse)))
demo <- read_tod("chicago_demolition_cases") |>
  filter(model=="block",.data$target==.env$target,case==ex$demolition_case)
build <- filter(build_times(),type=="multi")
timing <- ramp_shares(unlist(ex$ramp_cases[[ex$ramp_case]]),build$months,build$ever_completed)
# Empty 2020 blocks have no density denominator. In a separate retrospective
# test use subsequent positive address growth as a lot-count proxy. No overlap
# with either populated-block projection; growth is not a count of permits.
growth <- read_csv("data/cache/il_middle_blocks.csv",col_types=cols(GEOID20="c",place_key="c"),
                   show_col_types=FALSE) |>
  filter(HOUSING20==0,ALAND20>50,gain>0) |>
  mutate(tract=substr(GEOID20,1,11),homes20=gain,land=ALAND20,m2=land,
         density=homes20*4046.86/land,sf_home=.75*land*SF_PER_M2/homes20) |>
  filter(sf_home>=2500) |> left_join(screen,by="tract") |>
  mutate(value=coalesce(value,fill),scope="empty",sparse=density<1,
         area=case_when(place_key=="14000"~"Chicago",area_group=="Cook (incl. Chicago)"~"Suburban Cook",
                        .default=area_group)) |> split_density()
growth$now <- predict(fit,newdata=growth,type="response")
stopifnot(!anyNA(growth$area),!any(growth$GEOID20 %in% blocks$block))
land_cells <- function(d) transmute(d,scope,area,band,sparse,now,acres=1/density)
all_cells <- bind_rows(city_now,land_cells(cells),land_cells(growth))
# Change only additional land outside the original TOD calculation. With an
# area offset, scaling expected counts by area is exactly linear.
aggregate_base <- function(limit) {
  all_cells |> mutate(now=now*if_else(scope=="near",1,pmin(1,limit/acres))) |>
    summarise(now=sum(now),.by=c(scope,area,band,sparse)) |>
    left_join(demo,by=c("band"="current")) |>
    left_join(read_tod("cook_single_share"),by="band")
}
base <- aggregate_base(Inf)
project <- function(multiplier,label,data=base) {
  data |> transmute(model=label,scope,area,band,sparse,now,single=now*single_share,
    ratio=unname(multiplier[band]),gross=now*(ratio-1),
    net=now*(ratio*(1-share_new)-(1-share_now)),
    permits=net*timing[["permit_share"]],finished=net*timing[["finished_share"]])
}
result <- bind_rows(project(raw,"standard"),project(cap,"six"))
summarize_cells <- function(d) d |>
  summarise(across(c(now,single,gross,net,permits,finished),sum),.by=c(model,area))
totals <- function(d) bind_rows(summarize_cells(d),summarize_cells(mutate(d,area="Illinois")))
limited <- function(limit,empty) {
  base <- aggregate_base(limit)
  run <- function(r,label) project(r,label,base)
  totals(filter(bind_rows(run(raw,"standard"),run(cap,"six")),empty | scope!="empty"))
}
summary <- bind_rows(transit=totals(filter(result,scope=="near")),
                     statewide=totals(filter(result,scope!="empty")),
                     plus_empty=totals(result),
                     acre_populated=limited(1,FALSE),
                     quarter_acre=limited(.25,TRUE),
                     half_acre=limited(.5,TRUE),
                     acre=limited(1,TRUE),
                     two_acres=limited(2,TRUE),
                     density_test=totals(filter(result,scope!="empty",!sparse | scope=="near")),.id="coverage")
ref <- read_tod("block_projection_il") |> filter(.data$target==.env$target)
test <- filter(summary,coverage=="transit",model=="standard") |> inner_join(ref,by="area")
stopifnot(nrow(test)==5,all(abs(test$permits-test$net_permits_ramp)<.01),
          all(abs(test$finished-test$net_completions_ramp)<.01),all(is.finite(result$net)))
print(as_tibble(filter(summary,area=="Illinois")),width=Inf)
write_csv(summary,paste0(out,"statewide_tod.csv"))
write_csv(result,paste0(out,"statewide_detail.csv"))
# Match TOD county boundaries (Kendall is outside the five collar counties).
county_map <- screen |> distinct(county=substr(tract,1,5),area_group)
observed <- read_csv(paste0(out,"illinois/places.csv"),col_types=cols(county="c",place_key="c"),
                     show_col_types=FALSE) |>
  left_join(county_map,by="county",relationship="many-to-one") |>
  mutate(area=case_when(place_key=="14000"~"Chicago",county=="17031"~"Suburban Cook",
                        .default=area_group)) |>
  summarise(across(c(one,residential,infill,greenfield,other),sum),.by=area)
stopifnot(!anyNA(observed$area),sum(observed$one)==51404,
          all(abs(with(observed,one-residential-infill-greenfield-other))<1))
audit <- filter(summary,model=="standard",area!="Illinois") |>
  select(coverage,area,single) |> left_join(observed,by="area")
stopifnot(!anyNA(audit),all(summary$finished<=summary$permits),
          all(summary$permits>=0),all(cap<raw))
write_csv(audit,paste0(out,"statewide_check.csv"))
