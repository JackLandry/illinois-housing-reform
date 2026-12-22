# Copied in logic from prototypes/completion_timing/timing_lib.R (original not modified); build times are passed in.
between_01 <- function(x) all(x >= 0 & x <= 1)
ramp_by_year <- function(w, months, ever, step = 0.01) {
  stopifnot(length(w) == 5, all(w >= 0), months >= 0, between_01(ever))
  s <- seq(step / 2, 60, by = step)
  rate <- w[ceiling(s / 12)] / 12 * step
  done <- ceiling((s + months) / 12)
  tibble::tibble(year = 1:5, permits = w, finished = purrr::map_dbl(1:5, \(t) sum(rate[done == t]) * ever))
}
# Returns permit_share (permits by year 5 relative to full pace) and finished_share, per building type.
ramp_shares_by_type <- function(w, bt) {
  purrr::set_names(purrr::map(seq_len(nrow(bt)), \(i) {
    y <- ramp_by_year(w, bt$months[i], bt$ever_completed[i])
    c(permit_share = sum(y$permits) / 5, finished_share = sum(y$finished) / 5)
  }), bt$type)
}
