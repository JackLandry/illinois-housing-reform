# Purpose: Build tract-level land-availability, density and within-tract home-value dispersion features for the
#   donor tracts and all Illinois tracts, to test why ADU uptake varies and whether the support problem is partly one of land.
# Inputs: NLCD 2014 and 2024 land cover (data/raw/nlcd, read in place via /vsizip), TIGER cb_2024 tracts (data/raw/tiger),
#   ACS 2024 5-year tables B25075 (value brackets) via the Census API (tidycensus; CENSUS_API_KEY optional), housing units from the ACS cache.
# Outputs: data/cache/adu_benchmarks/tract_land_features.csv (not committed; rebuild with this script).
# Run: Rscript prototypes/adu_uptake_benchmarks/land_features.R from the repository root. Needs internet for B25075 and about 10 minutes for NLCD extraction.
suppressPackageStartupMessages({library(terra);library(sf);library(tidyverse);library(tidycensus)})
cache <- "data/cache/adu_benchmarks"
panel <- readRDS(file.path(cache,"validation.rds"))
input <- readRDS(file.path(cache,"challenge_panel.rds"))
targets <- union(unique(input$train$tract),panel$Illinois$GEO_ID)
states <- c("17","27","37","41")  # IL, MN, NC, OR
nlcd <- \(y) rast(sprintf("/vsizip/data/raw/nlcd/Annual_NLCD_LndCov_%d_CU_C1V1.zip/Annual_NLCD_LndCov_%d_CU_C1V1.tif",y,y))
DEVELOPED <- 21:24                      # developed, open space through high intensity
OPEN <- c(41,42,43,52,71,81,82)         # forest, shrub, grass, pasture, crops: land that could still be built on
WATER <- 11

# 1. Land cover shares per tract. Cells are 30 m; shares are of non-water cells in the tract.
tr <- st_read("/vsizip/data/raw/tiger/cb_2024_us_tract_500k.zip",quiet=TRUE) |> filter(GEOID %in% targets)
stopifnot(all(targets %in% tr$GEOID))
cover_file <- file.path(cache,"nlcd_cover_tmp.rds")
cover <- if (file.exists(cover_file)) readRDS(cover_file) else map_dfr(states,\(s) {
  v <- vect(tr |> filter(substr(GEOID,1,2)==s))
  r24 <- nlcd(2024); r14 <- nlcd(2014)
  v <- project(v,crs(r24)); e <- ext(v)
  c24 <- crop(r24,e); c14 <- crop(r14,e)
  layers <- list(dev24=classify(c24,cbind(DEVELOPED,1),others=0),open24=classify(c24,cbind(OPEN,1),others=0),
                 dev14=classify(c14,cbind(DEVELOPED,1),others=0),
                 land=classify(c24,cbind(WATER,0),others=1))
  ex <- map(layers,\(l) terra::extract(l,v,fun=mean,na.rm=TRUE)[[2]])
  tibble(GEO_ID=v$GEOID,dev24=ex$dev24/ex$land,open24=ex$open24/ex$land,dev14=ex$dev14/ex$land,land_share=ex$land)
}) |> mutate(dev_growth=dev24-dev14)
saveRDS(cover,cover_file)

# 2. Within-tract dispersion of owner-occupied home values, from ACS value brackets (B25075).
# The standard deviation of log value is computed from bracket midpoints (lowest bracket 5k, top bracket 2.5M), so it is coarse.
mids <- c(5e3,12.5e3,17.5e3,22.5e3,27.5e3,32.5e3,37.5e3,45e3,55e3,65e3,75e3,85e3,95e3,112.5e3,137.5e3,162.5e3,187.5e3,
          225e3,275e3,350e3,450e3,625e3,875e3,1.25e6,1.75e6,2.5e6)  # B25075_002 to _027
stopifnot(length(mids)==26)
raw <- map_dfr(states,\(s) get_acs("tract",table="B25075",state=s,year=2024,survey="acs5") |> filter(GEOID %in% targets))
disp <- raw |> mutate(k=as.integer(sub("B25075_","",variable))-1L) |> filter(k>=1) |> mutate(mid=mids[k]) |>
  summarise(n=sum(estimate),value_sd_log=sqrt(sum(estimate*log(mid)^2)/sum(estimate)-(sum(estimate*log(mid))/sum(estimate))^2),
            share_over_500k=sum(estimate[mid>5e5])/sum(estimate),.by=GEOID) |> rename(GEO_ID=GEOID)
stopifnot(all(targets %in% disp$GEO_ID))

# 3. Density from the ACS caches: housing units per square km of land, from the tract land area.
acs <- map_dfr(list.files(cache,"^acs_.*_tracts_2024[.]csv$",full.names=TRUE),\(f) read_csv(f,col_types=cols(GEO_ID="c",.default="d"),
  col_select=c(GEO_ID,housing_units,pop_per_sq_km,population))) |> filter(GEO_ID %in% targets)
area <- tr |> st_drop_geometry() |> transmute(GEO_ID=GEOID,land_km2=ALAND/1e6)
out <- reduce(list(acs,area,cover,disp),left_join,by="GEO_ID") |> mutate(hu_per_km2=housing_units/land_km2)
stopifnot(nrow(out)==length(targets))
write_csv(out,file.path(cache,"tract_land_features.csv"))
print(colSums(is.na(out)))
print(summary(select(out,dev24,open24,dev_growth,value_sd_log,hu_per_km2)))
