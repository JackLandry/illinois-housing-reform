# Annual net changes for results_table.R. Use the same timing inputs as the
# scenario models. Market factors apply to permits and completions separately.
source("prototypes/completion_timing/timing_lib.R")

annual_reforms <- function(totals, baseline, years) {
  bt <- build_times()
  fee <- yaml::read_yaml("prototypes/fees_il/assumptions.yml")$timing
  tod <- yaml::read_yaml("prototypes/tod_il/assumptions.yml")$extrapolation
  cost <- unlist(fee$cases[[fee$central]])
  zoning <- unlist(tod$ramp_cases[[tod$ramp_case]])
  path <- function(ramp, kind) {
    b <- filter(bt, type == kind)
    ramp_by_year(ramp, b$months, b$ever_completed) |>
      transmute(p = permits / sum(permits), f = finished / sum(permits))
  }
  transit <- path(zoning, "multi")
  adu <- jsonlite::fromJSON("prototypes/adu_uptake_benchmarks/output/statewide_scenarios.json")$scenarios
  fees <- read_csv("prototypes/fees_il/output/fee_range.csv", show_col_types = FALSE)
  parking <- read_csv("prototypes/parking_il/output/annual_inputs.csv", show_col_types = FALSE) |>
    mutate(type = recode(type, large = "multi")) |>
    group_by(case) |>
    group_modify(\(d, key) pmap(d, \(type, cost_channel, density_channel)
      path(cost, type) * cost_channel + path(zoning, type) * density_channel) |> reduce(\(a,b) a + b)) |>
    ungroup()
  mm <- "prototypes/missing_middle/statewide/output/policy_"
  middle <- read_csv(paste0(mm, "annual.csv"), show_col_types = FALSE) |>
    inner_join(read_csv(paste0(mm, "range.csv"), show_col_types = FALSE),
               by = c("scenario", "max_units"), relationship = "many-to-one", suffix = c("", "_total")) |>
    arrange(year)
  limits <- c("Up to two homes" = 2, "Up to four homes" = 4, "Up to six homes" = 6)

  profile <- function(reform, setting, case) {
    switch(reform,
      "ADUs" = tibble(p = adu[[case]]$permits, f = adu[[case]]$completions),
      "Transit-oriented density (4-5 stories)" = transit,
      "Parking reduction" = filter(parking, .data$case == .env$case) |> select(p, f),
      "Development fees ($25,000 cut)" = {
        w <- fees$w_permits[fees$case == case]
        path(cost, "one") * w + path(cost, "multi") * (1 - w)
      },
      "Missing Middle (up to six homes)" = {
        d <- filter(middle, max_units == limits[[setting]], endpoint == case)
        stopifnot(all(d$year == years), abs(sum(d$net_stock_change) - d$net_finished_change[1]) < 1e-6)
        stopifnot(abs(sum(d$net_permit_change) - d$net_permit_change_total[1]) < 1e-6)
        # Permits follow the policy rollout and rising builder uptake. The net stock series already
        # deducts demolitions and forgone completions.
        tibble(p = d$net_permit_change, f = d$net_stock_change)
      },
      stop("Missing annual profile for ", reform))
  }

  totals |>
    mutate(rows = pmap(list(reform, setting, case), profile)) |>
    select(-year, -starts_with("baseline_net_")) |>
    mutate(year = list(as.character(years))) |>
    unnest(c(rows, year)) |>
    left_join(select(baseline, market, year, starts_with("baseline_net_")),
              by = c("market", "year"), relationship = "many-to-one") |>
    group_by(market, reform, setting, case) |>
    mutate(period = "year",
           additional_net_permits = additional_net_permits * p / sum(p),
           additional_net_finished = additional_net_finished * f / sum(f),
           reform_net_finished = baseline_net_finished + additional_net_finished,
           pct_net_finished = additional_net_finished / baseline_net_finished) |>
    ungroup() |> select(-p, -f)
}
