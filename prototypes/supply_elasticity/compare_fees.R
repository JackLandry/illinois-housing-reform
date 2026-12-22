# compare_fees.R -- OPTIONAL, not in stage_fees. Applies the Baum-Snow & Han (O) tract-level elasticity estimates to the
#   $50,000 fee / 50% cut and compares them with the fee model; sourced by check_census.R. See supply_elasticity/README.md.
# Run from repository root. See README.md for the author's archive and assumptions.
suppressPackageStartupMessages(library(tidyverse))
source("prototypes/fees_il/fees_lib.R")
source("prototypes/fees_il/passthrough_lib.R")
out <- "prototypes/supply_elasticity/output"
read_bsh <- function(file, ...) haven::read_dta(paste0("data/raw/baum_snow_han/", file, ".dta"), ...)
area_of <- function(x) case_when(x == "17031" ~ "Cook", x %in% COLLAR ~ "Collar", TRUE ~ "Other")
g <- read_bsh("gammas_hat_all", col_select = c(region_all, ctracts2000, wgt, occhu0, primary_sample,
  gamma01a_units_FMM, gamma01a_newunits_FMM, gamma01b_newunits_FMM, gamma11a_units_FMM, gamma01b_units_FMM))
h <- read_bsh("hs_data_analyze", col_select = c(region_all, ctracts2000, units_2000, new_0010, newspace_0010))
z <- left_join(g, h, by = c("region_all", "ctracts2000"), relationship = "one-to-one") |>
  mutate(linear = gamma01a_newunits_FMM * units_2000 / new_0010,
         quadratic = gamma01b_newunits_FMM * units_2000 / new_0010,
         screened = coalesce(new_0010 >= 5 & newspace_0010 >= 5000, FALSE))
# step5b_decompositions.log, Nunits 00. Stata analytic weights split overlapping regions.
wmedian <- function(x, w) {
  i <- order(x, na.last = NA)
  x[i][which(cumsum(w[i]) >= sum(w[i])/2)[1]]
}
medians <- function(x) x |> filter(new_0010 > 0, is.finite(linear)) |>
  summarise(linear = wmedian(linear, wgt), quadratic = wmedian(quadratic, wgt))
us <- bind_rows(medians(z), medians(filter(z, screened)))
stopifnot(max(abs(us$linear - c(1.9447, 1.790458))) < 1e-5,
          max(abs(us$quadratic - c(1.117604, 1.061825))) < 1e-5)
il <- z |> filter(startsWith(ctracts2000, "17")) |>
  mutate(county = substr(ctracts2000, 1, 5), area = area_of(county), weight = occhu0 * wgt)
stopifnot(all(near(tapply(il$wgt, il$ctracts2000, sum), 1, tol = 1e-5)))
# Pool historical numerators and denominators. Keep signed coefficients within groups.
rates <- function(x, sample) x |> filter(is.finite(linear), is.finite(quadratic), new_0010 > 0) |>
  summarise(sample = sample, tracts = n_distinct(ctracts2000), stock = sum(wgt * units_2000),
    built = sum(wgt * new_0010), linear = weighted.mean(linear, wgt * new_0010),
    quadratic = weighted.mean(quadratic, wgt * new_0010), .by = area)
r <- bind_rows(rates(filter(il, screened), "Screened"), rates(il, "Positive flow"),
               rates(filter(il, screened, primary_sample == 1), "Estimation sample, screened"))
write_csv(r, file.path(out, "construction_rates.csv"))
print(r)
feedback <- yaml::read_yaml("prototypes/fees_il/assumptions.yml")$feedback
houses <- read_csv("prototypes/cost_gap_il/output/il_tract_cost_gap.csv",
                   col_types = cols_only(county = "c", hu_2026 = "d")) |>
  summarise(homes = sum(hu_2026, na.rm = TRUE), .by = county) |>
  mutate(area = area_of(county), covered = county %in% il$county)
d <- read_csv("prototypes/fees_il/output/by_county.csv", col_types = cols(county = "c")) |>
  filter(base > 0) |> left_join(houses, by = "county") |>
  mutate(completion = unlist(feedback$completion)[type])
