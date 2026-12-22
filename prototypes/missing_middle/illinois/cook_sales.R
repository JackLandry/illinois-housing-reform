# EXPLORATORY / ILLUSTRATIVE -- first-stage Cook County data audit for Missing Middle.
# Run from the repository root with the documented R setup.
# Transaction records and manual verification logs stay in ignored data/raw and data/cache.
suppressPackageStartupMessages({
  library(tidyverse)
  library(httr2)
})

source("prototypes/missing_middle/illinois/cook_sales_lib.R")

raw_dir <- "data/raw/missing_middle_cook"
cache_dir <- "data/cache/missing_middle_cook"
out_dir <- "prototypes/missing_middle/illinois/output"
dir.create(raw_dir, recursive = TRUE, showWarnings = FALSE)
dir.create(cache_dir, recursive = TRUE, showWarnings = FALSE)
dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)

refresh <- identical(Sys.getenv("REFRESH"), "1")
assessor_url <- "https://datacatalog.cookcountyil.gov/resource/x54s-btds.json"
parcel_url <- "https://datacatalog.cookcountyil.gov/resource/nj4t-kc8j.json"
permit_url <- "https://datacatalog.cookcountyil.gov/resource/6yjf-dfxs.json"
sales_url <- "https://data.illinois.gov/resource/it54-y4c6.json"

read_cache <- function(path) {
  readr::read_csv(path, col_types = cols(.default = "c"), show_col_types = FALSE)
}

fetch_json <- function(url, query) {
  req <- do.call(httr2::req_url_query, c(list(.req = request(url)), query))
  response <- req |>
    req_timeout(180) |>
    req_retry(max_tries = 4) |>
    req_perform()
  rows <- resp_body_json(response, simplifyVector = TRUE)
  if (length(rows) == 0) tibble() else as_tibble(rows)
}

cached_fetch <- function(path, fetch, required = character()) {
  if (file.exists(path) && !refresh) {
    cached <- read_cache(path)
    if (all(required %in% names(cached))) return(cached)
  }
  rows <- fetch()
  write_csv(rows, path, na = "")
  rows
}

assessor_fields <- paste(
  "pin,class,year,char_yrblt,char_bldg_sf,char_land_sf,char_beds,char_fbath,",
  "char_hbath,char_apts,char_use,char_type_resd,char_gar1_area,char_gar1_size,",
  "char_gar1_att,card,pin_num_cards"
)
assessor_raw <- cached_fetch(
  file.path(raw_dir, "cook_residential_2025_recent_builds.csv"),
  function() fetch_json(assessor_url, list(
    "$select" = assessor_fields,
    "$where" = "year=2025 AND char_yrblt >= 2020 AND char_yrblt <= 2025",
    "$order" = "pin,card",
    "$limit" = 50000
  ))
)
stopifnot(nrow(assessor_raw) > 0, nrow(assessor_raw) < 50000)
assessor <- clean_cook_assessor(assessor_raw)

inventory_raw <- cached_fetch(
  file.path(raw_dir, "cook_residential_sale_inventory_2021_2025.csv"),
  function() fetch_json(sales_url, list(
    "$select" = paste(
      "date_extract_y(date_recorded) as year,line_8_current_use as transfer_use,",
      "line_8_current_number_of as reported_units,line_2_total_parcels as parcels,",
      "line_9_new_construction as new_construction,count(*) as filings"
    ),
    "$where" = paste(
      "date_recorded >= '2021-01-01' AND date_recorded < '2026-01-01'",
      "AND line_1_county='Cook' AND line_8_current_use in ('B','D','E')"
    ),
    "$group" = paste(
      "date_extract_y(date_recorded),line_8_current_use,",
      "line_8_current_number_of,line_2_total_parcels,line_9_new_construction"
    ),
    "$order" = "year,transfer_use,new_construction",
    "$limit" = 50000
  ))
)
stopifnot(nrow(inventory_raw) > 0, nrow(inventory_raw) < 50000)

