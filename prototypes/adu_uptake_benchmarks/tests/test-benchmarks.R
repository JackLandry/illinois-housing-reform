# Rscript prototypes/adu_uptake_benchmarks/tests/test-benchmarks.R
library(data.table)
library(testthat)
source("prototypes/adu_uptake_benchmarks/benchmark_helpers.R")

test_that("anniversary periods include their start and exclude the next anniversary", {
  dates <- as.Date(c("2019-04-30", "2019-05-01", "2020-04-30", "2020-05-01",
                     "2021-04-30", "2021-05-01", "2024-04-30", "2024-05-01", NA))
  expect_equal(
    anniversary_period(dates, "2019-05-01", 5L),
    c(NA_integer_, 1L, 1L, 2L, 2L, 3L, 5L, NA_integer_, NA_integer_)
  )
})

test_that("Raleigh uses city jurisdiction, screens new-house ADUs, non-SF hosts, repairs, and duplicate PINs", {
  d <- data.table(issueddate_yr = c(2021, 2025, 2025, 2020, 2022, 2023, 2024, 2025, 2025),
                  issueddate = c("2021/05/01", "2025/06/01", "2025/06/01", "2020/05/01", "2022/08/01",
                                 "2023/04/01", "2024/05/01", "2025/07/01", "2025/08/01"),
                  permitnum = c("A1", "A2", "A3", "A4", "A5", "A6", "A7", "A8", "A9"),
                  pin = c("111", "222", "333", "444", "555", "777", "888", "222", "222"),
                  jurisdiction_inout_ral = c("Inside City Limits", "Inside City Limits",
                                             "Outside City Limits", "Inside City Limits", "Inside City Limits",
                                             "Inside City Limits", "Inside City Limits", "Inside City Limits", "Inside City Limits"),
                  censuslandusecode = c(434L, 434L, 434L, 434L, 434L, 103L, 434L, 434L, 434L),
                  proposedworkdescription = c("NOT FOR RENT ADU", "ADU", "ADU", "ADU", "FOR RENT ADU",
                                              "ADU", "ADU - Duplex permitted separately",
                                              "Change (2) window panes to tempered safety glass panes", "2nd ADU"),
                  X = -78.65, Y = 35.81)
  expect_setequal(raleigh_permits(d)$permitnum, c("A1", "A2", "A5"))

  sfd <- data.table(
    permitnum = c("H1", "A5", "H2"),
    pin = c("555", "555", "666"),
    issueddate = c("2022-05-01", "2022-08-01", "2022-09-01"),
    jurisdiction_inout_ral = "Inside City Limits",
    statuscurrentmapped = "Permit Finaled",
    adu_type = c("", "Detached ADU", "Attached ADU"),
    proposedworkdescription = c("New Single Family Dwelling", "FOR RENT ADU", "New Single Family Dwelling with attached ADU")
  )
  nsf <- data.table(
    permitnum = "D1",
    pin = "111",
    jurisdiction_inout_ral = "Inside City Limits",
    statuscurrentmapped = "Permit Issued"
  )
  houses <- raleigh_new_houses(sfd, d)
  expect_setequal(houses$permitnum, c("H1", "H2"))
  expect_equal(houses[permitnum == "H2", same_permit], TRUE)
  screened <- raleigh_permits(d, sfd_export = sfd, non_sf_export = nsf)
  expect_equal(screened$permitnum, "A2")
  expect_equal(attr(screened, "screen")$new_home_adus$permitnum, "A5")
  expect_equal(attr(screened, "screen")$new_home_adus$new_home_method, "parcel_match_180d")
})

