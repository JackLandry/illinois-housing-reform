# STATUS: EXPLORATORY; not in scripts/rebuild.sh. Needs data/cache/ca_tract_adu_panel.csv (from adu_uptake_ca) and tract_septic_1990.csv.
# Does 1990 septic share add anything to the California tract ADU model?
# Same sample, outcome and covariates as prototypes/adu_uptake_ca/regress_tract_model.R (Poisson + density), plus
# septic_share_1990 (from build_septic_share.R). Compares coefficient and held-out-county (5-fold) deviance.
# Run: Rscript prototypes/septic/test_septic_in_ca_model.R   (from repo root)
suppressPackageStartupMessages({library(data.table); library(sandwich); library(lmtest)})
panel <- fread("data/cache/ca_tract_adu_panel.csv", colClasses = c(tract = "character", county_fips = "character"))
sep <- fread("data/cache/tract_septic_1990.csv", colClasses = c(tract = "character"))[, .(tract, septic_share_1990, hu_1990)]
panel <- merge(panel, sep, by = "tract", all.x = TRUE)
panel[, adu_sf := fifelse(in_scag_region, adu_scag_sf, fifelse(in_bay_area, adu_obi_sf_zoned, NA_real_))]
panel[, `:=`(log_value = log(median_value), log_density = log1p(pop_per_sq_km), yr = factor(year))]
dens <- c("log_value", "owner_share", "share_sf_detached", "share_ba_plus", "median_yr_built", "share_no_vehicle", "log_density")
d <- panel[!is.na(adu_sf) & sf_homes >= 20]
d <- d[complete.cases(d[, ..dens])]
cat("tract-years before septic merge:", nrow(d), "\n")
d <- d[!is.na(septic_share_1990)]
cat("tract-years with septic share:", nrow(d), " tracts:", uniqueN(d$tract), " permits:", sum(d$adu_sf), "\n")
d[, county := relevel(factor(county_fips), ref = "06037")]
cat("\nSeptic share (1990) distribution, tract-year weighted by SF homes:\n")
print(d[, .(mean = weighted.mean(septic_share_1990, sf_homes), p50 = median(septic_share_1990),
            p90 = quantile(septic_share_1990, .9), share_tracts_gt10 = mean(septic_share_1990 > .1))])
cat("\nCorrelation with other covariates:\n"); print(round(cor(d[, c("septic_share_1990", dens), with = FALSE])[1, -1], 2))

for (v in c(dens, "septic_share_1990")) set(d, j = paste0("z_", v), value = as.numeric(scale(d[[v]])))
rhs <- function(vars) paste("0 + yr +", paste0("z_", vars, collapse = " + "), "+ county")
fit <- function(dat, vars) glm(as.formula(paste("adu_sf ~", rhs(vars), "+ offset(log(sf_homes))")), data = dat, family = poisson())
m0 <- fit(d, dens); m1 <- fit(d, c(dens, "septic_share_1990"))
ct <- coeftest(m1, vcov = vcovCL(m1, cluster = d$tract, type = "HC1"))
cat("\nSeptic coefficient (per 1 SD, log-rate), clustered by tract:\n"); print(round(ct["z_septic_share_1990", ], 4))
cat("rate multiplier per +1 SD septic: ", round(exp(coef(m1)["z_septic_share_1990"]), 3),
    "  (SD =", round(sd(d$septic_share_1990), 3), ")\n")
cat("In-sample deviance: without", round(deviance(m0), 1), " with", round(deviance(m1), 1), "\n")

# Held-out counties, 5 folds, scored at the typical (median) county effect
set.seed(0); cty <- sample(sort(unique(d$county_fips))); d[, fold := setNames(rep_len(1:5, length(cty)), cty)[county_fips]]
pois_dev <- function(y, mu) { mu <- pmax(mu, 1e-8); 2 * sum(ifelse(y > 0, y * log(ifelse(y > 0, y, 1) / mu), 0) - (y - mu)) }
cv <- function(vars) {
  pred <- numeric(nrow(d))
  for (k in 1:5) {
    tr <- copy(d[fold != k]); te <- d[fold == k]
    ref <- tr[, sum(sf_homes), by = county_fips][which.max(V1), county_fips]
    tr[, county := relevel(factor(county_fips), ref = ref)]
    m <- fit(tr, vars); e <- c(0, coef(m)[grepl("^county", names(coef(m)))])
    te0 <- copy(te); te0[, county := factor(ref, levels = levels(tr$county))]
    pred[d$fold == k] <- predict(m, newdata = te0, type = "response") * exp(median(e))
  }
  c(deviance = pois_dev(d$adu_sf, pred), mae = mean(abs(d$adu_sf - pred)), total_ratio = sum(pred) / sum(d$adu_sf))
}
cat("\nHeld-out-county CV:\n"); print(round(rbind(without = cv(dens), with_septic = cv(c(dens, "septic_share_1990"))), 3))