pins <- sort(unique(assessor$pin[!is.na(assessor$pin)]))
chunks <- split(pins, ceiling(seq_along(pins) / 100))
sales_path <- file.path(raw_dir, "cook_recent_property_sales_2021_2025.csv")
sales_raw <- cached_fetch(sales_path, function() {
  map2(chunks, seq_along(chunks), function(pin_chunk, i) {
    message("Fetching Cook parcel sales batch ", i, " of ", length(chunks))
    formatted <- cook_pin_formatted(pin_chunk)
    pin_filter <- paste0(
      "line_1_primary_pin in ('", paste(formatted, collapse = "','"), "')"
    )
    fetch_json(sales_url, list(
      "$select" = paste(
        "declaration_id,status,date_recorded,line_1_county,line_1_city,line_1_primary_pin,",
        "line_2_total_parcels,line_8_current_use,line_8_current_number_of,",
        "line_9_new_construction,line_9_major_remodeling,",
        "line_10b_sale_between_related,line_10c_transfer_of_100,",
        "line_10d_court_ordered_sale,line_10e_sale_in_lieu_of,line_10f_condemnation,",
        "line_10g_short_sale,line_10h_bank_reo,line_10i_auction_sale,",
        "line_10q_sale_leaseback,line_13_net_consideration,",
        "_203_a_line_8_fair_reflection"
      ),
      "$where" = paste(
        "date_recorded >= '2021-01-01' AND date_recorded < '2026-01-01'",
        "AND line_1_county='Cook'",
        "AND line_8_current_use in ('B','D','E')",
        "AND", pin_filter
      ),
      "$order" = "date_recorded,declaration_id",
      "$limit" = 50000
    ))
  }) |>
    list_rbind() |>
    distinct(declaration_id, .keep_all = TRUE)
}, required = c("status", "declaration_id", "line_1_primary_pin"))
sales <- clean_cook_sales(sales_raw)

locations_path <- file.path(raw_dir, "cook_parcel_locations_2025.csv")
locations_raw <- cached_fetch(locations_path, function() {
  map2(chunks, seq_along(chunks), function(pin_chunk, i) {
    message("Fetching Cook parcel-location batch ", i, " of ", length(chunks))
    pin_filter <- paste0(
      "pin in ('", paste(pin_chunk, collapse = "','"), "')"
    )
    fetch_json(parcel_url, list(
      "$select" = paste(
        "pin,year,lon,lat,census_school_district_unified_geoid"
      ),
      "$where" = paste("year=2025 AND", pin_filter),
      "$limit" = 50000
    ))
  }) |>
    list_rbind() |>
    distinct(pin, .keep_all = TRUE)
})
locations <- locations_raw |>
  transmute(
    pin = cook_pin14(pin),
    longitude = suppressWarnings(as.numeric(lon)),
    latitude = suppressWarnings(as.numeric(lat)),
    unified_school_district = as.character(census_school_district_unified_geoid)
  ) |>
  filter(!is.na(pin))

linked <- link_cook_sales(sales, assessor) |>
  left_join(locations, by = "pin", relationship = "many-to-one")

write_csv(summarize_cook_assessor(assessor),
          file.path(out_dir, "cook_assessor_inventory.csv"), na = "")
write_csv(inventory_raw,
          file.path(out_dir, "cook_sale_inventory.csv"), na = "")
write_csv(summarize_cook_sales(linked),
          file.path(out_dir, "cook_sale_linkage.csv"), na = "")
write_csv(screen_cook_inventory(sales),
          file.path(cache_dir, "linked_sale_inventory.csv"), na = "")
write_csv(tibble(
  source = c(
    "Cook Assessor residential characteristics",
    "Illinois MyDec residential filing inventory",
    "Illinois MyDec PIN-linked residential sale filings",
    "Cook Assessor parcel universe",
    "Cook Assessor residential classification descriptions"
  ),
  source_url = c(
    "https://datacatalog.cookcountyil.gov/resource/x54s-btds.json",
    "https://data.illinois.gov/resource/it54-y4c6.json",
    "https://data.illinois.gov/resource/it54-y4c6.json",
    "https://datacatalog.cookcountyil.gov/resource/nj4t-kc8j.json",
    "https://www.cookcountyassessoril.gov/residential-examples"
  ),
  vintage = c(
    "Tax year 2025; reported build year 2020-25",
    "Recorded 2021-25; Cook use codes B, D, E",
    "Recorded 2021-25; PINs in the assessor extract",
    "Tax year 2025 location extract",
    "Current page read 2026-12-20"
  ),
  access_date = as.character(Sys.Date()),
  rows_or_groups = c(
    nrow(assessor_raw), nrow(inventory_raw), nrow(sales_raw),
    nrow(locations_raw), NA_integer_
  ),
  key_fields = c(
    assessor_fields,
    "recording year, transfer use, reported units, parcel count, new-construction flag, filing count",
    "declaration ID, filing status, recorded date, county/city, primary PIN, use, units, parcel count, price and screening flags",
    "PIN, longitude, latitude, unified school-district GEOID",
    "Class 2-11: two to six residential apartments; class 2-12: two to six mixed-use apartments"
  ),
  missing_or_unverified = c(
    "No deed scope, building form, or independent unit-area evidence; multi-card area aggregation unresolved",
    "Selected residential use codes only; not all Cook transfers or all filing types",
    "Only 2025-assessor PINs; may miss splits, changed PINs, and unmatched or later-built properties",
    "Location vintage is 2025; coordinates and school district do not establish same development",
    "Descriptions do not identify side-by-side form"
  ),
  reuse_terms = c(
    "Cook County portal terms not verified",
    "Illinois portal labels source public domain; legal terms not independently reviewed",
    "Illinois portal labels source public domain; legal terms not independently reviewed",
    "Cook County portal terms not verified",
    "Documentation; data reuse terms are separate"
  )
), file.path(out_dir, "cook_source_manifest.csv"), na = "")

