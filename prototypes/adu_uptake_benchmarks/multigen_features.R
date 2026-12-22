# Purpose: Fetch the share of households that are multigenerational proxy (ACS 2024 5-year B09021: adults living as a householder's child or other relative; B11017 is not published for tracts) for every tract in the states used by the
#   pooled ADU model, as a candidate demand proxy (a household that wants a separate unit for a parent or adult child).
# Inputs: Census API via tidycensus (CENSUS_API_KEY optional; set it in the environment, never commit it).
# Output: data/cache/adu_benchmarks/tract_multigen.csv (GEO_ID, adults, multigen_share). Not committed.
# Run from the repository root: Rscript prototypes/adu_uptake_benchmarks/multigen_features.R
suppressPackageStartupMessages({library(tidycensus);library(tidyverse)})
states <- c("06","53","41","37","27","17","16")  # CA WA OR NC MN IL ID
res <- map_dfr(states,\(s) get_acs("tract",variables=c(total="B09021_001",child="B09021_005",rel="B09021_006"),state=s,year=2024,survey="acs5",output="wide") |>
  transmute(GEO_ID=GEOID,adults=totalE,multigen_share=if_else(totalE>0,(childE+relE)/totalE,NA_real_)))
write_csv(res,"data/cache/adu_benchmarks/tract_multigen.csv"); print(summary(res)); print(count(res,substr(GEO_ID,1,2)))
