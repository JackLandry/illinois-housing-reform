library(testthat)
suppressPackageStartupMessages(library(tidyverse))
cook_out <- if (dir.exists("prototypes/tod_il")) "prototypes/tod_il/output" else "../output"
cook_csv <- function(name) {
  path <- file.path(cook_out, paste0("cook_", name, ".csv"))
  skip_if_not(file.exists(path), "optional suburban validation not built")
  read_csv(path, show_col_types = FALSE)
}

test_that("municipal comparisons align the numerator and denominator", {
  x <- cook_csv("municipal_validation")
  expect_false(anyDuplicated(x$place_key) > 0)
  expect_true(all(x$eligible_matched <= pmin(x$matched, x$eligible)))
  expect_true(all(x$eligible <= x$houses & x$single <= x$baseline))
  expect_equal(x$scaled, x$one * x$eligible / na_if(x$houses, 0))
  expect_equal(x$scaled_matched, x$one * x$eligible_matched / na_if(x$matched, 0))
  d <- filter(x, baseline > 0, is.finite(scaled))
  checks <- cook_csv("transfer_checks")
  expect_equal(checks$ratio[2], sum(d$scaled)/sum(d$single))
  expect_equal(checks$areas[2], nrow(d))
})

test_that("mapped and inferred eligibility reconcile to the overlay", {
  x <- cook_csv("evanston_zoning")
  z <- cook_csv("zoning_scenarios")
  # Water clipping and slivers at city boundaries can change the covered area slightly.
  expect_equal(z$acres[z$method == "Mapped"], sum(x$acres[!is.na(x$mapped)]))
  expect_equal(z$acres[z$method == "Inferred"], sum(x$acres[!is.na(x$inferred)]), tolerance = .01)
  expect_true(all(z$strong > z$moderate & z$moderate > 0))
})

test_that("six municipal overlays use equal land and preserve the cutoff sensitivity", {
  x <- cook_csv("zoning_comparison")
  overlap <- cook_csv("zoning_overlap")
  coverage <- cook_csv("zoning_coverage")
  expect_equal(nrow(coverage), 6L)
  expect_true(all(coverage$covered <= coverage$acres + .01))
  expect_equal(nrow(distinct(x, place_key, method)), 36L)
  areas <- overlap |> summarise(common = sum(acres[!is.na(inferred)]),
                                mapped = sum(acres[!is.na(mapped)]),
                                covered = sum(acres), .by = place_key)
  z <- x |> select(place_key, method, acres) |> pivot_wider(names_from = method, values_from = acres) |>
    left_join(areas, by = "place_key", suffix = c("", "_overlay"))
  expect_equal(z$common, z$common_overlay)
  expect_equal(z$mapped, z$mapped_overlay)
  expect_equal(z$mapped, z$skokie_threshold)
  # production applies the map-eligibility share, so it uses no more land than the unscaled cutoff run
  expect_true(all(z$production <= z$coarse + .01))
  expect_true(all(z$mapped <= z$covered + .01))
  expect_true(all(x$baseline >= 0 & x$strong >= x$moderate))
  unchanged <- x |> filter(place_key != "70122", method %in% c("mapped", "skokie_threshold"))
  expect_equal(nrow(distinct(unchanged, place_key, moderate, strong)), 5L)
})

test_that("interpolation preserves exposure and is continuous at 5,000", {
  source(file.path(dirname(cook_out), "block_places.R"), local = TRUE)
  d <- tibble(block = 1:6, sf_home = c(2500,3500,4800,4999,5000,7200), m2 = 100)
  s <- split_density(d)
  x <- s |> summarise(area = sum(m2), large = sum(weight[band == "5,000+"]), .by = block) |> arrange(block)
  expect_equal(x$area, d$m2)
  expect_equal(x$large, c(0,.4,.92,.9996,1,1))
  expect_equal(nrow(split_density(d, FALSE)), nrow(d))
  expect_error(split_density(mutate(d, sf_home = 2400)))
})

test_that("the comparison uses the same suburban blocks as the production model", {
  x <- cook_csv("zoning_comparison") |> filter(method == "production")
  p <- cook_csv("municipal_validation") |> semi_join(x, by = "place_key")
  expect_equal(nrow(p), 6L)
  for (v in c("baseline","moderate","strong")) {
    expect_equal(x[[v]], p[[v]][match(x$place_key,p$place_key)])
  }
  expect_false("14000" %in% cook_csv("municipal_validation")$place_key)
})