set.seed(2026)
permit_pins <- sort(unique(assessor$pin[assessor$class %in% c("211", "212")]))
permit_chunks <- split(permit_pins, ceiling(seq_along(permit_pins) / 100))
review_candidates <- linked |>
  filter(
    !is.na(price), price > 0, parcels == 1, !exception_flag,
    transfer_use %in% c("B", "D"),
    property_group %in% c(
      "2-6 residential apartments", "2-6 mixed-use apartments",
      "condominium", "single-residence assessment class", "row or townhouse"
    )
  ) |>
  mutate(review_group = paste(property_group, transfer_use, sep = " / ")) |>
  group_by(market_area, review_group) |>
  group_modify(~ slice_sample(.x, n = min(nrow(.x), 20))) |>
  ungroup() |>
  select(
    declaration_id, pin, year, city, market_area, transfer_use, reported_units, parcels,
    new_construction, filing_status, price, class, property_group, assessor_use, apartment_label,
    year_built, build_year_match, building_sf, land_sf, bedrooms, full_baths, half_baths,
    garage_area, garage_size, garage_attached, card_count, card_records,
    class_use_disagreement, longitude, latitude, unified_school_district,
    sale_screen, review_group
  )

permits_path <- file.path(raw_dir, "cook_candidate_permits_2020_2025.csv")
permit_pins_path <- file.path(cache_dir, "permit_query_pins.csv")
permits_raw <- if (length(permit_pins) == 0) {
  tibble()
} else {
  cached_pins <- if (file.exists(permit_pins_path) && !refresh) {
    read_cache(permit_pins_path)$pin
  } else {
    character()
  }
  if (file.exists(permits_path) && !refresh && setequal(permit_pins, cached_pins)) {
    read_cache(permits_path)
  } else {
    rows <- map2(permit_chunks, seq_along(permit_chunks), function(pin_chunk, i) {
      message("Fetching Cook 2-6-unit permit batch ", i, " of ", length(permit_chunks))
      fetch_json(permit_url, list(
        "$select" = paste(
          "pin,year,date_issued,status,job_code_primary,job_code_secondary,",
          "work_description,improvement_code_1,improvement_code_2,",
          "improvement_code_3,improvement_code_4"
        ),
        "$where" = paste(
          "year >= 2020 AND year <= 2025 AND pin in ('",
          paste(pin_chunk, collapse = "','"), "')"
        ),
        "$order" = "pin,year,date_issued",
        "$limit" = 50000
      ))
    }) |>
      list_rbind()
    write_csv(rows, permits_path, na = "")
    write_csv(tibble(pin = permit_pins), permit_pins_path)
    rows
  }
}
optional_permit_fields <- c(
  "date_issued", "status", "job_code_primary", "job_code_secondary",
  "work_description", "improvement_code_1", "improvement_code_2",
  "improvement_code_3", "improvement_code_4"
)
if (!"pin" %in% names(permits_raw)) permits_raw$pin <- character()
if (!"year" %in% names(permits_raw)) permits_raw$year <- character()
permits_raw[setdiff(optional_permit_fields, names(permits_raw))] <- NA_character_
permit_text <- permits_raw |>
  mutate(pin = cook_pin14(pin))
permit_keyword_pins <- cook_permit_keyword_pins(permits_raw)
permit_lead_sales <- linked |>
  semi_join(permit_keyword_pins, by = "pin") |>
  filter(
    transfer_use == "B", !is.na(price), price > 0, parcels == 1,
    !exception_flag, build_year_match
  ) |>
  summarise(candidate_filings = n(), .by = market_area)
