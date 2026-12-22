# check_census.R -- OPTIONAL, not in stage_fees. Re-derives the frozen `census_permits` elasticities in
#   fees_il/assumptions.yml: needs the manual Baum-Snow & Han files in data/raw/baum_snow_han (see elasticity_il.R)
#   and downloads Census intercensal housing counts (O). Reuses compare_fees.R's cases and solver. Outputs: supply_elasticity/output/.
#   The main model does NOT run this; it reads the frozen values. Run: Rscript prototypes/supply_elasticity/check_census.R
# From repository root. Reuse the exact fee cases, sample, and equilibrium solver.
invisible(capture.output(source("prototypes/supply_elasticity/compare_fees.R")))
url <- paste0("https://www2.census.gov/programs-surveys/popest/datasets/",
              "2000-2010/intercensal/housing/hu-est00int-tot.csv")
path <- "data/raw/baum_snow_han/hu-est00int-tot.csv"
if (!file.exists(path)) download.file(url, path, mode = "wb")
hu <- read_csv(path, col_types = cols_only(SUMLEV="c", STATE="c", COUNTY="c", HUESTBASE2000="d")) |>
  filter(SUMLEV=="050", STATE=="17") |> transmute(county=paste0(STATE,COUNTY), initial=HUESTBASE2000)
# Author crosswalk to 2000 tracts, ACS 2008-12 occupied homes by tenure, built 2000-09.
acs <- read_bsh("hs_data_analyze", col_select=c(ctracts2000,region_all,new_acs_0010,qy3e004,qy3e014))
x <- left_join(il, acs, by=c("ctracts2000","region_all"), relationship="one-to-one")
stopifnot(nrow(hu)==102, all(near(x$new_acs_0010, x$qy3e004+x$qy3e014, tol=.001)), all(x$new_acs_0010>=0))
permits <- map_dfr(2001:2010, function(y) mutate(read_county_units(y),year=y)) |>
  summarise(years=n_distinct(year),authorized=sum(units),name=first(name),.by=county)
# Whole-county permit rates use whole-county stock. Tract coefficients approximate county means.
counties <- x |> summarise(occ=sum(weight), acs=sum(wgt*new_acs_0010),
  recorded=sum(wgt*new_0010,na.rm=TRUE), missing=n_distinct(ctracts2000[is.na(new_0010)]),
  lin=weighted.mean(gamma01a_newunits_FMM,weight), quad=weighted.mean(gamma01b_newunits_FMM,weight),
  .by=c(area,county)) |> left_join(hu,by="county") |> left_join(permits,by="county") |> arrange(county)
stopifnot(nrow(counties)==26,all(counties$years==10),all(counties$initial>0))
acs_rates <- function(data,label) data |> summarise(sample=label,stock=sum(weight),
  built=sum(wgt*new_acs_0010),linear=sum(weight*gamma01a_newunits_FMM)/built,
  quadratic=sum(weight*gamma01b_newunits_FMM)/built,.by=area)
bps_rates <- function(data,label) data |> summarise(sample=label,stock=sum(initial),built=sum(authorized),
  linear=sum(initial*lin)/built,quadratic=sum(initial*quad)/built,.by=area)
# Weak case for the fee range: only tracts in the authors' own estimation sample, on the same permit basis.
# Few tracts outside the Chicago area qualify (93 in three counties), so that coefficient is fragile.
strict <- filter(x,primary_sample==1)
strict_counties <- strict |> summarise(lin=weighted.mean(gamma01a_newunits_FMM,weight),
  quad=weighted.mean(gamma01b_newunits_FMM,weight),.by=c(area,county)) |> left_join(hu,by="county") |> left_join(permits,by="county")
print(count(distinct(strict,area,county,ctracts2000),area,county))
cases <- bind_rows(filter(r,sample=="Screened") |> select(-tracts),
  acs_rates(filter(x,screened,is.finite(linear)),"ACS screened"),
  acs_rates(x,"ACS all"),bps_rates(counties,"Permits"),
  bps_rates(filter(counties,occ/initial>=.8),"Permits, coverage check"),
  bps_rates(strict_counties,"Permits, estimation sample"))
