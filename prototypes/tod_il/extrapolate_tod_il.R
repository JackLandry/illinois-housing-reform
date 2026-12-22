# =====================================================================================================
# extrapolate_tod_il.R -- tract-level CROSS-CHECK on the statewide TOD projection (not the headline)
# =====================================================================================================
# PURPOSE: a simpler, less precise second estimate. It gives every transit tract that is not already zoned for apartments
#   one uplift rate (extra homes permitted per existing home, over five years) taken from Chicago, then subtracts
#   demolitions and applies the completion ratio. If this and the block model (project_blocks_il.R) disagree wildly,
#   something is wrong; it cannot say what density limit it represents.
# FORMULAS (per eligible tract; covered_homes = 2020 homes x transit share)
#   gross  = covered_homes x uplift                       (uplift_5yr = 0.0075 central; grid 0.0040-0.0116)
#   net    = covered_homes x [(r + uplift)(1 - s_new) - r (1 - s_now)]     r = restricted_rate_5yr, s = demolition shares
#   finished = net x completion_ratio (0.69)
#   Worked example: 10,000 covered homes, r = 0.0046, uplift = 0.0075, s_now = 0.10, s_new = 0.20 ->
#   gross 75; net = 10,000 x [0.0121 x 0.80 - 0.0046 x 0.90] = 10,000 x (0.00968 - 0.00414) = 55; finished = 55 x 0.69 = 38.
#   (shares here are illustrative; real values are in output/chicago_demolition_cases.csv)
# INPUTS: output/il_tract_tod_screen.csv, chicago_tod_calibration.csv, chicago_demolition_cases.csv (this folder);
#   assumptions.yml `extrapolation:` (ASSUMED/calibrated values pasted from chicago_uplift_gaps.csv and chicago_calibration_summary.csv).
# OUTPUTS (output/): il_tract_tod_projections.csv, tod_projections_by_area.csv, tod_projections_by_feasibility.csv,
#   tod_projections_sensitivity.csv, tod_projections_summary.md.
# PIPELINE: NOT in stage_transit of scripts/rebuild.sh (cross-check only; run manually, see README.md "Pipeline").
# RUN: Rscript prototypes/tod_il/extrapolate_tod_il.R
# =====================================================================================================
# Step 4 of the Hybrid TOD prototype: tract-level CROSS-CHECK on the statewide projection.
# The headline comes from project_blocks_il.R, which is tied to a stated density limit. This version is not.
#
# Every transit tract not already zoned for apartments gets one uplift rate, taken from by-right building in Chicago
# (assumptions.yml). The pro-forma screen is reported alongside but does not change the total: Chicago's by-right gap
# is about the same in tracts the screen calls "pencils" and "infeasible".
#
# Run from repo root: Rscript prototypes/tod_il/extrapolate_tod_il.R
suppressPackageStartupMessages(library(tidyverse))

OUT <- "prototypes/tod_il/output"
a <- yaml::read_yaml("prototypes/tod_il/assumptions.yml")
ex <- a$extrapolation
read_out <- \(f) read_csv(file.path(OUT, f), col_types = cols(geoid = col_character(), .default = col_guess()))

chi <- read_out("chicago_tod_calibration.csv") |> select(geoid, zoning_regime) |> mutate(in_chicago = TRUE)
df <- read_out("il_tract_tod_screen.csv") |>
  left_join(chi, by = "geoid") |>
  mutate(
    in_chicago = coalesce(in_chicago, FALSE),
    already_zoned_tod = in_chicago & zoning_regime %in% c("byright_mf_high", "pd_or_mf"),
    area = case_when(in_chicago ~ "Chicago", county == "17031" ~ "Suburban Cook", .default = area_group)
  )

demo <- read_csv(file.path(OUT, "chicago_demolition_cases.csv"), show_col_types = FALSE) |> filter(model == "tract")

# Net gain compares both places after their own demolitions; restricted places replace homes as well.
run_extrapolation <- function(d, transit_def = "strict", uplift = ex$uplift_5yr, case = ex$demolition_case) {
  k <- demo[demo$case == case, ]
  net_uplift <- (ex$restricted_rate_5yr + uplift) * (1 - k$share_new) - ex$restricted_rate_5yr * (1 - k$share_now)
  d |> mutate(
    t_share = .data[[paste0("transit_share_", transit_def)]],
    eligible = t_share >= a$transit$min_tract_share & !already_zoned_tod,
    covered_homes = if_else(eligible, coalesce(hu_2020, 0) * t_share, 0),
    gross_permits_5yr = covered_homes * uplift,
    net_permits_5yr = covered_homes * net_uplift,
    demolished_units_5yr = gross_permits_5yr - net_permits_5yr,     # extra demolitions beyond those happening anyway
    net_completions_5yr = net_permits_5yr * ex$completion_ratio
  )
}

