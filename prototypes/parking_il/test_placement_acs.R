# STATUS: EXPLORATORY. Not run by scripts/rebuild.sh and nothing in the central model reads its outputs.
# Supports docs/parking_model_explained.md (placement step; a rejected refinement). Inputs: ACS 2020-2024 tract tables (O) plus the placement inputs above. SEEDS = 1:20 are the random hold-out splits.
# Inputs are labelled O = observed, E = estimated by an earlier script, A = assumed.
# Can ACS characteristics place new homes inside a town better than the address counts the parking model uses?
# The idea tested: in lower-income areas, address growth may be vacant homes returning to the list; in higher-income areas, new units.
# Nothing here feeds the model. Four outputs:
#   placement_acs_income.csv     permits per added address, by income fifth (Chicago tracts; other municipalities)
#   placement_acs_chicago.csv    Chicago, 5-year permits by tract, scored on areas of the city held out from fitting
#   placement_acs_transfer.csv   Chicago-fitted models used to split each other county's permits among its municipalities
#   placement_acs_suburbs.csv    corrections to the current method learned outside Chicago, scored on held-out counties
# Score = share of homes put in the right tract (or municipality). ACS 2020-2024 overlaps the permit years, so it can partly "see"
# the new buildings, which favours the ACS models. Run from the repo root, after build_new_homes.R and test_placement.R's inputs:
#   Rscript prototypes/parking_il/test_placement_acs.R
suppressPackageStartupMessages({library(tidyverse); library(sf)})
source("prototypes/parking_il/parking_lib.R")
OUT <- "prototypes/parking_il/output"; SEEDS <- 1:20; TYPES <- c("large", "small", "one")

# ---- ACS predictors, tract and block group ----
acs_table <- \(t) read_delim(pipe(sprintf("unzip -p data/raw/acs/acs5_2024_table_based/5YRData.zip data/prt01/prod/sumfile_new/output/2024/5YRData/acsdt5y2024-%s.dat | LC_ALL=C grep -E '^(GEO_ID|1[45]00000US17)'", t)),
    delim = "|", col_types = cols(GEO_ID = "c", .default = "d"), progress = FALSE) |>
  mutate(level = if_else(str_starts(GEO_ID, "15"), "bg", "tract"), id = str_remove(GEO_ID, "^1[45]00000US")) |> select(-GEO_ID)
known <- \(x) if_else(x < 0, NA_real_, x)   # negative codes mean suppressed
acs <- list(acs_table("b19013") |> transmute(level, id, income = known(B19013_E001)),
  acs_table("b25077") |> transmute(level, id, value = known(B25077_E001)),
  acs_table("b25064") |> transmute(level, id, rent = known(B25064_E001)),
  acs_table("b25002") |> transmute(level, id, units = B25002_E001, vacant = B25002_E003),
  acs_table("b25003") |> transmute(level, id, occ = B25003_E001, renter = B25003_E003),
  acs_table("b25034") |> transmute(level, id, y_tot = B25034_E001, recent = B25034_E002 + B25034_E003, pre40 = B25034_E011),
  acs_table("b25024") |> transmute(level, id, s_one = B25024_E002 + B25024_E003, s_small = B25024_E004 + B25024_E005,
                                   s_large = B25024_E006 + B25024_E007 + B25024_E008 + B25024_E009),
  acs_table("b15003") |> transmute(level, id, ba = (B15003_E022 + B15003_E023 + B15003_E024 + B15003_E025) / pmax(B15003_E001, 1))) |>
  reduce(full_join, by = c("level", "id")) |>
  mutate(vac_rate = vacant / pmax(units, 1), rent_sh = renter / pmax(occ, 1), new_sh = recent / pmax(y_tot, 1), old_sh = pre40 / pmax(y_tot, 1))
med <- \(x) coalesce(x, median(x, na.rm = TRUE))
tracts <- acs |> filter(level == "tract") |> select(-level) |> rename(geoid = id) |> mutate(across(c(income, value, rent), med))
# A block group without an income, value or rent takes its tract's.
bgs_acs <- acs |> filter(level == "bg") |> select(-level) |> rename(bg = id) |> mutate(geoid = str_sub(bg, 1, 11)) |>
  left_join(select(tracts, geoid, ti = income, tv = value, tr = rent), by = "geoid") |>
  mutate(income = coalesce(income, ti), value = coalesce(value, tv), rent = coalesce(rent, tr)) |> select(-geoid, -ti, -tv, -tr)

