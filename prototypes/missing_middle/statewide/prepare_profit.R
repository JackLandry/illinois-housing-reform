# Optional offline aggregate preparation, run from the repository root.
suppressPackageStartupMessages(library(tidyverse))
raw <- "data/raw/new_construction_values_il"
out <- "prototypes/missing_middle/statewide"
source("prototypes/new_construction_values_il/values.R")
source("prototypes/missing_middle/illinois/acs_attached_detached_lib.R")

owners <- map_dfr(2022:2024, function(y) {
  archive <- file.path(raw, paste0("housing", y, ".zip"))
  member <- grep("psam_h17.csv$", unzip(archive, list = TRUE)$Name, value = TRUE)
  read_csv(unz(archive, member),
           col_select = c(PUMA, WGTP, TEN, BLD, VALP, RMSP, YRBLT, CONP),
           col_types = cols(.default = col_double(), PUMA = col_character())) |>
    mutate(year = y, city = puma_reporting_group(PUMA) == "Chicago")
}) |>
  filter(TEN %in% 1:2, BLD %in% 2:6, VALP > 0, WGTP > 0, RMSP > 0, !is.na(YRBLT)) |>
  mutate(product = recode(BLD, `2` = "house", `3` = "attached", `4` = "two_apartments",
                          `5` = "three_four", `6` = "five_nine"),
         product = relevel(factor(product), "house"),
         # A reported condo fee reduces the risk of pricing the whole building.
         individual = BLD <= 3 | coalesce(CONP > 1, FALSE))

estimate <- function(x, label) {
  fit <- lm(log(VALP) ~ product + factor(RMSP) + factor(PUMA) +
              factor(YRBLT) + factor(year), weights = WGTP, data = x)
  b <- coef(fit)
  x |>
    summarise(records = n(), chicago_records = sum(city), .by = product) |>
    mutate(sample = label, product = as.character(product),
           same_rooms = if_else(product == "house", 1, exp(b[paste0("product",product)])),
           size_factor = if_else(product == "house", 1,
                                  exp(b[["factor(RMSP)6"]] - b[["factor(RMSP)8"]])),
           price_ratio = same_rooms * size_factor) |>
    arrange(product)
}
fitted <- bind_rows(
  estimate(filter(owners, individual, YRBLT >= 2010), "recent"),
  estimate(filter(owners, individual), "all_ages"),
  estimate(filter(owners, individual, !city), "outside_chicago"),
  estimate(filter(owners, individual, city), "chicago"))
stopifnot(all(is.finite(fitted$price_ratio)))
write_csv(fitted, file.path(out,"profit_values.csv"))
city <- map_dfr(paste0("sales", 2021:2025, ".csv"), local_data) |>
  sales_data() |> filter(new, usable, type == "B", region == "Chicago")
stopifnot(nrow(city) == 2106)
write_csv(tibble(county = "Chicago", filings = nrow(city), point = 1:20,
                 price = as.numeric(quantile(city$value, (1:20 - .5)/20))),
          file.path(out, "profit_chicago_prices.csv"))

# Alternative local fit using Chicago sites with a single by-right home.
lots <- read_csv("data/cache/middle_profit/lots.csv",
                 col_select = c(lot_sf, units_byright), show_col_types = FALSE) |>
  filter(units_byright == 1, lot_sf > 0)
fit <- read_csv(file.path(out, "lot_fit.csv"), show_col_types = FALSE) |>
  mutate(mapped = nrow(lots), fit_share = map_dbl(size * compact_sqft, ~mean(lots$lot_sf >= .x)))
write_csv(fit, file.path(out, "profit_chicago_fit.csv"))

# County labor and land proxies from the existing Illinois cost-gap run.
tracts <- read_csv("prototypes/cost_gap_il/output/il_tract_cost_gap.csv",
                   col_types = cols(county = col_character(), .default = col_guess()),
                   col_select = c(county, land_share, labor_factor)) |>
  filter(between(land_share, 0, 1) | is.na(land_share))
local_cost <- tracts |>
  summarise(land = median(land_share, na.rm = TRUE), labor = median(labor_factor, na.rm = TRUE),
            land_tracts = sum(!is.na(land_share)), .by = county) |>
  right_join(read_csv(file.path(out, "county_names.csv"), col_types = "cc") |> select(county = GEOID),
             by = "county") |>
  mutate(land_source = if_else(is.na(land), "state", "county"),
         land = coalesce(land, median(tracts$land_share, na.rm = TRUE)),
         labor = coalesce(labor, median(tracts$labor_factor, na.rm = TRUE)),
         labor_relative = labor / labor[county == "17031"]) |>
  arrange(county)
write_csv(local_cost, file.path(out, "profit_local_cost.csv"))
