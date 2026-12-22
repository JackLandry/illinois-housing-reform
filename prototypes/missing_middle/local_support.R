# EXPLORATORY / ILLUSTRATIVE — outside the canonical rebuild; supports linked research notes.
# Purpose: Summarize local support and validation evidence for the transfer assumptions.
# Inputs (observed/estimated/assumed): Observed local evidence CSVs; support categories and aggregation are analysis choices.
# Outputs: Local support and validation tables.
# Pipeline position: no automatic rebuild stage; run manually to reproduce the linked exploratory analysis.
# Documentation: local_evidence.md; see prototypes/missing_middle/README.md for dependencies and order.
# Run from repository root: Rscript prototypes/missing_middle/local_support.R

# Identify the tracts contributing to frequency.R. Only tract IDs are cached.
suppressPackageStartupMessages(library(tidyverse))
blocks <- read_csv("data/cache/il_middle_blocks.csv",col_types=cols_only(GEOID20="c",place_key="c",HOUSING20="d",ALAND20="d")) |>
  filter(place_key=="14000",HOUSING20>0,ALAND20>0)
x <- readRDS("data/cache/tod_il/chicago_lots.rds") |>
  semi_join(blocks,by=c("block"="GEOID20")) |>
  filter(use %in% c("single-family","vacant"),(zone_group=="RS"&allowed==1)|(zone_group=="RT"&allowed>=2)) |>
  group_by(use,tract) |> filter(n_distinct(zone_group)==2,sum(units_byright)>0) |>
  ungroup() |> distinct(use,tract)
stopifnot(sum(x$use=="single-family")==154,sum(x$use=="vacant")==90)
write_csv(x,"data/cache/middle_training.csv")
