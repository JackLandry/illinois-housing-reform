# Optional check from local assessor files. Run at repository root.
suppressPackageStartupMessages(library(dplyr))
readcook=function(pattern) as_tibble(data.table::fread(Sys.glob(paste0("data/raw/missing_middle_cook/",pattern)),colClasses=c(pin="character")))
homes=readcook("*recent_builds.csv") |> filter(char_use=="Single-Family",class %in% c(202:209,234,278),pin_num_cards==1,char_yrblt %in% 2020:2024,char_bldg_sf>0,is.na(char_apts)|char_apts %in% c("None","")) |>
 inner_join(readcook("*locations*.csv"),by="pin",relationship="one-to-one") |> filter(is.finite(lon),is.finite(lat))
chi=sf::read_sf("/vsizip/data/raw/tiger/tl_2024_17_place.zip") |> filter(NAME=="Chicago")
homes$market=ifelse(lengths(sf::st_intersects(sf::st_as_sf(homes,coords=c("lon","lat"),crs=4269),chi))>0,"Chicago","Suburban Cook")
cook=homes |> group_by(market) |> summarise(records=n(),q25=quantile(char_bldg_sf,.25),median_sf=median(char_bldg_sf),q75=quantile(char_bldg_sf,.75))
print(cook)
stopifnot(identical(cook$median_sf, c(2506.5,3286)))
