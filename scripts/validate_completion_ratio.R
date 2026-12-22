# Validate permit-to-completion ratios and construction lags across:
#   1. California HCD APR Table A2 (ADU, SFD, SFA, 2-4, 5+, MH)
#   2. Municipal ADU open permit datasets (Austin, Minneapolis, Portland, Raleigh, Seattle)
#   3. Chicago new construction permits (Building_Permits_20260405.csv)
#   4. U.S. Census / FRED national permits vs. completions (1-unit vs. 5+ units)
#
# Usage: Rscript scripts/validate_completion_ratio.R [--fetch-fred]

# Purpose: compare observed permit-to-completion timing across municipal, state and national sources.
# Inputs: observed source extracts (California HCD, city permit datasets, Chicago permit data, Census/FRED); --fetch-fred requests live series.
# Outputs: diagnostic summaries/plots as defined in the script; no canonical rebuild input is written.
# Pipeline: optional validation, not invoked by scripts/rebuild.sh.
# Documentation: source and limitations are summarized in the opening comments and related model docs.
# Run: Rscript scripts/validate_completion_ratio.R [--fetch-fred]. Exit status: 0 on completion; nonzero on source, parsing or plotting errors.

library(data.table)
library(lubridate)
library(ggplot2)
library(scales)

args <- commandArgs(trailingOnly = TRUE)
fetch_fred <- "--fetch-fred" %in% args

parse_any_date <- function(x) {
  x <- as.character(x)
  x[x %in% c("", "NA", "null", "NULL")] <- NA_character_
  x_clean <- sub("T.*$", "", x)
  x_clean <- sub(" .*$", "", x_clean)
  d <- suppressWarnings(ymd(x_clean))
  idx <- is.na(d) & !is.na(x_clean)
  if (any(idx)) d[idx] <- suppressWarnings(mdy(x_clean[idx]))
  d
}

# ==============================================================================
# 1. Municipal ADU Benchmarks (2018-2022 issued cohorts)
# ==============================================================================
summarize_benchmark <- function(dt, city, iss_col, cmp_col, epoch = FALSE, type_col = NULL) {
  d <- copy(dt)
  if (epoch) {
    d[, iss := as.Date(as.POSIXct(as.numeric(get(iss_col)) / 1000, origin = "1970-01-01", tz = "UTC"))]
    d[, cmp := as.Date(as.POSIXct(as.numeric(get(cmp_col)) / 1000, origin = "1970-01-01", tz = "UTC"))]
  } else {
    d[, iss := parse_any_date(get(iss_col))]
    d[, cmp := parse_any_date(get(cmp_col))]
  }
  d <- d[!is.na(iss) & year(iss) %in% 2018:2022]
  d[, has_cmp := !is.na(cmp) & cmp >= iss]
  d[, lag_yr := fifelse(has_cmp, year(cmp) - year(iss), NA_integer_)]
  d[, lag_days := fifelse(has_cmp, as.numeric(cmp - iss), NA_real_)]
  d[, grp := if (!is.null(type_col)) paste0(city, " (", get(type_col), ")") else city]

  summary_tbl <- d[, .(
    permits = .N,
    within_1yr = round(mean(has_cmp & lag_yr <= 1), 3),
    within_2yr = round(mean(has_cmp & lag_yr <= 2), 3),
    within_3yr = round(mean(has_cmp & lag_yr <= 3), 3),
    ever_cmp = round(mean(has_cmp), 3),
    med_lag_days = round(median(lag_days[has_cmp], na.rm = TRUE), 0)
  ), by = grp]

  curve_tbl <- rbindlist(lapply(0:4, function(k) {
    d[, .(lag_yr = k, share = mean(has_cmp & lag_yr <= k), n = .N), by = grp]
  }))

  list(summary = summary_tbl, curve = curve_tbl)
}

