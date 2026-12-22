# download_lots.R -- DOWNLOAD step (rebuild.sh stage "download"; before build_passthrough.R).
# Writes data/raw/fees_il/vacant_lots.csv and zcta.zip (O). Raw data is not committed; see docs/DATA_PROVENANCE.md.
# Vacant lots sold for homes in Illinois, plus ZIP code locations. Public sources, no keys.
# Run from the repository root. Set REFRESH=1 for a fresh snapshot.
library(httr2)
raw <- "data/raw/fees_il"
dir.create(raw, recursive = TRUE, showWarnings = FALSE)
fetch <- function(name, req) {
  dest <- file.path(raw, name)
  if (file.exists(dest) && Sys.getenv("REFRESH") != "1") return(invisible(NULL))
  message(name)
  tmp <- tempfile(tmpdir = raw)
  on.exit(unlink(tmp))
  req |> req_timeout(240) |> req_retry(max_tries = 3) |> req_perform(path = tmp)
  stopifnot(file.size(tmp) > 100, file.rename(tmp, dest))
}
# Form PTAX-203: current use A = vacant land, intended use B = residence.
# Leave out sales that are unlikely to show the market price of one empty lot.
no <- c("line_9_new_construction", "line_9_major_remodeling", "line_1_split_parcel", "line_10b_sale_between_related",
        "line_10c_transfer_of_100", "line_10d_court_ordered_sale", "line_10e_sale_in_lieu_of", "line_10f_condemnation",
        "line_10g_short_sale", "line_10h_bank_reo", "line_10i_auction_sale", "line_10n_buyer_is_an_adjacent")
where <- paste(c("date_recorded >= '2021-01-01' AND date_recorded < '2026-01-01'", "line_2_total_parcels='1'",
                 "line_8_current_use='A'", "line_8_intended_use='B'", paste0(no, "=false")), collapse = " AND ")
# No names, addresses or parcel numbers are requested.
fetch("vacant_lots.csv", request("https://data.illinois.gov/resource/it54-y4c6.csv") |>
  req_url_query("$select" = paste("declaration_id,date_recorded,line_1_county,line_1_city,line_1_zip_code,",
                                  "line_1_lot_size_or_acreage,line_13_net_consideration"),
                "$where" = where, "$order" = "declaration_id", "$limit" = 50000))
fetch("zcta.zip", request("https://www2.census.gov/geo/docs/maps-data/data/gazetteer/2024_Gazetteer/2024_Gaz_zcta_national.zip"))
