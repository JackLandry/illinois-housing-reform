# compare_elasticity.R -- OPTIONAL (not in stage_fees). Compares the fee cut ($25,000 = 50% of $50,000) under other
#   elasticity values with the main run; reads output/land_by_county.csv and sensitivity.csv from run_fees.R.
# Run: Rscript prototypes/fees_il/compare_elasticity.R after run_fees.R.
# Run from the repository root after run_fees.R. Uses the challenge's 50% cut.
suppressPackageStartupMessages(library(tidyverse))
source("prototypes/fees_il/fees_lib.R")
source("prototypes/completion_timing/timing_lib.R")
out <- "prototypes/fees_il/output"
d <- read_csv(file.path(out, "land_by_county.csv"), show_col_types = FALSE)
reference <- read_csv(file.path(out, "sensitivity.csv"), show_col_types = FALSE)
assumptions <- yaml::read_yaml("prototypes/fees_il/assumptions.yml")
fee_types <- mutate(build_times(), type = recode(type, one = "single")) |>
  filter(type %in% c("single", "multi"))
timing <- ramp_shares_by_type(unlist(assumptions$timing$cases[[assumptions$timing$central]]), fee_types)
pace <- map_dbl(timing, "permit_share")
# overlap = fraction of the lot-based discount already in the price response.
# offset = additional policy-specific charge as a fraction of the statutory cut.
simulate <- function(e, overlap, offset = 0) {
  effective <- (1 - offset) * (d$share + overlap * (1 - d$share))
  estimate_fees(d, 50000, .5, effective, e, d$demo_rate,
                pace = unname(pace[d$type])) |> fee_totals()
}
grid <- expand_grid(e = c(1, 1.75, 2, 3), overlap = c(0, .5, 1)) |>
  mutate(results = map2(e, overlap, simulate)) |> unnest(results)
for (i in 0:1) {
  expected <- reference |> filter(scenario == c("Former land-price model (fixed prices)", "Full saving everywhere (benchmark)")[i + 1])
  actual <- simulate(2, i)
  stopifnot(nrow(expected) == 1, near(actual$gross, expected$gross),
            near(actual$net, expected$net), near(actual$loss, expected$loss, tol = .01))
}
target <- simulate(2, 0)$net
equivalent <- uniroot(\(e) simulate(e, 1)$net - target, c(0, 2), tol = 1e-9)$root
stopifnot(abs(simulate(equivalent, 1)$net - target) < .01, simulate(2, 1, 1)$gross == 0)
n <- scales::label_comma(accuracy = 1)
rows <- grid |> select(e, overlap, net) |> pivot_wider(names_from = overlap, values_from = net)
writeLines(c("# Fee cuts and the price response", "",
  "Additional Illinois units permitted over 2027–2031 after replacements, at fixed buyer prices and the central response ramp. Each column assumes a different fraction of the land and zoning discount is already captured by the elasticity. The middle column halves each local discount before applying the elasticity.", "",
  "| Elasticity | No overlap (former land model) | Half overlap | Full overlap (full saving) |",
  "|---:|---:|---:|---:|",
  sprintf("| %g | %s | %s | %s |", rows$e, n(rows[['0']]), n(rows[['0.5']]), n(rows[['1']])), "",
  sprintf("With the entire $25,000 saving, an elasticity of %.3f reproduces the former net total of %s. This equivalence holds for the statewide net count at this cut only.", equivalent, n(target)), "",
  sprintf("With full overlap and elasticity 2, a hypothetical $10,000 replacement charge reduces the incentive to $15,000 and gives %s net units. The statutory fee still falls by $25,000. This test counts units only.", n(simulate(2, 1, .4)$net)), "",
  "These are assumptions, without probability weights. See the [evidence review](../../../docs/fee_cut_elasticity_and_implementation.md#how-much-of-a-fee-cut-helps-construction) and [calculation](../compare_elasticity.R)."),
  file.path(out, "elasticity_comparison.md"))