aus   <- as.data.table(read.csv("data/raw/adu_benchmarks/austin/austin_adu_permits.csv", stringsAsFactors = FALSE))
mpls  <- as.data.table(read.csv("data/raw/adu_benchmarks/minneapolis/minneapolis_adu_permits.csv", stringsAsFactors = FALSE))
pdx   <- as.data.table(read.csv("data/raw/adu_benchmarks/portland/portland_adu_permits.csv", stringsAsFactors = FALSE))
ral   <- as.data.table(read.csv("data/raw/adu_benchmarks/raleigh/raleigh_adu_permits.csv", stringsAsFactors = FALSE))
sea_d <- as.data.table(read.csv("data/raw/adu_benchmarks/seattle/seattle_dadu.csv", stringsAsFactors = FALSE))
sea_a <- as.data.table(read.csv("data/raw/adu_benchmarks/seattle/seattle_aadu.csv", stringsAsFactors = FALSE))

bench_res <- list(
  summarize_benchmark(pdx,   "Portland",             "ISSUED_DATE", "FINAL_DATE"),
  summarize_benchmark(aus,   "Austin",               "Issued.Date", "Completed.Date"),
  summarize_benchmark(mpls,  "Minneapolis",          "issueDate",   "completeDate", epoch = TRUE),
  summarize_benchmark(sea_d, "Seattle Detached ADU", "Issued.Date", "Final.Date"),
  summarize_benchmark(sea_a, "Seattle Attached ADU", "Issued.Date", "Final.Date")
)

cat("=== 1. Municipal ADU Benchmarks (2018-2022 Issued Cohorts) ===\n")
print(rbindlist(lapply(bench_res, `[[`, "summary")))

ral_iss <- ral[!is.na(issueddate_yr) & issueddate_yr %in% 2018:2024 & statuscurrent %in% c("Complete", "Issued")]
cat("\n=== Raleigh Status-Based Completion ===\n")
print(ral_iss[, .(permits = .N, complete_share = round(mean(statuscurrent == "Complete"), 3)),
              by = .(cohort = fifelse(issueddate_yr <= 2022, "2018-2022", "2023-2024"))])

# Plot cumulative ADU completion curves (Kieran Healy standards)
curves <- rbindlist(lapply(bench_res, `[[`, "curve"))
curves[, label := paste0(grp, " (n = ", comma(n), ")")]
curves[, label := factor(label, levels = unique(label))]

p <- ggplot(curves, aes(x = lag_yr, y = share, color = label)) +
  geom_hline(yintercept = 0.70, linetype = "dashed", color = "grey45", linewidth = 0.5) +
  annotate("text", x = 0.05, y = 0.725, label = "Model assumption (70%)",
           hjust = 0, vjust = 0, size = 3.2, color = "grey35") +
  geom_line(linewidth = 0.95) +
  geom_point(size = 2) +
  scale_x_continuous(breaks = 0:4, labels = c("Same\nyear", "+1 yr", "+2 yrs", "+3 yrs", "+4 yrs")) +
  scale_y_continuous(labels = percent_format(accuracy = 1), limits = c(0, 1.02),
                     breaks = seq(0, 1, 0.2)) +
  scale_color_brewer(palette = "Dark2") +
  labs(
    title = "Most permitted ADUs finish construction, but ~20–40% take more than one calendar year",
    subtitle = "Cumulative share of 2018–2022 issued ADU permits with a recorded completion date, by calendar years after permit",
    x = "Calendar years after permit issuance",
    y = "Cumulative share completed",
    color = NULL,
    caption = "Source: Municipal open permit records (Austin, Minneapolis, Portland, Seattle). 2018–2022 cohorts (3+ years follow-up)."
  ) +
  theme_minimal(base_size = 11) +
  theme(
    panel.grid.minor = element_blank(),
    panel.grid.major.x = element_blank(),
    plot.title = element_text(face = "bold", size = 12.5),
    plot.subtitle = element_text(color = "grey30", size = 9.5, margin = margin(b = 10)),
    plot.caption = element_text(color = "grey45", size = 8.5, hjust = 0, margin = margin(t = 10)),
    legend.position = "right"
  )

