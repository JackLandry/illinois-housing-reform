# Usage (from the repository root):  Rscript states/run_state.R <abbr> [baseline adu fees tod parking middle summary]
# Example: Rscript states/run_state.R in
args <- commandArgs(trailingOnly = TRUE)
abbr <- args[1]; stages <- if (length(args) > 1) args[-1] else c("baseline", "adu", "fees", "tod", "parking", "middle", "summary")
for (f in c("config", "data_census", "cohorts", "timing", "elasticity", "baseline", "adu", "fees", "tod", "parking_vehicles", "parking", "middle", "report"))
  source(file.path("states/_template/R", paste0(f, ".R")))
cfg <- load_state(abbr)
# STATE-INPUT (optional): states/<abbr>/local_data/elasticity.csv overrides; otherwise computed from Baum-Snow & Han.
el <- bsh_elasticities(cfg$state_fips, cfg$root)
write_csv(el, file.path(cfg$out, "elasticity_estimates.csv"))
cfg$elasticity <- list(central = el$linear[el$case == "central"], quadratic = el$quadratic[el$case == "central"],
                       coverage = el$covered_stock_share[el$case == "central"])
res <- list()
if ("baseline" %in% stages) {
  res$baseline <- run_baseline(cfg)
  write_csv(res$baseline$baseline, file.path(cfg$out, "baseline.csv"))
}
if ("adu" %in% stages) {
  ded <- cfg$adu$existing_law_deduction_per_year %||% 0
  res$adu <- run_adu(cfg, deduction = ded)
  write_csv(res$adu$summary, file.path(cfg$out, "adu_summary.csv")); write_csv(res$adu$annual, file.path(cfg$out, "adu_annual.csv"))
  write_csv(res$adu$state_effects, file.path(cfg$out, "adu_state_effects.csv"))
}
if ("fees" %in% stages) {
  res$fees <- run_fees(cfg); write_csv(res$fees$detail, file.path(cfg$out, "fees_by_county.csv"))
  res$fees_sens <- fee_sensitivities(cfg); write_csv(res$fees_sens, file.path(cfg$out, "fees_sensitivity.csv"))
}
if ("tod" %in% stages) {
  suppressPackageStartupMessages(library(sf))
  res$tod <- run_tod(cfg)
  write_csv(res$tod$main, file.path(cfg$out, "tod_summary.csv")); write_csv(res$tod$sens, file.path(cfg$out, "tod_sensitivity.csv"))
  write_csv(res$tod$by_county, file.path(cfg$out, "tod_by_county.csv")); write_csv(res$tod$footprint, file.path(cfg$out, "tod_footprint.csv"))
  write_tod_summary(cfg, res$tod)
}
if ("parking" %in% stages) {
  suppressPackageStartupMessages(library(sf))
  extra <- c(
    list("Quadratic Baum-Snow and Han supply elasticity" = list(elasticity = cfg$elasticity$quadratic)),
    parking_config_sensitivities(cfg))
  res$parking <- run_parking(cfg, extra = extra)
  write_csv(res$parking$total, file.path(cfg$out, "parking_summary.csv")); write_csv(res$parking$sens, file.path(cfg$out, "parking_sensitivity.csv"))
  write_csv(res$parking$by_place, file.path(cfg$out, "parking_by_place.csv"))
  write_parking_summary(cfg, res$parking)
}
if ("middle" %in% stages) {
  bl_net <- if (!is.null(res$baseline)) res$baseline$baseline$net_finished else NA_real_
  res$middle <- run_middle(cfg, baseline_net_finished = bl_net)
  write_csv(res$middle$central$summary, file.path(cfg$out, "middle_summary.csv"))
  write_csv(res$middle$sensitivity, file.path(cfg$out, "middle_sensitivity.csv"))
  write_csv(res$middle$central$channels, file.path(cfg$out, "middle_channels.csv"))
  write_csv(res$middle$central$by_size, file.path(cfg$out, "middle_by_size.csv"))
  write_csv(res$middle$central$by_county, file.path(cfg$out, "middle_by_county.csv"))
  write_csv(res$middle$central$annual, file.path(cfg$out, "middle_annual.csv"))
  write_middle_summary(cfg, res$middle)
}
if (all(c("baseline", "adu", "fees") %in% names(res)) || "summary" %in% stages) write_summary(cfg, res)
