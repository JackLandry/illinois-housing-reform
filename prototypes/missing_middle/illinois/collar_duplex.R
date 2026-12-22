# EXPLORATORY / ILLUSTRATIVE -- second-stage Missing Middle data check (Will, Kane, DuPage).
# Run from the repository root after data/raw/new_construction_values_il is populated by
# prototypes/new_construction_values_il/download.R. Parcel-level records stay in ignored data/.
suppressPackageStartupMessages({
  library(tidyverse)
  library(httr2)
})

source("prototypes/missing_middle/illinois/collar_duplex_lib.R")

raw_dir <- "data/raw/missing_middle_collar"
cache_dir <- "data/cache/missing_middle_collar"
out_dir <- "prototypes/missing_middle/illinois/output"
for (d in c(raw_dir, cache_dir, out_dir)) dir.create(d, recursive = TRUE, showWarnings = FALSE)
refresh <- identical(Sys.getenv("REFRESH"), "1")

dupage_url <- "https://gis.dupageco.org/arcgis/rest/services/DuPage_County_IL/ParcelsWithRealEstateCC/MapServer/0"
kane_url <- "https://gistech.countyofkane.org/arcgis/rest/services/KanePINList/MapServer/0"

arcgis_all <- function(url, where, fields, page = 1000) {
  out <- list()
  offset <- 0
  repeat {
    body <- request(paste0(url, "/query")) |>
      req_url_query(
        where = where, outFields = fields, returnGeometry = "false",
        orderByFields = "OBJECTID", resultOffset = offset, resultRecordCount = page, f = "json"
      ) |>
      req_timeout(120) |> req_retry(max_tries = 4) |> req_perform() |>
      resp_body_json(simplifyVector = TRUE)
    if (!is.null(body$error)) stop(body$error$message)
    rows <- body$features$attributes
    if (is.null(rows) || nrow(rows) == 0) break
    out[[length(out) + 1]] <- as_tibble(rows)
    if (!isTRUE(body$exceededTransferLimit)) break
    offset <- offset + page
  }
  bind_rows(out)
}

cached <- function(path, fetch) {
  if (file.exists(path) && !refresh) return(read_csv(path, col_types = cols(.default = "c"), show_col_types = FALSE))
  x <- fetch()
  write_csv(x, path, na = "")
  x
}

dupage_raw <- cached(file.path(raw_dir, "dupage_duplex_legal.csv"), function() {
  arcgis_all(
    dupage_url,
    paste(
      "UPPER(LEGALDES1) LIKE '%DUPLEX%' OR UPPER(LEGALDES2) LIKE '%DUPLEX%'",
      "OR UPPER(LEGALDES3) LIKE '%DUPLEX%'"
    ),
    "OBJECTID,PIN,LEGALDES1,LEGALDES2,LEGALDES3,PROPCITY,REA017_PROP_CLASS,ACREAGE"
  )
})
kane_raw <- cached(file.path(raw_dir, "kane_duplex_legal.csv"), function() {
  arcgis_all(
    kane_url, "UPPER(LegalDesc) LIKE '%DUPLEX%'",
    "OBJECTID,PIN,LegalDesc,SiteCity,UseCode,UseCodeDescription,RecordedAcreage"
  )
})

flagged <- bind_rows(
  dupage_raw |>
    transmute(
      county = "DuPage", pin = collar_pin_digits(PIN),
      legal = str_squish(paste(LEGALDES1, LEGALDES2, LEGALDES3)),
      city = str_squish(PROPCITY), class = REA017_PROP_CLASS,
      acres = suppressWarnings(as.numeric(ACREAGE)),
      development = collar_development_name("DuPage", str_squish(LEGALDES1))
    ),
  kane_raw |>
    transmute(
      county = "Kane", pin = collar_pin_digits(PIN), legal = LegalDesc,
      city = str_squish(SiteCity), class = UseCode,
      acres = suppressWarnings(as.numeric(RecordedAcreage)),
      development = collar_development_name("Kane", LegalDesc)
    )
) |>
  filter(collar_duplex_label(legal), !is.na(pin)) |>
  distinct(county, pin, .keep_all = TRUE)

read_all <- function(pattern) {
  list.files("data/raw/new_construction_values_il", pattern, full.names = TRUE) |>
    map(\(p) read_csv(p, col_types = cols(.default = "c"), show_col_types = FALSE)) |>
    list_rbind()
}
sales <- bind_rows(read_all("^sales20.*csv$"), read_all("^resale20.*csv$")) |>
  filter(line_1_county %in% c("Will", "Kane", "DuPage")) |>
  collar_screen_sales()

