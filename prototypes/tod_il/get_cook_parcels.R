# =====================================================================================================
# get_cook_parcels.R -- download 2020 Cook County parcel outlines and building classes for Chicago
# =====================================================================================================
# PURPOSE: the lot-level Chicago calibration (build_chicago_lots.R) needs each lot's size and what stood on it
#   before 2021. This is a download-only script; no modeling happens here.
# INPUTS (OBSERVED, Cook County Open Data portal, datacatalog.cookcountyil.gov): dataset 2yvh-uwrw (parcel outlines,
#   Chicago) and nj4t-kc8j (2020 assessor class, "City" triad). No owner, address or mailing fields are requested.
# OUTPUTS: paged files in data/raw/cook_parcels_2020/ (outline_*.geojson, class_*.csv); not in git (about 300 MB).
# PIPELINE: not in stage_transit of scripts/rebuild.sh (a manual one-time download; see README.md "Pipeline").
#   Rerunning skips pages already on disk; failed pages are retried 4 times with 5, 10, 15, 20 s waits.
# RUN: Rscript prototypes/tod_il/get_cook_parcels.R
#
# Downloads 2020 Cook County parcels for Chicago: lot outlines and building class, as they stood before 2021.
#
# Used ONLY to calibrate Chicago building rates. Statewide predictions must not read these files.
# No owner, address or mailing fields are requested. Files go to data/raw (not in git).
#
# Run from repo root: Rscript prototypes/tod_il/get_cook_parcels.R
suppressPackageStartupMessages(library(tidyverse))
options(timeout = 1800)   # seconds; large pages can be slow
RAW <- "data/raw/cook_parcels_2020"; dir.create(RAW, showWarnings = FALSE, recursive = TRUE)
HOST <- "https://datacatalog.cookcountyil.gov/resource/"
PAGE <- 50000             # rows per request (Socrata API paging; a convenience limit, not a model choice)

# get_pages(): download rows 0..n-1 in PAGE-sized chunks into RAW, skipping chunks that exist.
get_pages <- function(id, ext, query, n, stem) {
  walk(seq(0, n - 1, PAGE), \(skip) {
    f <- file.path(RAW, sprintf("%s_%07d.%s", stem, skip, ext))
    if (file.exists(f)) return()
    q <- c(query, list(`$limit` = format(PAGE, scientific = FALSE), `$offset` = format(skip, scientific = FALSE)))
    url <- paste0(HOST, id, ".", ext, "?", str_c(names(q), map_chr(q, \(v) URLencode(v, reserved = TRUE)), sep = "=", collapse = "&"))
    for (i in 1:4) { ok <- tryCatch(download.file(url, paste0(f, ".part"), quiet = TRUE) == 0, error = \(e) FALSE); if (ok) break; Sys.sleep(5 * i) }
    if (!ok) stop("Download failed: ", f)
    file.rename(paste0(f, ".part"), f); message(basename(f))
  })
}
count_rows <- \(id, where) as.numeric(jsonlite::fromJSON(paste0(HOST, id, ".json?$select=count(*)&$where=", URLencode(where, reserved = TRUE)))[[1]])

w1 <- "municipality='Chicago'"
get_pages("2yvh-uwrw", "geojson", list(`$select` = "objectid,pin10,parceltype,assessorbldgclass,the_geom", `$where` = w1, `$order` = "objectid"), count_rows("2yvh-uwrw", w1), "outline")
w2 <- "year='2020' AND triad_name='City'"
get_pages("nj4t-kc8j", "csv", list(`$select` = "pin,pin10,class,lon,lat", `$where` = w2, `$order` = "pin"), count_rows("nj4t-kc8j", w2), "class")