# The production model carries the six coefficients so it runs without the research archive.
calibration <- yaml::read_yaml("prototypes/fees_il/assumptions.yml")$census_permits
for (spec in c("linear", "quadratic")) {
  permit_rates <- filter(cases, sample == "Permits")
  stopifnot(all(near(permit_rates[[spec]], unlist(calibration[[spec]])[permit_rates$area])))
}
weak <- filter(cases, sample == "Permits, estimation sample")
stopifnot(all(near(weak$quadratic, unlist(calibration$weak)[weak$area], tol = 1e-6)))
results <- map_dfr(unique(cases$sample),function(k) {
  v <- filter(cases,sample==k)
  map_dfr(c("linear","quadratic"),function(spec) {
    e <- v[[spec]][match(d$area,v$area)]
    bind_rows(flow(k,e),flow(k,if_else(d$covered,e,2)) |> mutate(scenario=paste(k,"fallback 2"))) |>
      mutate(specification=spec)
  })
})
tab <- results |> summarise(other=sum(net_permits[area=="Other"]),net=sum(net_permits),
  year5=sum(stock_gain),.by=c(scenario,specification,pricing)) |>
  pivot_wider(names_from=pricing,values_from=c(net,other,year5))
stopifnot(all(is.finite(tab$net_Statewide)),all(tab$net_Statewide < tab$net_Fixed),
          all(round(tab$net_Fixed[tab$scenario=="Screened"])==c(12689,11724)))
production <- read_csv("prototypes/fees_il/output/sensitivity.csv", show_col_types = FALSE)
# Repeat the main and quadratic runs with the fee model's ramp, which the tables here leave out.
ramped <- function(spec) {
  e <- unname(unlist(calibration[[spec]])[d$area]); done <- d$completed/d$net
  p <- market_ratio(d,50000,.5,1,e,d$demo_rate,sum(hs$homes),done,feedback$demand,d$pace)
  sum(estimate_fees(d,50000,.5,1,e,d$demo_rate,p,d$pace)$net)
}
expected <- production$net[match(c("Main estimate", "Quadratic Census permits"),production$scenario)]
stopifnot(all(near(c(ramped("linear"), ramped("quadratic")), expected, tol = 1e-5)))
write_csv(results,file.path(out,"census_fee_runs.csv"))
write_csv(counties,file.path(out,"census_counties.csv"))
write_csv(cases,file.path(out,"census_rates.csv"))
main <- filter(tab,scenario %in% cases$sample)
alt <- filter(tab,!scenario %in% cases$sample)
stopifnot(all(paste(main$scenario,"fallback 2")==alt$scenario),all(main$specification==alt$specification))
writeLines(c("# Illinois fee cut using Census construction data","",
  "[Methods and interpretation](../README.md#independent-construction-counts). Each case holds the $25,000 saving, permit baseline and home values fixed. Results are additional units over five years. Other Illinois excludes Cook and the five collar counties.","",
  "## Policy estimates","",
  "The first two numeric columns show permits net of replacements. The remaining columns use statewide price feedback. Fallback 2 changes only the elasticity in 76 counties without tract estimates. Year five applies completion timing to net permits.","",
  "| Source | Specification | Fixed prices | With feedback | Of which Other Illinois | Fallback 2, statewide permits | Year five stock |",
  "|---|---|---:|---:|---:|---:|---:|",
  with(main,sprintf("| %s | %s | %s | %s | %s | %s | %s |",scenario,specification,n(net_Fixed),n(net_Statewide),n(other_Statewide),n(alt$net_Statewide),n(year5_Statewide))),"",
  "## Elasticities by area","",
  "| Source | Area | Initial units | Decade flow | Linear | Quadratic |",
  "|---|---|---:|---:|---:|---:|",
  with(arrange(cases,area),sprintf("| %s | %s | %s | %s | %.3f | %.3f |",sample,area,n(stock),n(built),linear,quadratic)),"",
  "## Historical county check","",
  "Property and ACS figures cover represented tracts. The last column counts missing property flow tracts excluded from the recorded sum. Permits cover whole counties. Occupied units divided by county stock reflects both coverage and vacancy.","",
  "| County | Occupied / county stock | Property records 2001–10 | ACS built 2000–09 | Permits 2001–10 | Missing tracts |",
  "|---|---:|---:|---:|---:|---:|",
  with(counties,sprintf("| %s | %.1f%% | %s | %s | %s | %d |",name,100*occ/initial,n(recorded),n(acs),n(authorized),missing))),
  file.path(out,"census_check.md"))