# ---- one row per block group x municipality x building size ----
g <- read_csv(file.path(OUT, "block_group_place_homes.csv"), col_types = cols(bg = "c", geoid = "c", county = "c", place_key = "c"))
evidence <- placement_evidence(g, read_csv(file.path(OUT, "tract_homes_by_size.csv"), col_types = cols(geoid = "c")), "county") |>
  filter(method %in% c("addresses_sized", "built_2000")) |> select(bg, place_key, type, method, weight) |> pivot_wider(names_from = method, values_from = weight)
d <- g |> crossing(type = TYPES) |> left_join(evidence, by = c("bg", "place_key", "type")) |> left_join(bgs_acs, by = "bg") |>
  mutate(share = homes / pmax(sum(homes), 1), .by = c(bg, type)) |>
  mutate(across(c(income, value, rent, vac_rate, rent_sh, new_sh, old_sh, ba), med), current = coalesce(addresses_sized, 0),
         built_2000 = coalesce(built_2000, 0), stock = coalesce(case_when(type == "one" ~ s_one, type == "small" ~ s_small, .default = s_large), 0) * share)

# ---- Chicago truth ----
shapes <- st_read("/vsizip/data/raw/tiger/cb_2020_17_bg_500k.zip", quiet = TRUE) |> select(bg = GEOID)
actual <- read_csv("prototypes/tod_il/output/chicago_projects_2021_2025.csv", show_col_types = FALSE) |>
  st_as_sf(coords = c("longitude", "latitude"), crs = 4326) |> st_transform(st_crs(shapes)) |> st_join(shapes, join = st_nearest_feature) |> st_drop_geometry() |>
  mutate(type = case_when(units == 1 ~ "one", units < 5 ~ "small", .default = "large")) |> summarise(actual = sum(units), .by = c(bg, type))
centres <- shapes |> st_transform(26971) |> st_geometry() |> st_centroid() |> st_coordinates()
chi <- d |> filter(place_key == "14000") |> left_join(actual, by = c("bg", "type")) |>
  left_join(tibble(bg = shapes$bg, x = centres[, 1], y = centres[, 2]), by = "bg") |> mutate(actual = coalesce(actual, 0), x = med(x), y = med(y))

# ---- 1. Does address growth mean the same thing in richer and poorer places? ----
permits <- read_csv(file.path(OUT, "permits_by_place.csv"), col_types = cols(place_key = "c", county = "c")) |> filter(place_key != "14000")
by_fifth <- \(x, area) x |> mutate(income_fifth = ntile(income, 5)) |>
  summarise(areas = n(), median_income = median(income), permits = sum(permitted), addresses_added = sum(added), permits_per_added = sum(permitted) / sum(added),
            correlation = cor(added, permitted), rank_correlation = cor(added, permitted, method = "spearman"), .by = income_fifth) |>
  mutate(areas_are = area) |> arrange(income_fifth)
growth <- g |> left_join(select(tracts, geoid, income), by = "geoid")
income_check <- bind_rows(
  growth |> filter(place_key == "14000") |> summarise(added = sum(added), income = first(income), .by = geoid) |>
    left_join(chi |> summarise(permitted = sum(actual), .by = geoid), by = "geoid") |> by_fifth("Chicago tracts"),
  growth |> filter(place_key != "14000") |> summarise(income = weighted.mean(income, homes + added), added = sum(added), .by = place_key) |>
    inner_join(transmute(permits, place_key, permitted = one + small + large), by = "place_key") |> by_fifth("other municipalities"))
write_csv(income_check, file.path(OUT, "placement_acs_income.csv"))

# ---- models: Poisson regressions of homes permitted in a block group ----
acs_terms <- "log(income) + log(value) + log(rent) + vac_rate + rent_sh + old_sh + ba"
models <- list(
  "addresses, income and vacancy" = actual ~ log1p(current) * log(income) + log1p(current) * vac_rate + log1p(homes),
  "ACS only" = reformulate(c("log1p(built_2000)", "log1p(stock)", "log1p(homes)", "new_sh", acs_terms), "actual"),
  "addresses and ACS" = reformulate(c("log1p(current)", "log1p(built_2000)", "log1p(stock)", "log1p(homes)", "new_sh", acs_terms), "actual"))
fit <- \(f, train) suppressWarnings(glm(f, quasipoisson(), train, control = list(maxit = 100)))
guess <- \(m, new, train) pmin(predict(m, new, type = "response"), max(train$actual))
right_tract <- \(p, z) { t <- z |> mutate(p = p) |> summarise(p = sum(p), q = sum(actual), .by = geoid); sum(pmin(t$p / sum(t$p), t$q / sum(t$q))) }