test_that("Portland drops revisions, townhouses, duplexes, parcel duplicates, restores lot matches, and screens new-house ADUs", {
  d <- data.table(
    APPLICATION = c("1-000-RS", "1-REV-01-RS", "2-000-RS", "3-000-RS", "4-000-RS",
                    "5-000-RS", "6-000-RS", "7-000-RS", "8-000-RS", "9-000-RS", "10-000-RS", "11-000-RS"),
    TAXLOT_STATE_ID = c("a", "a", "a", "b", "b", "b", "", "", "c", "d", "e", "f"),
    OR_STP_X = c(10, 10, NA, 20, 21, NA, 30, NA, 40, 50, 60, 70),
    OR_STP_Y = c(12, 12, NA, 22, 22, NA, 32, NA, 42, 52, 62, 72),
    ISSUED_DATE = c("2017-01-01", rep("2025-05-01", 11)), NEW_UNIT_COUNT = c(rep(1, 8), 0, 2, 1, 1),
    PERMIT_STATUS = "Final", SUB_TYPE = c(rep("", 9), "Townhouse (2 Units)", "", ""),
    FOLDER_DESCRIPTION = c(rep("NEW ADU", 10), "ADU ON LOT WITH EXISTING DUPLEX", "NEW ADU W/ NSFR 25-999-RS")
  )
  x <- portland_permits(d)
  expect_equal(c(x$revisions, x$recovered, x$unresolved), c(1, 1, 2))
  expect_setequal(x$data$APPLICATION, c("2-000-RS", "3-000-RS", "6-000-RS"))
  expect_equal(x$non_sf_excluded, 1L)
  expect_equal(x$dup_site_excluded, 1L)
  expect_equal(x$data[APPLICATION == "2-000-RS", OR_STP_X], 10)

  sfd <- data.table(
    FOLDERNUMB = c("25-100-RS", "25-101-RS", "25-102-RS"),
    REV = c("", "", ""),
    PROPGISID1 = c("a", "d", "e"),
    PROPERTYRO = "",
    ISSUEDATE = c("2025-02-01", "2025-03-01", "2025-04-01"),
    STATUS = "Final",
    PDXBND = "YES",
    NEWCLASS = "New Construction",
    IS_ADU = c("False", "True", "True"),
    NEW_UNITS = c(1L, 1L, 2L),
    FOLDER_DES = c("NEW SINGLE FAMILY RESIDENCE", "NEW DETACHED ACCESSORY DWELLING UNIT", "NEW SINGLE FAMILY RESIDENCE WITH ADU")
  )
  houses <- portland_new_houses(sfd)
  expect_setequal(houses$FOLDERNUMB, c("25-100-RS", "25-102-RS"))
  expect_equal(houses[FOLDERNUMB == "25-102-RS", same_permit], TRUE)
  x_scr <- portland_permits(d, sfd_export = sfd)
  expect_false("2-000-RS" %in% x_scr$data$APPLICATION)
  expect_true("2-000-RS" %in% x_scr$new_home_adus$APPLICATION)
  expect_equal(x_scr$new_home_adus[APPLICATION == "2-000-RS", new_home_method], "parcel_match_180d")
})

test_that("Seattle matches ADUs to new houses and excludes non-SF hosts and new-SFR descriptions", {
  dadu <- data.table(
    Permit.Number = c("S1", "S2", "S3", "S4", "S5", "S6", "S7"),
    Year.Issued = rep(2022L, 7),
    GEOID20 = "530330001001001",
    Zoning.Class = "NR",
    New.Units.Permitted = 1L,
    Issued.Date = rep("6/1/2022 7:00:00 AM", 7),
    DevSite_ID = c("DV1", "DV2", "", "DV4", "DV5", "DV6", "DV7"),
    Project.Address = c("100 A ST", "200 B ST", "300 C ST", "400 D ST", "500 E ST", "600 F ST", "700 G ST"),
    Description.of.Work = c(
      "New SFR with DADU",
      "Construct new DADU",
      "Construct new DADU",
      "Construct alterations to duplex and create an AADU",
      "Construct new single family residence with DADU",
      "Convert existing duplex to single family residence and add DADU",
      "Construct DADU to existing single family residence"
    )
  )
  aadu <- dadu[0]
  sfd <- data.table(
    PRMT_NR = c("S1", "H2", "H3"),
    DEVSITE_ID = c("DV1", "DV2", ""),
    ADDRESS = c("100 A ST", "200 B ST", "300 C St"),
    ISS_DATE = c("2022-06-01", "2022-02-01", "2022-03-01"),
    COMMENTS = c("New SFR with DADU", "New SFR", "New SFR"),
    CONDO_Y_N = c("N", "Y", "N"),
    source_layer = "issued_and_final"
  )
  res <- seattle_permits(dadu, aadu, sfd_export = sfd)
  expect_setequal(res$data$Permit.Number, c("S6", "S7"))
  expect_setequal(res$new_home_adus$Permit.Number, c("S1", "S2", "S3", "S5"))
  expect_equal(res$non_sf_excluded, 1L)
  expect_equal(res$new_house_excluded, 4L)
})

