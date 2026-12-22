# Offline diagnostic. Run from the repository root. Only aggregates leave memory.
source("prototypes/missing_middle/statewide/profit.R")
source("prototypes/new_construction_values_il/values.R")
raw <- "data/raw/new_construction_values_il"
out <- "prototypes/missing_middle/statewide/output"
save_audit <- function(x, name) write_csv(x, file.path(out, paste0("audit_", name, ".csv")))
d <- profit_inputs()
b <- profit_case(d)
fee <- d$fees$fees$total_per_unit
soft <- d$fees$for_sale$soft_cost_share_of_price
target <- d$fees$for_sale$profit_share_of_price
base_cost <- d$cost$curve[1]
cook_land <- d$areas$land[d$areas$market == "Chicago"]
stopifnot(length(cook_land) == 1)
# Confirm the original house screen. "sites" includes exposure staying at one.
modeled <- b$winners |>
  summarise(opportunities = sum(sites), loss = weighted.mean(house_profit < 0, sites),
            clears_target = weighted.mean(house_profit >= target * price, sites),
            .by = market)
save_audit(modeled, "model")
assessor <- local_data("residential.csv") |>
  filter(char_use == "Single-Family") |>
  transmute(pin = pin14(pin), built = as.numeric(char_yrblt)) |>
  filter(!is.na(pin)) |> add_count(pin) |> filter(n == 1)
screen <- function(x) {
  y <- sales_data(x)
  y$recorded <- as.Date(substr(x$date_recorded,1,10))
  filter(y, usable, type == "B")
}
sales <- map_dfr(paste0("sales",2021:2025,".csv"),local_data) |> screen() |>
  filter(new) |> left_join(assessor, by = "pin", relationship = "many-to-one") |>
  mutate(confirmed = county == "Cook" & !is.na(built) & between(year-built,0,2),
         market = case_when(county=="Cook" ~ region,
                             county %in% c("DuPage","Kane","Kendall","McHenry","Lake","Will") ~ county,
                             county %in% c("Madison","St. Clair") ~ "Madison and St. Clair",
                             TRUE ~ "Rest of Illinois")) |>
  left_join(d$county_key, by=c("county"="NAME")) |>
  left_join(distinct(d$areas, county, labor_relative, land), by=c("GEOID"="county")) |>
  mutate(estimated_cost = base_cost * labor_relative,
         residual = value * (1-soft-land) - fee - estimated_cost)
# Reproduce verified house tallies in new_construction_values_il/output/home_prices.csv.
stopifnot(sum(sales$confirmed & sales$market=="Chicago")==611,
          sum(sales$confirmed & sales$market=="Suburban Cook")==1399)
all_samples <- bind_rows(mutate(sales,sample="New residence filings"),
                         filter(sales, confirmed) |> mutate(sample="Assessor single-family"))
filings <- all_samples |>
  summarise(n=n(), median_price=median(value), matched=sum(!is.na(residual)),
            model_loss=mean(residual<0,na.rm=TRUE),
            model_target=mean(residual>=target*value,na.rm=TRUE),.by=c(market,sample))
save_audit(filings,"filings")

# Link a single Chicago one-unit construction permit on a single parcel to
# the first screened new-house transfer recorded 90 days to 3 years later.
permits <- read_csv("prototypes/tod_il/output/chicago_projects_2021_2025.csv",
                    col_types=cols(.default=col_skip(),permit=col_character(),issued=col_date(),
                                   year=col_integer(),units=col_integer())) |>
  filter(units==1) |>
  inner_join(read_csv("data/raw/tod_cook/permit_sites.csv",col_types="cdc"),
             by=c("permit"="permit_")) |>
  transmute(pin10=pin_list,issued,permit_year=year,declared=real24(reported_cost, year)) |>
  filter(str_detect(pin10,"^[0-9]{10}$"), between(declared,50000,1000000)) |>
  add_count(pin10) |> filter(n==1)
linked <- sales |> filter(confirmed, market=="Chicago") |>
  mutate(pin10=substr(pin,1,10)) |>
  inner_join(permits,by="pin10") |>
  filter(between(as.numeric(recorded-issued),90,1095)) |>
  arrange(recorded) |> distinct(pin10,.keep_all=TRUE)
stopifnot(nrow(linked)>0)
# Earlier transfers may include an old house and do not establish who built.
previous <- map_dfr(list.files(raw, "^resale20.*csv$",full.names=TRUE), function(path) {
  read_csv(path,col_types=cols(.default=col_character())) |>
    filter(line_1_county=="Cook", pin14(line_1_primary_pin) %in% linked$pin) |>
    screen() |> filter(!new) |> transmute(pin, prior_date=recorded, prior=value)
}) |>
  inner_join(select(linked,pin,issued),by="pin") |>
  filter(between(as.numeric(issued-prior_date),1,730)) |>
  arrange(desc(prior_date)) |> distinct(pin,.keep_all=TRUE) |> select(-issued)
linked <- linked |> left_join(previous,by="pin")
summarise_link <- function(x) {
  x |> summarise(n=n(), price=median(value), permit_cost=median(declared),
                 cost_share=median(declared/value),
                 median_prior=median(prior),
                 model_loss=mean(residual<0),
                 matched_cost_loss=mean(value*(1-soft-land)-fee<declared),
                 matched_no_extra_fee_loss=mean(value*(1-soft-land)<declared),
                 previous_transfer_loss=mean(value*(1-soft)-fee<declared+prior),
                 previous_transfer_target=mean(value*(1-soft-target)>=declared+fee+prior),
                 residual_after_transfer=median(value*(1-soft)-fee-declared-prior))
}
matched <- bind_rows(all=summarise_link(linked),
                     prior=summarise_link(filter(linked,!is.na(prior))),
                     .id="sample")
