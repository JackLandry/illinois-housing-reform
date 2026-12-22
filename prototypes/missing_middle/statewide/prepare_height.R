# Optional regeneration from cached lots, using the same samples as prepare_simple and prepare_profit.
suppressPackageStartupMessages(library(tidyverse))
suburbs <- read_csv("data/cache/il_collar/sites.csv",col_select=c(LANDUSE,sqft),
                    show_col_types=FALSE) |> filter(!is.na(LANDUSE))
city <- read_csv("data/cache/middle_profit/lots.csv",col_select=c(lot_sf,units_byright),
                 show_col_types=FALSE) |> filter(units_byright==1,lot_sf>0)
stopifnot(nrow(suburbs)==9632,nrow(city)==1366)
# Illustrative footprint with 15% of gross space reserved for circulation and walls.
height <- tibble(size=2:6, footprint=size*1500/(3*.85),lot=footprint/.5,
                 suburban=map_dbl(lot,~mean(suburbs$sqft>=.x)),
                 chicago=map_dbl(lot,~mean(city$lot_sf>=.x)))
write_csv(height,"prototypes/missing_middle/statewide/height_fit.csv")
