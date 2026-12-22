# county_svar.R -- OPTIONAL independent cross-check, not in stage_fees: reconstructs Illinois county supply elasticities
#   from the Miller/Orlando/Redfearn replication data (O, downloaded). Sources: see county_svar.md. Does not feed the main estimate.
# Illinois independent reconstruction. See county_svar.md for sources and limitations.
suppressPackageStartupMessages(library(tidyverse))
source("prototypes/fees_il/fees_lib.R")
source("prototypes/fees_il/passthrough_lib.R")
out <- "prototypes/supply_elasticity/output"
path <- "data/raw/miller_orlando_redfearn/data.csv"
dir.create(dirname(path),recursive=TRUE,showWarnings=FALSE)
if (!file.exists(path)) download.file(paste0("https://journaldata.zbw.eu/dataset/",
  "adf6b43f-47de-464a-a753-6e1e2105dd3d/resource/ecc9ba96-4c7f-4efc-8f36-0b5cf336b08f/download/data.csv"),path,mode="wb")
region <- function(x) case_when(x=="17031"~"Cook", x %in% COLLAR~"Collar", TRUE~"Other")
panel <- read_csv(path, col_types=cols(fipscode="c", .default=col_guess())) |>
  filter(State=="IL") |> arrange(fipscode,year) |>
  transmute(county=fipscode, name=County, year, permits, stock=housing_stock,
            h=log(stock), p=log(hpi)) |>
  mutate(ok=year-lag(year)==1, prior=lag(stock), .by=county)
stopifnot(!anyDuplicated(panel[c("county","year")]),all(is.finite(panel$h+panel$p)),
          all(with(filter(panel,ok),prior+permits==stock)))
# For the impact horizon a uniform angle and the positive-positive restriction
# imply exchangeable responses after dividing by each innovation SD. Thus
# ratio of component medians = SD ratio. Check with posterior draws below.
fit <- function(x, intercept=TRUE, draws=FALSE) {
  z <- x |> mutate(h1=lag(h), h2=lag(h,2), p1=lag(p), p2=lag(p,2)) |>
    filter(year-lag(year,2)==2)
  if (nrow(z)<15) return(NULL)
  X <- as.matrix(z[c("h1","p1","h2","p2")])
  if (intercept) X <- cbind(1,X)
  m <- lm.fit(X,as.matrix(z[c("h","p")]))
  if (m$rank<ncol(X)) return(NULL)
  S <- crossprod(m$residuals)
  impact <- sqrt(S[1,1]/S[2,2])
  # A full rotation grid also shows how weakly signs alone pin down a slope.
  theta <- 2*pi*((1:4096)-.5)/4096
  R <- cbind(cos(theta),sin(theta)) %*% chol(S)
  R <- R[R[,1]>0 & R[,2]>0,,drop=FALSE]
  stopifnot(abs(median(R[,1])/median(R[,2])/impact-1)<.005)
  if (draws) {
    # Diffuse multivariate regression prior, inverse Wishart covariance.
    # Conditional lag coefficients do not enter impact responses.
    N <- 50000
    W <- rWishart(N,m$df.residual,solve(S))
    detW <- W[1,1,]*W[2,2,]-W[1,2,]^2
    angle <- runif(N,0,2*pi)
    dh <- sqrt(W[2,2,]/detW)*cos(angle)
    dp <- -dh*W[1,2,]/W[2,2,]+sin(angle)/sqrt(W[2,2,])
    take <- dh>0 & dp>0
    posterior <- median(dh[take])/median(dp[take])
    stopifnot(abs(posterior/impact-1)<.05)
  } else posterior <- NA_real_
  # Alternative timing convention and five-year diagnostic for a single shock.
  lags <- tail(m$coefficients,4)
  path <- list(R)
  prev <- 0*R
  for (i in 1:4) {
    path[[i+1]] <- cbind(path[[i]],prev) %*% lags
    prev <- path[[i]]
  }
  hp <- sapply(path,function(y) median(y[,2]))
  hq <- sapply(path,function(y) median(y[,1]))
  # Keep denominator consistent with the usable VAR years.
  tibble(county=x$county[1],name=x$name[1],first=min(z$year),last=max(z$year),
    years=nrow(z),impact,posterior,annual_rate=sum(z$permits)/sum(z$prior),
    flow=impact/annual_rate, next_year=hq[2]/hp[2],
    five_year=if(all(hp>0)) hq[5]/sum(hp)/annual_rate else NA_real_,
    low=unname(quantile(R[,1]/R[,2],.1))/annual_rate,
    high=unname(quantile(R[,1]/R[,2],.9))/annual_rate,
    rate_0010=if(sum(z$year %in% 2001:2010)==10)
      with(filter(z,between(year,2001,2010)),sum(permits)/sum(prior)) else NA_real_)
}
set.seed(20261216)
estimate <- function(x, label, ...) x |> split(~county) |> map(\(y) fit(y,...)) |>
  list_rbind() |> mutate(sample=label, area=region(county))
