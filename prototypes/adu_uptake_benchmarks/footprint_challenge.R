# Compare footprint predictors using the current five-city challenge experiment.
suppressPackageStartupMessages({library(data.table); library(mgcv)})
source("prototypes/adu_uptake_benchmarks/benchmark_helpers.R")
cache <- "data/cache/adu_benchmarks"
input <- readRDS(file.path(cache, "challenge_panel.rds"))
# This experiment compares the five non-Illinois cities and holds Chicago out.
input$train <- input$train[input$train$city != "Chicago", ]
panels <- readRDS(file.path(cache, "validation.rds"))
files <- list.files(file.path(cache, "footprint_features"), "^[0-9]{5}\\.csv$", full.names = TRUE)
if (!length(files)) stop("No footprint features; follow the benchmark README.")
fp <- rbindlist(lapply(files, fread, colClasses = c(tract = "character")))
if (anyDuplicated(fp$tract)) stop("Duplicate footprint tract IDs")
fp[, `:=`(log_lot = log(fp_lot_med), open_share = fp_share_open300)]
fp <- fp[, .(tract, fp_n_house, log_lot, open_share)]

enrich <- function(x) {
  x <- merge(as.data.table(copy(x)), fp, by = "tract", all.x = TRUE, sort = FALSE)
  x[, usable := !is.na(fp_n_house) & fp_n_house >= 20 &
      complete.cases(.SD) & is.finite(log_lot) & is.finite(open_share),
    .SDcols = c(vars, "log_lot", "open_share")]
  x
}
p <- enrich(input$train)
coverage <- p[, .(tracts = uniqueN(tract), included_tracts = uniqueN(tract[usable]),
                  home_years = sum(sf_homes_elig), included_home_years = sum(sf_homes_elig[usable]),
                  permits = sum(events), included_permits = sum(events[usable])), by = city]
d <- p[usable == TRUE]
cities <- sort(unique(input$train$city))
if (!setequal(unique(d$city), cities)) stop("Missing all footprint data for a training city")
if (any(!is.finite(d$sf_homes_elig) | d$sf_homes_elig <= 0)) stop("Invalid exposure")

chi <- enrich(copy(panels$Chicago)[year == 2022])
stock <- fread(tail(sort(Sys.glob("chicago-adus/processed_*/property_eligibility_by_stage.csv")), 1),
               select = c("site_id", "stage", "area"), colClasses = c(site_id = "character"))[stage == "Pilot"]
audit <- fread("data/cache/chicago_adu_project_audit.csv", colClasses = c(site_id = "character", tract = "character"))
events <- merge(audit[coverage == "In panel" & housing_group == "Single-family" & stage == "Pilot"],
                stock, by = c("site_id", "stage"))
events <- events[area %in% c("North", "Northwest") &
                   as.Date(issue_date) >= as.Date("2021-05-01") &
                   as.Date(issue_date) < as.Date("2025-05-01")]
if (nrow(events) != 27L) stop("Chicago anniversary events do not match the challenge model")
matched_chicago <- sum(events$tract %in% chi[usable == TRUE, tract])

specs <- list(ACS = vars, `ACS + lot` = c(vars, "log_lot"),
              `ACS + lot + open` = c(vars, "log_lot", "open_share"))

fit_model <- function(train, predictors, mixed) {
  x <- copy(train)
  x[, `:=`(market = factor(city), first = as.numeric(phase == 1),
           second = as.numeric(phase == 2))]
  terms <- c("offset(log(sf_homes_elig))", "first", "second", predictors,
             if (mixed) "s(market, bs='re')")
  form <- reformulate(terms, "events")
  model <- if (mixed) gam(form, data = x, family = poisson(), method = "REML")
           else glm(form, data = x, family = poisson())
  if (!model$converged || any(!is.finite(coef(model)))) stop("Model did not converge")
  predict_events <- function(target) {
    z <- copy(target)
    z[, `:=`(first = as.numeric(phase == 1), second = as.numeric(phase == 2),
             market = factor(levels(x$market)[1], levels = levels(x$market)))]
    for (v in predictors) {
      bounds <- quantile(x[[v]], c(.01, .99), names = FALSE)
      set(z, j = v, value = pmin(bounds[2], pmax(bounds[1], z[[v]])))
    }
    pred <- if (mixed) predict(model, z, type = "response", exclude = "s(market)")
            else predict(model, z, type = "response")
    if (any(!is.finite(pred) | pred <= 0)) stop("Invalid prediction")
    as.numeric(pred)
  }
  list(predict_events = predict_events)
}

