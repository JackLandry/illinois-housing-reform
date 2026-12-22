# =====================================================================================================
# write_transit_scopes.R -- timing table and write-up for the transit-footprint scenarios
# =====================================================================================================
# PURPOSE: takes the per-footprint estimates from run_transit_scopes.R and scales them by the timing cases (slow, central,
#   fast, immediate) from project_blocks_il.R, then writes the plain-language summary.
# INPUTS: output/transit_scopes.csv (run_transit_scopes.R), output/block_projection_timing.csv (project_blocks_il.R).
# OUTPUTS: output/transit_scope_timing.csv, output/transit_scopes.md.
# PIPELINE: sourced at the end of run_transit_scopes.R; can also be run alone. Not in stage_transit.
# RUN: Rscript prototypes/tod_il/write_transit_scopes.R
# NOTE: the central ramp shares printed in the write-up (3%, 35%, 50%, 84%, 100%) and the 95,947 baseline in a table
#   heading are typed in the text, duplicating assumptions.yml (ramp_cases$upzonings, baseline_permits_per_year x 5).
#   If those change, edit this file too.
# =====================================================================================================
# Compare timing assumptions for incremental permits only. No second completion discount.
suppressPackageStartupMessages(library(tidyverse))
OUT <- "prototypes/tod_il/output"
est <- read_csv(file.path(OUT,"transit_scopes.csv"), show_col_types = FALSE)
crossings <- readRDS("data/cache/tod_il/bus_crossings.rds")
points <- sf::st_coordinates(crossings)
count <- function(n) format(n, big.mark = ",", trim = TRUE)
labels <- c(rail = "Rail only", hubs = "Rail plus bus crossings", full = "Rail, crossings and corridors")
targets <- c("1,000-1,350" = "3–4 stories", "400-700" = "4–5 stories")
# Rounded visual readings of the 2017–21 points in Greenaway-McGrevy and
# Phillips (2023), Figure 6. Ratios describe timing conditional on a response.
profile <- tibble(year = 2017:2021, attached = c(1.2,5.1,7.8,12.2,18), all_units = c(4.6,11.5,15.5,18.3,23.1))
timing <- summarise(profile, across(-year, ~mean(.x)/last(.x)))
# Timing cases from assumptions.yml, as shares of the immediate five-year net permits (project_blocks_il.R writes them).
shares <- read_csv(file.path(OUT,"block_projection_timing.csv"), show_col_types = FALSE) |>
  summarise(p = sum(net_permits), f = sum(net_finished), .by = c(case, target)) |>
  mutate(permit = p / p[case == "immediate"], finished = f / p[case == "immediate"], .by = target) |>
  summarise(permit = mean(permit), finished = mean(finished), .by = case)
stopifnot(all(c("slow", "upzonings", "fast", "immediate") %in% shares$case))
scales <- setNames(shares$permit, shares$case); fin <- setNames(shares$finished, shares$case)
results <- est |> mutate(geography = labels[scope], reform = targets[target],
                         slow = net*scales["slow"], central = net*scales["upzonings"],
                         fast = net*scales["fast"], immediate = net,
                         central_finished = net*fin["upzonings"], immediate_finished = net*fin["immediate"])
write_csv(results,file.path(OUT,"transit_scope_timing.csv"))
fmt <- function(x) format(round(x,-1), big.mark=",", scientific=FALSE, trim=TRUE)
writeLines(c(
  "# Illinois transit upzoning scenarios, 2027–2031", "",
  "All counts are additional homes permitted over 2027–2031 after subtracting demolitions on redevelopment sites. Both reforms allow apartments by right. The moderate policy uses 1,000 square feet of lot area per home and FAR 1.2. The stronger policy uses 400 and FAR 2.0. The model estimates effects using the lot-area groups. It does not estimate a separate FAR effect.", "",
  "## Allowing time for development", "",
  sprintf("The headline (central) case follows the average of two measured permit series after large upzonings, Auckland and São Paulo: %s of the full pace in years one to five. This gives %.0f%% of the permits of an immediate response. The slow and fast columns vary the five-year average (25%% and 75%%). These are assumptions, not confidence limits. A near-zero response remains possible.", paste0(round(100*c(0.0333,0.3467,0.5017,0.8389,1)), "%", collapse = ", "), 100*scales["upzonings"]), "",
  sprintf("Finished homes fall by more than permits, because permits issued late in 2030 or in 2031 finish after the window. At the central timing, %.0f%% of the immediate permits are finished by 2031, against %.0f%% under an immediate response ([timing table](block_projection_summary.md#timing)).", 100*fin["upzonings"], 100*fin["immediate"]), "",
  "| Transit footprint | Reform | Permits, slow (25%) | Permits, central | Permits, fast (75%) | Permits, 100% | Finished, central | Finished, immediate |",
  "|---|---|---:|---:|---:|---:|---:|---:|",
  with(results,sprintf("| %s | %s | %s | **%s** | %s | %s | **%s** | %s |",geography,reform,fmt(slow),fmt(central),fmt(fast),fmt(immediate),fmt(central_finished),fmt(immediate_finished))), "",
  "## Original model with no delay", "",
  "| Transit footprint | Reform | Gross gains | Net gains | Net gain / 95,947 baseline | Density-only 95% range, net |",
  "|---|---|---:|---:|---:|---:|",
  with(results,sprintf("| %s | %s | %s | %s | +%.1f%% | %s to %s |",geography,reform,fmt(gross),fmt(net),pct,fmt(low),fmt(high))), "",
  "The footprints are nested. Rail includes Amtrak and uses a half-mile radius. The second adds a half mile around qualifying bus-route crossings, which may lack a usable transfer. The third adds an eighth mile along frequent bus corridors. Overlaps count once. For partial blocks the model allocates current activity in proportion to retained transit land, including Chicago by-right activity. The full case reproduces the statewide projection. All cases use the same Chicago coefficients, demolition shares and simulation draws.", "",
  sprintf("**Bus crossing check.** We keep every intersection point for each pair of different routes, including junctions with three or more routes. Of %s route-pair points crossing at 30 degrees or more, %s have a qualifying stop on each route within 150 meters of the crossing. That leaves %s of %s distinct coordinates before buffering and clipping to Illinois. Opposite directions can have different coordinates at the same junction. The 150-meter straight-line cutoff is an assumption. It cannot verify pedestrian access, a shared platform or compatible schedules. Shawnee contributes stop buffers only because usable route shapes were unavailable.",
    count(nrow(points)), count(sum(crossings$served)), count(nrow(unique(points[crossings$served,,drop=FALSE]))), count(nrow(unique(points)))), "",
  sprintf("In Auckland, the average estimated annual effect in 2017–21 was approximately %.0f%% of the 2021 effect for attached homes and %.0f%% for all homes. These ratios illustrate the timing of permits in one city. The final year need not represent a mature response.",100*timing$attached,100*timing$all_units), "",
  "See [evidence and limits](../../../docs/transit_response_timing.md), [policy design](../../../docs/transit_policy_and_evidence.md) and the [statewide model](block_projection_summary.md)."
), file.path(OUT,"transit_scopes.md"))