linked <- sales |>
  left_join(flagged |> select(county, pin, development, flagged_city = city, class),
            by = c("county", "pin"), relationship = "many-to-one") |>
  mutate(duplex_label = !is.na(development), market = if_else(new_construction, "new construction", "resale"))

summary_tbl <- linked |>
  summarise(
    screened_sales = n(),
    duplex_labeled_sales = sum(duplex_label),
    distinct_developments = n_distinct(development[duplex_label]),
    median_price_duplex_labeled = median(price[duplex_label], na.rm = TRUE),
    median_price_other = median(price[!duplex_label], na.rm = TRUE),
    .by = c(county, market)
) |>
  mutate(across(starts_with("median"), ~ if_else(duplex_labeled_sales < 10 & str_detect(cur_column(), "duplex"), NA_real_, .x))) |>
  arrange(county, market)
write_csv(summary_tbl, file.path(out_dir, "collar_duplex_summary.csv"), na = "")

parcel_tbl <- flagged |>
  summarise(flagged_parcels = n(), developments = n_distinct(development), .by = county) |>
  bind_rows(tibble(county = "Will", flagged_parcels = NA_integer_, developments = NA_integer_)) |>
  arrange(county)
write_csv(parcel_tbl, file.path(out_dir, "collar_duplex_parcels.csv"), na = "")

by_year <- linked |>
  filter(duplex_label) |>
  summarise(sales = n(), .by = c(county, market, year)) |>
  arrange(county, market, year)
write_csv(by_year, file.path(out_dir, "collar_duplex_by_year.csv"), na = "")

write_csv(linked |> filter(duplex_label) |> select(-duplex_label),
          file.path(cache_dir, "duplex_labeled_sales.csv"), na = "")
write_csv(flagged, file.path(cache_dir, "duplex_flagged_parcels.csv"), na = "")

fmt <- function(x) format(x, big.mark = ",")
lines <- c(
  "# Will, Kane and DuPage: can records identify duplex sales?",
  "",
  paste0("Generated ", Sys.Date(), ". Parcel-level records remain local."),
  "",
  "## Result",
  "",
  paste0(
    "DuPage and Kane parcel tables name duplex subdivisions in their legal descriptions; Will's public parcel service ",
    "carries only PIN and geometry. A legal-description label is a lead: it shows the assessor or plat names a duplex area, ",
    "not that the sold parcel is one side of a two-home building, what the deed transferred, or the home's floor area. ",
    "None of the three public parcel services publishes building area, so no size-matched price comparison is possible from these layers."
  ),
  "",
  "| County | Parcels with a duplex label | Distinct plat names |",
  "|---|---:|---:|",
  paste0("| ", parcel_tbl$county, " | ", ifelse(is.na(parcel_tbl$flagged_parcels), "no field available", fmt(parcel_tbl$flagged_parcels)),
         " | ", ifelse(is.na(parcel_tbl$developments), "—", fmt(parcel_tbl$developments)), " |"),
  "",
  "## Linked 2021–25 use-B sales (single parcel, positive price, no reported exception)",
  "",
  "| County | Sale type | Screened sales | Duplex-labeled | Plats | Median duplex-labeled | Median other |",
  "|---|---|---:|---:|---:|---:|---:|",
  paste0("| ", summary_tbl$county, " | ", summary_tbl$market, " | ", fmt(summary_tbl$screened_sales), " | ",
         fmt(summary_tbl$duplex_labeled_sales), " | ", summary_tbl$distinct_developments, " | ",
         ifelse(is.na(summary_tbl$median_price_duplex_labeled), "n<10", paste0("$", fmt(round(summary_tbl$median_price_duplex_labeled)))),
         " | $", fmt(round(summary_tbl$median_price_other)), " |"),
  "",
  "Medians are descriptive only: they are not adjusted for size, age, location or lot, and are suppressed below 10 sales.",
  "",
  "## What this does not establish",
  "",
  "- A legal description naming a duplex plat does not identify building form of each parcel or whether one dwelling or a package sold.",
  "- Kane's `SUBDIVISION: Duplexes - ...` text appears to be an assessor grouping label that spans several plats; it was inferred from a sample of records, and its definition has not been confirmed from county documentation.",
  "- Resales of duplex-labeled parcels may be old buildings. Only new-construction filings (MyDec line 9) bear on new homes, and that flag is a filer-reported checkbox, not a build year.",
  "- Will County: no building, subdivision-name or use field was found in its public GIS parcel layer. A search summary (not a page read in full) said a commercial aggregator reports no building-area coverage for Will; it is not used as evidence."
)
writeLines(lines, file.path(out_dir, "collar_duplex_check.md"))
cat(paste(lines, collapse = "\n"), "\n")
