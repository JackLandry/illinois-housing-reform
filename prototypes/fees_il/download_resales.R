# download_resales.R -- DOWNLOAD step; writes resale<year>q<n>.csv (O) to data/raw/new_construction_values_il/ for build_values.R.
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
for (y in 2021:2025) for (q in 1:4) {
  start <- as.Date(sprintf("%d-%02d-01", y, 3*q-2))
  end <- seq(start, by="3 months", length.out=2)[2]
  fetch(paste0("resale", y, "q", q, ".csv"), soda("data.illinois.gov", "it54-y4c6",
    paste("declaration_id,date_recorded,line_1_county,line_1_city,line_1_primary_pin,line_2_total_parcels,",
          "line_8_current_use,line_8_current_number_of,line_9_new_construction,line_9_major_remodeling,",
          "line_10b_sale_between_related,line_10c_transfer_of_100,line_10d_court_ordered_sale,",
          "line_10e_sale_in_lieu_of,line_10f_condemnation,line_10g_short_sale,line_10h_bank_reo,",
          "line_10i_auction_sale,line_10q_sale_leaseback,line_13_net_consideration,_203_a_line_8_fair_reflection"),
    sprintf("date_recorded >= '%s' AND date_recorded < '%s' AND line_9_new_construction=false AND line_8_current_use='B' AND line_13_net_consideration>=40000 AND line_10b_sale_between_related=false AND line_2_total_parcels=1", start,end),
    "declaration_id") |> req_url_query("$limit"=100000))
}
