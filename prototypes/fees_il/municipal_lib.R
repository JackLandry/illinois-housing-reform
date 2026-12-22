# municipal_lib.R -- library for compare_municipal.R (OPTIONAL town-level split of the baseline).
# Split each county/type baseline without changing its total. Places with the
# same name in different counties remain separate, as do Chicago price tiers.
municipal_inputs <- function(counties, places) {
  stopifnot(!anyDuplicated(counties[c("county", "type")]),
            all(is.finite(places$units)), all(places$units >= 0))
  x <- places |> filter(units > 0) |>
    inner_join(counties, by = c("county", "type"), relationship = "many-to-one") |>
    mutate(base = county_base * units / sum(units), .by = c(county, type))
  missing <- counties |> filter(county_base > 0) |>
    anti_join(x, by = c("county", "type"))
  stopifnot(nrow(missing) == 0, near(sum(x$base), sum(counties$county_base)))
  x
}

# Keep the county's permit-weighted mean fixed while introducing local
# variation. A missing local estimate falls back to the county value.
calibrate_local <- function(x, local, county) {
  stopifnot(all(is.finite(county)), all(county > 0))
  x$calibrated <- if_else(is.finite(local) & local > 0, local, county)
  x$target <- county
  x |> mutate(calibrated = calibrated * first(target) / weighted.mean(calibrated, base),
              .by = c(county, type)) |> pull(calibrated)
}
