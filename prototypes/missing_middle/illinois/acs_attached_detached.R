# EXPLORATORY / ILLUSTRATIVE -- ACS cross-check for the Missing Middle price question.
# Compares owner-reported values of attached vs detached one-unit homes.
# Needs housing2022-2024.zip and puma.zip from prototypes/new_construction_values_il/download.R.
# Writes aggregate output only; no household records are saved.
suppressPackageStartupMessages({
  library(tidyverse)
  library(sf)
})

raw <- "data/raw/new_construction_values_il"
out_dir <- "prototypes/missing_middle/illinois/output"
dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)
set.seed(20261220)
source("prototypes/missing_middle/illinois/acs_attached_detached_lib.R")

pumas <- st_read(
  paste0("/vsizip/", normalizePath(file.path(raw, "puma.zip"))),
  quiet = TRUE
) |>
  st_drop_geometry() |>
  filter(STATEFP20 == "17") |>
  transmute(
    PUMA = stringr::str_pad(as.character(PUMACE20), 5, side = "left", pad = "0"),
    puma_name = NAMELSAD20,
    reporting_group = puma_reporting_group(PUMA)
  )
stopifnot(!anyDuplicated(pumas$PUMA))
write_csv(pumas, file.path(out_dir, "acs_puma_crosswalk.csv"))

read_year <- function(y) {
  zip <- file.path(raw, paste0("housing", y, ".zip"))
  files <- grep("psam_h17\\.csv$", unzip(zip, list = TRUE)$Name, value = TRUE)
  stopifnot(length(files) == 1)
  read_csv(
    unz(zip, files),
    show_col_types = FALSE,
    col_select = c(PUMA, WGTP, TEN, BLD, VALP, BDSP, RMSP, YRBLT),
    col_types = cols(.default = col_double(), PUMA = col_character())
  ) |>
    mutate(
      PUMA = stringr::str_pad(PUMA, width = 5, side = "left", pad = "0"),
      year = y
    ) |>
    left_join(pumas, by = "PUMA", relationship = "many-to-one")
}

acs <- map(2022:2024, read_year) |> list_rbind()

unmatched <- acs |>
  filter(is.na(reporting_group)) |>
  summarise(n = n(), weighted_homes = sum(WGTP), .by = c(year, PUMA)) |>
  left_join(pumas |> select(PUMA, puma_name), by = "PUMA")
write_csv(unmatched, file.path(out_dir, "acs_puma_unmatched.csv"))

regional_totals <- acs |>
  filter(!is.na(reporting_group)) |>
  summarise(n = n(), weighted_homes = sum(WGTP), .by = c(year, reporting_group))
reconciliation <- acs |>
  summarise(
    n_illinois = n(),
    weighted_illinois = sum(WGTP),
    n_matched = sum(!is.na(reporting_group)),
    weighted_matched = sum(WGTP[!is.na(reporting_group)]),
    n_unmatched = sum(is.na(reporting_group)),
    weighted_unmatched = sum(WGTP[is.na(reporting_group)]),
    .by = year
  ) |>
  left_join(
    regional_totals |>
      summarise(regional_weighted_sum = sum(weighted_homes), .by = year),
    by = "year"
  ) |>
  mutate(weight_difference = regional_weighted_sum - weighted_illinois)
write_csv(regional_totals, file.path(out_dir, "acs_puma_weighted_totals.csv"))
write_csv(reconciliation, file.path(out_dir, "acs_puma_reconciliation.csv"))
stopifnot(
  all(reconciliation$n_unmatched == 0),
  all(abs(reconciliation$weight_difference) < 0.01)
)

own <- acs |>
  filter(
    !is.na(reporting_group),
    TEN %in% 1:2,
    !is.na(VALP), VALP > 0,
    BLD %in% 2:4,
    !is.na(BDSP), !is.na(RMSP), !is.na(YRBLT),
    WGTP > 0
  ) |>
  mutate(
    type = recode(
      BLD,
      `2` = "Detached",
      `3` = "Attached one-unit",
      `4` = "Two apartments"
    ),
    built_2010_plus = YRBLT >= 2010
  )

wmedian <- function(x, w) {
  o <- order(x)
  x <- x[o]
  w <- w[o]
  x[which(cumsum(w) >= sum(w) / 2)[1]]
}

samples <- list(
  "All ages" = own,
  "Built 2010 or later" = own |> filter(built_2010_plus)
)

raw_tbl <- imap(samples, \(d, sample_name) {
  d |>
    summarise(
      sample = sample_name,
      n = n(),
      weighted_homes = sum(WGTP),
      median_value = wmedian(VALP, WGTP),
      median_rooms = wmedian(RMSP, WGTP),
      median_bedrooms = wmedian(BDSP, WGTP),
      n_pumas = n_distinct(PUMA),
      .by = c(reporting_group, type)
    )
}) |>
  list_rbind()