permit_lead_by_area <- linked |>
  distinct(market_area) |>
  left_join(permit_lead_sales, by = "market_area") |>
  mutate(candidate_filings = coalesce(candidate_filings, 0L))
permit_lead_sales_note <- paste(
  paste0(permit_lead_by_area$market_area, ": ", permit_lead_by_area$candidate_filings),
  collapse = "; "
)
permits <- if (nrow(permits_raw) == 0) {
  tibble(pin = character(), permit_records = integer(), permit_detail = character())
} else {
  permit_text |>
    mutate(
      year = as.integer(as.numeric(year)),
      permit_detail = paste(
        year, coalesce(status, ""), coalesce(job_code_primary, ""),
        coalesce(job_code_secondary, ""), coalesce(work_description, ""),
        coalesce(improvement_code_1, ""), coalesce(improvement_code_2, ""),
        coalesce(improvement_code_3, ""), coalesce(improvement_code_4, "")
      )
    ) |>
    filter(!is.na(pin)) |>
    summarise(
      permit_records = n(),
      permit_detail = paste(sort(unique(permit_detail)), collapse = " | "),
      .by = pin
    )
}
review_candidates <- review_candidates |>
  left_join(permits, by = "pin", relationship = "many-to-one")
sample_permit_records <- permit_text |>
  filter(pin %in% unique(review_candidates$pin)) |>
  nrow()
permit_manifest <- tibble(
  source = "Cook Assessor permits",
  source_url = "https://datacatalog.cookcountyil.gov/resource/6yjf-dfxs.json",
  vintage = "2020-25 permits matched to all 2025 class 2-11/2-12 PINs with reported build years 2020-25",
  access_date = as.character(Sys.Date()),
  rows_or_groups = as.character(nrow(permits_raw)),
  key_fields = "PIN, permit year/date, status, job codes, work description, improvement codes; no owner/applicant names requested",
  missing_or_unverified = "Permit keywords are leads only; text can describe internal layout or broader buildings and does not establish completion, deed scope, or a sold duplex side",
  reuse_terms = "Cook County portal terms not verified"
)
manifest_path <- file.path(out_dir, "cook_source_manifest.csv")
write_csv(bind_rows(read_cache(manifest_path), permit_manifest), manifest_path, na = "")

reviews_path <- file.path(cache_dir, "cook_manual_reviews.csv")
if (!file.exists(reviews_path)) {
  write_csv(tibble(
    declaration_id = character(),
    building_form = character(),
    sold_scope = character(),
    interior_area_scope = character(),
    evidence_reference = character(),
    review_notes = character()
  ), reviews_path)
}
reviews <- read_cache(reviews_path)
reviewed <- review_candidates |>
  left_join(reviews, by = "declaration_id") |>
  mutate(
    verified_individual_side =
      building_form == "side-by-side duplex" &
      sold_scope == "one dwelling" &
      interior_area_scope == "one dwelling" &
      !is.na(evidence_reference) & evidence_reference != ""
  )
write_csv(reviewed, file.path(cache_dir, "cook_review_queue.csv"), na = "")

candidate_units <- linked |>
  filter(property_group == "2-6 residential apartments", transfer_use == "B",
         !is.na(price), price > 0, parcels == 1, !exception_flag, build_year_match)
confirmed_units <- sum(reviewed$verified_individual_side, na.rm = TRUE)
candidate_by_area <- linked |>
  distinct(market_area) |>
  left_join(candidate_units |>
    summarise(
      candidate_filings = n(),
      assessor_area_fields = sum(card_count == 1 & is.finite(building_sf), na.rm = TRUE),
      .by = market_area
    ), by = "market_area") |>
  mutate(across(c(candidate_filings, assessor_area_fields), ~ coalesce(.x, 0L)))
candidate_area_note <- if (nrow(candidate_by_area) == 0) {
  "none"
} else {
  paste(
    paste0(
      candidate_by_area$market_area, ": ", candidate_by_area$candidate_filings,
      " candidate filings, ", candidate_by_area$assessor_area_fields,
      " one-card assessor area fields"
    ),
    collapse = "; "
  )
}
linked_count <- sum(!is.na(linked$class))
single_parcel_count <- sum(!is.na(sales$parcels) & sales$parcels == 1L)
linked_by_area <- linked |>
  summarise(
    filings = n(),
    assessor_linked = sum(!is.na(class)),
    .by = market_area
  )
