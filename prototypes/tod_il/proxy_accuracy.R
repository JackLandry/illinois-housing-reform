# proxy_accuracy.R -- how often does the density proxy's band match the mapped zoning band, on the same land?
# Runs compare_suburban_zoning.R in memory, then tabulates `pieces` (transit land by block x zoning code).
suppressWarnings(invisible(capture.output(source("prototypes/tod_il/compare_suburban_zoning.R", local = TRUE))))
band <- \(x) case_when(is.na(x) ~ "excluded/none", x >= 5000 ~ "5,000+", TRUE ~ "<5,000 (2,500-4,999)")
p <- pieces |> mutate(proxy = band(inferred), map = band(sf_home), acres = area / AC,
                      kind = case_when(proxy == map ~ "agree", is.na(inferred) & !is.na(sf_home) ~ "proxy drops, map allows",
                                       !is.na(inferred) & is.na(sf_home) ~ "proxy eligible, map excludes", TRUE ~ "both eligible, different band"))
cat("\n== Share of transit acres by agreement ==\n")
print(p |> summarise(acres = sum(acres), .by = kind) |> mutate(share = acres / sum(acres)) |> arrange(desc(acres)))
cat("\n== Confusion matrix (acres): rows = proxy, cols = map ==\n")
print(p |> summarise(acres = round(sum(acres)), .by = c(proxy, map)) |> pivot_wider(names_from = map, values_from = acres, values_fill = 0))
cat("\n== Among land BOTH treat as eligible: exact-band hit rate ==\n")
both <- filter(p, !is.na(inferred), !is.na(sf_home))
print(both |> summarise(total = sum(acres), hit = sum(acres[proxy == map]) / sum(acres)))
cat("\n== Permit-weighted error by town (strong, same land) ==\n")
print(read_csv(file.path(OUT, "suburban_zoning_comparison.csv"), show_col_types = FALSE) |>
        summarise(inferred = sum(permits_strong_inferred), mapped = sum(permits_strong_mapped)) |> mutate(ratio = mapped / inferred))
cat("\nTown-level ratios (mapped/inferred):\n")
print(read_csv(file.path(OUT, "suburban_zoning_comparison.csv"), show_col_types = FALSE) |>
        transmute(place, county, inferred = permits_strong_inferred, mapped = permits_strong_mapped, ratio = mapped / inferred) |> arrange(ratio), n = 30)
