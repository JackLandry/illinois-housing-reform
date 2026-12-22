# =====================================================================================================================
# validate_oregon_hb2001.R  --  did Oregon cities build more homes after HB 2001, or mainly swap houses for duplexes?
# =====================================================================================================================
# PURPOSE (plain English)
#   Oregon's HB 2001 (2019) required duplexes on every lot zoned for single-family homes in 20 "medium" cities (10,000-25,000
#   people; deadline 30 June 2021) and broader middle housing in larger cities and the Portland metro (deadline 30 June 2022).
#   If a reform only changes WHICH building a builder chooses on a site, one-unit permits fall about as much as duplex permits rise and
#   total homes barely move. If it also brings new sites into use, one-unit permits hold up and total homes rise.
#   For each group of cities this script measures the change in annual permitted buildings, per 100 pre-reform one-unit buildings,
#   relative to similar Oregon places not covered by the mandates (difference-in-differences).
#   Worked example: a city averaged 50 one-unit buildings a year before and 40 after, and 0 duplexes before and 5 after (10 homes).
#   Per 100 pre-reform one-unit buildings: one-unit -20, duplex +10, homes in 1-4 unit buildings (-20 + 20) = 0. That is a swap, not a gain.
#   The control change is then subtracted, so a statewide slump or boom does not pass for a reform effect.
#
# STATUS  Validation (docs/reform_validation_plan.md, check 1). Does not change any central estimate.
# INPUTS
#   data/cache/bps_or/oregon_all.csv  Oregon rows of the Census Building Permits Survey compiled file
#       (data/raw/bps/master_data_set/BPS_Compiled_File_202608.zip), annual place records. OBSERVED, but includes Census
#       IMPUTED counts for non-reporting places; the *_REP columns hold what places actually reported. Regenerate with:
#       unzip -p data/raw/bps/master_data_set/BPS_Compiled_File_202608.zip | awk 'NR==1||/,Oregon,/' > data/cache/bps_or/oregon_all.csv
#   City lists: Oregon DLCD "Cities Required to Expand Housing Choices by HB 2001" (2019-11-20), typed in below.
# ASSUMED (not verified city by city)
#   * Reform dates are the statutory deadlines (medium 2021-06-30, large and metro 2022-06-30). Cities that adopted earlier or
#     later are misclassified for those years; Portland (adopted Aug 2021) is reported on its own.
#   * Pre period 2016-2019. Post period: medium cities 2022-2025; large and metro cities 2023-2025 (full years after the deadline).
#     2020-21 are dropped as pandemic and transition years.
#   * Controls: Oregon incorporated places not on any HB 2001 list whose pre-period one-unit average is 10-200 buildings a year.
#     Some may have chosen to allow duplexes anyway, which would bias the comparison toward zero.
#   * Permit counts are buildings; homes = buildings x units per building (2, and 3-4 counted at the reported unit totals).
# OUTPUTS (prototypes/missing_middle/output/)   oregon_hb2001_did.csv, oregon_hb2001_annual.csv, oregon_hb2001_cities.csv
# HOW TO RUN  Rscript prototypes/missing_middle/validate_oregon_hb2001.R   (repo root)
# CAVEATS  City totals cannot identify individual site switches. Permits are not completions. Demolitions are not netted out, so
#   these are gross permits. The 5+ category mixes small and large projects. Few cities (20 medium) means wide intervals.
# =====================================================================================================================
suppressPackageStartupMessages(library(tidyverse))
OUT <- "prototypes/missing_middle/output"; dir.create(OUT, showWarnings = FALSE, recursive = TRUE)
PRE <- 2016:2019; POST_MEDIUM <- 2022:2025; POST_LARGE <- 2023:2025; PLOT_YEARS <- 2012:2025
CONTROL_PRE1_RANGE <- c(10, 200); BOOT_N <- 2000
set.seed(20261221)