stopifnot(near(sum(d$base), 97250), all(is.finite(d$value)), all(is.finite(d$homes)))
# For stock responses average the log incentive over the local permit mix.
# Counties without permits get their area's mix for the stock exercise only.
shock <- function(x, key) x |> summarise(s = weighted.mean(log1p(25000/value), base), .by = all_of(key))
hs <- houses |> left_join(shock(d,"county"), by = "county") |>
  left_join(rename(shock(d,"area"), fallback = s), by = "area") |>
  mutate(imputed = is.na(s), s = coalesce(s, fallback))
print(hs |> summarise(counties=n(), homes=sum(homes), imputed=sum(imputed), .by=covered))
print(d |> summarise(permits=sum(base), .by=covered))
# Model A. Statewide clearing with the repository's additive incentive and type-specific timing.
flow <- function(label, e, demand = .8) {
  stopifnot(all(is.finite(e)), all(e >= 0))
  run <- function(p) estimate_fees(d, 50000, .5, 1, e, d$demo_rate, p) |>
    mutate(added = completion * net)
  balance <- function(p) sum(run(p)$added) - sum(hs$homes) * (p^(-demand)-1)
  p <- uniroot(balance, c(1-max(25000/d$value), 1), tol=1e-12)$root
  stopifnot(abs(balance(p)) < .01)
  map_dfr(c(1,p), function(price) run(price) |>
    summarise(model = "A", scenario = label, pricing = if_else(price==1,"Fixed","Statewide"),
      demand = demand, gross = sum(gross), net_permits = sum(net), stock_gain = sum(added),
      price_change = price-1, .by = c(area, covered)))
}
a <- bind_rows(flow("Uniform 2", 2), flow("Uniform 2, unit demand",2,1),
  map_dfr(unique(r$sample), function(k) {
    v <- filter(r, sample == k)
    map_dfr(c("linear","quadratic"), function(spec) {
      e <- v[[spec]][match(d$area, v$area)]
      label <- paste(k,spec)
      raw <- flow(label,e)
      if (k != "Screened") return(raw)
      scaled <- 2*e/weighted.mean(e,d$base)
      bind_rows(raw,flow(paste(label,"normalized"),scaled),
                flow(paste(label,"half pooled"),(scaled+2)/2))
    })
  }))
benchmark <- read_csv("prototypes/fees_il/output/sensitivity.csv",show_col_types=FALSE) |>
  filter(scenario=="Full saving everywhere (benchmark)") |> pull(net)
# The runs here assume full pace from day one. The fee model now ramps up, so apply its ramp (by_county.csv, pace) to compare.
stopifnot(length(benchmark)==1,near(sum(estimate_fees(d,50000,.5,1,2,d$demo_rate,pace=d$pace)$net),benchmark,tol=1e-5))
# Model B. Step 7 nonnegative tract coefficients. Reweight historical tract mix to
# current county totals. For uncovered counties use the historical mix of Other Illinois.
stock <- function(spec, gamma, fraction=.5, demand=.8) {
  gamma <- pmax(gamma,0)
  # Evaluate once for each county, including the nonlinear tract equilibrium.
  map_dfr(seq_len(nrow(hs)), function(i) {
    x <- hs[i,]
    j <- if (x$covered) il$county==x$county else il$area==x$area
    w <- il$weight[j]
    stopifnot(sum(w)>0, all(is.finite(gamma[j])))
    dp <- -gamma[j]*x$s/(gamma[j]+demand)
    quantity <- function(change) x$homes * weighted.mean(expm1(gamma[j]*(x$s+change)),w)
    tibble(area=x$area,covered=x$covered,model="B",scenario=spec,pricing=c("Fixed","Local"),
           demand=demand, decade=c(quantity(0),quantity(dp)), fraction=fraction)
  }) |> summarise(stock_gain=sum(decade*fraction), decade=sum(decade), .by=c(area,covered,model,scenario,pricing,demand,fraction))
}
b <- bind_rows(stock("2011 linear",il$gamma11a_units_FMM),
               stock("2001 quadratic",il$gamma01b_units_FMM),
               stock("2011 linear, unit demand",il$gamma11a_units_FMM,demand=1))
both <- bind_rows(a,b)
write_csv(both,file.path(out,"fee_models_by_area.csv"))
totals <- both |> summarise(gross=sum(gross), net_permits=sum(net_permits),
  covered_gain=sum(stock_gain[covered]), stock_gain=sum(stock_gain), decade=sum(decade),
  price_change=first(price_change), .by=c(model,scenario,pricing,demand))
