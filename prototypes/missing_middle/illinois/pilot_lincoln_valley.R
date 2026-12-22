# EXPLORATORY -- pilot link of one candidate subdivision (Lincoln Valley, North Aurora, Kane) to MyDec sales.
# Shows what a subdivision-level link can and cannot say: price spread by sale year, no building form.
suppressPackageStartupMessages({library(tidyverse); library(httr2)})
source("prototypes/missing_middle/illinois/collar_duplex_lib.R")
dir.create("data/cache/missing_middle_collar", recursive = TRUE, showWarnings = FALSE)
cache <- "data/cache/missing_middle_collar/lincoln_valley_parcels.csv"
if (!file.exists(cache)) {
  b <- request("https://gistech.countyofkane.org/arcgis/rest/services/KanePINList/MapServer/0/query") |>
    req_url_query(where = "UPPER(LegalDesc) LIKE '%LINCOLN VALLEY%'", outFields = "PIN,LegalDesc,SiteAddress,UseCode",
                  returnGeometry = "false", f = "json") |> req_retry(max_tries = 3) |> req_perform() |> resp_body_json(simplifyVector = TRUE)
  write_csv(as_tibble(b$features$attributes), cache)
}
parcels <- read_csv(cache, col_types = cols(.default = "c"), show_col_types = FALSE) |>
  mutate(pin = collar_pin_digits(PIN))
sales <- list.files("data/raw/new_construction_values_il", "^(sales|resale)20.*csv$", full.names = TRUE) |>
  map(\(p) read_csv(p, col_types = cols(.default = "c"), show_col_types = FALSE)) |> list_rbind() |>
  filter(line_1_county == "Kane") |> collar_screen_sales() |> inner_join(parcels, by = "pin")
tbl <- sales |> summarise(sales = n(), p25 = quantile(price, .25), median = median(price), p75 = quantile(price, .75),
                          .by = c(year, new_construction)) |> arrange(year, new_construction)
write_csv(tbl, "prototypes/missing_middle/illinois/output/pilot_lincoln_valley.csv")
cat("parcels:", nrow(parcels), " linked screened sales:", nrow(sales), "\n"); print(tbl)