medium <- c("Ashland", "Canby", "Central Point", "Coos Bay", "Cottage Grove", "Dallas", "Hermiston", "Klamath Falls", "La Grande", "Lebanon",
            "Newberg", "Newport", "Ontario", "Pendleton", "Prineville", "Roseburg", "Sandy", "Silverton", "St. Helens", "The Dalles")
large <- c("Albany", "Beaverton", "Bend", "Cornelius", "Corvallis", "Durham", "Eugene", "Fairview", "Forest Grove", "Gladstone", "Grants Pass",
           "Gresham", "Happy Valley", "Hillsboro", "Keizer", "King City", "Lake Oswego", "McMinnville", "Medford", "Milwaukie", "Oregon City",
           "Redmond", "Salem", "Sherwood", "Springfield", "Tigard", "Troutdale", "Tualatin", "West Linn", "Wilsonville", "Wood Village", "Woodburn")
portland <- "Portland"

num <- \(x) suppressWarnings(as.numeric(x))
raw <- read_csv("data/cache/bps_or/oregon_all.csv", col_types = cols(.default = "c")) |>
  filter(STATE_NAME == "Oregon", LOCATION_TYPE == "Place", PERIOD == "Annual") |>
  mutate(year = num(YEAR), city = str_squish(PLACE_NAME) |> str_remove("\\s+(city|City)$"), across(matches("^(BLDGS|UNITS)_"), num))
# Annual records can be duplicated across files; keep one per place-year.
d <- raw |> distinct(city, FIPS_PLACE_CODE, year, .keep_all = TRUE) |>
  transmute(city, place = FIPS_PLACE_CODE, year,
            b1 = BLDGS_1_UNIT, b2 = BLDGS_2_UNITS, b34 = BLDGS_3_4_UNITS, b5 = BLDGS_5_UNITS,
            u2 = UNITS_2_UNITS, u34 = UNITS_3_4_UNITS, u5 = UNITS_5_UNITS, u1 = UNITS_1_UNIT,
            fully_reported = BLDGS_1_UNIT == BLDGS_1_UNIT_REP & BLDGS_2_UNITS == BLDGS_2_UNITS_REP & BLDGS_3_4_UNITS == BLDGS_3_4_UNITS_REP & BLDGS_5_UNITS == BLDGS_5_UNITS_REP) |>
  mutate(homes_1_4 = u1 + u2 + u34)
missing_names <- setdiff(c(medium, large, portland), d$city)
if (length(missing_names)) cat("Not found in BPS place records:", paste(missing_names, collapse = ", "), "\n")

group_of <- \(city) case_when(city %in% medium ~ "Medium (duplex mandate)", city %in% large ~ "Large and metro", city == portland ~ "Portland", .default = "Not covered")
d <- mutate(d, group = group_of(city))

# One row per city: average annual counts in the pre and post windows (post window depends on group).
measures <- c("b1", "b2", "b34", "homes_1_4", "b5", "u5")
city_avg <- function(d, post_medium = POST_MEDIUM, post_large = POST_LARGE) {
  d |> mutate(post_years = list(if_else(group == "Medium (duplex mandate)", list(post_medium), list(post_large)))) |> {\(x) x}() |>
    mutate(period = case_when(year %in% PRE ~ "pre", group == "Medium (duplex mandate)" & year %in% post_medium ~ "post",
                              group != "Medium (duplex mandate)" & year %in% post_large ~ "post")) |>
    filter(!is.na(period)) |>
    summarise(n_years = n(), all_reported = all(fully_reported), across(all_of(measures), \(x) mean(x, na.rm = TRUE)), .by = c(city, place, group, period)) |>
    pivot_wider(names_from = period, values_from = c(n_years, all_reported, all_of(measures))) |>
    filter(n_years_pre == length(PRE), !is.na(n_years_post)) |>
    mutate(all_reported = all_reported_pre & all_reported_post)
}
cities <- city_avg(d)
cities <- cities |> filter(group != "Not covered" | between(b1_pre, CONTROL_PRE1_RANGE[1], CONTROL_PRE1_RANGE[2]))
write_csv(cities, file.path(OUT, "oregon_hb2001_cities.csv"))

