# build_alt_values.R -- sourced (local) by build_values.R, STEP 6 of stage_fees; not run on its own in the pipeline.
# Inputs: data/raw/new_construction_values_il/sales<year>.csv (O, 2021-2025 sales filings), via values.R helpers.
# Reads data/cache/fees_il/permit_weights.csv (E); writes data/cache/fees_il/sale_values.csv and town_sale_values.csv (E).
# Also leaves objects (homes, weights, values, fips, ...) in the calling session for build_values.R.
# Alternative single-family values: median price of newly built homes sold in 2021-2025, by town where there are enough sales.
# Used only for sensitivity rows in run_fees.R. Run after new_construction_values_il/download.R and build_passthrough.R.
suppressPackageStartupMessages(library(tidyverse))
source("prototypes/fees_il/passthrough_lib.R")
source("prototypes/new_construction_values_il/values.R")
raw <- "data/raw/new_construction_values_il"
filings <- map(paste0("sales", 2021:2025, ".csv"), \(f) local_data(file.path(f))) |> list_rbind()
sales <- sales_data(filings) |> mutate(town = name_key(filings$line_1_city))
# Form PTAX-203 files condos and townhomes with houses. In Cook, a parcel number not ending 0000 is a condo unit.
# Elsewhere they cannot be told apart. Prices under $50,000 are taken to be lots or part-interests (assumption).
homes <- sales |> filter(new, usable, type == "B", value >= 50000) |>
  mutate(condo = county == "Cook" & !is.na(pin) & !str_ends(pin, "0000"))
cat("New-home sales:", nrow(homes), "of which Cook condo units dropped:", sum(homes$condo), "\n")
homes <- filter(homes, !condo) |> mutate(key = str_remove_all(str_to_lower(county), "[^a-z]"))
fips <- read_csv("data/raw/bps/county/co2025a.txt", skip = 3, col_names = FALSE, col_types = cols(.default = "c")) |>
  filter(X2 == "17") |> transmute(fips = paste0(X2, X3), key = str_to_lower(X6) |> str_remove("county") |> str_remove_all("[^a-z]"))
homes <- homes |> left_join(fips, by = "key", relationship = "many-to-one") |> filter(!is.na(fips))
# Chicago is its own region, so suburban Cook never borrows its prices.
area <- \(county, town) case_when(county == "17031" & town == "chicago" ~ "Chicago", county == "17031" ~ "Suburban Cook",
                                  county %in% COLLAR ~ "Collar", .default = "Other Illinois")
homes <- mutate(homes, region = area(fips, town))
med <- \(d, ...) d |> summarise(n = n(), v = median(value), .by = c(...))
weights <- read_csv("data/cache/fees_il/permit_weights.csv", col_types = cols(county = "c", tier = "c")) |>
  filter(type == "single", units > 0) |> mutate(region = area(county, town)) |>
  summarise(units = sum(units), .by = c(county, town, region))
# Town median with 10+ sales, else the county's with 30+ (not used inside Cook), else the region's.
placed <- weights |>
  left_join(med(homes, fips, town), by = c("county" = "fips", "town")) |>
  left_join(med(homes, fips) |> rename(cn = n, cv = v), by = c("county" = "fips")) |>
  left_join(med(homes, region) |> select(region, rv = v), by = "region") |>
  mutate(source = case_when(coalesce(n, 0) >= 10 ~ "Town", county != "17031" & coalesce(cn, 0) >= 30 ~ "County", .default = "Region"),
         value = case_when(source == "Town" ~ v, source == "County" ~ cv, .default = rv))
stopifnot(!anyNA(placed$value))
values <- placed |> summarise(sale_value = weighted.mean(value, units), .by = county)
write_csv(values, "data/cache/fees_il/sale_values.csv")
write_csv(placed, "data/cache/fees_il/town_sale_values.csv")
print(placed |> summarise(units = sum(units), .by = source) |> mutate(part = units / sum(units)))
print(med(homes, region))
