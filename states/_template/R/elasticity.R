# STATE-INPUT (optional): local building-response elasticities from Baum-Snow and Han (2024) tract coefficients.
# Same method as prototypes/supply_elasticity/check_census.R, written for any state:
#   county coefficient = occupied-home-weighted mean of tract gamma;
#   pooled elasticity  = sum(county 2000 housing units x coefficient) / sum(county permits 2001-10).
# Coverage caveat: the authors' tracts cover mainly metropolitan areas, so rural counties are not measured (CHECK-LOCAL).
bsh_elasticities <- function(fips, root = ".") {
  d <- file.path(root, "data/raw/baum_snow_han")
  g <- haven::read_dta(file.path(d, "gammas_hat_all.dta"),
                       col_select = c(region_all, ctracts2000, wgt, occhu0, primary_sample,
                                      gamma01a_newunits_FMM, gamma01b_newunits_FMM)) |>
    filter(startsWith(ctracts2000, fips)) |>
    mutate(county = substr(ctracts2000, 1, 5), weight = occhu0 * wgt)
  hu <- read_csv(file.path(d, "hu-est00int-tot.csv"), show_col_types = FALSE,
                 col_types = cols_only(SUMLEV = "c", STATE = "c", COUNTY = "c", HUESTBASE2000 = "d")) |>
    filter(SUMLEV == "050", STATE == fips) |> transmute(county = paste0(STATE, COUNTY), initial = HUESTBASE2000)
  permits <- read_bps_county(fips, 2001:2010, root) |> summarise(authorized = sum(single + multi), .by = county)
  pool <- function(x) {
    x |> summarise(lin = weighted.mean(gamma01a_newunits_FMM, weight), quad = weighted.mean(gamma01b_newunits_FMM, weight),
                   tracts = n_distinct(ctracts2000), occ = sum(weight), .by = county) |>
      left_join(hu, by = "county") |> left_join(permits, by = "county")
  }
  rates <- function(c) tibble(counties = nrow(c), tracts = sum(c$tracts), covered_stock_share = sum(c$initial) / sum(hu$initial),
                              linear = sum(c$initial * c$lin) / sum(c$authorized),
                              quadratic = sum(c$initial * c$quad) / sum(c$authorized))
  bind_rows(central = rates(pool(g)), strict_sample = rates(pool(filter(g, primary_sample == 1))), .id = "case")
}
