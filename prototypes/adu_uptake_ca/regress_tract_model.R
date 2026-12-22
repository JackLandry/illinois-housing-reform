# Tract-level ADU uptake regressions in R: Poisson (the model used so far) and OLS, with and without tract density,
# then both applied to Illinois tracts to see whether the answer changes.
#
# Sample, outcome and covariates are the same as fit_tract_model.py: California tract-years 2018-2025 in the SCAG and
# Bay Area counties, adu_sf = single-family-tagged ADU permits, exposure sf_homes. Density is tract-level: population per
# sq km (ACS B01003 / TIGER land area), entered as log(1 + density).
#
# Run: Rscript prototypes/adu_uptake_ca/regress_tract_model.R   (from the repo root)
# Out: prototypes/adu_uptake_ca/output/ca_tract_model_r.md
# County effects (Los Angeles = reference) replace the earlier SCAG/Bay-Area dummy; see docs/MODEL_AND_ASSUMPTIONS.md.
suppressPackageStartupMessages({library(data.table); library(sandwich); library(lmtest)})

panel <- fread("data/cache/ca_tract_adu_panel.csv", colClasses = c(tract = "character", county_fips = "character"))
panel[, adu_sf := fifelse(in_scag_region, adu_scag_sf, fifelse(in_bay_area, adu_obi_sf_zoned, NA_real_))]
panel[, `:=`(log_value = log(median_value), log_density = log1p(pop_per_sq_km), yr = factor(year))]
base <- c("log_value", "owner_share", "share_sf_detached", "share_ba_plus", "median_yr_built", "share_no_vehicle")
dens <- c(base, "log_density")
d <- panel[!is.na(adu_sf) & sf_homes >= 20]
d <- d[complete.cases(d[, ..dens])]          # same rows for every specification
d[, county := relevel(factor(county_fips), ref = "06037")]  # county effects, Los Angeles = reference
d[, rate_k := 1000 * adu_sf / sf_homes]       # permits per 1,000 single-family homes per year
cat("tract-years:", nrow(d), " tracts:", uniqueN(d$tract), " permits:", sum(d$adu_sf), "\n")

# Standardise with California means/SDs so coefficients are per 1 SD, comparable across models and with Python
mu <- sapply(dens, function(v) mean(d[[v]])); sdv <- sapply(dens, function(v) sd(d[[v]]))
for (v in dens) set(d, j = paste0("z_", v), value = (d[[v]] - mu[v]) / sdv[v])
rhs <- function(vars) paste("0 + yr +", paste0("z_", vars, collapse = " + "), "+ county")

fit_pois <- function(dat, vars) glm(as.formula(paste("adu_sf ~", rhs(vars), "+ offset(log(sf_homes))")), data = dat, family = poisson())
fit_ols  <- function(dat, vars) lm(as.formula(paste("rate_k ~", rhs(vars))), data = dat, weights = sf_homes)

tidy <- function(m, cl) {
  ct <- coeftest(m, vcov = vcovCL(m, cluster = cl, type = "HC1"))
  data.frame(term = rownames(ct), coef = ct[, 1], se = ct[, 2], z = ct[, 3], row.names = NULL)
}
models <- list("Poisson" = fit_pois(d, base), "Poisson + density" = fit_pois(d, dens),
               "OLS" = fit_ols(d, base), "OLS + density" = fit_ols(d, dens))

# Typical county for a state with no county effect of its own: median (default) or mean multiplier across counties.
# Poisson: effects are log multiples of LA. OLS: effects are additive permits per 1,000 homes.
typical <- function(m, kind, how) {
  e <- c(0, coef(m)[grepl("^county", names(coef(m)))])
  if (kind == "pois") { if (how == "median") median(e) else log(mean(exp(e))) } else { if (how == "median") median(e) else mean(e) }
}

# Held-out counties, 5 folds
set.seed(0); cty <- sample(sort(unique(d$county_fips)))   # shuffle counties, then deal them into 5 folds
d[, fold := setNames(rep_len(1:5, length(cty)), cty)[county_fips]]
pois_dev <- function(y, mu) { mu <- pmax(mu, 1e-8); 2 * sum(ifelse(y > 0, y * log(ifelse(y > 0, y, 1) / mu), 0) - (y - mu)) }
cv <- function(kind, vars) {
  pred <- numeric(nrow(d))
  for (k in 1:5) {
    tr <- copy(d[fold != k]); te <- d[fold == k]
    ref <- tr[, sum(sf_homes), by = county_fips][which.max(V1), county_fips]       # reference county = largest in the training folds
    tr[, county := relevel(factor(county_fips), ref = ref)]
    m <- if (kind == "pois") fit_pois(tr, vars) else fit_ols(tr, vars)
    # standardised columns use the full-sample means; fine for comparing models
    te0 <- copy(te); te0[, county := factor(ref, levels = levels(tr$county))]   # score as the reference county ...
    pr <- predict(m, newdata = te0, type = "response")
    ty <- typical(m, kind, "median")                                               # ... then apply the typical county
    pred[d$fold == k] <- if (kind == "pois") pr * exp(ty) else pmax(pr + ty, 0) * te$sf_homes / 1000
  }
  c(deviance = pois_dev(d$adu_sf, pred), rmse = sqrt(mean((d$adu_sf - pred)^2)), mae = mean(abs(d$adu_sf - pred)),
    total_ratio = sum(pred) / sum(d$adu_sf))
}
cvs <- rbind("Poisson" = cv("pois", base), "Poisson + density" = cv("pois", dens), "OLS" = cv("ols", base), "OLS + density" = cv("ols", dens))
null <- glm(adu_sf ~ 0 + yr + offset(log(sf_homes)), data = d, family = poisson())

