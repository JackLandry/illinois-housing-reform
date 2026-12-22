# ADUs: negative binomial model of tract permits in 305 donor markets across seven states, scored on this state's tracts.
# Copy of the Illinois specification in prototypes/adu_uptake_benchmarks/pooled_core.R and statewide_scenarios.R
# (originals not modified). A shared test checks that Illinois gross permits still match the published model.
suppressPackageStartupMessages(library(mgcv))
ADU_VALUE_CENTER <- log(400000)   # home value at which the state intercept is measured

adu_donors <- function(cfg) {
  a <- cfg$borrowed$adu
  extra <- read_tsv(file.path(cfg$root, a$pooled_donors), show_col_types = FALSE, col_types = cols(tract = "c"))
  original <- read_csv(file.path(cfg$root, a$donor_panel), show_col_types = FALSE, col_types = cols(tract = "c")) |>
    mutate(state = recode(city, Raleigh = "NC", Durham = "NC", Chicago = "IL", Minneapolis = "MN", Portland = "OR", Bend = "OR"),
           source = "Original") |>
    select(all_of(names(extra)))
  bind_rows(original, extra)
}

adu_fit <- function(cfg) {
  features <- cfg$borrowed$adu$features
  train <- adu_donors(cfg) |>
    mutate(market = factor(city), st = factor(state), first = as.numeric(phase == 1), second = as.numeric(phase == 2),
           value = log_value - ADU_VALUE_CENTER)
  # California supplies most tract-years, so its rows jointly carry at most half of the total weight.
  ca <- train$state == "CA"; share <- mean(ca); cap <- cfg$borrowed$adu$california_weight_cap
  train$wt <- if (share > cap) ifelse(ca, cap / share, (1 - cap) / (1 - share)) else 1
  f <- reformulate(c("offset(log(sf_homes_elig))", features, "first", "second",
                     "s(market, bs = 're')", "s(st, bs = 're')", "s(st, by = value, bs = 're')"), "events")
  model <- bam(f, data = train, weights = wt, family = nb(), discrete = TRUE, method = "fREML", nthreads = 1)
  stopifnot(model$converged, all(is.finite(coef(model))))
  invisible(capture.output(v <- gam.vcomp(model, rescale = TRUE)))
  if (is.list(v)) v <- v$vc
  spread <- if (is.matrix(v)) setNames(v[, 1], rownames(v)) else v
  list(model = model, train = train, features = features, spread = spread)
}

# Log of mature annual permits by tract. state = NULL sets state effects to zero (a state not in the donor data);
# a donor state's code applies that state's fitted intercept and home-value slope. Traits other than home value are
# clipped to the donor 1st-99th percentiles.
adu_log_rate <- function(fit, tracts, state = NULL) {
  z <- tracts |> mutate(first = 0, second = 0, value = log_value - ADU_VALUE_CENTER,
                        market = factor(levels(fit$train$market)[1], levels = levels(fit$train$market)),
                        st = factor(state %||% levels(fit$train$st)[1], levels = levels(fit$train$st)))
  for (v in setdiff(fit$features, "log_value")) {
    b <- quantile(fit$train[[v]], c(.01, .99)); z[[v]] <- pmax(b[1], pmin(b[2], z[[v]]))
  }
  drop <- if (is.null(state)) c("s(market)", "s(st)", "s(st):value") else "s(market)"
  as.numeric(predict(fit$model, z, type = "link", exclude = drop))
}

run_adu <- function(cfg, tracts = NULL, deduction = 0, fit = adu_fit(cfg), draws = 20000) {
  if (is.null(tracts)) tracts <- acs_tract_covariates(cfg$state_fips, cfg$cache, cfg$root)
  total_sf <- sum(tracts$sf_homes, na.rm = TRUE)
  # Missing covariates (suppressed ACS cells) take the state median, as in prototypes/adu_uptake_benchmarks/benchmark_helpers.R.
  ok <- tracts |> filter(sf_homes > 0) |>
    mutate(across(all_of(fit$features), \(x) replace(x, !is.finite(x), median(x[is.finite(x)]))), sf_homes_elig = sf_homes)
  city_mean <- exp(fit$spread[["s(market)"]]^2 / 2)      # averages over variation between cities
  statewide <- \(state = NULL) sum(exp(adu_log_rate(fit, ok, state))) * city_mean
  central <- statewide()
  # Low: 10th percentile of simulated state intercept and value-slope pairs. High: California's fitted state terms.
  log_rate <- adu_log_rate(fit, ok); value <- ok$log_value - ADU_VALUE_CENTER
  set.seed(20261220)
  a <- rnorm(draws, sd = fit$spread[["s(st)"]]); s <- rnorm(draws, sd = fit$spread[["s(st):value"]])
  sims <- map2_dbl(a, s, \(i, k) sum(exp(log_rate + i + k * value))) * city_mean
  donor_states <- levels(fit$train$st)
  by_state <- map_dbl(set_names(donor_states), statewide)
  gross <- c(low = quantile(sims, .1, names = FALSE), central = central, high = by_state[["CA"]])
  b <- coef(fit$model)
  path <- c(exp(b[["first"]]), exp(b[["second"]]), 1, 1, 1)
  w <- cfg$borrowed$adu$completion_by_lag   # mean closeout lags in Austin, Minneapolis, Portland and Seattle
  net <- pmax(gross - deduction, 0)
  closeout <- map_dbl(1:5, \(i) sum(rev(path[1:i]) * w[1:i]))
  permits <- net * sum(path); finished <- net * sum(closeout)
  list(summary = tibble(tracts_scored = nrow(ok), sf_homes_scored = sum(ok$sf_homes_elig), sf_homes_total = total_sf,
         donor_markets = nlevels(fit$train$market), donor_states = length(donor_states),
         rate_per_10k = central * 1e4 / sum(ok$sf_homes_elig), gross_per_year = central, deduction = deduction,
         net_per_year = net[["central"]], permits_5yr = permits[["central"]], finished_5yr = finished[["central"]],
         range_low_permits = permits[["low"]], range_high_permits = permits[["high"]],
         range_low_finished = finished[["low"]], range_high_finished = finished[["high"]]),
       annual = tibble(year = 1:5, share = path, permits = net[["central"]] * path, finished = net[["central"]] * closeout),
       state_effects = tibble(state = donor_states, multiplier = unname(by_state) / central, gross_per_year = unname(by_state)),
       fit = fit)
}
