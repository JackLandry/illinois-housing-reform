# run.R -- STEP 4 of scripts/rebuild.sh stage_fees. Estimates what newly built homes and apartments are worth by
#   region, using downloaded sales and rent data (O) and helpers in values.R; sources report.R to write the
#   regional tables (output/*.csv and the summary). Cap rates and tax rates below are ASSUMED (not observed), and
#   are sensitivity cases rather than estimates. Supports docs/fee_cut_elasticity_and_implementation.md.
# Run from the repo root after download.R
suppressPackageStartupMessages(library(tidyverse))
root <- "prototypes/new_construction_values_il"
raw <- "data/raw/new_construction_values_il"
out <- file.path(root,"output")
dir.create(out,showWarnings=FALSE)
source(file.path(root,"values.R"))
save_table <- function(d,name) write_csv(d,file.path(out,paste0(name,".csv")))

sales <- map(paste0("sales",2021:2025,".csv"),local_data) |> list_rbind() |> sales_data()
audit <- sales |> filter(new) |> summarise(records=n(),positive=sum(price>0,na.rm=TRUE),
  kept=sum(usable,na.rm=TRUE),.by=c(year,type))
save_table(audit,"sale_filters")
res <- local_data("residential.csv") |> filter(char_use=="Single-Family") |>
  transmute(pin=pin14(pin),built=as.numeric(char_yrblt)) |> filter(!is.na(pin)) |>
  add_count(pin) |> filter(n==1)
homes <- sales |> filter(new,usable,type=="B") |>
  left_join(res,by="pin",relationship="many-to-one") |>
  mutate(confirmed=county=="Cook" & !is.na(built) & between(year-built,0,2))
home_stats <- function(d) d |> summarise(filings=n(),p25=quantile(value,.25),median=median(value),
    p75=quantile(value,.75),lo_share=mean(value<50000),.groups="drop")
save_table(homes |> group_by(county) |> home_stats(),"by_county")
h <- bind_rows(homes |> group_by(region) |> home_stats() |> mutate(group="All B"),
   homes |> filter(confirmed) |> group_by(region) |> home_stats() |> mutate(group="Verified house"))
save_table(h,"home_prices")
small <- sales |> filter(new,usable,type!="B") |>
  summarise(filings=n(),units_sold=sum(units),median=if (n()>=10) median(value) else NA_real_,.by=c(region,type))
save_table(small,"apartment_sales")
stopifnot(sum(audit$kept[audit$type=="B"])==nrow(homes))

cook <- local_data("cook.csv") |> commercial_data()
save_table(cook |> summarise(rows=n(),reported_units=sum(tot_units>0,na.rm=TRUE),
  eligible=sum(plausible,na.rm=TRUE),.by=year),"cook_filters")
properties <- cook |> filter(plausible) |> add_count(pin) |> filter(n==1)
recent <- properties |> filter(yearbuilt>=2020)
stats <- function(d) d |> summarise(buildings=n(),units=sum(tot_units),
  per_unit=weighted.mean(value,tot_units),median_building=median(value),
  cap_pct=100*weighted.mean(caprate,tot_units,na.rm=TRUE),
  noi_per_unit=sum(noi,na.rm=TRUE)/sum(tot_units[!is.na(noi)]),
  largest_pct=100*max(tot_units)/sum(tot_units),.groups="drop")
cc <- bind_rows(recent |> group_by(region) |> stats() |> mutate(cohort="All"),
  recent |> group_by(region,cohort) |> stats())
stopifnot(sum(cc$units[cc$cohort=="All"])==sum(cc$units[cc$cohort!="All"]))
save_table(cc,"cook_values")
save_table(recent |> group_by(region,size) |> stats(),"cook_sizes")
# Start from recently built buildings, then find any later sale on any of their parcels.
parcels <- building_parcels(cook)
linked <- local_data("building_sales.csv") |> building_sales(parcels)
wide <- filter(linked,group!="Excluded")
save_table(map(c("linked","sold","arms","after","whole","usable"),\(step) wide |>
  filter(if (step=="linked") TRUE else .data[[step]]) |>
  summarise(sales=n(),buildings=n_distinct(building),.by=group) |> mutate(step=step)) |>
  list_rbind() |> pivot_wider(names_from=group,values_from=c(sales,buildings)),"building_sale_filters")
# Keep the first usable sale because it is closest to the building's completion.
first_sales <- wide |> filter(usable) |> arrange(year,id) |> distinct(building,.keep_all=TRUE)
last_sales <- wide |> filter(usable) |> arrange(desc(year),desc(id)) |> distinct(building,.keep_all=TRUE)
sale_stats <- function(d) d |> summarise(buildings=n(),largest_pct=100*max(units)/sum(units),
  units=sum(units),per_unit=sum(price)/units,
  median=if (n()>=10) median(value) else NA_real_,
  p25=if (n()>=10) quantile(value,.25) else NA_real_,p75=if (n()>=10) quantile(value,.75) else NA_real_,.by=region)
