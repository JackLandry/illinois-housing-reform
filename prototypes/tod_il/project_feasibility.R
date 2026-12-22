# =====================================================================================================
# project_feasibility.R -- EXPLORATORY descriptive check: how tall, how costly, on how much land? (Chicago permits)
# =====================================================================================================
# PURPOSE: asks whether the Chicago projects that stated a 3-5 story height fit the lot sizes and costs implied by the
#   density limits (e.g. can a 4-story, one-home-per-400-sq-ft building fit on typical RS/RT lots?). Descriptive only; the
#   header rule below stands: project shares are never extrapolated to all lots.
# INPUTS: data/cache/tod_il/chicago_lots.rds (build_chicago_lots.R); output/chicago_projects_2021_2025.csv;
#   data/raw/chicago_permits/new_construction_2017_2026.json and data/raw/tod_cook/permit_sites.csv (get_project_costs.R);
#   prototypes/parking_demand/output/act_coverage_strict.geojson. All OBSERVED.
# OUTPUT: output/height_check.csv (+ console tables).
# Screens (ASSUMED, source not documented): reported cost per home kept if $50,000-$1,000,000 ("clean"); a project is "usable"
#   if lot sq ft x stories / homes >= 600 (floor area per home plausibility); fits2/fits25 = at least 500 / 400 sq ft of lot per
#   home; foundation-only permits are dropped from cost.
# PIPELINE: NOT in scripts/rebuild.sh. RUN: Rscript prototypes/tod_il/project_feasibility.R
# =====================================================================================================
# Descriptive check of Chicago permits. Never extrapolate project shares to all lots.
suppressPackageStartupMessages({library(tidyverse);library(sf)})
source("prototypes/tod_il/lot_lib.R")
out <- "prototypes/tod_il/output"
lots <- readRDS("data/cache/tod_il/chicago_lots.rds")
proj <- read_csv(file.path(out,"chicago_projects_2021_2025.csv"), col_types=cols(permit="c"))
txt <- jsonlite::fromJSON("data/raw/chicago_permits/new_construction_2017_2026.json") |>
  as_tibble() |> select(permit=permit_, text=work_description)
sites <- read_csv("data/raw/tod_cook/permit_sites.csv",col_types="cdc") |> rename(permit=permit_)
foot <- st_read("prototypes/parking_demand/output/act_coverage_strict.geojson",quiet=TRUE) |>
  st_transform(CRS_M) |> st_make_valid() |> st_union()
pts <- st_as_sf(proj,coords=c("longitude","latitude"),crs=4326) |> st_transform(CRS_M)
near <- lengths(st_intersects(pts,foot))>0
# Match explicit above-ground story counts. Drop ambiguous mixed-height text.
story <- function(text) {
  tokens <- str_extract_all(str_to_upper(coalesce(text,"")),
    "\\b(?:[0-9]+(?:[.]5)?|ONE|TWO|THREE|FOUR|FIVE|SIX|SEVEN|EIGHT|NINE|TEN)\\b(?=[ )-]*(?:STOR(?:Y|IES|EY|EYS)|STY)\\b)")
  map_dbl(tokens, function(v) {
    v <- recode(v, ONE="1", TWO="2", THREE="3", FOUR="4", FIVE="5", SIX="6", SEVEN="7", EIGHT="8", NINE="9", TEN="10")
    v <- unique(as.numeric(v))
    if (length(v)==1) v else NA_real_
  })
}
d <- proj |> filter(near, units >= 2) |> left_join(txt, by="permit") |> left_join(sites, by="permit") |>
  mutate(height=story(text), code=density_code(zone_2016), district=case_when(
    str_starts(code,"R") ~ "Residential", str_starts(code,"BC") ~ "Business", TRUE ~ "Other"),
    phase=str_detect(coalesce(text,""),"FOUNDATION ONLY|CAISSON|FOUNDATIONS ONLY|SUPERSTRUCTURE ONLY|PARTIAL PERMIT"),
    mixed=str_detect(coalesce(text,""),"MIXED[ -]?USE|RETAIL|COMMERCIAL"))
stopifnot(!anyDuplicated(d$permit))
parcels <- d |> select(permit,pin_list) |> filter(!is.na(pin_list)) |>
  separate_longer_delim(pin_list,delim="|") |> mutate(pin10=str_trim(pin_list)) |>
  distinct(permit,pin10) |> left_join(select(lots,pin10,lot_sf),by="pin10",relationship="many-to-one") |>
  summarise(n_pin=n(), sf=sum(lot_sf), .by=permit)
d <- d |> left_join(parcels,by="permit") |> mutate(cost=if_else(!phase & reported_cost>0,reported_cost/units,NA_real_),
    sf_unit=sf/units)
d <- d |> mutate(height=if_else(str_detect(coalesce(text,""),"1/2[ -]*(STOR|STY)"),NA_real_,height))
x <- d |> filter(height %in% 3:5)
med <- function(v) median(v,na.rm=TRUE)
print(c(nrow(d),sum(!is.na(d$height))))
stats <- x |> mutate(clean=between(cost,50000,1000000),valid=sf_unit*height>=600) |>
  summarise(n=n(),byright=sum(pathway=="by_right"),pins=sum(!is.na(n_pin)),multi=sum(n_pin>1,na.rm=TRUE),
    homes=med(units),matched=sum(!is.na(sf)),area=med(sf),small=sum(sf<=4000,na.rm=TRUE),
    raw=med(cost),clean_n=sum(clean,na.rm=TRUE),screened=med(cost[clean]),
    usable=sum(valid,na.rm=TRUE),area_screen=med(sf[valid]),
    fits2=sum(valid & sf_unit>=500,na.rm=TRUE),fits25=sum(valid & sf_unit>=400,na.rm=TRUE),
    .by=height)
print(stats,width=Inf)
write_csv(stats,file.path(out,"height_check.csv"))
print(lots |> filter(near_transit,str_detect(density_code(zone_2016),"^R[ST]"),allowed>0,use!="unknown",lot_sf>=500) |>
  summarise(n=n(),area=med(lot_sf),eight=mean(lot_sf>=4000),ten=mean(lot_sf>=5000),eight25=mean(lot_sf>=3200)))
