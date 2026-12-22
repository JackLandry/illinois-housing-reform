# costs.R -- STEP 5 of stage_fees (after run.R). Compares regional apartment values with build costs; its outputs feed
#   build_values.R. Constants in this file (tax and cap rates) mirror the assumptions in fees_il/ and tod_il/ assumptions.yml.
# Do regional apartment values cover the cost of building? Run from the repo root after run.R.
# Uses the cost assumptions and tract costs behind the fee and transit models. Changes neither model.
suppressPackageStartupMessages(library(tidyverse))
root <- "prototypes/new_construction_values_il"
raw <- "data/raw/new_construction_values_il"
out <- file.path(root,"output")
source(file.path(root,"values.R"))
source("prototypes/fees_il/fees_lib.R")
rent <- yaml::read_yaml("prototypes/tod_il/assumptions.yml")$rental
fees <- yaml::read_yaml("prototypes/fees_il/assumptions.yml")
challenge <- yaml::read_yaml("prototypes/fee_proforma/assumptions.yml")$fees
fee <- challenge$total_per_unit
saving <- fee*challenge$cut_share
soft <- 1+rent$soft_cost_share_of_hard_and_fees
keep <- 12*(1-rent$vacancy)*(1-rent$non_tax_opex_share)
order <- c("Chicago","Suburban Cook","Collar","Other Illinois")

# Permitted units in buildings with two or more homes, by county. Split Cook using place-level 5+ permits.
permits <- map(fees$permit_years,read_county_units) |> list_rbind()
# The place table omits Chicago, so Chicago is the Cook County total less suburban places.
places <- read_csv("data/cache/il_bps_places_2021_2025.csv",show_col_types=FALSE) |> filter(county=="Cook County")
stopifnot(!any(str_detect(places$PLACE_NAME,"^Chicago( city)?$")))
cook_five <- map_dbl(fees$permit_years,\(y) read_csv(sprintf("data/raw/bps/county/co%da.txt",y),skip=3,col_names=FALSE,
  col_types=cols(.default="c")) |> filter(X2=="17",X3=="031") |> pull(X17) |> as.numeric() |> sum()) |> sum()
chicago_share <- 1-sum(places$units_5plus_21_25)/cook_five
stopifnot(between(chicago_share,.3,.99))
collar <- c("17043","17089","17097","17111","17197")
units <- permits |> summarise(units=sum(units),.by=c(county,type)) |>
  mutate(base=5*fees$baseline_per_year*units/sum(units)) |> filter(type=="multi",base>0) |> select(county,base)

# Assign Cook tracts to Chicago by the PUMA containing an interior point.
tract_map <- sf::st_read("/vsizip/data/raw/tiger/tl_2024_17_tract.zip",quiet=TRUE) |> filter(COUNTYFP=="031")
puma_map <- sf::st_read(paste0("/vsizip/",normalizePath(file.path(raw,"puma.zip"))),quiet=TRUE) |>
  transmute(place=puma_market(NAMELSAD20))
cook <- suppressWarnings(sf::st_point_on_surface(tract_map)) |> sf::st_join(puma_map) |> sf::st_drop_geometry() |>
  transmute(geoid=GEOID,place) |> distinct(geoid,.keep_all=TRUE)
tracts <- read_csv("prototypes/tod_il/output/il_tract_tod_screen.csv",col_types=cols(geoid="c",county="c")) |>
  left_join(cook,by="geoid") |>
  mutate(region=case_when(county=="17031" ~ place, county %in% collar ~ "Collar", .default="Other Illinois"),
    # Renter households weight tracts within a county, as in the fee model.
    weight=renter_hh_bg_sum, lot=pmax(coalesce(land_qacre_2024,0),
      coalesce(median_value_acs,0)*rent$teardown_median_val_share+rent$teardown_demo_per_qacre)) |>
  filter(weight>0,is.finite(total_cost_unit),is.finite(eff_tax_rate)) |>
  inner_join(units,by="county") |>
  mutate(base=base*case_when(region=="Chicago" ~ chicago_share, region=="Suburban Cook" ~ 1-chicago_share,.default=1)) |>
  mutate(w=base*weight/sum(weight),.by=c(county,region))