chicago <- filter(first_sales,region=="Chicago")
bs <- list("Apartment use, built 2018+"=filter(first_sales,group=="Apartment"),
  "Apartment use, built 2020+"=filter(first_sales,group=="Apartment",built>=2020),
  "Apartment use, residential proxy"=filter(first_sales,group=="Apartment",cohort=="Residential proxy"),
  "Apartment use, latest sale"=filter(last_sales,group=="Apartment"),
  "All uses, built 2018+"=first_sales,
  "All uses, built 2020+"=filter(first_sales,built>=2020)) |>
  map(sale_stats) |> list_rbind(names_to="sample") |> arrange(region)
save_table(bs,"building_sales")
save_table(chicago |> mutate(size=size_band(units)) |> group_by(size) |>
  group_modify(~sale_stats(mutate(.x,region="Chicago"))) |> ungroup(),"building_sale_sizes")
# Resample buildings to show how much the Chicago average depends on which ones sold.
set.seed(2024)
resample <- function(d) quantile(replicate(5000,{i <- sample(nrow(d),replace=TRUE); sum(d$price[i])/sum(d$units[i])}),c(.025,.975))
boot <- map(list(apartment=filter(chicago,group=="Apartment"),recent=filter(chicago,group=="Apartment",built>=2020),all=chicago),resample)
save_table(imap(boot,\(q,name) tibble(sample=name,low=q[1],high=q[2])) |> list_rbind(),"building_sale_intervals")
match_stats <- first_sales |> filter(group=="Apartment",region=="Chicago",coalesce(plausible,FALSE)) |>
  summarise(n=n(),ratio=median(value/assessor),aggregate=sum(price)/sum(assessor*units),year_gap=median(year-assessed))
save_table(match_stats,"subsequent_sales")
permit_path <- "data/cache/tod_il/project_lots.csv"
permit_note <- "Optional Chicago permit file unavailable."
if (file.exists(permit_path)) {
  permits <- read_csv(permit_path,col_types=cols(pin10="c",.default=col_guess()))
  links <- recent |> filter(region=="Chicago") |> mutate(pin10=str_sub(pin,1,10)) |>
    inner_join(permits |> select(pin10,units,permit_year=year),by="pin10",relationship="many-to-many") |>
    filter(units==tot_units,between(yearbuilt-permit_year,0,4)) |> distinct(pin,.keep_all=TRUE)
  save_table(stats(links),"permit_links")
  permit_note <- sprintf("%d Chicago properties matched the cached permit lot, unit count and timing check. Lot changes and the short permit window limit coverage.",nrow(links))
}

pumas <- sf::st_read(paste0("/vsizip/",normalizePath(file.path(raw,"puma.zip"))),quiet=TRUE) |>
  sf::st_drop_geometry() |> transmute(PUMA=as.numeric(PUMACE20),region=puma_market(NAMELSAD20),label=NAMELSAD20)
save_table(pumas,"puma_regions")
p <- map(2022:2024,read_housing) |> list_rbind() |>
  left_join(pumas,by="PUMA",relationship="many-to-one")
stopifnot(!anyNA(p$region))
apartments <- p |> filter(TEN==3, BLD>=4,rent>0) |> mutate(x=rent)
owners <- p |> filter(TEN %in% 1:2, BLD %in% 2:3,owner>0) |> mutate(x=owner)
survey <- function(d,groups="region") d |> group_by(across(all_of(groups))) |>
  group_modify(~weighted_stats(.x),.keep=TRUE) |> ungroup() |>
  mutate(thin=n<30 | !is.finite(se) | se/mean>.2)
rentals <- survey(apartments) |>
  left_join(survey(filter(apartments,FYRBLTP==0,FRNTP==0)) |> select(region,reported_n=n,reported=mean),by="region") |>
  mutate(proxy=rent_value(mean,.0575,.022),low=rent_value(mean,.07,.03),high=rent_value(mean,.05,.015))
owner <- survey(owners)
stopifnot(sum(rentals$n)==nrow(apartments),sum(owner$n)==nrow(owners),
          all(is.finite(rentals$se)),all(rentals$low < rentals$proxy),all(rentals$proxy < rentals$high))
save_table(owner,"owner_values")
save_table(rentals,"rental_values")
save_table(survey(apartments,c("region","size")),"rents_by_size")
save_table(survey(apartments,c("region","year")),"rents_by_year")
save_table(survey(apartments |> mutate(beds=pmin(BDSP,3)),c("region","beds")),"rents_by_bedrooms")
save_table(tibble(file=list.files(raw,pattern="[.](zip|csv)$")) |> mutate(md5=unname(tools::md5sum(file.path(raw,file)))),"inputs")
source(file.path(root,"report.R"))
