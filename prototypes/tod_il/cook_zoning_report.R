# =====================================================================================================
# cook_zoning_report.R -- helper sourced by compare_cook_zoning.R: gain under mapped vs inferred zoning
# =====================================================================================================
# PURPOSE: recomputes the statewide formulas (expect(), extra_net() from project_blocks_il.R) on the six municipalities under
#   several zoning treatments: "production" (headline), "coarse", "common" (inferred, same land as the map), "mapped" (real map),
#   "expanded" (mapped band applied to the whole block), "skokie_threshold" (Skokie R2 treated as 5,000 sq ft per home).
# OUTPUTS: output/cook_zoning_comparison.csv, cook_zoning_scenarios.csv, cook_evanston_zoning.csv; then sources write_cook_zoning.R.
# PIPELINE: not run directly and not in scripts/rebuild.sh. Needs objects from compare_cook_zoning.R in memory.
# =====================================================================================================
# Called from compare_cook_zoning.R. Reuse production baseline and net functions.
summarize_gain <- function(d, method) {
  d |> summarise(acres = sum(m2)/4046.86, baseline = sum(now),
    moderate = extra_net(pick(now, band), ok[1]), strong = extra_net(pick(now, band), ok[2]),
    .by = place_key) |> mutate(method = method)
}
evaluate <- function(d, method) {
  d |> filter(!is.na(sf_home)) |> mutate(m2 = area) |> expect() |> summarize_gain(method)
}
results <- bind_rows(
  summarize_gain(inner_join(cook, pl, by = "block"), "production"),
  summarize_gain(expect(inferred, FALSE), "coarse"),
  evaluate(mutate(pieces, sf_home = inferred), "common"),
  evaluate(mutate(pieces, sf_home = mapped), "mapped"),
  evaluate(mutate(pieces, sf_home = mapped, area = area * m2 / covered), "expanded"),
  evaluate(mutate(pieces, sf_home = if_else(place_key == "70122" & code == "R2", 5000, mapped)), "skokie_threshold")
)
print(as_tibble(results),n=30)
write_csv(results, file.path(OUT,"cook_zoning_comparison.csv"))
write_csv(results |> filter(place_key == "24582", method %in% c("common","mapped")) |>
            mutate(method = recode(method, common = "Inferred", mapped = "Mapped")) |> select(-place_key),
          file.path(OUT, "cook_zoning_scenarios.csv"))
write_csv(read_csv(file.path(OUT, "cook_zoning_overlap.csv"), col_types = cols(place_key = "c")) |>
            filter(place_key == "24582") |> summarise(acres = sum(acres), .by = c(inferred, mapped)),
          file.path(OUT,"cook_evanston_zoning.csv"))
source("prototypes/tod_il/write_cook_zoning.R", local = TRUE)
