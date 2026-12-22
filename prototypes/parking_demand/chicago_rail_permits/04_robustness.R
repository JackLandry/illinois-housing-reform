# Stress tests for the headline interaction in 03_compare.R. Run from the repo root, same way.
invisible(capture.output(source("prototypes/parking_demand/chicago_rail_permits/03_compare.R")))
show("No-change projects before Jul 2022", d |> filter(post == 0, change == 0) |> select(address, issued, units, spaces, basis, zone_2016, zone_class, ord_date, dist_miles))
gap <- \(label, x, rhs = paste("change * post +", ctl)) fit(label, x, rhs, "^change:post$") |> select(-term)

# Zoning rule variants
short <- d |> mutate(change = as.integer(in_pd | (map_change & issued - ord_date <= 365.25 * 5) | (title_change & issued - title_date <= 365.25 * 5)))
no_pd <- filter(d, !in_pd); no_dt <- filter(d, !str_detect(zone_class, "^D"), !in_pd)
upzoned <- d |> mutate(change = as.integer(zone_class != zone_2016 & (map_change | in_pd)))
loo <- map_dbl(seq_len(nrow(d)), \(i) coef(lm(as.formula(paste("ratio ~ change * post +", ctl)), d[-i, ]))[["change:post"]])
set.seed(20261214)
flip <- map_dbl(1:500, \(i) { x <- d; j <- runif(nrow(x)) < .10; x$change[j] <- 1L - x$change[j]; coef(lm(as.formula(paste("ratio ~ change * post +", ctl)), x))[["change:post"]] })
show("Interaction under alternatives", bind_rows(
  gap("Main", d), gap("5-year lookback", short), gap("Drop Planned Developments", no_pd), gap("Drop PDs and downtown", no_dt),
  gap("Change = zone differs from 2016", upzoned), gap("Units 10-60 only", filter(d, units <= 60)),
  gap("Within 1/4 mile", filter(d, dist_miles <= .25)), gap("1/4 to 1/2 mile", filter(d, dist_miles > .25)),
  gap("Issued 2019-2023 only", filter(d, !post24)),
  gap("Drop 2755 N Milwaukee (disputed zero)", filter(d, permit != "100646298")),
  gap("Three condos at one space per home", all |> mutate(ratio = if_else(is.na(ratio) & permit %in% one_each_condos, 1, ratio),
                                                         change = as.integer(zoning_change), post = as.integer(issued >= CCO)) |> filter(!is.na(ratio))),
  gap("Missing counts set to zero", all |> mutate(ratio = coalesce(ratio, 0), change = as.integer(zoning_change), post = as.integer(issued >= CCO))),
  gap("Missing counts set to 1 per unit", all |> mutate(ratio = coalesce(ratio, 1), change = as.integer(zoning_change), post = as.integer(issued >= CCO)))))
cat("\nLeave-one-out range:", round(range(loo), 3), "\n10% random zoning misclassification, middle 95%:", round(quantile(flip, c(.025, .975)), 3), "\n")
show("Gap (zoning change minus no change) within each period, with controls", bind_rows(map(levels(d$period), \(p) fit(p, filter(d, period == p), paste("change +", ctl), "^change$"))))
show("Share at or above 1 space per unit", d |> summarise(n = n(), at_least_1 = mean(ratio >= 1), .by = c(period, path)) |> arrange(period, path))
show("Missing counts by group", all |> summarise(n = n(), missing = sum(is.na(ratio)), .by = c(period, path)) |> arrange(period, path))

txt <- read_csv(file.path(DATA, "projects_2019_2023_text.csv"), col_types = cols(permit = "c", all_permits = "c")) |> select(permit, mentions_parking)
miss <- all |> left_join(txt, by = "permit") |> filter(is.na(ratio))
show("Projects still missing a count", miss |> select(address, issued, units, path, mentions_parking) |> arrange(path, issued))
# Zero is only plausible where the permit mentions no parking or garage at all.
show("Interaction, missing = 0 only where the permit mentions no parking", gap("Plausible zeros", all |> left_join(txt, by = "permit") |>
  mutate(ratio = if_else(is.na(ratio) & !mentions_parking, 0, ratio), change = as.integer(zoning_change), post = as.integer(issued >= CCO)) |> filter(!is.na(ratio))))
