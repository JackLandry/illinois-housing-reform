# download.R -- DOWNLOAD step: fetches the raw Illinois sales filings, ACS housing files, building sales and PUMA
#   boundaries (all O) into data/raw/new_construction_values_il/. Raw data is not committed (docs/DATA_PROVENANCE.md).
# Run from repository root. Set REFRESH=1 for a fresh snapshot.
library(httr2)
raw <- "data/raw/new_construction_values_il"
dir.create(raw, recursive = TRUE, showWarnings = FALSE)
options(timeout = 300)
fetch <- function(name, req) {
  dest <- file.path(raw, name)
  if (file.exists(dest) && Sys.getenv("REFRESH") != "1") return(invisible(NULL))
  message(name)
  tmp <- tempfile(tmpdir = raw)
  on.exit(unlink(tmp))
  req |> req_timeout(240) |> req_retry(max_tries = 3) |> req_perform(path = tmp)
  stopifnot(file.size(tmp) > 100, file.rename(tmp, dest))
}
soda <- function(host, id, fields, where, order) {
  request(sprintf("https://%s/resource/%s.csv", host, id)) |>
    req_url_query("$select" = fields, "$where" = where, "$order" = order, "$limit" = 50000)
}
# Keep only parcel, transaction and building fields. Include resales of large buildings for validation.
for (y in 2021:2025) {
  fetch(paste0("sales", y, ".csv"), soda("data.illinois.gov", "it54-y4c6",
    paste("declaration_id,date_recorded,line_1_county,line_1_city,line_1_primary_pin,line_2_total_parcels,",
          "line_8_current_use,line_8_current_number_of,line_9_new_construction,line_9_major_remodeling,",
          "line_10b_sale_between_related,line_10c_transfer_of_100,line_10d_court_ordered_sale,",
          "line_10e_sale_in_lieu_of,line_10f_condemnation,line_10g_short_sale,line_10h_bank_reo,",
          "line_10i_auction_sale,line_10q_sale_leaseback,line_13_net_consideration,_203_a_line_8_fair_reflection"),
    sprintf("date_recorded >= '%d-01-01' AND date_recorded < '%d-01-01' AND (line_9_new_construction=true OR line_8_current_use='E') AND line_8_current_use in ('B','D','E')", y,y+1),
    "declaration_id"))
}
fetch("cook.csv", soda("datacatalog.cookcountyil.gov","csik-bsws",
  paste("keypin,pins,year,yearbuilt,sheet,address,tot_units,finalmarketvalue_unit,finalmarketvalue,",
        "caprate,noi,vacancy,reportedoccupancy,permit_partial_demovalue,model,property_type_use,saptier,aprx_comm_sf"),
  "yearbuilt >= 2018 AND (upper(sheet) like '%MULTIFAMILY%' OR finalmarketvalue_unit>0)", "year,keypin"))
for (y in 2022:2024) {
  fetch(paste0("housing", y, ".zip"), request(sprintf("https://www2.census.gov/programs-surveys/acs/data/pums/%d/1-Year/csv_hil.zip", y)))
}
fetch("puma.zip",request("https://www2.census.gov/geo/tiger/TIGER2024/PUMA20/tl_2024_17_puma20.zip"))

fetch("residential.csv", soda("datacatalog.cookcountyil.gov", "x54s-btds",
  "pin,char_yrblt,char_use,char_apts,card", "year=2025 AND char_yrblt>=2020", "pin,card"))

# Every transfer since 2019 whose primary parcel belongs to a recently built Cook apartment building,
# whatever its reported use or construction flag. Queried in batches because the parcel list is long.
fetch_building_sales <- function() {
  dest <- file.path(raw,"building_sales.csv")
  if (file.exists(dest) && Sys.getenv("REFRESH") != "1") return(invisible(NULL))
  message("building_sales.csv")
  text <- function(x) readr::read_csv(x,col_types=readr::cols(.default="c"))
  pins <- text(file.path(raw,"cook.csv"))$pins |>
    stringr::str_extract_all("[0-9]{2}-[0-9]{2}-[0-9]{3}-[0-9]{3}-[0-9]{4}") |> unlist() |> unique() |> sort()
  fields <- paste("declaration_id,date_recorded,line_1_county,line_1_city,line_1_primary_pin,line_2_total_parcels,",
    "line_8_current_use,line_8_current_number_of,line_9_new_construction,line_9_major_remodeling,",
    "line_10b_sale_between_related,line_10c_transfer_of_100,line_10d_court_ordered_sale,",
    "line_10e_sale_in_lieu_of,line_10f_condemnation,line_10g_short_sale,line_10h_bank_reo,",
    "line_10i_auction_sale,line_10q_sale_leaseback,line_13_net_consideration,_203_a_line_8_fair_reflection")
  x <- split(pins,ceiling(seq_along(pins)/80)) |> purrr::map(function(p) {
    soda("data.illinois.gov","it54-y4c6",fields,
      sprintf("date_recorded >= '2019-01-01' AND date_recorded < '2027-01-01' AND line_1_primary_pin in ('%s')",
              paste(p,collapse="','")),"declaration_id") |>
      req_timeout(240) |> req_retry(max_tries=3) |> req_perform() |> resp_body_string() |> I() |> text()
  }) |> purrr::list_rbind()
  stopifnot(nrow(x) > 0, !anyDuplicated(x$declaration_id))
  readr::write_csv(x,dest)
}
fetch_building_sales()
