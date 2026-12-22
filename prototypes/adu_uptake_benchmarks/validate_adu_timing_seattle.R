# =====================================================================================================
# validate_adu_timing_seattle.R -- does ADU use level off by year three, as the model assumes? (Seattle)
# =====================================================================================================
# PURPOSE (plain English)
#   The model assumes ADU permits reach each year's share of the mature pace of 45%, 81%, 100%, 100%, 100% in policy years 1-5
#   (docs/MODEL_AND_ASSUMPTIONS.md, "Pace"), taken from Raleigh, Durham and Tacoma. Seattle is a city outside that calibration
#   with annual permit records on disk. For each policy year this script computes permits above the pre-reform pace and asks:
#     (a) do years 3-5 look flat (leveled off), or still rising?
#     (b) what share of the five-year increase arrives in years 1-2, versus the model's (45+81)/426 = 29.6%?
#     (c) what does the observed profile imply for Illinois five-year ADU permits if mature uptake is held fixed? The scale factor is
#         sum(observed profile) / sum(assumed profile) = sum(observed shares of the mean year 3-5 increment) / 4.26.
#   Worked example: baseline 150 permits a year; years 1-5 give 200, 260, 330, 340, 335. Increments 50, 110, 180, 190, 185; the
#   mean of years 3-5 is 185; the profile is 27%, 59%, 97%, 103%, 100%, so Seattle ramped more slowly than the model's 45%, 81%.
#
# STATUS  Validation (docs/reform_validation_plan.md, check 4). Does not change any central estimate.
# INPUTS  data/raw/adu_benchmarks/seattle/seattle_aadu.csv, seattle_dadu.csv (OBSERVED permits issued: attached and detached ADUs),
#         seattle_new_sfd_permits_20261215.csv (new single-family permits, used only to flag ADUs built with a new house).
# ASSUMED REFORM DATE  Policy years start 1 August 2019 (Seattle's 2019 reform; the exact effective date was NOT verified here, so a
#   January-2020 start is run as a sensitivity). Seattle already allowed attached and detached ADUs before 2019, so this measures
#   the added effect of the 2019 changes, not legalization from zero. COVID-19 (2020) coincides with policy year 1.
# BASELINE  Mean of the four policy years before the reform, and a linear trend through them (sensitivity). Both ASSUME the earlier
#   path would have continued; if the trend is rising, the flat baseline overstates the reform increment.
# MAIN VARIANT  All ADU permits, attached plus detached, 2019-08-01 start, flat pre-reform baseline. Others are sensitivities.
# OUTPUTS   output/validate_adu_timing_seattle.csv (annual permits, increment, share of mature increment), console summary.
# RUN       Rscript prototypes/adu_uptake_benchmarks/validate_adu_timing_seattle.R   (repo root)
# CAVEATS   One city; no confidence interval on permit counts; the mature increment is the mean of years 3-5 by construction, so
#   the test is about SHAPE, not level. Illinois's mature adoption level is not tested. The completion-timing effect of earlier or
#   later permits is not modelled; the Illinois factor applies to permits and is only an approximation for finished homes.
# =====================================================================================================
suppressPackageStartupMessages(library(tidyverse))
DIR <- "data/raw/adu_benchmarks/seattle"; OUT <- "prototypes/adu_uptake_benchmarks/output"; dir.create(OUT, showWarnings = FALSE)
ASSUMED_PROFILE <- c(.45, .81, 1, 1, 1)
ASSUMED_ILLINOIS_ADU_COMPLETIONS <- 4300   # docs/POLICY_SCENARIO_COMPARISON.md central estimate, 2027-31
COMPANION_WINDOW_DAYS <- 365

read_adu <- \(file, type) read_csv(file.path(DIR, file), col_types = cols(.default = "c"), show_col_types = FALSE) |>
  filter(`Type of Permit` == "Construction Permit") |>
  transmute(permit = `Permit Number`, type, devsite = DevSite_ID, units = as.numeric(`New Units Permitted`),
            issued = as_date(mdy_hms(`Issued Date`, quiet = TRUE))) |>
  filter(!is.na(issued), units >= 1) |> distinct(permit, .keep_all = TRUE)
adus <- bind_rows(read_adu("seattle_aadu.csv", "attached"), read_adu("seattle_dadu.csv", "detached"))