stopifnot(!anyNA(tracts$region))
baseline <- tracts |> summarise(base=sum(w),.by=region)
cost_of <- function(type) {
  t <- rent$typologies[[type]]
  hard <- rent$unit_sqft*t$hard_cost_per_sqft*coalesce(tracts$labor_factor,1)
  land <- pmin(pmax(tracts$lot/t$units_per_qacre,rent$land_floor_per_unit),rent$land_cap_per_unit)
  tibble(region=tracts$region,w=tracts$w,tax=tracts$eff_tax_rate,hard,land,before_fee=hard*soft+land) |>
    summarise(across(c(tax,hard,land,before_fee),~weighted.mean(.x,w)),.by=region) |> mutate(type=type)
}
costs <- map(names(rent$typologies),cost_of) |> list_rbind() |>
  mutate(cost=before_fee+fee*soft,cost_cut=before_fee+(fee-saving)*soft,cost_low_fee=before_fee+rent$fees_per_unit*soft)

# Recent renters, as in run.R. Compare their rents with what a new building needs.
pumas <- read_csv(file.path(out,"puma_regions.csv"),show_col_types=FALSE) |> select(PUMA,region)
renters <- map(2022:2024,read_housing) |> list_rbind() |> filter(TEN==3,BLD>=4,rent>0) |>
  left_join(pumas,by="PUMA",relationship="many-to-one")
sales <- read_csv(file.path(out,"building_sales.csv"),show_col_types=FALSE) |>
  filter(sample=="Apartment use, built 2018+") |> select(region,sale=per_unit)
check <- costs |> left_join(renters |> summarise(n=n(),mean_rent=weighted.mean(rent,WGTP),
    p25=wquant(rent,WGTP,.25),median_rent=wquant(rent,WGTP,.5),p75=wquant(rent,WGTP,.75),.by=region),by="region") |>
  mutate(value=mean_rent*keep/(fees$cap_rate+.022),          # same 2.2% tax as run.R
    rent_needed=cost*(rent$required_yield_on_cost+tax)/keep, # yield required to build, with local tax
    rent_needed_cut=cost_cut*(rent$required_yield_on_cost+tax)/keep,
    rent_needed_low_fee=cost_low_fee*(rent$required_yield_on_cost+tax)/keep,
    max_hard_sqft=((mean_rent*keep/(rent$required_yield_on_cost+tax)-land)/soft-fee)/rent$unit_sqft) |>
  left_join(sales,by="region") |> mutate(region=factor(region,order)) |> arrange(type,region)
share_above <- function(region_name,needed) with(filter(renters,region==region_name),weighted.mean(rent>=needed,WGTP))
check <- check |> mutate(share_clear=map2_dbl(as.character(region),rent_needed,share_above),
  share_clear_low_fee=map2_dbl(as.character(region),rent_needed_low_fee,share_above),
  share_clear_cut=map2_dbl(as.character(region),rent_needed_cut,share_above),
  n_clear=map2_int(as.character(region),rent_needed,\(r,x) sum(renters$region==r & renters$rent>=x)))
write_csv(check,file.path(out,"cost_check.csv"))

# Response if apartments are worth at least what they cost. Uses the cheaper walk-up cost, so the floor is low.
walk <- check |> filter(type=="walkup_3story") |> left_join(baseline |> mutate(region=factor(region,order)),by="region")
response <- function(value) (1+saving/value)^fees$elasticity-1
cases <- walk |> transmute(region,base,rent_value=value,cost_floor=pmax(value,cost),
  sales_floor=pmax(if_else(is.na(sale),value,sale),cost)) |>
  pivot_longer(-c(region,base),names_to="case",values_to="value") |> mutate(pct=response(value),extra=base*pct)