full <- estimate(panel,"Full",draws=TRUE)
models <- bind_rows(full,estimate(panel,"No constant",intercept=FALSE),
  estimate(filter(panel,year>=1996),"1996–2016"),
  estimate(filter(panel,year<=1999),"1980–99"),
  estimate(filter(panel,year>=1997),"1997–2016"))
write_csv(models,file.path(out,"illinois_svar.csv"))
# Rolling 20 calendar years. Require all 18 usable equations in each window.
rolling <- map_dfr(1999:2016, function(end) {
  estimate(filter(panel,between(year,end-19,end)),as.character(end)) |> filter(years==18)
})
write_csv(rolling,file.path(out,"illinois_svar_rolling.csv"))
cfg <- yaml::read_yaml("prototypes/fees_il/assumptions.yml")
base <- read_csv("prototypes/fees_il/output/by_county.csv",col_types=cols(county="c")) |>
  filter(base>0) |> mutate(area=region(county), current=unname(unlist(cfg$census_permits$linear)[area]))
stopifnot(all(near(base$current,base$elasticity)))
weights <- base |> summarise(permits=sum(base), current=first(current),.by=county)
cases <- models |> left_join(weights,by="county") |> mutate(permits=coalesce(permits,0))
regions <- cases |> summarise(counties=n(), baseline=sum(permits),
  rate=weighted.mean(flow,permits),med=median(flow),
  five=weighted.mean(five_year,permits,na.rm=TRUE), avail=sum(is.finite(five_year)),
  ref=weighted.mean(current,permits,na.rm=TRUE), .by=c(sample,area))
write_csv(regions,file.path(out,"illinois_svar_regions.csv"))
# Table 3 of the *earlier* Orlando/Redfearn conference draft, not journal estimates.
draft <- c("17031"=.025,"17043"=.055,"17097"=.064,"17089"=.092,"17197"=.119,
           "17063"=.206,"17111"=.362,"17093"=.401)
county <- filter(cases,sample=="Full") |>
  mutate(draft=unname(draft[county]), implied=current*annual_rate) |>
  left_join(filter(models,sample=="1996–2016") |> select(county,late=impact),by="county") |>
  arrange(desc(permits))
# Cross-check Chicago permit responses. AAA 2019 working paper Eq 2 & Table 3
# applied to Saiz characteristics as tabulated by Aladangady, Table 2.
aaa <- c(2.774,1.794)-c(1.344,1.225)*.4001-c(.718,1.086)*.0193
stock <- sum(read_csv("prototypes/cost_gap_il/output/il_tract_cost_gap.csv",
                      col_types=cols_only(hu_2026="d"))$hu_2026,na.rm=TRUE)
timing <- unname(unlist(cfg$feedback$completion)[base$type])
fee <- yaml::read_yaml("prototypes/fee_proforma/assumptions.yml")$fees
scenario <- function(label,e) {
  p <- market_ratio(base,fee$total_per_unit,fee$cut_share,1,e,base$demo_rate,stock,timing,cfg$feedback$demand)
  y <- estimate_fees(base,fee$total_per_unit,fee$cut_share,1,e,base$demo_rate,p)
  tibble(label,net=sum(y$net),metro=sum(y$net[y$area!="Other"]),price=p-1)
}
in_six <- base$area!="Other"
metro_e <- function(e) ifelse(in_six,e,base$current)
# Relative variation only. Preserve six-county permit-weighted mean exactly.
local <- full$flow[match(base$county,full$county)]
metro_mean <- function(e) weighted.mean(e[in_six],base$base[in_six])
relative <- metro_e(local * metro_mean(base$current)/metro_mean(local))
stopifnot(near(metro_mean(relative),metro_mean(base$current)))
runs <- bind_rows(scenario("Current",base$current),
  scenario("County pattern, same mean",relative),
  scenario("AAA inputs 2012–17",metro_e(aaa[2])),
  scenario("AAA inputs 1996–2006",metro_e(aaa[1])),
  scenario("Paciorek Chicago",metro_e(2.19)))
