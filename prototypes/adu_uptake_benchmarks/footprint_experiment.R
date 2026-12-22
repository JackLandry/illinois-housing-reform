# Run from the repository root. See README for the input preparation commands.
suppressPackageStartupMessages(library(data.table))
source("prototypes/adu_uptake_benchmarks/benchmark_helpers.R")

cache <- "data/cache/adu_benchmarks"
features_dir <- file.path(cache, "footprint_features")
panels <- readRDS(file.path(cache, "validation.rds"))
donors <- c("Raleigh", "Durham", "Portland", "Minneapolis")
cities <- c(donors, "Bend", "Chicago")
tracts_file <- file.path(cache, "footprint_tracts.txt")

if ("--prepare" %in% commandArgs(trailingOnly = TRUE)) {
  ids <- sort(unique(unlist(lapply(panels[cities], function(x) x$tract))))
  stopifnot(all(grepl("^[0-9]{11}$", ids)))
  writeLines(ids, tracts_file)
  cat("Wrote", length(ids), "benchmark tract IDs to", tracts_file, "\n")
  quit(save = "no")
}

files <- list.files(features_dir, pattern = "^[0-9]{5}\\.csv$", full.names = TRUE)
if (!length(files)) stop("No footprint features found; follow the README preparation steps.")
required_counties <- unique(substr(unlist(lapply(panels[cities], function(x) x$tract)), 1, 5))
missing_counties <- setdiff(required_counties, sub("\\.csv$", "", basename(files)))
if (length(missing_counties)) stop("Missing benchmark county features: ", paste(missing_counties, collapse = ", "))
features <- rbindlist(lapply(files, fread, colClasses = c(tract = "character")))
if (anyDuplicated(features$tract)) stop("Duplicate tract IDs in footprint files")
features[, `:=`(log_lot = log(fp_lot_med), open_share = fp_share_open300)]

panel <- rbindlist(lapply(cities, function(city_name) {
  x <- copy(panels[[city_name]])[year %in% 2022:2025]
  if (city_name == "Chicago") x[, adu_sf := observed]
  x[, city := city_name]
  x
}), fill = TRUE)
required <- c(vars, "log_lot", "open_share")
panel <- merge(panel, features[, .(tract, fp_n_house, log_lot, open_share)],
               by = "tract", all.x = TRUE, sort = FALSE)
panel[, usable := !is.na(fp_n_house) & fp_n_house >= 20 &
        complete.cases(.SD) & is.finite(log_lot) & is.finite(open_share), .SDcols = required]
specs <- list(ACS = vars, `ACS + lot` = c(vars, "log_lot"),
              `ACS + lot + open` = c(vars, "log_lot", "open_share"))

predict_fold <- function(train, test, predictors) {
  form <- reformulate(c("factor(year)", predictors, "offset(log(sf_homes_elig))"), "adu_sf")
  fit <- glm(form, data = train, family = poisson())
  if (!fit$converged || any(!is.finite(coef(fit)))) stop("Footprint model did not converge")
  target <- copy(test)
  for (v in predictors) {
    bounds <- quantile(train[[v]], c(.01, .99), names = FALSE)
    set(target, j = v, value = pmin(bounds[2], pmax(bounds[1], target[[v]])))
  }
  pred <- as.numeric(predict(fit, newdata = target, type = "response"))
  if (any(!is.finite(pred) | pred <= 0)) stop("Invalid prediction")
  pred
}

compare_window <- function(end_year) {
  window_donors <- c(donors, if (end_year == 2024) "Bend")
  window_cities <- c(window_donors, "Chicago")
  p <- panel[year %in% 2022:end_year & city %in% window_cities]
  coverage <- p[, .(tracts = uniqueN(tract), included_tracts = uniqueN(tract[usable]),
                    homes = sum(sf_homes_elig), included_homes = sum(sf_homes_elig[usable]),
                    permits = sum(adu_sf), included_permits = sum(adu_sf[usable])), by = city]
  d <- p[usable == TRUE]
  if (any(!window_cities %in% d$city)) stop("At least one city has no usable footprint data")
  if (any(!is.finite(d$sf_homes_elig) | d$sf_homes_elig <= 0)) stop("Invalid exposure")
  predictions <- rbindlist(lapply(window_cities, function(city_name) {
    train <- d[city %in% setdiff(window_donors, city_name)]
    test <- d[city == city_name]
    rbindlist(lapply(names(specs), function(spec) {
      yhat <- predict_fold(train, test, specs[[spec]])
      data.table(city = city_name, specification = spec, observed = sum(test$adu_sf),
                 predicted = sum(yhat), exposure = sum(test$sf_homes_elig),
                 deviance = 2 * sum(ifelse(test$adu_sf > 0,
                   test$adu_sf * log(test$adu_sf / yhat), 0) - test$adu_sf + yhat))
    }))
  }))
  if (any(predictions$observed <= 0)) stop("City score requires positive observed permits")
  predictions[, ratio := predicted / observed]
  scores <- predictions[city %in% window_donors, .(
    factor_error = exp(mean(abs(log(ratio)))),
    rate_mae = mean(abs(predicted - observed) / exposure * 10000),
    deviance = sum(deviance)), by = specification]
  list(coverage = coverage, predictions = predictions, scores = scores)
}