# ---- 2. Chicago, holding out whole areas of the city ----
chicago_test <- map(TYPES, \(tp) { z <- filter(chi, type == tp); current <- z$current / sum(z$current); fifth <- ntile(z$income, 5)
  map(SEEDS, \(s) { set.seed(s)
    area <- kmeans(z[, c("x", "y")], 40, nstart = 3)$cluster; fold <- sample(rep(1:8, length.out = 40))[area]
    held_out <- imap(models, \(f, nm) { p <- numeric(nrow(z)); for (k in 1:8) p[fold == k] <- guess(fit(f, z[fold != k, ]), z[fold == k, ], z[fold != k, ]); p })
    corrected <- current
    for (k in 1:8) { train <- fold != k; ratio <- tapply(z$actual[train], fifth[train], sum) / tapply(current[train], fifth[train], sum)
      corrected[!train] <- current[!train] * ratio[as.character(fifth[!train])] }
    both <- held_out[["addresses and ACS"]]
    c(list("current method" = current, "current x income-fifth factor" = corrected, "half current, half addresses and ACS" = (current + both / sum(both)) / 2), held_out) |>
      imap(\(p, nm) tibble(type = tp, seed = s, model = nm, right = right_tract(p, z))) |> list_rbind() }) |> list_rbind() }) |> list_rbind() |>
  summarise(right_tract = mean(right), lowest = min(right), highest = max(right), .by = c(type, model)) |> arrange(type, desc(right_tract))
write_csv(chicago_test, file.path(OUT, "placement_acs_chicago.csv"))

# ---- 3 and 4. Outside Chicago: split each county's permits among its municipalities ----
home <- permits |> summarise(county = first(county), .by = place_key)
by_place <- permits |> pivot_longer(all_of(TYPES), names_to = "type", values_to = "actual") |> summarise(actual = sum(actual), .by = c(place_key, type))
rest <- filter(d, place_key != "14000")
right_place <- \(x, col) x |> mutate(g = if (sum(.data[[col]]) > 0) sum(actual) * .data[[col]] / sum(.data[[col]]) else 0, .by = c(type, county)) |>
  summarise(right = sum(pmin(g, actual)) / sum(actual), .by = type)
totals <- \(x) x |> summarise(w = sum(w), .by = c(type, place_key)) |> inner_join(home, by = "place_key") |>
  left_join(by_place, by = c("place_key", "type")) |> mutate(actual = coalesce(actual, 0))
transfer <- c(list("current method" = rest |> mutate(w = current)), map(models, \(f) map(TYPES, \(tp) {
    train <- filter(chi, type == tp); new <- filter(rest, type == tp); new |> mutate(w = guess(fit(f, train), new, train)) }) |> list_rbind())) |>
  imap(\(x, nm) right_place(totals(x), "w") |> mutate(model = nm)) |> list_rbind() |> rename(right_place = right) |> arrange(type, desc(right_place))
write_csv(transfer, file.path(OUT, "placement_acs_transfer.csv"))

places <- rest |> summarise(w = sum(current), income = weighted.mean(income, homes + 1), vac = weighted.mean(vac_rate, homes + 1), .by = c(type, place_key)) |>
  inner_join(home, by = "place_key") |> left_join(by_place, by = c("place_key", "type")) |> mutate(actual = coalesce(actual, 0))
suburbs <- map(SEEDS, \(s) { set.seed(s)
  counties <- unique(places$county); folds <- setNames(sample(rep(1:8, length.out = length(counties))), counties)
  x <- places |> mutate(fold = folds[county], fifth = ntile(income, 5), .by = type) |> mutate(factor = 0, regression = 0)
  for (tp in TYPES) for (k in 1:8) {
    train <- x$type == tp & x$fold != k; test <- x$type == tp & x$fold == k; used <- train & x$w > 0
    ratio <- tapply(x$actual[used], x$fifth[used], sum) / tapply(x$w[used], x$fifth[used], sum)
    x$factor[test] <- x$w[test] * ratio[as.character(x$fifth[test])]
    m <- fit(actual ~ offset(log(w + 0.5)) + log(income) + vac, x[train, ])
    x$regression[test] <- if_else(x$w[test] > 0, predict(m, x[test, ], type = "response"), 0) }
  c("current method" = "w", "current x income-fifth factor" = "factor", "current adjusted by income and vacancy" = "regression") |>
    imap(\(col, nm) right_place(x, col) |> mutate(model = nm, seed = s)) |> list_rbind() }) |> list_rbind() |>
  summarise(right_place = mean(right), lowest = min(right), highest = max(right), .by = c(type, model)) |> arrange(type, desc(right_place))
write_csv(suburbs, file.path(OUT, "placement_acs_suburbs.csv"))
walk(list(income_check, chicago_test, transfer, suburbs), \(x) print(as.data.frame(x), digits = 3))
