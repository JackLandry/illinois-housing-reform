# Optional descriptive comparison using the Chicago frequency study's parcel sample.
suppressPackageStartupMessages(library(tidyverse))
city <- read_csv("data/cache/il_middle_blocks.csv",
  col_types=cols_only(GEOID20="c",place_key="c",HOUSING20="d",ALAND20="d")) |>
  filter(place_key=="14000",HOUSING20>0,ALAND20>0) |> select(block=GEOID20)
paired <- readRDS("data/cache/tod_il/chicago_lots.rds") |> semi_join(city,by="block") |>
  filter(use %in% c("single-family","vacant"),
         (zone_group=="RS"&allowed==1)|(zone_group=="RT"&allowed>=2)) |>
  summarise(active=sum(units_byright>0),rate=active/n(),
            units=mean(pmin(6,units_byright[units_byright>0])),.by=c(tract,use,zone_group)) |>
  pivot_wider(names_from=zone_group,values_from=c(active,rate,units)) |>
  filter(active_RS>0,active_RT>0) |>
  mutate(activity=rate_RT-rate_RS,density=units_RT-units_RS)
compare <- function(x) x |> summarise(tracts=n(),both_positive=sum(activity>0 & density>0),
  active_RS=sum(active_RS),active_RT=sum(active_RT),
  pearson=cor(activity,density),spearman=cor(activity,density,method="spearman"),.by=use)
result <- bind_rows(compare(paired),compare(mutate(paired,use="pooled tract-use pairs")))
print(result,width=Inf)
write_csv(result,"prototypes/missing_middle/statewide/output/implied_chicago_association.csv")
