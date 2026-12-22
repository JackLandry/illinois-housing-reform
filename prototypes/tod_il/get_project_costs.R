# =====================================================================================================
# get_project_costs.R -- download reported construction cost and parcel IDs for Chicago new-construction permits
# =====================================================================================================
# PURPOSE: supplies the cost and tax-parcel columns that project_feasibility.R uses for its descriptive height/cost check.
# INPUT (OBSERVED): city Building Permits API ydr8-5enu, new construction issued 2021-2025 (live download, needs internet).
# OUTPUT: data/raw/tod_cook/permit_sites.csv (not in git). Skips the download if the file exists; sanity checks row count < 50,000
#   (the API page limit) and unique permit numbers.
# PIPELINE: NOT in scripts/rebuild.sh (supports an exploratory check only). RUN: Rscript prototypes/tod_il/get_project_costs.R
# =====================================================================================================
# Supplement the existing permit text extract with cost and tax parcel IDs only.
dir.create("data/raw/tod_cook", recursive = TRUE, showWarnings = FALSE)
out <- "data/raw/tod_cook/permit_sites.csv"
where <- "permit_type='PERMIT - NEW CONSTRUCTION' AND issue_date>='2021-01-01' AND issue_date<'2026-01-01'"
url <- paste0("https://data.cityofchicago.org/resource/ydr8-5enu.csv?$select=permit_,reported_cost,pin_list&$where=",
              URLencode(where, reserved = TRUE), "&$order=permit_&$limit=50000")
if (!file.exists(out)) {
  download.file(url, paste0(out, ".part"), quiet = TRUE)
  x <- readr::read_csv(paste0(out,".part"),col_types="cdc")
  stopifnot(nrow(x)>0,nrow(x)<50000,!anyDuplicated(x$permit_))
  stopifnot(file.rename(paste0(out, ".part"),out))
}
