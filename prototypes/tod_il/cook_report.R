# =====================================================================================================
# cook_report.R -- AUDIT write-up: "Does Chicago predict construction in suburban Cook County?"
# =====================================================================================================
# PURPOSE: assembles the plain-language validation report from aggregate CSVs only (no parcel or address data).
# INPUTS (all in output/, written by validate_suburban_cook.R, compare_cook_zoning.R, project_blocks_il.R):
#   cook_municipal_validation.csv, cook_chicago_pathways.csv, cook_zoning_scenarios.csv, cook_evanston_zoning.csv,
#   block_projection_il.csv.
# OUTPUTS: output/cook_transfer_checks.csv, output/cook_validation.md.
# PIPELINE: NOT in scripts/rebuild.sh. RUN: Rscript prototypes/tod_il/cook_report.R (after validate_suburban_cook.R).
# Screens (ASSUMED, source not documented): "closer agreement" = at least 10 one-unit permits and assessor counts within 25% of Census.
# =====================================================================================================
# Regenerate the public report from aggregates only.
suppressPackageStartupMessages(library(tidyverse))
OUT <- "prototypes/tod_il/output"
read_out <- function(name) read_csv(file.path(OUT, paste0(name, ".csv")), show_col_types = FALSE)
towns <- read_out("cook_municipal_validation")
paths <- read_out("cook_chicago_pathways")
z <- read_out("cook_zoning_scenarios")
cross <- read_out("cook_evanston_zoning")
regional <- read_out("block_projection_il") |> filter(area == "Suburban Cook", target %in% c("1,000-1,350", "400-700")) |>
  arrange(match(target, c("1,000-1,350", "400-700")))
stopifnot(nrow(regional) == 2)
common <- filter(towns, baseline > 0, !is.na(total))
over <- filter(common, baseline > total)
reduction <- with(over, c(sum(moderate * (1 - total / baseline)), sum(strong * (1 - total / baseline))))
sampled <- filter(common, is.finite(scaled))
summary_rows <- function(d, label, proxy) {
  proxy <- pull(d, {{proxy}})
  tibble(sample = label, areas = nrow(d), predicted = sum(d$single), benchmark = sum(proxy),
         ratio = benchmark / predicted, mae = mean(abs(proxy - d$single)))
}
checks <- bind_rows(
  summary_rows(sampled, "Assessor sites, unscaled", eligible),
  summary_rows(sampled, "Census totals allocated by assessor sites", scaled),
  summary_rows(filter(sampled, matched > 0), "Census totals allocated by permit-linked sites", scaled_matched),
  summary_rows(filter(sampled, one >= 10, between(houses/one, .75, 1.25)), "Closer agreement between sources", scaled))