primary <- compare_window(2025)
alternate <- compare_window(2024)

md_table <- function(x) {
  cells <- lapply(x, function(v) {
    if (is.numeric(v)) format(round(v, 2), trim = TRUE, scientific = FALSE) else as.character(v)
  })
  lines <- apply(as.data.frame(cells), 1, function(r) paste0("| ", paste(r, collapse = " | "), " |"))
  c(paste0("| ", paste(names(x), collapse = " | "), " |"),
    paste0("| ", paste(rep("---", ncol(x)), collapse = " | "), " |"), lines, "")
}

report <- c(
  "# Exploratory building-footprint predictors for ADU uptake", "",
  "This is a research comparison, not a production forecast. The same available tract-years are used for each specification; permit events and eligible single-family home-years come from the existing benchmark panels. The main window is 2022–2025; a 2022–2024 sensitivity includes Bend before its two-ADU expansion. Chicago North and Northwest are held out of all training. For each other city, all of its years are held out together. Year effects and the six existing ACS predictors are fitted on the remaining cities; clipping bounds are learned from each training fold. No parcel data are used in these footprint measures.", "",
  "The Microsoft building polygons are machine-estimated from aerial imagery; the capture dates are not available per footprint. The lot proxy is a Voronoi allocation around buildings, clipped at 30 m and by approximate road right-of-way, not a measured property boundary. The open-space share is the fraction of house-sized seeds with at least 300 square metres of estimated unbuilt cell area; this is not a feasibility or legal-eligibility test. Both predictors can reflect structures built after permits in the outcome period, including ADUs. Unlike the prior California study, these city features do not exclude permitted sites; leakage can inflate apparent fit. No causal effect of lot size is estimated.", "",
  "## Matched-sample coverage", "",
  "Homes are summed as home-years. Tracts need at least 20 house-sized footprints and complete model features. The observed comparison changes if the matched sample excludes tracts.", "",
  md_table(primary$coverage),
  "## Leave-one-city-out comparison", "",
  "Factor error is the geometric mean of the larger of predicted/observed and observed/predicted, equally weighting the four donor cities; 1 is perfect. Rate MAE is the mean absolute error in annual permits per 10,000 eligible homes. Deviance is summed across held-out tract-years; lower is better. Chicago is an independent local check, not included in the four-city score.", "",
  md_table(primary$scores),
  sprintf("Relative to ACS alone, factor error changes by %+.1f%% with lot size and %+.1f%% with lot size and open space. These are predictive comparisons, not changes in Illinois ADU production.",
          100 * (primary$scores[specification == "ACS + lot", factor_error] / primary$scores[specification == "ACS", factor_error] - 1),
          100 * (primary$scores[specification == "ACS + lot + open", factor_error] / primary$scores[specification == "ACS", factor_error] - 1)), "",
  "### City details", "",
  md_table(primary$predictions),
  "## Sensitivity: 2022–2024, including Bend", "",
  "The five donor cities each get equal weight. This overlapping window is a sensitivity, not an independent replication.", "",
  md_table(alternate$coverage), md_table(alternate$scores), md_table(alternate$predictions),
  "## Interpretation", "",
  "These comparisons are exploratory, use only four donor markets and reuse the model-selection cities. Differences may reflect market rules, permit definitions, imagery coverage, host-building classification and post-permit imagery, not the physical effect of lot size. This tests footprint predictors in the pooled benchmark regression, not the California allocation model or the separate challenge multilevel experiment. The cached benchmark panel may be newer than the saved market-validation report; compare the specifications here on their matched sample rather than comparing absolute scores across reports. The current model and app are unchanged. Statewide use would require Illinois-wide features, coverage checks, a consistent legal-place adjustment, and validation independent of these selection folds.", "",
  "Source coverage: the existing cached benchmark panels and Microsoft footprint files were analyzed; the Microsoft dataset README was read (description, imagery dates, format and license). The permit source documents were not re-read for this experiment; see the benchmark README for their coverage and prior reading notes.", ""
)
writeLines(report, "prototypes/adu_uptake_benchmarks/output/footprint_experiment.md")
cat(paste(report, collapse = "\n"))
