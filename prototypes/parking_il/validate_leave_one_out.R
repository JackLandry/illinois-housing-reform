# =====================================================================================================================
# validate_leave_one_out.R  --  does the parking-cut curve predict a city it has not seen?
# =====================================================================================================================
# PURPOSE (plain English)
#   calibrate_curve.R fits the S-curve  cut = max_cut * plogis(steepness * (noncar_pct - midpoint))  to the seven reform
#   cities. Seven points and two fitted numbers can fit well by chance. This script refits the curve seven times, each time
#   leaving one city out, and predicts the omitted city. The comparison is a naive predictor: the average cut of the six
#   training cities, ignoring commuting. If the curve does not beat the average, commuting patterns add little in this sample.
#   Worked example (illustrative arithmetic only): if Champaign's observed cut is 48.5% and the six-city average is 21.5%, the
#   average's error is 27.0 points; the curve helps only if its own absolute error is smaller than that.
#
# STATUS  Validation of an existing assumption (docs/reform_validation_plan.md, check 2). It does not change the central model.
#
# INPUTS  output/reform_cities_commuters.csv (calibrate_curve.R): observed cuts (difference-in-differences, Sohoni & Lee 2025)
#         and the remote-adjusted non-driver share (estimated from a figure read by eye). assumptions.yml: steepness (assumed).
# OUTPUTS (prototypes/parking_il/output/)
#   loo_curves.csv   one fitted curve per omitted city (read by run_parking.R for its sensitivity rows)
#   loo_errors.csv   prediction, observed cut, signed error and the naive predictor's error for each omitted city
# HOW TO RUN  Rscript prototypes/parking_il/validate_leave_one_out.R   (from the repo root, after calibrate_curve.R)
# Then re-run run_parking.R to report the Illinois effect of each leave-one-out curve (rows "Leave out <city>" in sensitivity.csv).
#
# CAVEATS  Citywide reforms (Buffalo, Hartford) have no comparison area, so their cut is a before/after change. With six
# training points the refit can move a lot; that instability is itself the finding. Cut and parking measure spaces built, not homes.
# =====================================================================================================================
suppressPackageStartupMessages(library(tidyverse))
source("prototypes/parking_il/parking_lib.R")
DIR <- "prototypes/parking_il"; OUT <- file.path(DIR, "output")
a <- yaml::read_yaml(file.path(DIR, "assumptions.yml"))
STEEPNESS <- a$curve$steepness$central
# Same optimiser settings as calibrate_curve.R (numerical, not assumptions).
OPTIM_START <- c(0, 28); OPTIM_CONTROL <- list(maxit = 20000, reltol = 1e-12)

cities <- read_csv(file.path(OUT, "reform_cities_commuters.csv"), show_col_types = FALSE) |> filter(use)
fit <- function(d) {
  o <- optim(OPTIM_START, \(p) sum((d$cut - parking_cut(d$noncar, plogis(p[1]), STEEPNESS, p[2]))^2), control = OPTIM_CONTROL)
  tibble(max_cut = plogis(o$par[1]), steepness = STEEPNESS, midpoint = o$par[2])
}
loo <- map_dfr(cities$city, \(city) {
  train <- filter(cities, city != .env$city); test <- filter(cities, city == .env$city)
  f <- fit(train)
  tibble(left_out = city, f, noncar = test$noncar, observed_cut = test$cut,
         predicted_cut = parking_cut(test$noncar, f$max_cut, f$steepness, f$midpoint),
         naive_cut = mean(train$cut), has_control_area = !is.na(test$control_before))
}) |> mutate(error = predicted_cut - observed_cut, naive_error = naive_cut - observed_cut,
             curve_beats_naive = abs(error) < abs(naive_error))
write_csv(select(loo, left_out, max_cut, steepness, midpoint), file.path(OUT, "loo_curves.csv"))
write_csv(select(loo, left_out, noncar, has_control_area, observed_cut, predicted_cut, error, naive_cut, naive_error, curve_beats_naive),
          file.path(OUT, "loo_errors.csv"))

summary <- loo |> summarise(n = n(), curve_mae = mean(abs(error)), naive_mae = mean(abs(naive_error)),
                            curve_rmse = sqrt(mean(error^2)), naive_rmse = sqrt(mean(naive_error^2)), cities_curve_wins = sum(curve_beats_naive))
print(as.data.frame(mutate(loo, across(where(is.numeric), \(x) round(x, 3)))))
print(as.data.frame(summary))
