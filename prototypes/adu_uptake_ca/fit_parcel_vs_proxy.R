# Does the parcel-free lot proxy (Voronoi lots) capture what true parcels capture? SCAG counties only.
#
# Same Poisson tract-year model as fit_tract_model.py (year effects + standardised covariates + county effects, offset
# log single-family homes, outcome = ADU permits on SCAG single-family parcels), fit three ways on the SAME rows:
#   acs      the six ACS covariates
#   voronoi  + five lot features from lot_features.py (fp_*: what Illinois can have)
#   parcel   + the same five features from true SCAG parcels (parcel_lot_features.R: California only)
# Held-out fit: leave one county out (6 folds); the held-out county gets the median training county effect, as in the
# Illinois application. SEs cluster by county (6 clusters: rough).
#
# Run (repo root): Rscript prototypes/adu_uptake_ca/fit_parcel_vs_proxy.R
# Out: prototypes/adu_uptake_ca/output/ca_parcel_vs_proxy_model.md
suppressPackageStartupMessages({library(dplyr); library(purrr); library(readr); library(tidyr); library(sandwich)})

SCAG <- c("06037", "06059", "06065", "06071", "06111", "06025")
ACS <- c("log_value", "owner_share", "share_sf_detached", "share_ba_plus", "median_yr_built", "share_no_vehicle")
LOT <- c("share_acc_xp", "log_lot_med", "log_house_med", "cov_mean", "share_open300_xp")
MIN_N <- 20

read_feats <- function(dir, prefix) {
  map(SCAG, \(c) read_csv(file.path(dir, paste0(c, ".csv")), col_types = cols(tract = "c"), show_col_types = FALSE)) |>
    bind_rows() |>
    transmute(tract, n = .data[[paste0(prefix, "n_house_xp")]],
              share_acc_xp = .data[[paste0(prefix, "share_acc_xp")]],
              log_lot_med = log(.data[[paste0(prefix, "lot_med")]]),
              log_house_med = log(.data[[paste0(prefix, "house_med")]]),
              cov_mean = .data[[paste0(prefix, "cov_mean")]],
              share_open300_xp = .data[[paste0(prefix, "share_open300_xp")]]) |>
    rename_with(\(x) paste0(prefix, x), -tract)
}
fp <- read_feats("data/cache/footprint_features", "fp_")
pc <- read_feats("data/cache/parcel_features", "pc_")

d <- read_csv("data/cache/ca_tract_adu_panel.csv", col_types = cols(tract = "c", county_fips = "c"), show_col_types = FALSE) |>
  filter(county_fips %in% SCAG, in_scag_region, !is.na(adu_scag_sf), sf_homes >= MIN_N) |>
  mutate(y = adu_scag_sf, log_value = log(median_value), yr = factor(year)) |>
  inner_join(fp, by = "tract") |>
  inner_join(pc, by = "tract") |>
  filter(fp_n >= MIN_N, pc_n >= MIN_N) |>
  drop_na(all_of(c(ACS, paste0("fp_", LOT), paste0("pc_", LOT))))
d <- d |> mutate(across(all_of(c(ACS, paste0("fp_", LOT), paste0("pc_", LOT))), \(x) (x - mean(x)) / sd(x), .names = "z_{.col}"),
                 county = relevel(factor(county_fips), ref = "06037"))

specs <- list(acs = ACS, voronoi = c(ACS, paste0("fp_", LOT)), parcel = c(ACS, paste0("pc_", LOT)))

poisson_dev <- function(y, mu) 2 * sum(ifelse(y > 0, y * log(y / mu), 0) - (y - mu))
form <- function(vars, county = TRUE) {
  as.formula(paste("y ~ 0 + yr +", paste0("z_", vars, collapse = " + "), if (county) "+ county", "+ offset(log(sf_homes))"))
}