test_that("Durham combines types/tags/descriptions, screens new SFDs and non-SF hosts, and deduplicates parcels", {
  d <- data.table(
    PermitNum = paste0("P", 1:10),
    PIN15 = c("01-01", "0101", "02-02", "02-02", "03-03", "04-04", "05-05", "06-06", "07-07", "08-08"),
    PID = as.character(1:10),
    ISSUE_DATE = as.Date(c("2021-05-01", "2023-06-01", "2022-03-01", "2022-07-01",
                           "2023-02-01", "2022-08-01", "2022-09-01", "2024-01-15", "2024-02-01", "2025-03-01")),
    BLD_Type = c("Accessory Dwelling", "Accessory Dwelling", "Accessory Dwelling", "Single Family House",
                 "Single Family House", "Accessory Dwelling", "Single Family House", "Single Family House", "Accessory Dwelling", "Accessory Dwelling"),
    Occupancy = c(rep("Single Family", 9), "Duplex"),
    BLDB_ACTIVITY = c("NEW", "R_DECK", "NEW", "NEW", "ALT", "NEW", "I_ALT", "ALT", "ALT", "NEW"),
    PROJECT_TYPE = c("EHC ADU", "", "", "", "", "", "EHC ADU", "", "", ""),
    PROJECT_NAME = "",
    DESCRIPTION = c(
      "New detached ADU",
      "Deck added to ADU",
      "New ADU on parcel",
      "SFD New",
      "NOT an ADU - basement bath",
      "SMPR -- Unit C, Detached ADU",
      "Convert existing garage to ADU",
      "Solar PV on ADU",
      "Unpermitted garage conversion legalization to ADU",
      "Detached 2 unit ADU"
    ),
    PmtStatus = "CO Issued",
    X = -78.9, Y = 36.0
  )
  res <- durham_permits(d, years = 2020:2025)
  expect_setequal(res$data$PermitNum, c("P1", "P7", "P9"))
  expect_equal(res$data[PermitNum == "P7", is_conversion], TRUE)
  expect_equal(res$data[PermitNum == "P9", is_legalization], TRUE)
  expect_equal(res$all_candidates[PermitNum == "P3", is_new_primary], TRUE)
  expect_equal(res$all_candidates[PermitNum == "P3", is_new_primary_90], FALSE)
  expect_equal(res$all_candidates[PermitNum == "P6", is_non_sf_host], TRUE)
  expect_equal(res$all_candidates[PermitNum == "P10", is_non_sf_host], TRUE)
})

test_that("Bend applies 180-day vs 90-day SFD screen, excludes non-SF hosts, separates 2025, and flags conversions/legalizations", {
  adu <- data.table(
    ApplicationNumber = c("B1", "B2", "B3", "B4", "B5", "B6", "B7", "B8"),
    TAXLOT = c("T1", "T2", "T3", "T4", "T5", "T6", "T7", "T8"),
    IssueDate = as.Date(c("2021-06-01", "2022-05-01", "2022-08-01", "2023-03-01",
                          "2024-04-01", "2025-05-01", "2025-09-01", "2022-09-01")),
    UseDesc = c(rep("Accessory Dwelling Unit", 5), "Manufactured Home/Tiny Home", "Accessory Dwelling Unit", "Accessory Dwelling Unit"),
    TypeDesc = c(rep("New Construction/Installation", 5), "Manufactured or Tiny Home Placement or Park", "New Construction/Installation", "New Construction/Installation"),
    StatusDesc = c("Closed", "Finaled", "Closed", "Closed", "Canceled", "Closed", "Permit(s) Issued", "Closed"),
    ApplicationDescription = c(
      "Convert existing garage into ADU",
      "New detached ADU",
      "Qualification of an existing unpermitted ADU",
      "Building a shop - no bathrooms, bedrooms or sinks",
      "New ADU",
      "Manufactured home ADU on existing lot",
      "Second ADU under new code",
      "TENANT NAME: TRIPLEX LOT 3RD UNIT"
    ),
    X = -121.3, Y = 44.05
  )
  sfd <- data.table(
    ApplicationNumber = c("S1"),
    TAXLOT = c("T2"),
    IssueDate = as.Date("2022-01-01"),
    StatusDesc = "Closed"
  )
  res <- bend_permits(adu, sfd, years = 2020:2024)
  expect_setequal(res$data$ApplicationNumber, c("B1", "B3"))
  expect_equal(res$data[ApplicationNumber == "B1", is_conversion], TRUE)
  expect_equal(res$data[ApplicationNumber == "B3", is_legalization], TRUE)
  expect_equal(res$all_candidates[ApplicationNumber == "B8", is_non_sf_host], TRUE)
  expect_equal(res$screen$remain_after_180d, 4L)
  expect_equal(res$screen$remain_after_90d, 5L)
  expect_equal(res$screen$pre_ns2532_2025, 1L)
  expect_equal(res$screen$post_ns2532_2025, 1L)
})