folds <- rbindlist(lapply(cities, function(city_name) {
  train <- d[city != city_name]
  test <- d[city == city_name]
  rbindlist(lapply(names(specs), function(spec) rbindlist(lapply(c(FALSE, TRUE), function(mixed) {
    fit <- fit_model(train, specs[[spec]], mixed)
    data.table(city = city_name, model = if (mixed) "Multilevel" else "Pooled",
               specification = spec, observed = sum(test$events),
               predicted = sum(fit$predict_events(test)))
  }))))
}))
if (any(folds$observed <= 0)) stop("Held-out cities must have positive observed permits")
folds[, ratio := predicted / observed]
scores <- folds[, .(factor_error = exp(mean(abs(log(ratio))))), by = .(model, specification)]

chi <- chi[usable == TRUE]
chicago <- rbindlist(lapply(names(specs), function(spec) rbindlist(lapply(c(FALSE, TRUE), function(mixed) {
  fit <- fit_model(d, specs[[spec]], mixed)
  predicted <- sum(vapply(c(1L, 2L, 3L, 3L), function(phase_value) {
    target <- copy(chi)
    target[, phase := phase_value]
    sum(fit$predict_events(target))
  }, numeric(1)))
  data.table(model = if (mixed) "Multilevel" else "Pooled", specification = spec,
             observed = matched_chicago, predicted = predicted, ratio = predicted / matched_chicago)
}))))

md_table <- function(x) {
  cells <- lapply(x, function(v) if (is.numeric(v)) format(round(v, 2), trim = TRUE, scientific = FALSE) else as.character(v))
  row <- function(z) paste0("| ", paste(z, collapse = " | "), " |")
  c(row(names(x)), row(rep("---", ncol(x))), apply(as.data.frame(cells), 1, row), "")
}

report <- c(
  "# Footprint predictors in the current ADU challenge model", "",
  "This comparison uses the [current five-city challenge experiment](challenge_multilevel.md), not the older calendar-year benchmark. It uses the same first-ADU and existing-home screens, adoption-phase indicators, six ACS predictors, exposure offset, and city-specific periods, including Durham's first period beginning in October 2019. A Gaussian city intercept is omitted when predicting a held-out city, as in the challenge model. The pooled alternative has no city intercept. Every specification is refitted with the same eligible tract-periods; clipping bounds are calculated within each training fold.", "",
  "Microsoft building outlines are machine-estimated from aerial imagery. Approximate lot size comes from a 30 m-capped Voronoi allocation around buildings with buffered road centerlines removed. Open space is the share of house-sized seeds with at least 300 square metres of estimated unbuilt area. These are tract-level proxies, not parcel measurements or an ADU feasibility screen. Imagery may postdate the permits, and unlike the California experiment these features do not exclude permit-linked sites. This can leak outcome information; none of the coefficients or comparisons establish a causal lot-size effect.", "",
  "## Training coverage", "",
  "Home-years are summed across model periods. All specifications use the same tracts, requiring at least 20 house-sized footprints and complete features.", "",
  md_table(coverage),
  "## Leave one city out", "",
  "Factor error is the geometric mean of the larger of predicted/observed and observed/predicted, equally weighting the five cities; 1 is perfect. Lower is better. These five model-selection cities are not an independent replication.", "",
  md_table(scores), md_table(folds),
  "## Chicago North and Northwest", "",
  sprintf("All five cities train each specification. The forecast uses the model's first-, second-, and mature-year rates over four full anniversary years, matching the existing challenge comparison. The matched footprint sample contains %.0f of %.0f eligible sites and %d of 27 observed permits.",
          sum(chi$sf_homes_elig), sum(panels$Chicago[year == 2022, sf_homes_elig]), matched_chicago), "",
  md_table(chicago),
  "## Interpretation", "",
  "This is an exploratory comparison, not a new statewide forecast. The footprint bundle improves the multilevel average error on these five cities but performs worse on Minneapolis. The partially observed current footprint vintage, small number of cities, differences in local rules and possible post-permit features limit interpretation. Statewide use requires a parcel-free Illinois-wide feature build and an approach for already-legal places; the present results do not calculate those inputs or change the existing model or app.", "",
  "Source coverage: the existing cached challenge panels and footprint features were analyzed. The Microsoft README was read for dataset description, imagery dates, format and licensing. Permit-source documents were not re-read for this comparison; see the benchmark README for prior source-reading notes.", ""
)
writeLines(report, "prototypes/adu_uptake_benchmarks/output/footprint_challenge.md")
cat(paste(report, collapse = "\n"))