write_csv(raw_tbl, file.path(out_dir, "acs_attached_detached_raw.csv"))

fit_gap <- function(d) {
  types <- c("Detached", "Attached one-unit", "Two apartments")
  counts <- table(factor(d$type, levels = types))
  if (counts[["Detached"]] == 0 || counts[["Attached one-unit"]] == 0) {
    return(c("Attached one-unit" = NA_real_, "Two apartments" = NA_real_))
  }
  d <- d |>
    mutate(type = factor(type, levels = types))
  m <- lm(
    log(VALP) ~ type + factor(RMSP) + factor(BDSP) + factor(YRBLT) +
      factor(year) + factor(PUMA),
    data = d,
    weights = WGTP
  )
  coef <- stats::coef(m)
  terms <- c("typeAttached one-unit", "typeTwo apartments")
  estimates <- unname(coef[terms])
  names(estimates) <- c("Attached one-unit", "Two apartments")
  100 * (exp(estimates) - 1)
}

boot_gap <- function(d, B = 100) {
  pumas <- unique(d$PUMA)
  if (length(pumas) == 0) {
    return(matrix(NA_real_, nrow = B, ncol = 2,
                  dimnames = list(NULL, c("Attached one-unit", "Two apartments"))))
  }
  draws <- map(seq_len(B), \(i) {
    sampled <- sample(pumas, length(pumas), replace = TRUE)
    boot <- map(seq_along(sampled), \(j) {
      d |> filter(PUMA == sampled[j]) |> mutate(PUMA = paste0(PUMA, "_", j))
    }) |>
      list_rbind()
    fit_gap(boot)
  }) |>
    do.call(what = rbind)
  colnames(draws) <- c("Attached one-unit", "Two apartments")
  draws
}

count_type <- function(counts, type, column) {
  value <- counts[[column]][counts$type == type]
  if (length(value) == 0) 0L else value
}

interval <- function(draws, comparison, probability) {
  values <- draws[, comparison]
  if (all(is.na(values))) NA_real_ else {
    quantile(values, probability, na.rm = TRUE, names = FALSE)
  }
}

reporting_groups <- c(
  "Chicago",
  "Suburban Cook",
  "DuPage",
  "Kane, Kendall, Lake, McHenry and Will",
  "Rest of Illinois"
)
sample_results <- imap(samples, \(sample_data, sample_name) {
  map(reporting_groups, \(group) {
    d <- sample_data |> filter(reporting_group == group)
    estimates <- fit_gap(d)
    draws <- boot_gap(d)
    type_counts <- d |>
      summarise(n = n(), n_pumas = n_distinct(PUMA), .by = type)
    n_detached <- count_type(type_counts, "Detached", "n")
    n_pumas_detached <- count_type(type_counts, "Detached", "n_pumas")

    map2_dfr(
      names(estimates),
      seq_along(estimates),
      \(comparison, i) {
        comparison_type <- comparison
        n_comparison <- count_type(type_counts, comparison_type, "n")
        n_pumas_comparison <- count_type(type_counts, comparison_type, "n_pumas")
        common_pumas <- d |>
          filter(type %in% c("Detached", comparison_type)) |>
          summarise(types = n_distinct(type), .by = PUMA) |>
          filter(types == 2) |>
          nrow()
        lo <- interval(draws, comparison_type, 0.025)
        hi <- interval(draws, comparison_type, 0.975)
        thin_reasons <- c(
          if (n_comparison < 30) "fewer than 30 comparison homes",
          if (common_pumas < 5) "fewer than 5 PUMAs contain both types"
        )
        tibble(
          sample = sample_name,
          reporting_group = group,
          comparison = paste(comparison_type, "vs detached"),
          n_detached = n_detached,
          n_comparison = n_comparison,
          n_pumas = n_distinct(d$PUMA),
          n_pumas_detached = n_pumas_detached,
          n_pumas_comparison = n_pumas_comparison,
          n_common_pumas = common_pumas,
          pct_gap = estimates[[comparison_type]],
          lo95 = lo,
          hi95 = hi,
          thin_sample = length(thin_reasons) > 0,
          thin_reason = paste(thin_reasons, collapse = "; ")
        )
      }
    )
  }) |>
    list_rbind()
}) |>
  list_rbind()
write_csv(sample_results, file.path(out_dir, "acs_attached_detached_gap.csv"))

print(reconciliation)
print(raw_tbl)
print(sample_results)