central <- run_extrapolation(df)
write_csv(central, file.path(OUT, "il_tract_tod_projections.csv"))

by_group <- \(v) central |> filter(eligible) |>
  summarise(eligible_tracts = n(), covered_homes = round(sum(covered_homes)),
            gross_permits_5yr = round(sum(gross_permits_5yr)),
            demolished_units_5yr = round(sum(demolished_units_5yr)),
            net_permits_5yr = round(sum(net_permits_5yr)),
            net_completions_5yr = round(sum(net_completions_5yr)), .by = all_of(v)) |> arrange(desc(net_permits_5yr))
by_area <- by_group("area")
by_screen <- by_group("tod_regime")
write_csv(by_area, file.path(OUT, "tod_projections_by_area.csv"))
write_csv(by_screen, file.path(OUT, "tod_projections_by_feasibility.csv"))

sens <- expand_grid(transit_def = ex$transit_defs, uplift = ex$uplift_grid,
                    demolition_case = ex$demolition_cases) |>
  mutate(r = pmap(list(transit_def, uplift, demolition_case), \(td, up, dm) {
    x <- run_extrapolation(df, td, up, dm)
    tibble(eligible_tracts = sum(x$eligible, na.rm = TRUE),
           gross_permits_5yr = round(sum(x$gross_permits_5yr)),
           demolished_units_5yr = round(sum(x$demolished_units_5yr)),
           net_permits_5yr = round(sum(x$net_permits_5yr)),
           net_completions_5yr = round(sum(x$net_completions_5yr)))
  })) |> unnest(r)
write_csv(sens, file.path(OUT, "tod_projections_sensitivity.csv"))

num <- \(x) format(round(x), big.mark = ",", trim = TRUE)
rate_only <- sens |> filter(transit_def == "strict", demolition_case == ex$demolition_case)
baseline_5yr <- ex$baseline_permits_per_year * 5
pct_above_base <- 100 * sum(central$net_permits_5yr) / baseline_5yr
rows <- \(d) pmap_chr(d, \(...) { v <- list(...); sprintf("| %s | %s | %s | %s | %s | %s | %s |", v[[1]], num(v[[2]]), num(v[[3]]), num(v[[4]]), num(v[[5]]), num(v[[6]]), num(v[[7]])) })
head_row <- \(x) c(paste0("| ", x, " | Eligible tracts | Homes covered (2020) | Extra gross permits | Extra demolished | Net new permits | Net completions |"), "|---|---:|---:|---:|---:|---:|---:|")
k <- demo[demo$case == ex$demolition_case, ]
writeLines(c(
  "# Transit-oriented density: tract-level cross-check", "",
  "**This is not the headline.** The headline is the [block projection](block_projection_summary.md), which states the density allowed. This version asks what happens if restricted places built at the rate of Chicago's apartment-zoned tracts, which mix many density limits.", "",
  sprintf("- **Net extra homes permitted over 2027–2031:** about %s (**+%.1f%%** above the %s baseline; %s to %s across the 95%% range of the Chicago rate)",
          num(sum(central$net_permits_5yr)), pct_above_base, num(baseline_5yr), num(min(rate_only$net_permits_5yr)), num(max(rate_only$net_permits_5yr))),
  sprintf("- **Gross permits and demolitions:** %s extra gross permits, less %s extra demolished homes. Demolitions equal %.1f%% of new homes in restricted tracts today and an estimated %.1f%% on the same kinds of lots under apartment zoning.",
          num(sum(central$gross_permits_5yr)), num(sum(central$demolished_units_5yr)), 100 * k$share_now, 100 * k$share_new),
  sprintf("- **Net extra homes completed by 2031, at an estimated %.0f%%:** about %s", 100 * ex$completion_ratio, num(sum(central$net_completions_5yr))),
  sprintf("- **Widest range tested** (rate, transit definition and demolitions together): %s to %s net permits", num(min(sens$net_permits_5yr)), num(max(sens$net_permits_5yr))), "",
  "**Limits.** The rate compares places in Chicago; it is not the measured effect of a reform. It is assumed to carry over elsewhere, where all transit land is treated as not yet zoned for apartments. Chicago tracts with at least 30% apartment or Planned Development land are left out entirely, including their restricted lots. Some projects may move from elsewhere in Illinois; that share is not estimated.", "",
  "## By area", "", head_row("Area"), rows(by_area), "",
  "## By pro-forma result (shown for context; it does not change the rate)", "", head_row("Pro-forma result"), rows(by_screen)
), file.path(OUT, "tod_projections_summary.md"))
cat("Central:", round(sum(central$gross_permits_5yr)), "gross,", round(sum(central$demolished_units_5yr)), "demolished,", round(sum(central$net_permits_5yr)), "net permits\n")
