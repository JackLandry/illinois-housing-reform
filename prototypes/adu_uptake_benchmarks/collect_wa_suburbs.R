# Collect ADU permit candidates for two Washington suburban/mid-density donors: Bellevue and Tacoma.
# Exploratory (not part of the live rebuild). Run from repo root:
#   Rscript prototypes/adu_uptake_benchmarks/collect_wa_suburbs.R
# Outputs: dated raw exports + query metadata in data/raw/adu_benchmarks/{bellevue,tacoma}/ (gitignored).
# Status of each source: observed municipal permit records; no cleaning is applied here.
suppressPackageStartupMessages({library(httr2); library(jsonlite); library(dplyr); library(readr); library(purrr); library(stringr)})

sources <- list(
  bellevue = list(
    url = "https://services1.arcgis.com/EYzEZbDhXZjURPbP/arcgis/rest/services/Bellevue_Permit_Data_ADU/FeatureServer/0",
    # Flag, ADU text, or any residential new-build / addition / remodel type (needed for host and new-home linkage)
    where = paste("ADU = 'Yes'",
                  "UPPER(PROJECTDESCRIPTION) LIKE '%ADU%'",
                  "UPPER(PROJECTDESCRIPTION) LIKE '%ACCESSORY DWELLING%'",
                  "UPPER(PERMITTYPEDESCRIPTION) LIKE 'SINGLE FAMILY NEW%'",
                  "UPPER(PERMITTYPEDESCRIPTION) LIKE 'SF NEW%'", sep = " OR ")),
  tacoma = list(
    url = "https://services3.arcgis.com/SCwJH1pD8WSn5T5y/arcgis/rest/services/Accela_Permit_Data_(Tacoma)_DEV/FeatureServer/0",
    where = paste("UPPER(description) LIKE '%ADU%'",
                  "UPPER(description) LIKE '%ACCESSORY DWELLING%'",
                  "UPPER(description) LIKE '%DADU%'",
                  "UPPER(description) LIKE '%MOTHER-IN-LAW%'",
                  "UPPER(description) LIKE '%DETACHED DWELLING%'", sep = " OR "))
)

fetch_all <- function(url, where, page = 1000) {
  count <- request(paste0(url, "/query")) |>
    req_url_query(where = where, returnCountOnly = "true", f = "json") |>
    req_perform() |> resp_body_json() |> pluck("count")
  rows <- list(); offset <- 0
  repeat {
    resp <- request(paste0(url, "/query")) |>
      req_url_query(where = where, outFields = "*", returnGeometry = "false", f = "json",
                    orderByFields = "OBJECTID", resultOffset = offset, resultRecordCount = page) |>
      req_retry(max_tries = 3) |> req_perform() |> resp_body_string() |> fromJSON(simplifyVector = TRUE)
    feats <- resp$features$attributes
    if (is.null(feats) || nrow(feats) == 0) break
    rows[[length(rows) + 1]] <- feats
    offset <- offset + nrow(feats)
    if (!isTRUE(resp$exceededTransferLimit) && nrow(feats) < page) break
  }
  list(count = count, data = bind_rows(rows))
}

today <- format(Sys.Date(), "%Y%m%d")
for (nm in names(sources)) {
  s <- sources[[nm]]
  dir <- file.path("data/raw/adu_benchmarks", nm); dir.create(dir, recursive = TRUE, showWarnings = FALSE)
  res <- fetch_all(s$url, s$where)
  stopifnot(nrow(res$data) == res$count)  # pagination check against server count
  write_csv(res$data, file.path(dir, sprintf("%s_permits_adu_candidates_%s.csv", nm, today)))
  write_json(list(source = s$url, where = s$where, server_count = res$count, rows = nrow(res$data),
                  retrieved = as.character(Sys.time())), file.path(dir, sprintf("%s_query_metadata_%s.json", nm, today)),
             auto_unbox = TRUE, pretty = TRUE)
  message(nm, ": ", nrow(res$data), " rows")
}
