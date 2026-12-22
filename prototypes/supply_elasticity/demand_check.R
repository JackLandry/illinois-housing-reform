# demand_check.R -- OPTIONAL, not in stage_fees: compares the demand elasticity used in fees_il/assumptions.yml
#   (feedback demand 0.8; its source is not documented in that file) with independent estimates (Wu/Yu/Oueslati data, O).
# Independent checks only. Run from the repository root after run_fees.R.
suppressPackageStartupMessages(library(tidyverse))
source("prototypes/fees_il/fees_lib.R")
get_table <- function(id) {
  path <- file.path("data/raw/wu_yu_oueslati",paste0(id,".tab"))
  dir.create(dirname(path),recursive=TRUE,showWarnings=FALSE)
  if (!file.exists(path)) download.file(paste0("https://dataverse.harvard.edu/api/access/datafile/",id),path,mode="wb")
  read_tsv(path,show_col_types=FALSE)
}
e <- get_table(6369482)
names_msa <- get_table(6369486) |> select(geoid_cbsa,geoname_cbsa)
il <- inner_join(e,names_msa,by="geoid_cbsa",relationship="one-to-one") |>
  filter(str_detect(geoname_cbsa,"\\bIL\\b"))
chi <- -il$elasticity_demand_price[il$geoid_cbsa==16980]
stopifnot(nrow(e)==345,nrow(il)==11,length(chi)==1,round(mean(e$elasticity_supply),2)==4.23,
          round(mean(e$elasticity_demand_price),2)==-.84)
x <- read_csv("prototypes/fees_il/output/by_county.csv",show_col_types=FALSE)
cfg <- yaml::read_yaml("prototypes/fees_il/assumptions.yml")
fees <- yaml::read_yaml("prototypes/fee_proforma/assumptions.yml")$fees
timing <- unname(unlist(cfg$feedback$completion)[x$type])
stock <- sum(read_csv("prototypes/cost_gap_il/output/il_tract_cost_gap.csv",
                      col_types=cols_only(hu_2026="d"))$hu_2026,na.rm=TRUE)
test <- function(d) {
  p <- market_ratio(x,fees$total_per_unit,fees$cut_share,1,x$elasticity,x$demo_rate,stock,timing,d)
  y <- estimate_fees(x,fees$total_per_unit,fees$cut_share,1,x$elasticity,x$demo_rate,p)
  stopifnot(abs(sum(timing*y$net)-stock*(p^(-d)-1))<.01)
  tibble(demand=-d,price=p-1,net=sum(y$net),stock_gain=sum(timing*y$net))
}
results <- map_dfr(c(.4,1/2.18,.6,.8,chi,1,1.6),test)
# These runs are at full pace from day one, so compare with the fee model's "immediate" case (completion shares round differently).
full_pace <- read_csv("prototypes/fees_il/output/timing_cases.csv",show_col_types=FALSE)
stopifnot(near(results$net[results$demand==-.8],full_pace$net[full_pace$case=="immediate"],tol=5))
n <- scales::label_comma(accuracy=1)
writeLines(c("# Demand elasticity in Illinois", "",
  "[Study notes and limitations](../county_svar.md#demand). Figures below use Wu, Yu and Oueslati’s [archived estimates](https://doi.org/10.7910/DVN/4YYUCG). Supply refers to long-run housing stock. A blank in the archive’s demand significance column is marked with a dash. Neither column measures permits.", "",
  "| Metro as defined in study | CBSA | Demand | Demand retained in significance column | Supply |",
  "|---|---:|---:|---:|---:|",
  with(il,sprintf("| %s | %d | %.3f | %s | %.3f |",geoname_cbsa,geoid_cbsa,elasticity_demand_price,ifelse(is.na(elasticity_demand_price_sig),"—","Yes"),elasticity_supply)), "",
  "## Applying each demand assumption statewide", "",
  "Separate runs, identical linear permit supply assumptions. −0.800 is the production model. −0.864 borrows Chicago’s metro estimate as a sensitivity. This does not assign Chicago's slope to the rest of Illinois in production.", "",
  "| Demand | Price change | Five-year net permits | Net completed units |",
  "|---:|---:|---:|---:|",
  with(results,sprintf("| %.3f | %.3f%% | %s | %s |", demand,100*price,n(net),n(stock_gain)))),
  "prototypes/supply_elasticity/output/demand_check.md")