# SENSITIVITY SCREEN: ADUs on a site that also got a new single-family house within a year may belong to a new-home project, not a
# homeowner's addition. This flags about 38% of permits, so it is reported as a sensitivity; the main variant counts all ADU
# permits, as the Raleigh, Durham and Tacoma calibration does.
sfd <- read_csv(file.path(DIR, "seattle_new_sfd_permits_20261215.csv"), col_types = cols(.default = "c"), show_col_types = FALSE) |>
  transmute(devsite = DEVSITE_ID, sfd_issued = as_date(as_datetime(as.numeric(ISS_DATE) / 1000))) |> filter(!is.na(devsite), !is.na(sfd_issued))
companion <- adus |> inner_join(sfd, by = "devsite", relationship = "many-to-many") |>
  filter(abs(as.numeric(issued - sfd_issued)) <= COMPANION_WINDOW_DAYS) |> distinct(permit) |> pull(permit)
adus <- mutate(adus, with_new_house = permit %in% companion)
cat(sprintf("ADU permits read: %d; flagged as built with a new house: %d\n", nrow(adus), sum(adus$with_new_house)))

policy_year <- \(d, start) { s <- as_date(start); m <- (year(d) - year(s)) * 12 + month(d) - month(s)
  # whole policy years from `start`; PY1 = months 0-11, PY0 = the year before, and so on
  floor(m / 12) + 1 }
build_series <- \(start, screen, scope) {
  d <- adus |> filter(if (screen) !with_new_house else TRUE, scope == "both" | type == scope) |> mutate(py = policy_year(issued, start))
  # The data end mid-2026; keep only policy years that are complete.
  last_complete <- policy_year(max(adus$issued), start) - 1
  d |> filter(py >= -3, py <= last_complete) |> summarise(permits = n(), units = sum(units), .by = py) |> complete(py = -3:last_complete, fill = list(permits = 0, units = 0)) |>
    arrange(py) |> mutate(start = start, screened = screen, scope = scope)
}
profile <- \(s, baseline = c("mean", "trend")) {
  pre <- filter(s, py <= 0); post <- filter(s, py >= 1, py <= 5)
  base <- if (baseline == "mean") rep(mean(pre$permits), nrow(post)) else predict(lm(permits ~ py, pre), tibble(py = post$py))
  inc <- post$permits - base; mature <- mean(inc[3:5])
  tibble(start = s$start[1], screened = s$screened[1], scope = s$scope[1], baseline = baseline, py = post$py, permits = post$permits, baseline_permits = base,
         increment = inc, mature_increment = mature, observed_share = if (mature > 0) inc / mature else NA_real_, assumed_share = ASSUMED_PROFILE,
         early_share = sum(inc[1:2]) / sum(inc), assumed_early_share = sum(ASSUMED_PROFILE[1:2]) / sum(ASSUMED_PROFILE),
         illinois_scale = if (mature > 0) sum(inc / mature) / sum(ASSUMED_PROFILE) else NA_real_)
}
grid <- expand_grid(start = c("2019-08-01", "2020-01-01"), screen = c(TRUE, FALSE), scope = c("both", "attached", "detached"), baseline = c("mean", "trend"))
res <- pmap_dfr(grid, \(start, screen, scope, baseline) profile(build_series(start, screen, scope), baseline))
write_csv(res, file.path(OUT, "validate_adu_timing_seattle.csv"))

options(width = 170)
main <- res |> filter(start == "2019-08-01", !screened, scope == "both")
print(as.data.frame(mutate(main, across(where(is.numeric), \(x) round(x, 3)))))
cat("\nBy variant (profile shares in years 1-5; early_share is the share of the 5-year increase arriving in years 1-2; assumed 0.296):\n")
print(as.data.frame(res |> summarise(shares = paste(round(observed_share, 2), collapse = " / "), early_share = round(first(early_share), 3), mature_increment = round(first(mature_increment)),
                                     illinois_scale = round(first(illinois_scale), 2), .by = c(start, screened, scope, baseline))))
cat(sprintf("\nApproximate Illinois effect: central %d x scale factor (main variant %.2f) = %.0f\n", ASSUMED_ILLINOIS_ADU_COMPLETIONS,
            first(filter(main, baseline == "mean")$illinois_scale), ASSUMED_ILLINOIS_ADU_COMPLETIONS * first(filter(main, baseline == "mean")$illinois_scale)))