linked_area_note <- paste(
  paste0(linked_by_area$market_area, ": ", linked_by_area$filings),
  collapse = "; "
)
suburban_examples <- reviewed |>
  filter(
    market_area == "Suburban Cook",
    property_group == "2-6 residential apartments",
    transfer_use == "B",
    !build_year_match,
    stringr::str_detect(
      stringr::str_to_upper(dplyr::coalesce(permit_detail, "")),
      "NEW 3/4 FAMILY"
    )
  )
permit_example <- if (nrow(suburban_examples) > 0) {
  "A checked suburban candidate outside the assessor build-year window has Cook permit descriptions `NEW 3/4 FAMILY` and a single-family demolition, while its MyDec filing is use B on one parcel. This is evidence of a permitted small-multifamily project, not proof of completion, a duplex, or an individual-side sale; the timing mismatch excludes it from price matching."
} else {
  "No sampled suburban 2-6-unit permit description independently identifies a duplex-side sale."
}
report <- c(
  "# Cook County Missing Middle sales: first data check",
  "",
  paste0("Generated from public records on ", Sys.Date(), ". Transaction-level data and review logs remain local."),
  "",
  "## First decision",
  "",
  paste0(
    "The records identify assessor parcels in the county's two-to-six-apartment ",
    "classes, but do not by themselves establish a side-by-side duplex or whether ",
    "a deed sold one dwelling rather than the whole property. Among the sampled ",
    "candidate filings meeting the assessor build-year window, ", confirmed_units,
    " currently meet the manual evidence rule for a verified individual side. ",
    "This first-stage script does not estimate a duplex-versus-detached price difference."
  ),
  "",
  permit_example,
  "",
  "The Cook Assessor's public residential classification page, read, describes class 2-11 as two to six residential apartments and class 2-12 as two to six mixed-use apartments. The linked full classification schedule has not been read. These broad classes are not building-form or deed-scope fields; MyDec use, unit-count and parcel-count fields are retained separately and none is treated as proof that a side of a duplex sold.",
  "",
  paste0(
    "Across ", length(permit_pins),
    " recent-build class 2-11/2-12 PINs, the permit extract returned ",
    nrow(permits_raw), " records for ", n_distinct(permit_text$pin),
    " PINs. ", sum(permit_keyword_pins$keyword_records),
    " permit descriptions across ", nrow(permit_keyword_pins),
    " PINs contain a duplex/two-family/2-unit keyword. Those PINs link to ",
    "basic in-window MyDec use-B sale candidates as follows: ",
    permit_lead_sales_note,
    ". A keyword match is not a building-form or sale-scope verification; for example, one description refers to a four-unit building whose units are duplexed vertically."
  ),
  "",
  "## Coverage and linkage",
  "",
  paste0(
    "- Assessor records: ", nrow(assessor), " 2025 characteristics cards for ",
    n_distinct(assessor$pin), " PINs with reported build years 2020-25."
  ),
  paste0(
    "- Cook transfer inventory: ", sum(as.numeric(inventory_raw$filings), na.rm = TRUE),
    " filings in use codes B, D or E recorded 2021-25. This is a selected residential-use inventory, not all Cook transfers."
  ),
  paste0(
    "- PIN-linked sale records: ", nrow(sales), "; assessor class linked for ",
    linked_count, " (", round(100 * linked_count / max(1, nrow(sales)), 1),
    "%). Market split by reported city field: ", linked_area_note, "."
  ),
  paste0(
    "- Linked single-parcel filings: ", single_parcel_count,
    "; positive-price class 2-11 / transfer-use-B candidate filings without a reported exception by market: ",
    candidate_area_note, "."
  ),
  paste0(
    "- Manual review sample: ", nrow(reviewed),
    " filings stratified by Chicago/suburban Cook and assessor/use group; matching class 2-11/2-12 permit records: ",
    sample_permit_records, "; verified individual sides: ",
    confirmed_units, ". Review evidence is recorded locally in `data/cache/missing_middle_cook/cook_manual_reviews.csv`."
  ),
  "",
  "## Interpretation and next step",
  "",
  "A one-card assessor building area is not assumed to be the area of one dwelling. Multi-card PINs, missing cards, class/use disagreements, whole-building transfers, and later assessment dates remain explicit review issues. This first check does not estimate a price premium or discount, does not identify a causal effect, and does not change the app.",
  "",
  "Review the local queue against public permits, plats, condominium declarations or property cards, recording the source and what the evidence establishes. Only after an individual dwelling sale, building form and unit-level area are all verified should nearby detached sales be matched on sale year, interior area and neighborhood. Cook County source reuse terms remain unverified."
)
writeLines(report, file.path(out_dir, "cook_first_check.md"))

cat(paste(report, collapse = "\n"), "\n")
