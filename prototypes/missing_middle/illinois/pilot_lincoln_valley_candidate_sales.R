# Reproduce the local sale-to-footprint screen for Lincoln Valley.
# Transaction-level links and the editable review queue stay in ignored cache.
suppressPackageStartupMessages(library(tidyverse))
source("prototypes/missing_middle/illinois/collar_duplex_lib.R")
source("prototypes/missing_middle/illinois/lincoln_valley_candidate_sales_lib.R")

cache_dir <- "data/cache/missing_middle_collar"
parcel_path <- file.path(cache_dir, "lincoln_valley_parcels.csv")
footprint_path <- file.path(cache_dir, "lincoln_valley_footprint_review.csv")
review_path <- file.path(cache_dir, "lincoln_valley_candidate_sales_review.csv")
summary_path <- "prototypes/missing_middle/illinois/output/lincoln_valley_candidate_sales_by_year.csv"
sales_dir <- "data/raw/new_construction_values_il"

required_inputs <- c(parcel_path, footprint_path)
missing_inputs <- required_inputs[!file.exists(required_inputs)]
if (length(missing_inputs) > 0) {
  stop(
    "Missing local inputs: ", paste(missing_inputs, collapse = ", "),
    ". Run pilot_lincoln_valley.R and pilot_lincoln_valley_footprints.R first.",
    call. = FALSE
  )
}

sales_paths <- list.files(sales_dir, "^(sales|resale)20.*csv$", full.names = TRUE)
if (length(sales_paths) == 0) {
  stop("No sales or resale CSVs found in ", sales_dir, ".", call. = FALSE)
}

parcel_records <- read_csv(
  parcel_path,
  col_types = cols(.default = "c"),
  show_col_types = FALSE
)
parcel_pins <- parcel_records |>
  transmute(pin = collar_pin_digits(PIN))

footprint_review <- read_csv(
  footprint_path,
  col_types = cols(.default = "c"),
  show_col_types = FALSE
) |>
  mutate(
    pin = collar_pin_digits(PIN),
    footprint_id = as.character(footprint_id),
    footprint_lots = as.integer(footprint_lots)
  )
parcel_phase <- parcel_records |>
  transmute(
    pin = collar_pin_digits(PIN),
    parcel_phase_text = str_extract(
      str_to_upper(coalesce(LegalDesc, "")),
      "PHASE\\s+[0-9]+"
    )
  )
footprint_review <- footprint_review |>
  left_join(parcel_phase, by = "pin")

if (!setequal(parcel_pins$pin, footprint_review$pin)) {
  stop("Parcel and footprint-review PIN sets differ; inspect the local caches.", call. = FALSE)
}

raw_sales <- sales_paths |>
  map(\(path) read_csv(
    path,
    col_types = cols(.default = "c"),
    show_col_types = FALSE
  )) |>
  list_rbind()

screened_sales <- raw_sales |>
  filter(line_1_county == "Kane") |>
  collar_screen_sales()

linked_sales <- lincoln_valley_link_sales(
  screened_sales,
  parcel_pins,
  footprint_review
)
construction_sales <- linked_sales |>
  filter(new_construction %in% TRUE)
candidate_sales <- lincoln_valley_candidate_sales(linked_sales)

footprint_groups <- c(
  "one_parcel", "two_parcels", "three_or_more_parcels", "no_match"
)
summary <- construction_sales |>
  mutate(
    footprint_class = case_when(
      is.na(footprint_id) | is.na(footprint_lots) ~ "no_match",
      footprint_lots == 1L ~ "one_parcel",
      footprint_lots == 2L ~ "two_parcels",
      footprint_lots >= 3L ~ "three_or_more_parcels",
      TRUE ~ "no_match"
    )
  ) |>
  count(year, footprint_class, name = "sales") |>
  complete(
    year,
    footprint_class = footprint_groups,
    fill = list(sales = 0L)
  ) |>
  pivot_wider(
    names_from = footprint_class,
    values_from = sales,
    values_fill = 0L
  ) |>
  mutate(total_sales = rowSums(across(all_of(footprint_groups)))) |>
  select(year, all_of(footprint_groups), total_sales) |>
  arrange(year)

review_fields <- c(
  "review_status", "building_form", "what_sold", "interior_area_sqft",
  "evidence_reference", "review_notes"
)
review_queue <- candidate_sales |>
  transmute(
    declaration_id,
    year,
    price,
    PIN,
    pin,
    SiteAddress,
    parcel_phase_text,
    footprint_id,
    footprint_lots,
    candidate_transactions_on_footprint,
    review_status = "Pending",
    building_form = NA_character_,
    what_sold = NA_character_,
    interior_area_sqft = NA_real_,
    evidence_reference = NA_character_,
    review_notes = NA_character_
  )

if (file.exists(review_path)) {
  previous_review <- read_csv(
    review_path,
    col_types = cols(
      declaration_id = col_character(),
      PIN = col_character(),
      pin = col_character()
    ),
    show_col_types = FALSE
  )
  missing_review_fields <- setdiff(c("declaration_id", review_fields), names(previous_review))
  if (length(missing_review_fields) > 0) {
    stop(
      "Existing local review file is missing required fields: ",
      paste(missing_review_fields, collapse = ", "),
      call. = FALSE
    )
  }
  if (anyNA(previous_review$declaration_id) ||
      any(previous_review$declaration_id == "") ||
      anyDuplicated(previous_review$declaration_id)) {
    stop("Existing local review file has missing or duplicate declaration IDs.", call. = FALSE)
  }
  removed_reviews <- previous_review |>
    distinct(declaration_id) |>
    anti_join(review_queue |> distinct(declaration_id), by = "declaration_id")
  if (nrow(removed_reviews) > 0) {
    stop(
      "The current screen no longer contains declarations in the local review file. ",
      "Preserve or reconcile those annotations before regenerating the queue.",
      call. = FALSE
    )
  }

  saved_fields <- previous_review |>
    select(declaration_id, all_of(review_fields)) |>
    rename_with(\(column) paste0(column, "_saved"), all_of(review_fields))
  review_queue <- review_queue |>
    left_join(saved_fields, by = "declaration_id")
  for (field in review_fields) {
    saved_field <- paste0(field, "_saved")
    review_queue[[field]] <- coalesce(review_queue[[saved_field]], review_queue[[field]])
  }
  review_queue <- review_queue |>
    select(-ends_with("_saved"))
}

dir.create(cache_dir, recursive = TRUE, showWarnings = FALSE)
dir.create(dirname(summary_path), recursive = TRUE, showWarnings = FALSE)
write_csv(review_queue, review_path)
write_csv(summary, summary_path)

cat(
  "Linked screened sales: ", nrow(linked_sales),
  "; new-construction sales: ", nrow(construction_sales), ".\n",
  sep = ""
)
cat(
  "Two-parcel candidate transactions: ", nrow(candidate_sales),
  " across ", n_distinct(candidate_sales$footprint_id), " footprints.\n",
  sep = ""
)
print(candidate_sales |> count(year, name = "transactions"))
cat("Aggregate summary: ", summary_path, "\n", sep = "")
cat("Local review queue: ", review_path, "\n", sep = "")