test_that("Minneapolis filters trades, daycares, negations, new SFDs, duplexes, and prior-parcel duplicates", {
  m <- data.table(
    permitNumber = paste0("M", 1:11),
    APN = c("A1", "A2", "A3", "A4", "A5", "A6", "A7", "A7", "A8", "A9", "A10"),
    issueDate = as.Date(c("2022-03-01", "2022-04-01", "2022-05-01", "2023-01-01",
                          "2023-06-01", "2024-02-01", "2020-05-01", "2022-07-01", "2025-03-01",
                          "2023-08-01", "2024-09-01")),
    permitType = c("Plumbing", "Commercial", "Res", "Res", "Res", "Res", "Res", "Res", "Res", "Res", "Res"),
    occupancyType = c("SFD", "Comm", "SFD", "SFD", "TFD", "SFD", "SFD", "SFD", "SFD", "SFD", "SFD"),
    workType = c("Accessory", "Remodel", "Accessory", "New", "Accessory", "Remodel", "New", "Remodel", "Remodel", "New", "Accessory"),
    status = rep("Closed", 11),
    comments = c(
      "Plumbing for ADU",
      "NEW ADULT DAY CARE",
      "DETACHED GARAGE. NOT AN ADU.",
      "CONSTRUCT NEW SINGLE FAMILY HOUSE WITH ADU",
      "DETACHED ADU ACCESSORY TO DUPLEX",
      "Basement finish for interior ADU",
      "CONSTRUCT NEW SINGLE FAMILY HOUSE WITH ADU SHELL",
      "Finish existing garage for ADU",
      "Legalize existing basement ADU",
      "NEW SINGLE FAMILY HOME WITH ATTACHED ADU",
      "Detached garage with ADU above"
    ),
    Longitude = -93.27, Latitude = 44.95
  )
  sfd <- data.table(
    permitNumber = "HS10",
    APN = "A10",
    issueDate = as.Date("2024-07-01"),
    status = "Closed",
    comments = "New SFD"
  )
  res <- minneapolis_permits(m, sfd_export = sfd, years = 2022:2025)
  expect_setequal(res$data$permitNumber, c("M6", "M9"))
  expect_setequal(res$new_home_adus$permitNumber, c("M4", "M10", "M11"))
  expect_equal(res$new_home_adus[permitNumber == "M11", new_home_method], "parcel_match_180d")
  expect_equal(res$data$is_internal, c(TRUE, TRUE))
  expect_equal(res$data[permitNumber == "M9", is_legalization], TRUE)
})

test_that("Tempe separates SF zones, new primary homes, second ADUs, and blank-zone/unlocated rows", {
  tp <- data.table(
    PermitNum = paste0("T", 1:7),
    IssuedDate = c("2025-02-01", "2025-03-01", "2025-04-01", "2025-04-02", "2025-05-01", "2025-06-01", "2025-07-01"),
    StatusBucket = c("Issued", "Completed", "Issued", "Issued", "Issued", "Issued", "Issued"),
    RemoveFromDataset = c(0L, 0L, 0L, 0L, 0L, 1L, 0L),
    Zone = c("R1-6", "R-2", "R1-6", "R1-6", "", "R1-6", "R1-6"),
    OriginalAddress1 = c("100 MAIN ST", "200 OAK ST", "300 ELM ST", "300 ELM ST", "400 PINE ST", "500 ASH ST", "600 CEDAR ST"),
    Description = c(
      "GARAGE CONVERSION TO ADU",
      "Carport conversion to ADU",
      "New detached ADU",
      "(RE: T3) New second ADU",
      "New detached ADU",
      "Removed test permit",
      "NEW SFR W/ ATTACHED ADU"
    ),
    X = c(-111.9, -111.9, -111.9, -111.9, NA_real_, -111.9, -111.9),
    Y = c(33.4, 33.4, 33.4, 33.4, NA_real_, 33.4, 33.4)
  )
  tp_sfd <- data.table(
    PermitNum = c("T3", "H8"),
    IssuedDate = c("2025-04-01", "2025-01-15"),
    Type = c("New Single Family Residential", "New Single Family Residential"),
    StatusCurrent = c("Issued", "Issued"),
    OriginalAddress1 = c("300 ELM ST", "700 PINE ST"),
    Description = c("New detached ADU", "New Single Family Residence")
  )
  res <- tempe_permits(tp, sfd_export = tp_sfd, years = 2025L)
  expect_setequal(res$data$PermitNum, c("T1", "T3"))
  expect_equal(res$new_home_adus$PermitNum, "T7")
  expect_equal(res$new_home_adus$new_home_method, "same_permit_sfd")
  expect_equal(res$data[PermitNum == "T1", is_conversion], TRUE)
  expect_equal(res$all_candidates[PermitNum == "T4", is_second_adu], TRUE)
  expect_equal(res$all_candidates[PermitNum == "T5", qualifies_incl_unlocated_or_blank_zone], TRUE)
})