write_csv(totals,file.path(out,"fee_models.csv"))
stopifnot(all(is.finite(totals$covered_gain)), all(totals$covered_gain <= totals$stock_gain))
print(totals |> filter(scenario %in% c("Screened linear","Screened quadratic","2011 linear","2001 quadratic")),width=150)
# Hold current stocks, log incentives, tract screen and geography constant.
# Change just the coefficient, then replace historical production intensity with today's.
bridge <- il |> filter(screened, is.finite(linear)) |>
  summarise(old_stock=sum(wgt*units_2000), old_flow=sum(wgt*new_0010),
    total_gamma=weighted.mean(gamma01a_units_FMM, wgt*units_2000),
    new_gamma=weighted.mean(gamma01a_newunits_FMM, wgt*units_2000),.by=area) |>
  left_join(hs |> summarise(exposure=sum(homes*s), homes=sum(homes),.by=area),by="area") |>
  left_join(d |> summarise(base=sum(base),.by=area),by="area") |>
  mutate(historical_rate=old_flow/old_stock, current_rate=2*base/homes,
    total_response=.5*exposure*total_gamma, new_response=.5*exposure*new_gamma,
    current_response=new_response*current_rate/historical_rate)
print(bridge,width=180)
write_csv(bridge,file.path(out,"fee_bridge.csv"))
stopifnot(all(bridge$exposure < bridge$homes), near(sum(bridge$exposure),sum(hs$homes*hs$s)),
          all(is.finite(totals$stock_gain)), all(totals$stock_gain > 0))
n <- scales::label_comma(accuracy=1)
writeLines(c("# Illinois fee simulation results", "",
  "[Interpretation, data and assumptions](../README.md). The cut is $25,000 per new unit. All quantities are additional units. Demand is shown in absolute value. Covered means the 26 counties with at least one tract in the file. These columns report the part of the statewide scenario occurring there.", "",
  "## Historical construction elasticity", "",
  "Linear and quadratic refer to the shape of the relationship with developed land in 2001. Each row pools the authors’ historical counts within the indicated sample.", "",
  "| Area | Sample | Tracts | Initial units | Built | Linear | Quadratic |",
  "|---|---|---:|---:|---:|---:|---:|",
  with(r,sprintf("| %s | %s | %s | %s | %s | %.3f | %.3f |",area,sample,n(tracts),n(stock),n(built),linear,quadratic)), "",
  "## A. Construction flow", "",
  "Net permits subtract projected replacements. Stock applies completion timing to those net permits. The statewide price change clears demand against five-year stock additions.", "",
  "| Scenario | Pricing | Price change | Gross permits | Net permits | Five-year stock | Stock in covered counties |",
  "|---|---|---:|---:|---:|---:|---:|",
  with(filter(totals,model=="A"),sprintf("| %s | %s | %.3f%% | %s | %s | %s | %s |",scenario,pricing,100*price_change,n(gross),n(net_permits),n(stock_gain),n(covered_gain))), "",
  "## B. Total housing stock", "",
  "The decade is the native horizon. The fractions below are assumed shares of that response realized by year five. This model has no permit output.", "",
  "| Scenario | Pricing | Decade | 25% | 50% | 75% | Covered counties at 50% |",
  "|---|---|---:|---:|---:|---:|---:|",
  with(filter(totals,model=="B"),sprintf("| %s | %s | %s | %s | %s | %s | %s |",scenario,pricing,n(decade),n(.25*decade),n(stock_gain),n(.75*decade),n(covered_gain))), "",
  "## Why the estimates differ", "",
  "Fixed-price diagnostic using the same screened 2001 linear tracts and a first-order approximation. The last two columns are gross construction responses before demolitions and completion timing. Current rates double five-year permits for comparison to historical decade construction.", "",
  "| Area | Historical rate | Current rate | Total stock response | New construction only | New at current rate |",
  "|---|---:|---:|---:|---:|---:|",
  with(bridge,sprintf("| %s | %.2f%% | %.2f%% | %s | %s | %s |", area,100*historical_rate,100*current_rate,n(total_response),n(new_response),n(current_response))),
  sprintf("| Illinois | | | %s | %s | %s |",n(sum(bridge$total_response)),n(sum(bridge$new_response)),n(sum(bridge$current_response)))),
  file.path(out,"fee_comparison.md"))