loco <- function(vars) {
  pred <- numeric(nrow(d))
  for (c in SCAG) {
    te <- d$county_fips == c
    tr <- d[!te, ] |> mutate(county = droplevels(county))
    m <- glm(form(vars), data = tr, family = poisson())
    b <- coef(m)
    typical <- median(c(0, b[startsWith(names(b), "county")]))
    keep <- !startsWith(names(b), "county")
    X <- model.matrix(form(vars, county = FALSE), data = d[te, ])
    pred[te] <- exp(X %*% b[keep][colnames(X)] + typical + log(d$sf_homes[te]))
  }
  pred
}

fits <- imap(specs, \(vars, nm) {
  m <- glm(form(vars), data = d, family = poisson())
  se <- sqrt(diag(vcovCL(m, cluster = ~county_fips)))
  pred <- loco(vars)
  list(coef = coef(m), se = se, dev = poisson_dev(d$y, pred), pred = pred,
       county_sd = sd(c(0, coef(m)[startsWith(names(coef(m)), "county")])))
})

# How alike are the proxy and parcel versions of each feature, tract by tract?
tr <- d |> distinct(tract, .keep_all = TRUE)
feat_cor <- map_dfr(LOT, \(v) tibble(feature = v, corr = cor(tr[[paste0("fp_", v)]], tr[[paste0("pc_", v)]]),
                                     slope = unname(coef(lm(tr[[paste0("fp_", v)]] ~ tr[[paste0("pc_", v)]]))[2]),
                                     fp_mean = mean(tr[[paste0("fp_", v)]]), pc_mean = mean(tr[[paste0("pc_", v)]])))

f <- \(x, k = 3) formatC(x, format = "f", digits = k, big.mark = ",")
cf <- \(nm, term) if (term %in% names(fits[[nm]]$coef)) sprintf("%s (%s)", f(fits[[nm]]$coef[[term]]), f(fits[[nm]]$se[[term]])) else ""
lines <- c(
  "# Parcel lots vs Voronoi lots in the SCAG tract model\n",
  sprintf("Sample: %s tract-years, %s tracts in the six SCAG counties, %s single-family ADU permits (2018-2025). Same rows for all three specifications; tracts need >= %d single-family lots with a building in both sources (permitted lots excluded).\n",
          format(nrow(d), big.mark = ","), format(n_distinct(d$tract), big.mark = ","), format(sum(d$y), big.mark = ","), MIN_N),
  "## Held-out fit (leave one county out, median county effect for the held-out county)\n",
  "| Specification | Held-out deviance | vs ACS only | County-effect SD |", "|---|---|---|---|",
  imap_chr(fits, \(x, nm) sprintf("| %s | %s | %s | %s |", nm, f(x$dev, 0), sprintf("%+.1f%%", 100 * (x$dev / fits$acs$dev - 1)), f(x$county_sd, 2))),
  "",
  "## Coefficients (standardised; log change in the rate per 1 SD; county-clustered SE in brackets)\n",
  "| Term | ACS only | + Voronoi lots | + parcel lots |", "|---|---|---|---|",
  map_chr(ACS, \(v) sprintf("| %s | %s | %s | %s |", v, cf("acs", paste0("z_", v)), cf("voronoi", paste0("z_", v)), cf("parcel", paste0("z_", v)))),
  map_chr(LOT, \(v) sprintf("| %s | | %s | %s |", v, cf("voronoi", paste0("z_fp_", v)), cf("parcel", paste0("z_pc_", v)))),
  "",
  "## Proxy against parcel, feature by feature (tract level)\n",
  "| Feature | Correlation | Slope (proxy on parcel) | Mean, Voronoi | Mean, parcel |", "|---|---|---|---|---|",
  pmap_chr(feat_cor, \(feature, corr, slope, fp_mean, pc_mean) sprintf("| %s | %s | %s | %s | %s |", feature, f(corr, 2), f(slope, 2), f(fp_mean, 3), f(pc_mean, 3))),
  "")
writeLines(lines, "prototypes/adu_uptake_ca/output/ca_parcel_vs_proxy_model.md")
cat(lines, sep = "\n")
