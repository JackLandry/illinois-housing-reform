# =====================================================================================================
# block_baseline.R -- the "what would be built anyway" model, shared by production and validation
# =====================================================================================================
# PURPOSE: predicts by-right homes permitted per block piece under CURRENT zoning, from inputs available statewide:
#   density band, median home value (ESTIMATED, il_tract_tod_screen.csv) and existing homes per acre. Poisson regression
#   with log(area) as exposure, so predictions scale with land. Training only on low-density (RS/RT) pieces.
# USED BY: fit_block_model.R (held-out-area test) and project_blocks_il.R (production). Sourced; not run directly.
# =====================================================================================================
# Same training sample and predictors for production and geographic validation.
baseline_sample <- function(d) d |> filter(low, !is.na(value))
fit_baseline <- function(d) {
  fepois(y ~ i(band, ref = "2,500") + log(value) + log(density),
         data = baseline_sample(d), offset = ~log(m2))
}
