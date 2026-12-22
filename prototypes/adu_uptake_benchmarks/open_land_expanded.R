# Purpose: Compute NLCD 2024 open-land share for the California and Washington (and any other missing) tracts in the expanded donor panel,
#   with the same definition as land_features.R, so open land can be tested in the pooled hierarchical model.
# Inputs: NLCD 2024 land cover (data/raw/nlcd, read in place), TIGER cb_2024 tracts, expanded.rds.
# Output: data/cache/adu_benchmarks/tract_open_land_expanded.csv (GEO_ID, open24, land_share), not committed. Rebuild by running this script.
# Run from the repository root: Rscript prototypes/adu_uptake_benchmarks/open_land_expanded.R (several minutes).
suppressPackageStartupMessages({library(terra);library(sf);library(tidyverse)})
cache <- "data/cache/adu_benchmarks"
d <- readRDS(file.path(cache,"expanded.rds")) |> filter(!city %in% c("Bellevue","Cary, NC","Montgomery Co., MD"))
have <- read_csv(file.path(cache,"tract_land_features.csv"),show_col_types=FALSE,col_select=GEO_ID)$GEO_ID
targets <- setdiff(unique(d$tract),have)
OPEN <- c(41,42,43,52,71,81,82); WATER <- 11
r24 <- rast("/vsizip/data/raw/nlcd/Annual_NLCD_LndCov_2024_CU_C1V1.zip/Annual_NLCD_LndCov_2024_CU_C1V1.tif")
tr <- st_read("/vsizip/data/raw/tiger/cb_2024_us_tract_500k.zip",quiet=TRUE) |> filter(GEOID %in% targets)
stopifnot(all(targets %in% tr$GEOID))
res <- map_dfr(unique(substr(tr$GEOID,1,2)),\(s) {
  v <- project(vect(tr |> filter(substr(GEOID,1,2)==s)),crs(r24)); c24 <- crop(r24,ext(v))
  open <- terra::extract(classify(c24,cbind(OPEN,1),others=0),v,fun=mean,na.rm=TRUE)[[2]]
  land <- terra::extract(classify(c24,cbind(WATER,0),others=1),v,fun=mean,na.rm=TRUE)[[2]]
  message("state ",s," done"); tibble(GEO_ID=v$GEOID,open24=open/land,land_share=land) })
write_csv(res,file.path(cache,"tract_open_land_expanded.csv")); print(summary(res)); print(sum(is.na(res$open24)))