write_csv(checks, file.path(OUT, "cook_transfer_checks.csv"))
pct <- function(x) sprintf("%.1f%%", 100*x)
example <- filter(sampled, place == "Evanston")
stopifnot(nrow(example)==1, nrow(z)==2)
writeLines(c(
  "# Does Chicago predict construction in suburban Cook County?", "",
  "**The construction benchmarks disagree on the size of the gap.** Keep them separate from the zoning checks. See the [six municipal comparisons](cook_zoning_comparison.md) for estimates on matching land.", "",
  "## Can eligible land alone account for more homes than the entire municipality?", "",
  sprintf("In %d of %d reporting areas with predicted activity and Census data, the model exceeds the whole area's 2021–2025 permit count. Together these areas have %.0f predicted by-right homes near transit against %.0f homes permitted across all sites and approval routes. They account for %s of the county's suburban 3–4 story gain.",
    nrow(over), nrow(common), sum(over$baseline), sum(over$total), pct(sum(over$moderate)/regional$net_permits[1])),
  "This flags places to investigate. Expected construction can exceed a realized five-year count, particularly in small markets. Census estimates, boundaries and reporting gaps also matter.", "",
  sprintf("As a stress test, cap each area's baseline at its entire Census count and reduce both gains proportionately there. This moves suburban Cook's moderate gain from %.0f to %.0f and the stronger gain from %.0f to %.0f. Capping only overpredictions biases this check downward, so it is excluded from the forecast.",
    regional$net_permits[1], regional$net_permits[1]-reduction[1], regional$net_permits[2], regional$net_permits[2]-reduction[2]), "",
  "## Where are single-family homes built?", "",
  "Municipality-wide Census Building Permits Survey totals lack site coordinates. We allocate each area's one-unit permits using the share of assessor single-family sites built in 2021–2025 on eligible land. To compare like building sizes, we multiply modeled activity by Chicago's share of by-right homes in one-unit projects in each density band. Suburban approval pathways remain unknown.", "",
  sprintf("For example, Evanston recorded %.0f one-unit permits. Of %.0f assessor sites, %.0f fall on eligible land. Applying that share gives %.1f permits versus %.1f predicted. The gap between sources is itself a warning about this allocation.", example$one, example$houses, example$eligible, example$scaled, example$single), "",
  "| Location evidence | Areas | Predicted | Benchmark | Benchmark / predicted | Mean absolute error per area |",
  "|---|---:|---:|---:|---:|---:|",
  with(checks, sprintf("| %s | %d | %.0f | %.0f | %.2f | %.1f |", sample, areas, predicted, benchmark, ratio, mae)), "",
  "The first row counts assessor sites directly. The third uses only sites sharing a parcel number with a new-building permit issued during the period. The last restricts the second to areas with at least ten one-unit permits and assessor counts within 25% of Census. These illustrative screens change the sample. Missing denominators are excluded.", "",
  "### Ten reporting areas with the most predicted single-family activity in the comparison", "",
  "| Area | All permits, whole area | Predicted all, eligible | Predicted single, eligible | Allocated single, eligible |",
  "|---|---:|---:|---:|---:|",
  with(head(sampled,10), sprintf("| %s | %.0f | %.1f | %.1f | %.1f |", place, total, baseline, single, scaled)), "",
  "## Evanston zoning check", "",
  "Both rows use the same mapped land in populated blocks and hold Chicago coefficients fixed. R1 and R2 use the 5,000+ rate. R3 uses the interpolated rate at 3,500 square feet per home.", "",
  "| Eligibility | Acres | Baseline homes | 3–4 stories, extra net permits | 4–5 stories, extra net permits |",
  "|---|---:|---:|---:|---:|",
  with(z, sprintf("| %s | %.0f | %.1f | %.0f | %.0f |", method, acres, baseline, moderate, strong)), "",
  sprintf("Of the inferred acres, %.0f lie outside R1–R3. The inference misses %.0f acres inside those districts. Using mapped districts reduces the moderate gain by %s. The map is contemporary and includes rights of way. Other districts may also contain eligible sites.",
    sum(cross$acres[!is.na(cross$inferred) & is.na(cross$mapped)]), sum(cross$acres[is.na(cross$inferred) & !is.na(cross$mapped)]), pct(1-z$moderate[2]/z$moderate[1])), "",
  "## Construction already possible through other approvals", "",
  "Chicago projects near transit on land zoned RS in January 2016 provide context for approval routes. The available suburban records do not identify these routes.", "",
  "| Chicago pathway | Projects | Homes |", "|---|---:|---:|",
  with(paths, sprintf("| %s | %d | %.0f |", recode(pathway, by_right = "By right", pd = "Planned development", rezoned = "Rezoned", city_rezoned = "City rezoning"), projects, homes)), "",
  sprintf("Other routes account for %s of these homes. This historical share cannot identify how many future projects would switch routes under the reform. No deduction was applied.", pct(sum(paths$homes[paths$pathway != "by_right"])/sum(paths$homes))), "",
  "See [methods, limitations and replication](../README.md#suburban-cook-validation)."
), file.path(OUT, "cook_validation.md"))
