# ADU HELOC borrowing-capacity diagnostic for Illinois tracts (inspired by Data Dwellers)
# Uses ACS 2024 5-year table-based files directly from data/raw/acs/acs5_2024_table_based/5YRData.zip.
# Exploratory diagnostic only: does not modify the headline ADU model or app snapshot.
# Run from repo root: Rscript prototypes/adu_uptake_benchmarks/explore_heloc_equity.R

suppressPackageStartupMessages({
  library(dplyr)
  library(readr)
  library(stringr)
  library(tibble)
})

zip_path <- "data/raw/acs/acs5_2024_table_based/5YRData.zip"
base_in_zip <- "data/prt01/prod/sumfile_new/output/2024/5YRData/"

read_acs_il_tracts <- function(tbl) {
  fname <- paste0(base_in_zip, "acsdt5y2024-", tolower(tbl), ".dat")
  con <- unz(zip_path, fname)
  df <- read_delim(con, delim = "|", col_types = cols(.default = "c"), progress = FALSE)
  df |>
    filter(str_starts(GEO_ID, "1400000US17")) |>
    mutate(geoid = str_remove(GEO_ID, "^1400000US"))
}

cat("Reading ACS 2024 Illinois tracts from 5YRData.zip...\n")
b76 <- read_acs_il_tracts("b25076") |> transmute(geoid, v_p25 = suppressWarnings(as.numeric(B25076_E001)))
b77 <- read_acs_il_tracts("b25077") |> transmute(geoid, v_p50 = suppressWarnings(as.numeric(B25077_E001)))
b78 <- read_acs_il_tracts("b25078") |> transmute(geoid, v_p75 = suppressWarnings(as.numeric(B25078_E001)))
b81 <- read_acs_il_tracts("b25081") |> transmute(
  geoid,
  oo_total = suppressWarnings(as.numeric(B25081_E001)),
  oo_mort  = suppressWarnings(as.numeric(B25081_E002))
)
b32 <- read_acs_il_tracts("b25032") |> transmute(
  geoid,
  oo_sf_det = suppressWarnings(as.numeric(B25032_E003)),
  oo_sf_att = suppressWarnings(as.numeric(B25032_E004))
)

tracts <- b76 |>
  inner_join(b77, by = "geoid") |>
  inner_join(b78, by = "geoid") |>
  inner_join(b81, by = "geoid") |>
  inner_join(b32, by = "geoid") |>
  mutate(
    across(c(v_p25, v_p50, v_p75), \(x) if_else(x > 0, x, NA_real_)),
    sf_owner = oo_sf_det + oo_sf_att,
    mort_share = if_else(oo_total > 0, oo_mort / oo_total, NA_real_)
  ) |>
  filter(!is.na(v_p50), !is.na(mort_share), sf_owner > 0)

# Data Dwellers piecewise-linear quartile CDF estimator for P(home value >= v_min)
# Uses B25076 (p25), B25077 (p50), B25078 (p75), with symmetric outer tail slopes.
share_above_value <- function(v_min, p25, p50, p75) {
  case_when(
    is.na(p25) | is.na(p50) | is.na(p75) ~ as.numeric(p50 >= v_min),
    v_min <= p25 ~ {
      p0 <- pmax(0, p25 - (p50 - p25))
      if_else(p25 > p0, pmin(1, 0.75 + 0.25 * (p25 - v_min) / (p25 - p0)), 0.75)
    },
    v_min <= p50 ~ 0.50 + 0.25 * (p50 - v_min) / pmax(p50 - p25, 1),
    v_min <= p75 ~ 0.25 + 0.25 * (p75 - v_min) / pmax(p75 - p50, 1),
    TRUE ~ {
      p100 <- p75 + (p75 - p50)
      if_else(p100 > p75, pmax(0, 0.25 * (p100 - v_min) / (p100 - p75)), 0)
    }
  )
}

# Monthly level payment helper
pmt_monthly <- function(principal, annual_rate, years) {
  r <- annual_rate / 12
  n <- years * 12
  principal * (r * (1 + r)^n) / ((1 + r)^n - 1)
}

# Evaluate across realistic 600 sq ft ADU costs vs Data Dwellers' $300k high benchmark
# Fixed lending parameters from Data Dwellers: 20% cash, 7.49% HELOC (FRED BRMHELOC01), 20 yr, 85% max CLTV, 50% existing LTV
run_heloc_case <- function(adu_cost, cash_share = 0.20, rate = 0.0749, years = 20,
                           max_cltv = 0.85, exist_ltv = 0.50) {
  borrowed <- adu_cost * (1 - cash_share)
  mo_pmt <- pmt_monthly(borrowed, rate, years)
  inc_needed_45dti <- 12 * mo_pmt / 0.45

  res <- tracts |>
    mutate(
      # Weighted average borrowing capacity B = L - m * b
      borrow_cap = max_cltv - mort_share * exist_ltv,
      v_min = if_else(borrow_cap > 0, borrowed / borrow_cap, Inf),
      p_pass_equity = share_above_value(v_min, v_p25, v_p50, v_p75),
      band = if_else(v_p50 < 200000, "<$200k median", ">=$200k median")
    )

  overall <- res |>
    summarise(
      adu_cost = adu_cost,
      borrowed = borrowed,
      mo_payment = mo_pmt,
      inc_needed_45dti = inc_needed_45dti,
      median_v_min = median(v_min),
      share_sf_lt200k = sum(sf_owner[band == "<$200k median"]) / sum(sf_owner),
      pass_equity_all = sum(sf_owner * p_pass_equity) / sum(sf_owner),
      pass_equity_lt200k = sum(sf_owner[band == "<$200k median"] * p_pass_equity[band == "<$200k median"]) /
                           sum(sf_owner[band == "<$200k median"]),
      pass_equity_ge200k = sum(sf_owner[band == ">=$200k median"] * p_pass_equity[band == ">=$200k median"]) /
                           sum(sf_owner[band == ">=$200k median"]),
      share_of_eligible_in_lt200k = sum(sf_owner[band == "<$200k median"] * p_pass_equity[band == "<$200k median"]) /
                                    sum(sf_owner * p_pass_equity)
    )
  overall
}

out <- bind_rows(
  run_heloc_case(150000),   # $250/sq ft (UC Berkeley 2021 CA median)
  run_heloc_case(200000),   # $333/sq ft (plausible IL detached 600 sq ft)
  run_heloc_case(250000),   # $417/sq ft (higher-cost / Chicago urban)
  run_heloc_case(300000)    # Data Dwellers' full-house BPS proxy benchmark
)

cat(sprintf("\nIllinois owner-occupied SF tracts analyzed: %d (%.0f owner-occupied SF homes)\n",
            nrow(tracts), sum(tracts$sf_owner)))
cat(sprintf("Share of owner-occupied SF homes in tracts with median value <$200k: %.1f%%\n\n",
            100 * sum(tracts$sf_owner[tracts$v_p50 < 200000]) / sum(tracts$sf_owner)))

print(out, n = Inf, width = Inf)
write_csv(out, "prototypes/adu_uptake_benchmarks/output/explore_heloc_equity.csv")
