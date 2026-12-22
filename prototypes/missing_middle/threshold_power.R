# EXPLORATORY / ILLUSTRATIVE — outside the canonical rebuild; supports linked research notes.
# Purpose: Calculate detectable effects for the Portland parcel-threshold sample.
# Inputs (observed/estimated/assumed): Estimated event rates and sample-size inputs; power target and relative-risk grid are assumptions.
# Outputs: Threshold power results/diagnostic output.
# Pipeline position: no automatic rebuild stage; run manually to reproduce the linked exploratory analysis.
# Documentation: threshold_results.md; see prototypes/missing_middle/README.md for dependencies and order.
# Run from repository root: Rscript prototypes/missing_middle/threshold_power.R

# Exact conditional two-sided equal-tail Poisson rate test, averaged over total events.
counts <- read.csv("prototypes/missing_middle/threshold_counts.csv")
x <- subset(counts, width == 250 & buffer == 0 & sample == "SFR" & zone == "pooled")
n0 <- x$sites[x$side == "below"]
n1 <- x$sites[x$side == "above"]
stopifnot(n0 == 3122, n1 == 3666, sum(x$IN_pre) == 3)
power_at <- function(rate, rr) {
  lambda <- rate * (n0 + rr*n1)
  k <- 0:qpois(1 - 1e-12, lambda)
  p <- n1/(n0 + n1)
  alt <- rr*n1/(n0 + rr*n1)
  low <- qbinom(.025, k, p) - 1
  high <- qbinom(.975, k, p)
  sum(dpois(k, lambda) * (pbinom(low, k, alt) + pbinom(high, k, alt, lower.tail=FALSE)))
}
for (rate in c(.0002, sum(x$IN_pre)/sum(x$sites), .001)) {
  rr <- uniroot(function(r) power_at(rate,r) - .8, c(1,100))$root
  print(c(baseline_per_1000=1000*rate, power_50pct=power_at(rate,1.5),
          power_double=power_at(rate,2), rr80=rr, additional_per_1000=1000*rate*(rr-1)))
}
print(c(upper_per_1000=1000*(1-.05^(1/n1))))