# Illinois: apply each model at California's 2021 and 2025 year effects, to Illinois tracts (covariates clipped to CA range)
il <- fread("prototypes/adu_uptake_il/output/il_tract_covariates.csv", colClasses = c(GEO_ID = "character"))
il[, log_density := log1p(pop_per_sq_km)]
il[is.na(log_density), log_density := median(log_density, na.rm = TRUE)]
lo <- sapply(dens, function(v) unname(quantile(d[[v]], .01))); hi <- sapply(dens, function(v) unname(quantile(d[[v]], .99)))
il[, log_density := pmin(pmax(log_density, lo["log_density"]), hi["log_density"])]
for (v in dens) set(il, j = paste0("z_", v), value = (il[[v]] - mu[v]) / sdv[v])
# Illinois tracts have no county effect: score at the reference county (LA), then apply the typical county.
il_pred <- function(m, kind, yr, how) {
  nd <- copy(il); nd[, `:=`(yr = factor(yr, levels = levels(d$yr)), county = factor("06037", levels = levels(d$county)))]
  p <- predict(m, newdata = nd, type = "response"); ty <- typical(m, kind, how)
  list(permits = sum(if (kind == "pois") p * exp(ty) else pmax(p + ty, 0) * nd$sf_homes / 1000),
       neg = if (kind == "ols") mean(p + ty < 0) else NA_real_)
}
kinds <- c("Poisson" = "pois", "Poisson + density" = "pois", "OLS" = "ols", "OLS + density" = "ols")
il_out <- do.call(rbind, lapply(names(models), function(n) do.call(rbind, lapply(c("median", "mean"), function(h) {
  a <- il_pred(models[[n]], kinds[[n]], 2021, h); b <- il_pred(models[[n]], kinds[[n]], 2025, h)
  data.frame(model = n, typical_county = h, mid = a$permits, full = b$permits, ols_tracts_floored_at_0 = b$neg)
}))))
il_out[, c("mid", "full")] <- round(il_out[, c("mid", "full")])

fmt <- function(df, dig = 3) { df[] <- lapply(df, function(x) if (is.numeric(x)) round(x, dig) else x); df }
md <- function(df) c(paste0("| ", paste(names(df), collapse = " | "), " |"), paste0("|", strrep("---|", ncol(df))),
                     apply(df, 1, function(r) paste0("| ", paste(trimws(r), collapse = " | "), " |")))
co <- Reduce(function(a, b) merge(a, b, by = "term", all = TRUE, sort = FALSE),
             lapply(names(models), function(n) { t <- tidy(models[[n]], d$county_fips); setNames(t[, c("term", "coef", "z")], c("term", paste0(n, " coef"), paste0(n, " z"))) }))
co <- co[!grepl("^county", co$term), ]   # county effects are in the Python output (ca_tract_model.md)
co <- co[order(match(co$term, c(paste0("yr", 2018:2025), paste0("z_", dens)))), ]
out <- c("# California tract regressions in R: Poisson vs OLS, with and without tract density\n",
         sprintf("Sample: %s tract-years, %s tracts, %s single-family ADU permits. SEs clustered by county. Continuous covariates are standardised (per 1 SD).",
                 format(nrow(d), big.mark = ","), format(uniqueN(d$tract), big.mark = ","), format(sum(d$adu_sf), big.mark = ",")),
         "Poisson: log(permits) with offset log(single-family homes); coefficients are log changes in the rate.",
         "OLS: permits per 1,000 single-family homes, weighted by single-family homes; coefficients are changes in permits per 1,000 homes.\n",
         "## Coefficients and z-statistics\n", md(fmt(co, 2)), "",
         "## Held-out counties (5 folds)\n",
         sprintf("Year-effects-only Poisson deviance in sample: %s. Predicted/actual total is the sum of held-out predictions over actual permits.\n", format(round(deviance(null)), big.mark = ",")),
         md(fmt(data.frame(model = rownames(cvs), cvs, row.names = NULL), 2)), "",
         "## Illinois: gross mature permits per year, all tracts (before the legal-places adjustment)\n",
         md(fmt(il_out, 2)), "")
writeLines(out, "prototypes/adu_uptake_ca/output/ca_tract_model_r.md")
cat(out, sep = "\n")
