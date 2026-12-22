# cohort_lib.R -- turns permit cohorts into completions by outcome year (pure function, tested)
# Used by prototypes/outcomes_il/outcomes.R; tests in prototypes/outcomes_il/tests.
#
# Input `cohorts`, one row per permit year and building type:
#   permit_year     1 = first outcome year; 0 or negative = permitted before the window
#   permits         units permitted that year (OBSERVED or ASSUMED, labelled by the caller)
#   months          permit-to-completion lag for that building type (ESTIMATED upstream)
#   ever_completed  share of permits ever finished, 0 to 1 (ESTIMATED upstream)
# Output: the same rows crossed with completion_year 1..`years`, plus `completions`.
#
# Worked example: 120 permits in permit_year 1, months = 18, ever_completed = 0.9. Permits are
# spread evenly through months 0-12, so they finish evenly over months 18-30. Completion year 2
# covers months 12-24, which overlaps 6 of those 12 months, so year 2 gets 120 * 0.9 * 6/12 = 54
# completions; year 3 (months 24-36) overlaps the other 6, another 54.
#
# Permits in each calendar year are spread uniformly through that year. A fixed
# permit-to-completion lag shifts that interval into the completion calendar.
cohort_completions <- function(cohorts, years = 5) {
  required <- c("permit_year", "type", "permits", "months", "ever_completed")
  stopifnot(all(required %in% names(cohorts)), nrow(cohorts) > 0,
            all(is.finite(cohorts$permit_year)), all(cohorts$permit_year == floor(cohorts$permit_year)),
            all(is.finite(cohorts$permits) & cohorts$permits >= 0),
            all(is.finite(cohorts$months) & cohorts$months >= 0),
            all(is.finite(cohorts$ever_completed) & cohorts$ever_completed >= 0 & cohorts$ever_completed <= 1),
            length(years) == 1, years >= 1, years == floor(years))
  tidyr::crossing(cohorts, completion_year = seq_len(years)) |>
    dplyr::mutate(
      permit_start = (permit_year - 1) * 12,
      finished_start = permit_start + months,
      overlap_months = pmax(0, pmin(finished_start + 12, completion_year * 12) -
                              pmax(finished_start, (completion_year - 1) * 12)),
      completions = permits * ever_completed * overlap_months / 12
    ) |>
    dplyr::select(-permit_start, -finished_start)
}
