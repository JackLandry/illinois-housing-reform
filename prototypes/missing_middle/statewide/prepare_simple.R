# Optional reconstruction of two aggregate inputs from existing local files.
# No downloads. No individual records are exported. Run from the repo root.
suppressPackageStartupMessages(library(tidyverse))
raw <- "data/raw/new_construction_values_il"
out <- "prototypes/missing_middle/statewide"
source("prototypes/new_construction_values_il/values.R")
source("prototypes/missing_middle/illinois/acs_attached_detached_lib.R")

owners <- map_dfr(2022:2024, function(y) {
  archive <- file.path(raw, paste0("housing", y, ".zip"))
  member <- grep("psam_h17.csv$", unzip(archive, list = TRUE)$Name, value = TRUE)
  read_csv(unz(archive, member), col_select = c(PUMA, WGTP, TEN, BLD, VALP, RMSP, YRBLT),
           col_types = cols(.default = col_double(), PUMA = col_character())) |>
    mutate(year = y, area = puma_reporting_group(PUMA))
}) |>
  filter(area != "Chicago", TEN %in% 1:2, BLD %in% 2:3, YRBLT >= 2010,
         VALP > 0, WGTP > 0, RMSP > 0) |>
  mutate(attached = as.integer(BLD == 3))

# Use one attached-vs-detached price ratio for the rest of Illinois.
# Compare 6 and 8 rooms as proxies for 1,500 and 2,000 sq ft.
fit <- lm(log(VALP) ~ attached + factor(RMSP) + factor(PUMA) +
            factor(YRBLT) + factor(year), weights = WGTP, data = owners)
b <- coef(fit)
ratio <- tibble(detached = sum(owners$attached == 0), attached = sum(owners$attached),
                same_rooms = exp(b[["attached"]]),
                size_only = exp(b[["factor(RMSP)6"]] - b[["factor(RMSP)8"]]),
                combined = same_rooms * size_only)
stopifnot(is.finite(ratio$combined), ratio$combined > 0)
print(ratio)
write_csv(ratio, file.path(out, "acs_price_ratio.csv"))

# Describe the sale distribution with 20 equal-weight points per market.
# Each point represents the middle percentile of its twentieth. Use a pooled sample for small counties.
homes <- map_dfr(paste0("sales", 2021:2025, ".csv"), local_data) |>
  sales_data() |>
  filter(new, usable, type == "B", region != "Chicago") |>
  mutate(county = if_else(county == "Cook", "Suburban Cook", county))
pooled <- filter(homes, !county %in% c("Suburban Cook","DuPage","Kane","Will","Lake","Kendall","McHenry"))
prices <- bind_rows(homes, mutate(pooled, county = "Pooled")) |>
  summarise(filings = n(), values = list(quantile(value, (1:20 - 0.5)/20, names = FALSE)),
            .by = county) |>
  filter(filings >= 20) |>
  unnest_longer(values, values_to = "price", indices_to = "point") |>
  arrange(county, point)
write_csv(prices, file.path(out, "home_price_points.csv"))

# One common physical screen outside Chicago, independent of the price test.
lots <- read_csv("data/cache/il_collar/sites.csv", col_select = c(LANDUSE, sqft),
                 show_col_types = FALSE) |> filter(!is.na(LANDUSE))
compact <- median(lots$sqft[between(lots$sqft, 800, 3000)])
fit <- tibble(size = 2:6, mapped = nrow(lots), compact_sqft = compact,
              fit_share = map_dbl(size, ~mean(lots$sqft >= .x * compact)))
write_csv(fit, file.path(out, "lot_fit.csv"))