test_that("Illinois imputation preserves values below California's floor", {
  d <- data.table(sf_homes = c(10, 20, 30, 0), median_value = c(50000, NA, 200000, 1))
  for (v in vars[-1]) set(d, j = v, value = c(.01, NA, .99, 0))
  x <- illinois_target(d)
  expect_equal(x$log_value, log(c(50000, 100000, 200000)))
  expect_equal(x$owner_share, c(.01, .50, .99))
  expect_equal(sum(x$sf_homes_elig), 60)
})

test_that("split tracts retain exact zone counts and reject inconsistent audits", {
  counts <- CJ(tract = "1", area = c("North", "Northwest", "West"), year = pilot_years)
  counts[, sites := fifelse(area == "West", 50, 10)]
  counts[, observed := as.integer(area == "West" | (year == 2025 & area == "North"))]
  panel <- data.table(tract = "1", year = pilot_years, stage = "Pilot", housing_group = "Single-family",
                      observed_years = 1, eligible_sites = 70, permit_events = c(1,1,1,2))
  for (v in vars) set(panel, j = v, value = 1)
  x <- chicago_target(counts, panel)
  expect_equal(sum(x$sf_homes_elig), 80)
  expect_equal(sum(x$observed), 1)
  expect_equal(x[area == "Northwest", sum(observed)], 0)
  panel[year == 2025, permit_events := 1]
  expect_error(chicago_target(counts, panel))
})

test_that("transfer uses target site-years, matched year effects and optional city clipping", {
  p <- CJ(year = 2022:2025, z_log_value = 0:1)
  p[, `:=`(yr = factor(year), sf_homes_elig = 10, count = (year - 2021) * 2^z_log_value)]
  d <- data.table(year = 2022:2025, sf_homes_elig = 20)
  for (v in vars) {
    set(p, j = v, value = p$z_log_value)
    set(d, j = v, value = 2)
  }
  fit <- glm(count ~ 0 + yr + z_log_value + offset(log(sf_homes_elig)), family = poisson(), data = p)
  mu <- setNames(rep(0, length(vars)), vars)
  expect_equal(unname(project(fit, p, d, mu, mu + 1, TRUE)), 4 * 1:4)
  expect_equal(unname(project(fit, p, d, mu, mu + 1, FALSE)), 8 * 1:4)
})

test_that("pooled projection selects city intercept and age_out_of_sample computes weighted shares", {
  p <- CJ(city = c("A", "B"), year = 2022:2023, z_log_value = 0:1)
  p[, `:=`(city = factor(city), yr = factor(year), sf_homes_elig = 10,
           median_yr_built = fifelse(city == "A", 1950, 1980),
           count = fifelse(city == "A", 1L, 3L) * (year - 2021) * 2^z_log_value)]
  for (v in vars) {
    set(p, j = v, value = p$z_log_value)
    if (v == "median_yr_built") set(p, j = v, value = fifelse(p$city == "A", 1950, 1980))
  }
  fit <- glm(count ~ 0 + city + yr + z_log_value + offset(log(sf_homes_elig)), family = poisson(), data = p)
  mu <- setNames(rep(0, length(vars)), vars)
  tgt <- data.table(year = 2022:2023, sf_homes_elig = c(10, 30), median_yr_built = c(1940, 1960))
  for (v in setdiff(vars, "median_yr_built")) set(tgt, j = v, value = 0)
  pred_a <- project_pooled(fit, p, tgt, mu, mu + 1, "A", clip = FALSE)
  pred_b <- project_pooled(fit, p, tgt, mu, mu + 1, "B", clip = FALSE)
  expect_equal(unname(pred_b / pred_a), c(3, 3), tolerance = 1e-6)
  age <- age_out_of_sample(p, tgt)
  expect_equal(age$min_train, 1950)
  expect_equal(age$pct_below_min, 25)
})
