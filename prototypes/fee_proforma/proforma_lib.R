# proforma_lib.R -- library for the development-fee pro forma (used by run_proforma.R; tested in tests/test-proforma.R).
#   Inputs are the assumed shares in fee_proforma/assumptions.yml (A). Worked example for the for-sale break-even:
#   cost ex-fees $250,000 (illustrative) + fees $50,000 = $300,000; soft cost 10.8% + profit 11.0% of price (NAHB 2024 shares) ->
#   price = 300,000 / (1 - .108 - .110) = about $383,600; halving the fee lowers it to 275,000 / .782 = about $351,600.
# Core logic for the development-fee pro forma (covered by tests/test-proforma.R).
# Fees are an explicit line item so the policy lever is visible in the budget.

# ---- For-sale house ---------------------------------------------------------------------------

# Break-even price: the lowest price at which a builder covers all costs, soft costs and a normal profit.
# Soft costs and profit are shares of price, so every dollar of cost needs 1 / (1 - shares) dollars of price.
for_sale_break_even_price <- function(base_cost_ex_fees, fees, a) {
  (base_cost_ex_fees + fees) / (1 - a$for_sale$soft_cost_share_of_price - a$for_sale$profit_share_of_price)
}

# Builder profit as a share of price after hard cost, land, fees and soft costs.
for_sale_profit_share <- function(price, base_cost_ex_fees, fees, a) {
  1 - (base_cost_ex_fees + fees) / price - a$for_sale$soft_cost_share_of_price
}

# A project "pencils" when profit is at least the normal margin (equivalent to price >= break-even price).
for_sale_pencils <- function(price, base_cost_ex_fees, fees, a) {
  for_sale_profit_share(price, base_cost_ex_fees, fees, a) >= a$for_sale$profit_share_of_price - 1e-12
}

# ---- Rental unit ------------------------------------------------------------------------------

rental_budget <- function(fees, a, hard_cost_per_sqft = a$rental$hard_cost_per_sqft) {
  r <- a$rental
  hard <- r$unit_sqft * hard_cost_per_sqft
  soft <- r$soft_cost_share_of_hard_and_fees * (hard + fees)
  tibble::tibble(hard = hard, land = r$land_per_unit, fees = fees, soft = soft,
                 total = hard + r$land_per_unit + fees + soft,
                 fee_share = fees / total)
}

# NOI per dollar of monthly rent per year: effective gross income net of operating expenses.
noi_per_monthly_rent <- function(a) 12 * (1 - a$rental$vacancy) * (1 - a$rental$opex_share_of_income)

rental_yield_on_cost <- function(monthly_rent, total_cost, a) monthly_rent * noi_per_monthly_rent(a) / total_cost

# Monthly rent at which NOI / total cost equals the required yield.
rental_break_even_rent <- function(total_cost, a, required_yield = a$rental$required_yield_on_cost) {
  total_cost * required_yield / noi_per_monthly_rent(a)
}

# ---- Fee scenario -----------------------------------------------------------------------------

fees_after_cut <- function(a, cut_share = a$fees$cut_share) a$fees$total_per_unit * (1 - cut_share)