# These runs are at full pace from day one, so compare with the fee model's "immediate" case (completion shares round differently).
full_pace <- read_csv("prototypes/fees_il/output/timing_cases.csv",show_col_types=FALSE)
stopifnot(near(runs$net[1],full_pace$net[full_pace$case=="immediate"],tol=5))
print(regions,width=120)
print(runs)
print(county |> filter(!is.na(draft)) |> select(name,impact,late,next_year,draft,flow,five_year,implied))
print(sum(county$permits))
print(aaa)
# Unlike the two studies' prices, the historical Census permit series match.
archive <- panel |> filter(between(year,2001,2010),region(county)!="Other") |>
  summarise(author=sum(permits),.by=county)
bps <- map_dfr(2001:2010,read_county_units) |> summarise(bps=sum(units),.by=county)
stopifnot(nrow(archive)==6,all(left_join(archive,bps,by="county")$bps==archive$author))
windows <- rolling |> filter(area!="Other") |>
  summarise(n_windows=n(),min_flow=min(flow),max_flow=max(flow),.by=county)
stopifnot(all(windows$n_windows==18),nrow(windows)==6)
county <- left_join(county,windows,by="county")
main <- filter(county,!is.na(draft))
shown <- filter(regions,sample %in% c("Full","No constant","1996–2016"))
num <- scales::label_comma(accuracy=1)
writeLines(c("# Illinois county supply estimates", "",
  "Independent reconstruction using the journal archive. [Approach, sources and caveats](../county_svar.md). No estimates here change the fee model.", "",
  sprintf("Of %d Illinois counties with records, %d have at least 15 usable annual equations. They represent %s of %s baseline permitted units (%.1f%%). Missing years break lag sequences.",
          n_distinct(panel$county),nrow(full),num(sum(county$permits)),num(sum(base$base)),100*sum(county$permits)/sum(base$base)), "",
  "## Comparing the earlier study with our reconstruction", "",
  "All entries are stock responses. Draft uses Zillow, our fits use FHFA. Late starts in 1996. Next year shifts measurement by one period. The last column multiplies the production permit elasticity by the county’s annual construction rate.", "",
  "| County | 2018 draft | Full | Late | Next year | Current model implied |",
  "|---|---:|---:|---:|---:|---:|",
  with(main,sprintf("| %s | %.4f | %.4f | %.4f | %.4f | %.4f |",name,draft,impact,late,next_year,implied)), "",
  "## Converting to permits", "",
  "Baseline permit weights within each area. The five-year column is a diagnostic for a single demand shock. The final column counts counties with positive median price responses throughout the five years.", "",
  "| Fit | Area | Counties | Current | One-year implied | Five-year diagnostic | Usable five-year fits |",
  "|---|---|---:|---:|---:|---:|---:|",
  with(shown,sprintf("| %s | %s | %d | %.2f | %.2f | %.2f | %d |",sample,area,counties,ref,rate,five,avail)), "",
  "## Fee sensitivity", "",
  "Only Cook and the five collar counties change elasticities. Each case solves statewide price feedback again. The AAA rows apply published researchers’ working-paper regressions to independently sourced Chicago inputs.", "",
  "| Assumption | Net permits statewide | Net permits in six counties | Statewide price change |",
  "|---|---:|---:|---:|",
  with(runs,sprintf("| %s | %s | %s | %.3f%% |",label,num(net),num(metro),100*price)), "",
  "## Rolling 20-year fits", "",
  "Minimum and maximum one-year permit translations across the 18 complete windows from 1980–99 through 1997–2016. These are time variations, not confidence limits.", "",
  "| County | Minimum | Maximum |","|---|---:|---:|",
  with(filter(county,area!="Other"),sprintf("| %s | %.2f | %.2f |",name,min_flow,max_flow)), "",
  "## All eligible counties", "",
  "Stock and permit columns are one-year estimates. Years counts usable equations. Draws checks the stock estimate with inverse Wishart simulations. The angle range spans the middle 80% of admissible shock ratios holding regression coefficients fixed. A dash means the production model allocates no positive baseline units.", "",
  "| County | Years | Stock | Draws | Annual rate | Implied permits | Angle range | Current permits elasticity |",
  "|---|---:|---:|---:|---:|---:|---:|---:|",
  with(arrange(county,name),sprintf("| %s | %d | %.4f | %.4f | %.3f%% | %.2f | %.2f–%.2f | %s |",
      name,years,impact,posterior,100*annual_rate,flow,low,high,ifelse(is.na(current),"—",sprintf("%.2f",current))))),
  file.path(out,"county_svar.md"))