ggsave("docs/fig_adu_completion_lag_curves.png", p, width = 8.5, height = 4.8, dpi = 200, bg = "white")
cat("\nSaved figure: docs/fig_adu_completion_lag_curves.png\n")

# ==============================================================================
# 2. California HCD APR Table A2 (All Housing Types)
# ==============================================================================
cols <- c(
  "JURIS_NAME", "CNTY_NAME", "YEAR", "APN", "STREET_ADDRESS", "JURS_TRACKING_ID",
  "UNIT_CAT", "TENURE", "NO_BUILDING_PERMITS", "BP_ISSUE_DT1",
  "NO_OTHER_FORMS_OF_READINESS", "CO_ISSUE_DT1"
)
dt <- fread("data/raw/hcd_apr/tablea2.csv", select = cols, na.strings = c("", "NA", "N/A"))
dt[, bp_date := ymd(BP_ISSUE_DT1, quiet = TRUE)]
dt[, co_date := ymd(CO_ISSUE_DT1, quiet = TRUE)]
dt[, bp_year := year(bp_date)]
dt[, co_year := year(co_date)]
dt[, bp_units := as.numeric(NO_BUILDING_PERMITS)]
dt[, co_units := as.numeric(NO_OTHER_FORMS_OF_READINESS)]

dt[, apn_norm := toupper(gsub("[^A-Za-z0-9]", "", fifelse(is.na(APN), "", APN)))]
dt[apn_norm %in% c("", "0", "0000000000", "NA", "PENDING", "TBD", "NONE", "UNKNOWN"), apn_norm := NA_character_]
dt[, addr_norm := toupper(trimws(gsub("\\s+", " ", fifelse(is.na(STREET_ADDRESS), "", STREET_ADDRESS))))]
dt[addr_norm == "", addr_norm := NA_character_]
dt[, id_key := fifelse(!is.na(apn_norm), apn_norm, fifelse(!is.na(addr_norm), addr_norm, JURS_TRACKING_ID))]

perm <- dt[!is.na(bp_year) & bp_year %in% 2018:2025 & !is.na(bp_units) & bp_units > 0 & !is.na(id_key)]
setorder(perm, JURIS_NAME, UNIT_CAT, id_key, bp_date, bp_units, -YEAR)
dedup <- perm[, .(
  TENURE = TENURE[1],
  bp_year = bp_year[1],
  bp_units = bp_units[1],
  co_date = if (all(is.na(co_date))) as.Date(NA) else max(co_date, na.rm = TRUE)
), by = .(JURIS_NAME, UNIT_CAT, id_key, bp_date)]

dedup[, co_year := year(co_date)]
dedup[, has_co := !is.na(co_date) & co_year >= bp_year & co_year <= 2026]
dedup[, lag_yr := fifelse(has_co, co_year - bp_year, NA_integer_)]
dedup[, lag_days := fifelse(has_co, as.numeric(co_date - bp_date), NA_real_)]

cat("\n=== 2. CA HCD APR Table A2: 2018-2022 Cohorts (Matched CO on Permit Row) ===\n")
print(dedup[bp_year %in% 2018:2022, .(
  permits = .N,
  bp_units = sum(bp_units),
  within_1yr = round(sum(fifelse(has_co & lag_yr <= 1, bp_units, 0)) / sum(bp_units), 3),
  ever_co = round(sum(fifelse(has_co, bp_units, 0)) / sum(bp_units), 3),
  med_lag_days = round(median(lag_days[has_co & lag_days >= 0], na.rm = TRUE), 0)
), by = UNIT_CAT][order(-bp_units)])

# Aggregate annual COs / prior-year BPs
bp_yr_tot <- dedup[, .(bp_units = sum(bp_units)), by = .(UNIT_CAT, year = bp_year)]
co_rows <- dt[!is.na(co_year) & co_year %in% 2019:2025 & !is.na(co_units) & co_units > 0 & !is.na(id_key)]
setorder(co_rows, JURIS_NAME, UNIT_CAT, id_key, co_date, co_units, -YEAR)
co_dedup <- co_rows[, .(co_units = co_units[1]), by = .(JURIS_NAME, UNIT_CAT, id_key, co_date, co_year)]
co_yr_tot <- co_dedup[, .(co_units = sum(co_units)), by = .(UNIT_CAT, year = co_year)]
agg <- merge(co_yr_tot, bp_yr_tot[, .(UNIT_CAT, year = year + 1, prior_bp_units = bp_units)], by = c("UNIT_CAT", "year"))
agg[, ratio := round(co_units / prior_bp_units, 3)]

