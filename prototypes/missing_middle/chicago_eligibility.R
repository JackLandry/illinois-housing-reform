# Run from repo root after prototypes/tod_il/build_chicago_lots.R
suppressPackageStartupMessages({library(dplyr); library(readr); library(stringr)})
source("prototypes/tod_il/lot_lib.R")
projects <- read_csv("prototypes/tod_il/output/chicago_projects_2021_2025.csv", show_col_types = FALSE) |>
  filter(units == 1)
links <- read_csv("data/cache/tod_il/project_lots.csv", show_col_types = FALSE)
lots <- readRDS("data/cache/tod_il/chicago_lots.rds")
x <- projects |> left_join(select(links, permit, pin10), by="permit") |>
  left_join(select(lots, pin10, lot_sf), by="pin10")
stopifnot(nrow(x) == nrow(projects))
limits <- read_limits()
# Chicago 17-2-0303. Stress test applies the RS3 exception everywhere.
for (area in c(2500,1500)) {
  limits$lot_sf_per_home[limits$code=="RS3"] <- area
  n <- homes_allowed(x$zone_now, x$lot_sf, limits)
  print(table(area=rep(area,length(n)), capacity=n,useNA="ifany"))
  print(c(classified=sum(n>0,na.rm=TRUE), one_share=mean(n[n>0]==1,na.rm=TRUE)))
}
