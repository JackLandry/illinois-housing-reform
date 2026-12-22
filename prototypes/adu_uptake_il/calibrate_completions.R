# Purpose: Estimate the observed distribution of calendar-year completion lags for issued ADU permits.
# Inputs: Observed municipal permit exports and closeout/final status fields; a final status is used as a completion proxy.
# Outputs: prototypes/adu_uptake_il/completion_cohorts.json, retained as the shared completion schedule for the current model.
# Pipeline: Not run by rebuild.sh; this input is frozen and read by the live benchmark fit.
# Supports: prototypes/adu_uptake_il/README.md and the completion section of the benchmark report.
# Run: Rscript prototypes/adu_uptake_il/calibrate_completions.R from the repository root when source exports are available.
# Run from the repo root. This calibration only needs the four municipal exports.
suppressPackageStartupMessages({
  library(dplyr)
  library(lubridate)
})

read_permits <- function(city, file) {
  read.csv(file.path("data/raw/adu_benchmarks", city, file), colClasses = "character",
           na.strings = c("", "NA"), stringsAsFactors = FALSE)
}

# The last complete observation year is 2025. Give every cohort four full
# subsequent calendar years. Keep permits without a valid final in the denominator.
cohort <- function(d, city) {
  issued <- d |>
    filter(year(issue) %in% 2018:2021) |>
    distinct(id, issue, final, closed)
  stopifnot(nrow(issued) > 0, !anyNA(issued$id), !anyDuplicated(issued$id),
            setequal(year(issued$issue), 2018:2021))
  lag <- with(issued, if_else(closed & final >= issue, year(final) - year(issue), NA_integer_))
  tibble(city, permits = nrow(issued), finals_by_lag = list(tabulate(lag + 1L, nbins = 5)))
}

austin <- read_permits("austin", "austin_adu_permits.csv") |>
  filter(Permit.Type == "BP", Permit.Class == "R- 102 Secondary Apartment", Work.Class == "New") |>
  transmute(id = Permit.Num, issue = ymd(Issued.Date), final = ymd(Completed.Date),
            closed = Status.Current == "Final")

epoch_date <- function(x) as.Date(as.POSIXct(as.numeric(x) / 1000, origin = "1970-01-01", tz = "UTC"))
minneapolis <- read_permits("minneapolis", "minneapolis_adu_permits.csv") |>
  filter(permitType == "Res") |>
  transmute(id = permitNumber, issue = epoch_date(issueDate), final = epoch_date(completeDate),
            closed = status == "Closed")

portland <- read_permits("portland", "portland_adu_permits.csv") |>
  filter(!grepl("-REV-", APPLICATION, ignore.case = TRUE), as.numeric(NEW_UNIT_COUNT) >= 1,
         !grepl("3 or more units", SUB_TYPE, ignore.case = TRUE)) |>
  transmute(id = APPLICATION, issue = ymd(substr(ISSUED_DATE, 1, 10)),
            final = ymd(substr(FINAL_DATE, 1, 10)), closed = PERMIT_STATUS == "Final")

# Count a Seattle permit only once even if both ADU types appear on it.
seattle <- bind_rows(read_permits("seattle", "seattle_aadu.csv"),
                     read_permits("seattle", "seattle_dadu.csv")) |>
  filter(as.numeric(New.Units.Permitted) >= 1) |>
  transmute(id = Permit.Number, issue = mdy(sub(" .*", "", Issued.Date)),
            final = mdy(sub(" .*", "", Final.Date)), closed = Permit.Stage == "Permit Finaled")

counts <- bind_rows(cohort(austin, "Austin"), cohort(minneapolis, "Minneapolis"),
                    cohort(portland, "Portland"), cohort(seattle, "Seattle"))
jsonlite::write_json(counts, "prototypes/adu_uptake_il/completion_cohorts.json", pretty = TRUE)
print(counts)