save_audit(matched,"linked")
print(as.data.frame(matched))

# Assessor living area is a proxy, not necessarily the permit's gross area.
sizes <- data.table::fread("data/raw/cook_assessor/cook_residential_characteristics_2026.csv",
  select=c("pin","char_bldg_sf","char_use","char_yrblt"),colClasses=c(pin="character")) |>
  as_tibble() |> filter(char_use=="Single-Family",char_yrblt>=2020,char_bldg_sf>0) |>
  add_count(pin) |> filter(n==1) |> select(pin,sqft=char_bldg_sf)
lh <- linked |> inner_join(sizes,by="pin")
size_table <- lh |> mutate(band=cut(sqft,c(0,1600,2400,3200,Inf))) |>
  summarise(n=n(),area=median(sqft),price=median(value),declared=median(declared),
            per_sqft=median(declared/sqft),fixed_loss=mean(residual<0),
            own_loss=mean(value*(1-soft-land)-fee<declared),.by=band) |> arrange(band)
save_audit(size_table,"sizes")
print(size_table)
print(summarise(lh,n=n(),sqft=median(sqft),median_psf=median(declared/sqft)))
print(sales |> filter(confirmed) |> inner_join(sizes,by="pin") |>
        summarise(n=n(),sqft=median(sqft),.by=market))

# BPS one-unit valuations. Align each permit place with its baseline geography.
bps <- read_csv("data/cache/middle_annual.csv", locale=locale(encoding="latin1"),
                col_types=cols(.default=col_skip(),STATE_NAME=col_character(),LOCATION_TYPE=col_character(),
                    YEAR=col_integer(),COUNTY_CODE=col_character(),FIPS_PLACE_CODE=col_character(),
                    UNITS_1_UNIT=col_double(),VALUE_1_UNIT=col_double(),
                    UNITS_2_UNITS=col_double(),VALUE_2_UNITS=col_double(),
                    UNITS_3_4_UNITS=col_double(),VALUE_3_4_UNITS=col_double())) |>
  filter(STATE_NAME=="Illinois",LOCATION_TYPE=="Place",between(YEAR,2021,2025)) |>
  mutate(county=paste0("17",COUNTY_CODE),
         place_key=if_else(FIPS_PLACE_CODE %in% c("99990","00000"),paste0("county",county),FIPS_PLACE_CODE),
         market=case_when(place_key=="14000"~"Chicago",county=="17031"~"Suburban Cook",
           county %in% c("17043","17089","17093","17097","17111","17197")~d$county_key$NAME[match(county,d$county_key$GEOID)],
           county %in% c("17119","17163")~"Madison and St. Clair",TRUE~"Rest of Illinois"))
stopifnot(sum(bps$UNITS_1_UNIT)==51404)
market_values <- bps |>
  summarise(one=sum(UNITS_1_UNIT), local_one=sum(real24(VALUE_1_UNIT,YEAR))/one,
    two=sum(UNITS_2_UNITS),local_two=sum(real24(VALUE_2_UNITS,YEAR))/two,
    small=sum(UNITS_3_4_UNITS),local_small=sum(real24(VALUE_3_4_UNITS,YEAR))/small,.by=market)
save_audit(market_values,"permit_values")
# Apply different cost checks to identical permit-weighted baseline opportunities.
checks <- b$winners |> left_join(market_values, by="market") |>
  transmute(market,sites,price,land,full=hard_house, local=local_one,
            area_benchmark=2000*d$config$scenario$construction_cost_per_incremental_sqft*labor,
            break_even=price*(1-soft-land)-fee,
            with_profit=price*(1-soft-target-land)-fee)
check <- function(x) {
 x |> summarise(opportunities=sum(sites), avg_price=weighted.mean(price, sites),
    model=weighted.mean(full,sites), avg_local=weighted.mean(local,sites),
    avg_break_even=weighted.mean(break_even,sites),with_profit=weighted.mean(with_profit,sites),
    loss=weighted.mean(full>break_even,sites),local_loss=weighted.mean(local>break_even,sites),
    no_extra_fee=weighted.mean(full>break_even+fee,sites),
    local_no_extra_fee=weighted.mean(local>break_even+fee,sites),
    area_loss=weighted.mean(area_benchmark>break_even,sites),
    area_no_extra_fee=weighted.mean(area_benchmark>break_even+fee,sites),.by=market)
}
bridge <- bind_rows(check(mutate(checks,market="Illinois")),check(checks))
save_audit(bridge,"bridge")
print(as.data.frame(bridge))

# Raising only the fallback house profit cannot promote a previously losing alternative.
sw <- filter(b$winners,size>1,sites>0)
stopifnot(all(sw$profit > pmax(sw$house_profit,target*sw$price)),
          all(is.finite(checks$local)),n_distinct(linked$pin)==nrow(linked))
save_audit(sw |> summarise(share_from_negative_house=sum(switches[house_profit<0])/sum(switches),
  switches_lost=sum(switches[profit<=pmax(house_profit,target*price)])), "fallback")