cat("\n=== 3. CA HCD APR Table A2: Aggregate CO_t / BP_{t-1} (2022-2025) ===\n")
print(agg[year %in% 2022:2025 & UNIT_CAT %in% c("ADU", "SFD", "2 to 4", "5+")][order(UNIT_CAT, year)])

# ==============================================================================
# 3. Chicago New Construction Permits (2018-2022)
# ==============================================================================
chi <- fread("chicago-adus/Building_Permits_20260405.csv",
             select = c("ID", "PERMIT_STATUS", "PERMIT_TYPE", "ISSUE_DATE", "REPORTED_COST"))
nc <- chi[PERMIT_TYPE == "PERMIT - NEW CONSTRUCTION"]
nc[, yr := year(mdy(ISSUE_DATE, quiet = TRUE))]
nc <- nc[yr %in% 2018:2022]
nc[, cost := as.numeric(gsub("[$,]", "", REPORTED_COST))]
nc[, cost_band := fifelse(is.na(cost), "Missing",
                  fifelse(cost < 500000, "<$500k",
                  fifelse(cost < 2000000, "$500k-$2M", "$2M+")))]

cat("\n=== 4. Chicago New Construction Permits (2018-2022) ===\n")
print(nc[, .(
  n = .N,
  complete_pct = round(mean(PERMIT_STATUS == "COMPLETE") * 100, 1),
  expired_cancel_pct = round(mean(PERMIT_STATUS %in% c("EXPIRED", "CANCELLED", "REVOKED", "SUSPENDED")) * 100, 1),
  active_phased_pct = round(mean(PERMIT_STATUS %in% c("ACTIVE", "PHASED PERMITTING")) * 100, 1)
), by = cost_band])

# ==============================================================================
# 4. Optional: U.S. Census / FRED National Series
# ==============================================================================
if (fetch_fred) {
  urls <- c(
    p1 = "https://fred.stlouisfed.org/graph/fredgraph.csv?id=PERMIT1",
    c1 = "https://fred.stlouisfed.org/graph/fredgraph.csv?id=COMPU1USA",
    p5 = "https://fred.stlouisfed.org/graph/fredgraph.csv?id=PERMIT5",
    c5 = "https://fred.stlouisfed.org/graph/fredgraph.csv?id=COMPU5MUSA"
  )
  dfs <- lapply(names(urls), function(nm) {
    d <- read.csv(urls[nm])
    names(d) <- c("date", nm)
    d
  })
  m <- Reduce(function(x, y) merge(x, y, by = "date"), dfs)
  m$yr <- substr(m$date, 1, 4)
  m <- m[m$yr >= "2010" & m$yr <= "2024", ]
  for (col in c("p1", "c1", "p5", "c5")) m[[col]] <- as.numeric(m[[col]])
  fagg <- aggregate(cbind(p1, c1, p5, c5) ~ yr, data = m, FUN = mean, na.rm = TRUE)
  cat("\n=== 5. U.S. Census / FRED Cumulative Completions / Permits ===\n")
  cat("1-unit (2010-2024):", round(sum(fagg$c1) / sum(fagg$p1), 3), "\n")
  cat("5+ units (2010-2024):", round(sum(fagg$c5) / sum(fagg$p5), 3), "\n")
  cat("5+ units 2-yr lagged (2013-24 completions / 2011-22 permits):",
      round(sum(fagg$c5[fagg$yr >= "2013"]) / sum(fagg$p5[fagg$yr >= "2011" & fagg$yr <= "2022"]), 3), "\n")
}
