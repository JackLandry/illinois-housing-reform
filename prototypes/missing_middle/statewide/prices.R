# Scale both the proposed and displaced home revenues by the local price ratio.
# Dividing the resulting profit inequality by that ratio gives an equivalent
# donor cost, including the fixed $50k fee per additional dwelling.
county_price_context <- function(inputs) {
  prices <- inputs$county_values
  minimum <- inputs$config$scenario$minimum_county_filings
  inputs$places |>
    filter(market %in% c("Madison and St. Clair", "Rest of Illinois")) |>
    summarise(across(c(one, residential, greenfield, infill, other), sum),
              .by = c(county, market, reporting_region)) |>
    left_join(inputs$county_key, by = c("county" = "GEOID")) |>
    left_join(prices |> select(county, filings, median), by = c("NAME" = "county")) |>
    group_by(market) |>
    mutate(
      direct = !is.na(median) & median > 0 & coalesce(filings, 0) >= minimum,
      pooled = weighted.mean(median[direct], one[direct]),
      price = if_else(direct, median, pooled),
      price_source = case_when(direct ~ "county", is.na(filings) ~ "pooled (missing)",
                               TRUE ~ "pooled (thin)")
    ) |>
    ungroup()
}

county_feasibility <- function(inputs, params, grid) {
  context <- county_price_context(inputs)
  stopifnot(all(is.finite(context$price)), all(context$price > 0))
  donors <- inputs$places |>
    filter(market %in% c("Kane", "Will")) |>
    summarise(weight = sum(one), .by = market) |>
    left_join(inputs$county_values |> select(county, median), by = c("market" = "county")) |>
    transmute(donor = market, weight = weight / sum(weight), donor_price = median)
  cases <- crossing(context, donors, size = project_size_values) |>
    mutate(
      ratio = if (params$rest_method == "donor_prices") 1 else price / donor_price,
      fee_per_sqft = 50000 * (size - 1) / (1500 * size - 2000),
      equivalent_cost = (params$construction_cost_per_incremental_sqft + fee_per_sqft) /
        ratio - fee_per_sqft
    )
  curves <- grid |>
    filter(county %in% donors$donor) |>
    pivot_longer(starts_with("size_"), names_to = "size", values_to = "rate",
                 names_prefix = "size_", names_transform = list(size = as.integer)) |>
    arrange(cost) |>
    summarise(low = first(rate), mid = nth(rate, 2), high = last(rate),
              .by = c(county, size))
  cases |>
    left_join(curves, by = c("donor" = "county", "size")) |>
    mutate(
      grid_status = case_when(equivalent_cost < 79 ~ "below", equivalent_cost > 154 ~ "above",
                              TRUE ~ "within"),
      cost = pmax(79, pmin(154, equivalent_cost)),
      feasible = case_when(
        grid_status == "above" & params$rest_method == "exclude_above_grid" ~ 0,
        cost <= 104 ~ low + (mid - low) * (cost - 79) / 25,
        TRUE ~ mid + (high - mid) * (cost - 104) / 50
      ),
      switch_if_considered = switch(params$rest_method,
        no_response = 0, flat_one_percent = 0.01,
        county_prices = , donor_prices = , exclude_above_grid = feasible * params$suburban_uptake,
        stop("Unknown rest-of-state price case"))
    )
}
