# =====================================================================================================
# audit_boundary.R -- AUDIT (not part of the live pipeline): effect of changing the "Chicago vs suburb" boundary rule
# =====================================================================================================
# PURPOSE: the headline originally treated whole census TRACTS as "Chicago" or "not". The block model assigns each BLOCK
#   by its Census place. Tracts straddling the city limit therefore changed sides. This audit lists those tracts and
#   shows how much of the change in the headline comes from each kind (Chicago only / Mixed / Outside Chicago), under both
#   the old cutoff and the interpolated density treatment.
# INPUTS: runs project_blocks_il.R in memory and reuses its objects (il, places, chi_raw, infer, expect, extra_net, changes).
# OUTPUT: output/boundary_tracts.csv (one row per affected tract and method); console summary table.
# CHECK built in: the cutoff-method totals must equal the change in block_method_changes between the tract and block rules.
# PIPELINE: NOT in scripts/rebuild.sh. Run after fit_block_model.R: Rscript prototypes/tod_il/audit_boundary.R
# Supports: docs/transit_policy_and_evidence.md and output/block_projection_summary.md ("Boundary and density checks").
# =====================================================================================================
# Run from the repository root after fit_block_model.R. Hold the refitted
# Chicago model fixed and reconstruct the former tract rule from its raw inputs.
invisible(capture.output(source("prototypes/tod_il/project_blocks_il.R", local = TRUE)))
composition <- places |> filter(str_starts(block, "17031")) |>
  mutate(tract = str_sub(block, 1, 11)) |>
  summarise(city_blocks = sum(place_key == "14000"), blocks = n(), .by = tract) |>
  mutate(kind = case_when(city_blocks == 0 ~ "Outside Chicago",
                          city_blocks == blocks ~ "Chicago only", TRUE ~ "Mixed"))
overlap <- chi_raw |> mutate(tract = str_sub(block, 1, 11)) |>
  summarise(zoning_m2 = sum(m2), .by = tract)
delta <- il |> filter(in_chicago != old_city) |> infer() |>
  left_join(composition, by = "tract") |> left_join(overlap, by = "tract")
stopifnot(!anyNA(delta$kind))
by_tract <- map_dfr(c(FALSE, TRUE), function(smooth) {
  expect(delta, smooth) |>
    summarise(eligible = n_distinct(block), acres = sum(m2)/4046.86,
      moderate = extra_net(pick(now, band), ok[1]), strong = extra_net(pick(now, band), ok[2]),
      .by = c(tract, kind, city_blocks, blocks, zoning_m2, in_chicago)) |>
    mutate(method = if (smooth) "Interpolated" else "Cutoff",
           across(c(moderate, strong), ~ if_else(in_chicago, -.x, .x)))
})
summary <- by_tract |> summarise(tracts = n_distinct(tract), across(c(eligible, acres, moderate, strong), sum),
                                .by = c(method,kind))
for (t in c("moderate", "strong")) {
  stopifnot(near(sum(summary[[t]][summary$method=="Cutoff"]), diff(changes[[t]][1:2])))
}
write_csv(by_tract, file.path(OUT,"boundary_tracts.csv"))
print(as.data.frame(summary))
