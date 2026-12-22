# From repo root after run_fees.R. See docs/fee_tax_swap.md.
suppressPackageStartupMessages(library(tidyverse))
out <- "prototypes/fees_il/output"
a <- yaml::read_yaml("prototypes/fees_il/assumptions.yml")
read_input <- function(path) read_csv(path, col_types = cols(county = "c"))
h <- read_input("prototypes/cost_gap_il/output/il_tract_cost_gap.csv")
stock <- sum(h$hu_2026, na.rm = TRUE)
bases <- h |>
  mutate(v = if_else(median_value_acs > 0, median_value_acs, NA_real_),
         v = coalesce(v, median(v, na.rm = TRUE)), .by = county) |>
  summarise(roll = sum(v * coalesce(hu_2026, 0)), .by = county)
d <- read_input(file.path(out, "by_county.csv")) |>
  filter(base > 0) |>
  mutate(done = completed / net, county_base = sum(base), .by = county) |>
  left_join(bases, by = "county")
stopifnot(all(d$roll > 0), all(between(d$done, 0, 1)), all(bases$roll > 0))
print(sum(bases$roll))

simulate <- function(cut, pool, scale = 1, owner = .05, capitalization = 1) {
  # Annual gross levy per dollar of original value. Reassess after capitalization.
  levy <- cut / 5 * switch(pool, none = 0, state = sum(d$base) / sum(bases$roll),
                           county = d$county_base / d$roll) / scale
  yield <- if_else(d$type == "single", owner, a$cap_rate) + .022
  haircut <- capitalization * levy / yield
  stopifnot(all(haircut < 1))
  # p is the change in housing service prices before tax capitalization.
  # Fixed dollar levy per original property implies V'/V = p - haircut.
  permits <- function(p) d$base * d$pace *
    ((p - haircut + cut / d$value)^d$elasticity - 1)
  balance <- function(p) sum(permits(p) * (1 - d$demo_rate) * d$done) +
    stock * (1 - p^(-a$feedback$demand))
  p <- uniroot(balance, c(.8, 1.2), tol = 1e-12)$root
  gross <- permits(p)
  net <- gross * (1 - d$demo_rate)
  if (cut == 25000 && pool == "none") stopifnot(max(abs(gross - d$gross)) < .001)
  rate <- levy / (p - haircut)
  stopifnot(all(abs(rate * (p - haircut) - levy) < 1e-10))
  tibble(cut, pool, scale, owner, capitalization,
         annual_millions = if (pool == "none") 0 else sum(d$base)*cut/5e6,
         max_bp = max(rate)*1e4,
         single_loss = weighted.mean((d$value * haircut)[d$type == "single"], d$base[d$type == "single"]),
         multi_loss = weighted.mean((d$value * haircut)[d$type == "multi"], d$base[d$type == "multi"]),
         gross = sum(gross), net = sum(net), finished = sum(.env$net * d$done))
}
results <- bind_rows(
  crossing(cut = c(5000, 25000), pool = c("none", "state", "county")) |> pmap_dfr(simulate),
  simulate(25000, "state", .5), simulate(25000, "state", 1.5),
  simulate(25000, "state", owner = .03), simulate(25000, "state", capitalization = .5),
  simulate(25000, "state", capitalization = 0))
stopifnot(all(results$finished <= results$net), abs(results$net[5] - tail(results$net, 1)) < .001)
print(as.data.frame(results))
write_csv(results, file.path(out, "tax_swap.csv"))
