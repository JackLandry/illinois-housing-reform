# 04_uncovered_rates.R -- alternative rates for the 72 counties with no county coefficient (research only).
# Run after 01_calibrate.R:  Rscript prototypes/fees_il/elasticity_geography/04_uncovered_rates.R
# Writes output/uncovered_rates.csv (county, regression/bound rates) and output/uncovered_regression.csv (fit diagnostics).
# Three alternatives to the frozen Other Illinois rate (2.39), all ASSUMED/ESTIMATED sensitivities:
#   cook_collar : the Cook / collar value (about 1) -- a low bound
#   pooled      : authorization-weighted mean of the calibrated non-extreme Other Illinois counties
#   predicted   : log(county rate) regressed on county Census characteristics, shrunk toward the pooled rate
suppressPackageStartupMessages(library(tidyverse))
out <- "prototypes/fees_il/elasticity_geography/output"
counties <- read_csv(file.path(out, "county_elasticities.csv"), col_types = cols(county = "c"), show_col_types = FALSE)
a <- yaml::read_yaml("prototypes/fees_il/assumptions.yml")

# County characteristics: aggregated from the 2020-tract cost-gap file, which covers every Illinois county.
tr <- read_csv("prototypes/cost_gap_il/output/il_tract_cost_gap.csv", show_col_types = FALSE,
               col_types = cols(county = "c", .default = col_guess()))
chars <- tr |> summarise(
  hu = sum(hu_2026, na.rm = TRUE),
  log_hu = log(sum(hu_2026, na.rm = TRUE)),
  growth = weighted.mean(hu_growth_2020_26, hu_2026, na.rm = TRUE),
  built2010 = weighted.mean(share_built_2010plus, hu_acs, na.rm = TRUE),
  sf = sum(sf_detached, na.rm = TRUE) / sum(hu_acs, na.rm = TRUE),
  log_value = log(weighted.mean(median_value_acs, hu_acs, na.rm = TRUE)),
  value_cost = weighted.mean(R, hu_acs, na.rm = TRUE), .by = county)

other_cal <- counties |> filter(valid, area == "Other", !extreme)
pooled <- weighted.mean(other_cal$rate_linear, other_cal$authorized)
cook_collar <- unlist(a$census_permits$linear[c("Cook", "Collar")])
cat("Pooled non-extreme Other Illinois county rate:", round(pooled, 3), " Cook/collar:", round(cook_collar, 3), "\n")

# Regression on the calibrated non-extreme counties (extreme ones are suspected small-sample artefacts), outcome log(rate).
train <- counties |> filter(valid, !extreme) |> select(county, rate_linear) |> inner_join(chars, by = "county")
candidates <- list(none = log(rate_linear) ~ 1, growth = log(rate_linear) ~ growth, value = log(rate_linear) ~ log_value,
                   built = log(rate_linear) ~ built2010, size = log(rate_linear) ~ log_hu, sf = log(rate_linear) ~ sf,
                   value_cost = log(rate_linear) ~ value_cost, growth_value = log(rate_linear) ~ growth + log_value)
loo <- function(f) {
  err <- map_dbl(seq_len(nrow(train)), \(i) {
    m <- lm(f, train[-i, ]); log(train$rate_linear[i]) - predict(m, train[i, ])
  })
  tibble(rmse = sqrt(mean(err^2)))
}
fits <- imap(candidates, \(f, nm) mutate(loo(f), model = nm, r2 = if (nm == "none") 0 else summary(lm(f, train))$r.squared)) |>
  list_rbind() |> mutate(skill = 1 - rmse^2 / rmse[model == "none"]^2) |> arrange(rmse)
write_csv(fits, file.path(out, "uncovered_regression.csv"))
print(fits)

# Use the best leave-one-out model only if it beats the intercept-only model; otherwise the prediction is the pooled mean.
best <- fits$model[1]; skill <- fits$skill[fits$model == best]
cat("Best leave-one-out model:", best, "skill vs intercept-only:", round(skill, 3), "\n")
raw <- if (best == "none") rep(pooled, nrow(chars)) else exp(predict(lm(candidates[[best]], train), chars))
# Shrink toward the pooled rate by the leave-one-out skill (0 skill -> pooled rate; 1 -> regression), and keep within the observed range.
weight <- pmax(skill, 0)
shrunk <- exp(weight * log(raw) + (1 - weight) * log(pooled))
rng <- range(train$rate_linear)
predicted <- pmin(pmax(shrunk, rng[1]), rng[2])

res <- chars |> select(county) |> mutate(
  cook_collar = unname(mean(cook_collar)), pooled = pooled, predicted = predicted, regression_raw = raw) |>
  filter(!county %in% counties$county[counties$valid])
write_csv(res, file.path(out, "uncovered_rates.csv"))
cat("Uncovered counties:", nrow(res), " predicted range:", round(range(res$predicted), 2), "\n")
