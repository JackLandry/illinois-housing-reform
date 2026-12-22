# Copied unchanged in logic from prototypes/outcomes_il/cohort_lib.R (original not modified).
# Permits in each calendar year are spread uniformly through that year. A fixed
# permit-to-completion lag shifts that interval into the completion calendar.
cohort_completions <- function(cohorts, years = 5) {
  required <- c("permit_year", "type", "permits", "months", "ever_completed")
  stopifnot(all(required %in% names(cohorts)), nrow(cohorts) > 0,
            all(is.finite(cohorts$permits) & cohorts$permits >= 0),
            all(is.finite(cohorts$months) & cohorts$months >= 0),
            all(is.finite(cohorts$ever_completed) & cohorts$ever_completed >= 0 & cohorts$ever_completed <= 1))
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
