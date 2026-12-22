# build_values.R -- STEP 6 of stage_fees (sources build_alt_values.R, valuation_lib.R). Writes the main county
#   data/cache/fees_il/production_values.csv, town_blended_values.csv and site_uniform_rents.csv (E), which run_fees.R reads.
# Inputs: apartment_sites.csv (E), resale<year>q<n>.csv and ACS housing<year>.zip PUMS + puma.zip (O), tract
#   boundaries (O, data/raw/tiger), new_construction_values_il/output/puma_regions.csv (E).
# Method: local medians are adjusted by premiums fit on TRAINING observations only (valuation_lib.R), then blended
#   with the regional benchmark; see README.md for the values section.
# Run: Rscript prototypes/fees_il/build_values.R   (code style in this file is deliberately compact)
# Run after download_resales.R, apartment sites and the recent-construction inputs.
source("prototypes/fees_il/build_alt_values.R", local=TRUE)
towns <- weights
sale_values <- values
cache <- "data/cache/fees_il"
sites <- read_csv(file.path(cache,"apartment_sites.csv"),col_types=cols(geoid="c",units="d"))
a <- yaml::read_yaml("prototypes/fees_il/assumptions.yml")
source("prototypes/fees_il/valuation_lib.R", local=TRUE)
sf <- homes |> transmute(county=fips,town,region,year,y=value,w=1)
quarters <- expand_grid(year=2021:2025,quarter=1:4)
files <- with(quarters,paste0("resale",year,"q",quarter,".csv"))
resales <- map(files, function(file) {
  z <- read_csv(file.path(raw,file),col_types=cols(.default="c"))
  stopifnot(nrow(z)>0,nrow(z)<100000,!nrow(problems(z)))
  sales_data(z) |> mutate(town=name_key(z$line_1_city)) |>
    filter(usable,!new,value>=50000,county!="Cook" | is.na(pin) | str_ends(pin,"0000")) |>
    mutate(key=str_remove_all(str_to_lower(county),"[^a-z]")) |>
    inner_join(fips,by="key",relationship="many-to-one") |>
    transmute(county=fips,town,region=area(fips,town),year,y=value,w=1)
}) |> list_rbind()
stopifnot(setequal(resales$year,2021:2025))
pumas <- read_csv("prototypes/new_construction_values_il/output/puma_regions.csv",show_col_types=FALSE)
renters <- map(2022:2024,function(yr) {
  z <- data.table::fread(cmd=paste("unzip -p",file.path(raw,paste0("housing",yr,".zip")),"psam_h17.csv"),
    select=c("PUMA","ADJHSG","RNTP","YRBLT","TEN","BLD","WGTP")) |> as_tibble()
  z |> filter(TEN==3,between(BLD,4,9),RNTP>0,WGTP>0,YRBLT<=yr) |>
    inner_join(pumas,by="PUMA") |>
    transmute(county=region,town=as.character(PUMA),region,year=yr,w=as.double(WGTP),
              y=real24(as.double(RNTP)*ADJHSG/1e6,yr),recent=YRBLT>=2020)
}) |> list_rbind()
apt <- filter(renters,recent)
older <- filter(renters,!recent)
stopifnot(nrow(apt)>0,!anyNA(apt$region))
print(c(nrow(sf),nrow(resales),nrow(apt),nrow(older)))

# Full sample predictions, aggregated over permit locations, not survey respondents.
house_predictions <- predict_values(sf,resales,towns,FALSE)
sf_values <- house_predictions |>
  summarise(price=weighted.mean(pred,units),.by=c(county,method))
stopifnot(max(abs(inner_join(filter(sf_values,method=="current"),sale_values,by="county") |>
  with(price-sale_value)))<.01)
map_file <- function(path) sf::st_read(paste0("/vsizip/",normalizePath(path)),quiet=TRUE)
pm <- map_file(file.path(raw,"puma.zip")) |> transmute(town=as.character(as.integer(PUMACE20)))
tm <- map_file("data/raw/tiger/tl_2024_17_tract.zip")
lookup <- suppressWarnings(sf::st_point_on_surface(tm)) |> sf::st_join(pm) |>
  sf::st_drop_geometry() |> transmute(geoid=GEOID,town)
locations <- sites |> filter(units>0) |> left_join(lookup,by="geoid",relationship="many-to-one") |>
  mutate(fips=substr(geoid,1,5),PUMA=as.integer(town)) |> left_join(pumas,by="PUMA") |>
  mutate(county=region)
stopifnot(!anyNA(locations$region))
rent_predictions <- predict_values(apt,older,locations,TRUE)
ap_values <- rent_predictions |>
  summarise(price=rent_value(weighted.mean(pred,units),a$cap_rate,.022),.by=c(fips,method)) |>
  rename(county=fips)

# Keep rents in dollars so cap rate and rent sensitivities can be applied at runtime.
blended <- filter(house_predictions,method=="blend")
uniform <- filter(rent_predictions,method=="uniform")
county_values <- full_join(
  blended |> summarise(home=weighted.mean(pred,units),.by=county),
  uniform |> summarise(monthly=weighted.mean(pred,units),.by=fips) |> rename(county=fips),
  by="county")
premium <- uniform$pred / uniform$reference_price
stopifnot(diff(range(premium))<1e-10,all(blended$pred>0),all(uniform$pred>0))
write_csv(county_values,file.path(cache,"production_values.csv"))
write_csv(blended,file.path(cache,"town_blended_values.csv"))
write_csv(uniform,file.path(cache,"site_uniform_rents.csv"))
message(sprintf("Statewide new-rent multiplier %.6f",premium[1]))