write_csv(cases,file.path(out,"cost_cases.csv"))
# Vary the cost of everything except fees, and try the podium building, with rent-based values.
podium <- filter(check,type=="podium_5over1")
floor_total <- function(cost) { v <- pmax(walk$value,cost); tibble(value=weighted.mean(v,walk$base),extra=sum(walk$base*response(v))) }
floors <- list("No floor (rent-based values)"=0*walk$cost,"Walk-up cost, 20% lower"=walk$before_fee*.8+fee*soft,
  "Walk-up cost"=walk$cost,"Walk-up cost, 20% higher"=walk$before_fee*1.2+fee*soft,"Podium cost"=podium$cost) |>
  map(floor_total) |> list_rbind(names_to="floor") |> mutate(pct=extra/sum(walk$base))
write_csv(floors,file.path(out,"cost_floors.csv"))
stopifnot(near(sum(baseline$base),sum(units$base)),all(diff(floors$extra)<0))

m <- scales::label_dollar(accuracy=1); n <- scales::label_comma(accuracy=1); pc <- \(x) sprintf("%.1f%%",100*x)
tab <- function(h,rows) c(paste0("| ",paste(h,collapse=" | ")," |"),paste0("|---|",str_dup("---:|",length(h)-1)),rows,"")
wide_cases <- cases |> filter(case!="sales_floor") |> select(region,base,case,value,pct,extra) |>
  pivot_wider(names_from=case,values_from=c(value,pct,extra))
writeLines(c("# Do apartment values cover the cost of building?","",
  "All amounts are approximate 2024 dollars per apartment. This check changes no policy model. See the [method](../README.md#construction-cost-check).","",
  "## Value against cost","",
  sprintf("The cost is for a three-story walk-up with %s-square-foot apartments, the cheaper of the two building types in the transit model. One column uses the challenge's %s fee. The other uses the transit model's %s estimate of current fees.",n(rent$unit_sqft),m(fee),m(rent$fees_per_unit)),"",
  tab(c("Region","Rent-based value","Cost with benchmark fee","Cost with low fee","Value as share of benchmark cost","Later Cook sales"),
    with(walk,sprintf("| %s | %s | %s | %s | %s | %s |",region,m(value),m(cost),m(cost_low_fee),pc(value/cost),coalesce(m(sale),"—")))),
  "## Rents against the rent a new building needs","",
  sprintf("The rent needed covers local property tax and a %.1f%% yield on cost. The last two columns show the share of recent renters paying at least that much. Renters in subsidized units are included because the survey does not identify them.",100*rent$required_yield_on_cost),"",
  tab(c("Region","Records","Median rent","75th percentile rent","Rent needed, benchmark fee","Rent needed, low fee","Share at or above, benchmark fee","Share at or above, low fee"),
    with(walk,sprintf("| %s | %s | %s | %s | %s | %s | %s | %s |",region,n,m(median_rent),m(p75),m(rent_needed),m(rent_needed_low_fee),pc(share_clear),pc(share_clear_low_fee)))),
  "## Effect on the fee response","",
  sprintf("The cost floor replaces any value below the walk-up cost. The response is for a %s saving and an elasticity of %s. Extra permits are gross, before replacement demolitions.",m(saving),fees$elasticity),"",
  tab(c("Region","Baseline apartments","Increase, rent-based value","Increase, cost floor","Extra permits, rent-based value","Extra permits, cost floor"),
    with(wide_cases,sprintf("| %s | %s | %s | %s | %s | %s |",region,n(base),pc(pct_rent_value),pc(pct_cost_floor),n(extra_rent_value),n(extra_cost_floor)))),
  tab(c("Floor","Average value","Extra apartment permits","Increase"),
    with(floors,sprintf("| %s | %s | %s | %s |",floor,m(value),n(extra),pc(pct)))),
  "A floor is an assumption that permitted projects are worth at least what they cost. It is not evidence of their actual value."),
  file.path(out,"cost_check.md"))
