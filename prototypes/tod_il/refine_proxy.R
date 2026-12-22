# refine_proxy.R -- can block characteristics predict which "eligible" proxy land the real zoning maps exclude?
# The proxy keeps every block with >= 2,500 sq ft of land per home, including blocks with 50,000+ sq ft per home (parks, industry,
# campuses). The maps show 25% of proxy-eligible acres are excluded. This script fits P(eligible | block features) on the reviewed
# towns and tests it with leave-one-TOWN-out cross-validation, so each town is predicted by a model that never saw it.
# Run: Rscript prototypes/tod_il/refine_proxy.R   (runs compare_suburban_zoning.R in memory first, ~3 min)
suppressWarnings(invisible(capture.output(source("prototypes/tod_il/compare_suburban_zoning.R", local = TRUE))))

# One row per populated transit block in a reviewed town. frac = share of the mapped transit land the map treats as eligible.
blk <- pieces |> summarise(covered = first(covered), eligible = sum(area[!is.na(sf_home)]), .by = block) |>
  mutate(frac = pmin(1, eligible / covered)) |>
  left_join(select(area_data, block, place_key, homes20, land, m2, value), by = "block") |>
  mutate(sf_raw = 0.75 * land * SF_PER_M2 / homes20, lsf = log(sf_raw), lhomes = log(homes20), tshare = m2 / land, lval = log(value),
         dense = sf_raw < 2500)
blk <- blk |> filter(!dense)   # the proxy drops these blocks anyway
form <- frac ~ lsf + I(lsf^2) + lhomes + tshare + lval
fit_p <- \(d) suppressWarnings(glm(form, family = quasibinomial, data = d, weights = covered))

# Leave-one-town-out predictions
towns <- unique(blk$place_key)
blk$p_hat <- NA_real_
for (t in towns) { tr <- filter(blk, place_key != t); blk$p_hat[blk$place_key == t] <- predict(fit_p(tr), newdata = filter(blk, place_key == t), type = "response") }
blk <- mutate(blk, p_rule = if_else(sf_raw > 15000, 0, 1))   # simple alternative: drop blocks with > 15,000 sq ft of land per home

value_blocks <- function(scale_col) {
  d <- area_data |> semi_join(blk, by = "block") |> left_join(select(blk, block, covered, p_hat, p_rule), by = "block") |>
    mutate(m2 = covered * if (scale_col == "none") 1 else .data[[scale_col]]) |> infer() |> expect()
  gain(d, "place_key")
}
cmp <- bind_rows(value_blocks("none") |> mutate(method = "proxy (current)"), value_blocks("p_rule") |> mutate(method = "rule: drop >15,000 sf/home"),
                 value_blocks("p_hat") |> mutate(method = "regression (leave-one-town-out)")) |>
  select(place_key, method, strong) |>
  left_join(same_land |> filter(method == "mapped") |> summarise(mapped = sum(strong), .by = place_key), by = "place_key")
score <- cmp |> mutate(err = strong - mapped, ae = abs(err), ape = abs(err) / mapped) |>
  summarise(total_strong = sum(strong), mapped_total = sum(mapped), total_bias_pct = 100 * (sum(strong) / sum(mapped) - 1),
            mean_abs_town_error_pct = 100 * mean(ape), worst_town_error_pct = 100 * max(ape), .by = method)
cat("\n== Accuracy against the mapped result, 17 towns (strong policy, same land) ==\n"); print(score)
write_csv(score, file.path(OUT, "proxy_refinement_scores.csv"))
write_csv(cmp |> pivot_wider(names_from = method, values_from = strong) |> left_join(names_tbl |> select(place_key, place), by = "place_key"),
          file.path(OUT, "proxy_refinement_by_town.csv"))
final <- fit_p(blk); cat("\nFinal coefficients (all towns):\n"); print(round(coef(final), 3))
# The headline (project_blocks_il.R) reads these coefficients, so they are tracked in git. The fit does not depend on the headline
# (it uses only block features and the maps), so re-running this script reproduces the same file.
write_csv(enframe(coef(final), "term", "estimate"), "prototypes/tod_il/data/proxy_eligibility_coefs.csv")
