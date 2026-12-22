library(testthat)
root <- if (dir.exists("prototypes/outcomes_il")) "prototypes/outcomes_il" else ".."
source(file.path(root, "cohort_lib.R"))

test_that("a one-year lag counts the shared pipeline but not late reform permits", {
  base <- data.frame(permit_year = 0:5, type = "single", permits = 100,
                     months = 12, ever_completed = 1)
  reform <- transform(base[base$permit_year > 0, ], permits = 20)
  expect_equal(sum(cohort_completions(base)$completions), 500)
  expect_equal(sum(cohort_completions(reform)$completions), 80)
  expect_equal(sum(cohort_completions(base)$completions) +
                 sum(cohort_completions(reform)$completions), 580)
})

test_that("fractional lags split cohorts at year boundaries and respect buildout", {
  cohort <- data.frame(permit_year = 0, type = "multi", permits = 120,
                       months = 18, ever_completed = 0.8)
  result <- cohort_completions(cohort)
  expect_equal(result$completions, c(48, 48, 0, 0, 0))
  expect_error(cohort_completions(transform(cohort, ever_completed = 1.1)))
})

test_that("a constant pipeline reproduces the steady-pipeline shortcut", {
  cohorts <- expand.grid(permit_year = -1:5, type = c("single", "multi"))
  cohorts$permits <- ifelse(cohorts$type == "single", 100, 200)
  cohorts$months <- ifelse(cohorts$type == "single", 9.1, 17.2)
  cohorts$ever_completed <- ifelse(cohorts$type == "single", 0.98, 0.9)
  expect_equal(sum(cohort_completions(cohorts)$completions), 5 * (100 * 0.98 + 200 * 0.9))
})
