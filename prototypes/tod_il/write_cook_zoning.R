# =====================================================================================================
# write_cook_zoning.R -- helper sourced by cook_zoning_report.R: renders output/cook_zoning_comparison.md
# =====================================================================================================
# PURPOSE: turns the aggregate CSVs (cook_zoning_comparison/coverage.csv) and data/cook_zoning_sources.csv into the six-suburb
#   markdown table. Text only; no estimation, so it can be rerun without the GIS overlay. Hard-coded prose figures in the Skokie
#   paragraph (4,800 sq ft per home; 92%/8% weights) are copied from the rate model and must be updated by hand if it is refit.
# PIPELINE: NOT in scripts/rebuild.sh. RUN directly: Rscript prototypes/tod_il/write_cook_zoning.R
# =====================================================================================================
# Render from the aggregate outputs without requiring a fresh GIS overlay.
suppressPackageStartupMessages(library(tidyverse))
OUT <- "prototypes/tod_il/output"
read_zoning <- function(stem) read_csv(file.path(OUT, paste0("cook_zoning_", stem, ".csv")),
  col_types = cols(place_key = "c"))
r <- read_zoning("comparison")
places <- read_csv("prototypes/tod_il/data/cook_zoning_sources.csv", col_types = cols(.default = "c")) |> filter(place_key %in% c("02154","82075","70122","57875","54885","24582")) |> select(place_key, name, url)  # the six audited towns; wider set: compare_suburban_zoning.R
d <- r |> pivot_wider(names_from = method, values_from = c(acres, baseline, moderate, strong)) |>
  inner_join(read_zoning("coverage"), by = "place_key") |> inner_join(places, by = "place_key") |> arrange(name)
stopifnot(nrow(d)==6, !anyNA(d), !anyDuplicated(r[c("place_key","method")]))
steps <- c(production = "Current suburban projection", coarse = "Block boundaries with the old density cutoff",
  common = "Inferred districts on mapped land", mapped = "Municipal districts on mapped land",
  skokie_threshold = "Municipal districts with Skokie R2 moved up to 5,000",
  expanded = "Mapped shares extended within each block")
totals <- r |> summarise(across(c(acres, baseline, moderate, strong), sum), .by = method) |>
  arrange(match(method, names(steps)))
pct <- function(a,b) sprintf("%+.2f%%", 100*(sum(a)/sum(b)-1))
writeLines(c(
  "# Six suburban Cook County zoning comparisons", "",
  with(d, sprintf("Using municipal zoning on the same land changes eligible acreage by **%s**, the moderate gain by **%s** and the stronger gain by **%s**. The district maps are a check on the statewide proxy. They are not used to set the headline.", pct(acres_mapped, acres_common), pct(moderate_mapped, moderate_common), pct(strong_mapped, strong_common))), "",
  "## Comparing the same land", "",
  "Both estimates use 2020 municipal boundaries and only land covered by a district polygon. Each pair goes from zoning inferred from existing housing density to zoning taken from the local map. Gains are five-year net additional homes permitted, after estimated demolitions. Coverage is the share of transit land in populated blocks with a mapped district of any kind.", "",
  "| Municipality | Coverage | Eligible acres | 3–4 story gain | Change | 4–5 story gain |",
  "|---|---:|---:|---:|---:|---:|",
  with(d, sprintf("| %s | %.1f%% | %.0f → %.0f | %.1f → %.1f | %+.1f%% | %.1f → %.1f |", name, 100*covered/acres,
    acres_common, acres_mapped, moderate_common, moderate_mapped, 100*(moderate_mapped/moderate_common-1), strong_common, strong_mapped)),
  with(d, sprintf("| **Six suburbs** | %.1f%% | %.0f → %.0f | %.1f → %.1f | %s | %.1f → %.1f |", 100*sum(covered)/sum(acres), sum(acres_common), sum(acres_mapped), sum(moderate_common), sum(moderate_mapped), pct(moderate_mapped, moderate_common), sum(strong_common), sum(strong_mapped))), "",
  "## Why the totals move", "",
  "The first two rows use the corrected block boundaries and compare interpolation with the old cutoff. Rows three and four compare the same mapped footprint. The last two rows each vary one assumption from the fourth row.", "",
  "| Six suburbs combined | Eligible acres | Expected by-right homes | 3–4 story gain | 4–5 story gain |",
  "|---|---:|---:|---:|---:|",
  with(totals, sprintf("| %s | %.0f | %.1f | %.1f | %.1f |", steps[method], acres, baseline, moderate, strong)), "",
  with(filter(d, name == "Skokie"), sprintf("**Skokie.** R2 requires 4,800 square feet per home. The model gives 92%% weight to the 5,000 rate and 8%% to the 2,500 rate. Moving R2 into the 5,000+ group changes the local moderate gain from %.1f to %.1f and the stronger gain from %.1f to %.1f, with exactly the same eligible acres.", moderate_mapped, moderate_skokie_threshold, strong_mapped, strong_skokie_threshold)), "",
  with(filter(d, name == "Oak Park"), sprintf("**Oak Park.** The map leaves %.0f acres uncovered. Extending observed zoning shares to unmapped portions of the same blocks changes the local moderate gain from %.1f to %.1f. Neither assumption identifies what can be built in those gaps.", acres-covered, moderate_mapped, moderate_expanded)), "",
  with(d, sprintf("**City limits.** Using municipal block codes restored %.0f transit acres in Park Ridge and %.0f in Oak Park to the suburban screen before density eligibility. The old rule excluded whole tracts touched by Chicago zoning.", chicago_tract[name=="Park Ridge"], chicago_tract[name=="Oak Park"])), "",
  "The six places are a selected sample. District maps do not establish a causal construction response.", "",
  "See [methods and municipal sources](../README.md#six-suburban-zoning-maps) and the [county construction checks](cook_validation.md)."
), file.path(OUT, "cook_zoning_comparison.md"))