# Change per 100 pre-reform one-unit buildings, pooled over the cities in a group (so large cities weigh more) and for the median city.
pooled <- \(x) tibble(measure = measures,
  pooled = map_dbl(measures, \(m) 100 * sum(x[[paste0(m, "_post")]] - x[[paste0(m, "_pre")]]) / sum(x$b1_pre)),
  median_city = map_dbl(measures, \(m) median(100 * (x[[paste0(m, "_post")]] - x[[paste0(m, "_pre")]]) / x$b1_pre)))
did_one <- \(treated, control) left_join(pooled(treated), pooled(control), by = "measure", suffix = c("", "_control")) |>
  mutate(did_pooled = pooled - pooled_control, did_median = median_city - median_city_control)
boot <- \(treated, control) {
  reps <- map(seq_len(BOOT_N), \(i) did_one(treated[sample(nrow(treated), replace = TRUE), ], control[sample(nrow(control), replace = TRUE), ]) |> select(measure, did_pooled))
  bind_rows(reps) |> summarise(lo = quantile(did_pooled, .025), hi = quantile(did_pooled, .975), .by = measure)
}
run <- \(cities, label) {
  control <- filter(cities, group == "Not covered")
  map_dfr(c("Medium (duplex mandate)", "Large and metro", "Portland"), \(g) {
    treated <- filter(cities, group == g)
    if (nrow(treated) == 0 || nrow(control) < 3) return(tibble())
    res <- did_one(treated, control)
    ci <- if (nrow(treated) >= 5) boot(treated, control) else tibble(measure = measures, lo = NA_real_, hi = NA_real_)
    res |> left_join(ci, by = "measure") |> mutate(sample = label, group = g, n_treated = nrow(treated), n_control = nrow(control), pre_one_unit_per_year = sum(treated$b1_pre), .before = 1)
  })
}
res <- bind_rows(run(cities, "All cities (imputed counts included)"),
                 run(filter(cities, all_reported | group == "Not covered" & all_reported), "Fully reported cities only"))
labels <- c(b1 = "One-unit buildings", b2 = "Two-unit buildings", b34 = "Three-to-four-unit buildings", homes_1_4 = "Homes in 1-4 unit buildings", b5 = "Five-plus buildings", u5 = "Five-plus homes")
res <- res |> mutate(measure_label = labels[measure], .after = measure)
write_csv(res, file.path(OUT, "oregon_hb2001_did.csv"))

# Annual path per 100 pre-reform one-unit buildings, treated groups against controls, for judging pre-trends.
annual <- cities |> select(city, place, group, base1 = b1_pre) |> inner_join(d, by = c("city", "place", "group")) |> filter(year %in% PLOT_YEARS) |>
  summarise(across(c(b1, b2, b34, homes_1_4), \(x) 100 * sum(x) / sum(base1)), cities = n_distinct(city), .by = c(group, year)) |> arrange(group, year)
write_csv(annual, file.path(OUT, "oregon_hb2001_annual.csv"))

options(width = 170)
print(as.data.frame(mutate(res |> filter(sample == "All cities (imputed counts included)", measure != "u5"), across(where(is.numeric), \(x) round(x, 1)))))
cat("\nFully reported sample sizes:\n"); print(res |> filter(sample != "All cities (imputed counts included)", measure == "b1") |> select(group, n_treated, n_control))
print(as.data.frame(annual |> filter(group %in% c("Medium (duplex mandate)", "Not covered")) |> mutate(across(where(is.numeric), \(x) round(x, 1))) |> select(-cities) |> pivot_wider(names_from = group, values_from = c(b1, b2, homes_1_4))), digits = 3)
