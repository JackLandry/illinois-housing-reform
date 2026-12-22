# STATUS: EXPLORATORY. Not run by scripts/rebuild.sh; nothing in the central ADU model reads it.
# Downloads ADU-candidate permit rows for two suburban donor candidates into the gitignored data/raw/adu_benchmarks/.
#   Montgomery County, MD: data.montgomerycountymd.gov "Residential Permit" (Socrata m88u-pqki), county Department of Permitting
#     Services permits since 2019. Rockville, Gaithersburg and Takoma Park permit separately and are NOT in this feed.
#   Cary, NC: data.townofcary.org "Building Permit Applications" (Opendatasoft permit-applications), which has a parcel PIN.
# Only rows whose description mentions an accessory dwelling / ADU / accessory apartment are kept (candidates, not final counts);
# screen_suburb_donors.R classifies them. Run from the repo root: Rscript prototypes/adu_uptake_benchmarks/collect_suburb_donors.R
suppressPackageStartupMessages({library(tidyverse); library(jsonlite); library(httr2)})
stamp <- format(Sys.Date(), "%Y%m%d")

# ---- Montgomery County, MD (Socrata SoQL; 50,000-row pages) ----
md_dir <- "data/raw/adu_benchmarks/montgomery_md"; dir.create(md_dir, recursive = TRUE, showWarnings = FALSE)
md_url <- "https://data.montgomerycountymd.gov/resource/m88u-pqki.json"
md_where <- paste("upper(description) like '%ACCESSORY DWELLING%' OR upper(description) like '%ACCESSORY APARTMENT%'",
                  "OR upper(description) like '% ADU %' OR upper(description) like '%ADU,%' OR upper(description) like '%ADU.%'",
                  "OR upper(description) like '%ADU)%' OR upper(description) like '% ADU' OR upper(description) like '%(ADU%'")
md_n <- request(md_url) |> req_url_query(`$select` = "count(*)", `$where` = md_where) |> req_perform() |> resp_body_json() |> pluck(1, "count") |> as.integer()
md <- request(md_url) |> req_url_query(`$where` = md_where, `$limit` = 50000, `$order` = "permitno") |> req_perform() |>
  resp_body_string() |> fromJSON(flatten = TRUE) |> as_tibble() |> select(-starts_with(":@"))
stopifnot(nrow(md) == md_n)
write_csv(md, file.path(md_dir, sprintf("montgomery_md_permits_adu_candidates_%s.csv", stamp)))
write_lines(toJSON(list(source = md_url, retrieved = as.character(Sys.Date()), where = md_where, rows = nrow(md)), auto_unbox = TRUE),
            file.path(md_dir, sprintf("montgomery_md_query_metadata_%s.json", stamp)))

# ---- Cary, NC (Opendatasoft export; CSV export has no row cap) ----
nc_dir <- "data/raw/adu_benchmarks/cary"; dir.create(nc_dir, recursive = TRUE, showWarnings = FALSE)
nc_base <- "https://data.townofcary.org/api/explore/v2.1/catalog/datasets/permit-applications"
nc_where <- "search(description,'ADU') OR search(description,'accessory dwelling') OR search(description,'accessory apartment') OR search(description,'utility dwelling')"
nc_file <- file.path(nc_dir, sprintf("cary_permits_adu_candidates_%s.csv", stamp))
invisible(request(paste0(nc_base, "/exports/csv")) |> req_url_query(where = nc_where, delimiter = ",") |> req_perform(path = nc_file))
nc <- read_csv(nc_file, show_col_types = FALSE)
nc_n <- request(paste0(nc_base, "/records")) |> req_url_query(where = nc_where, limit = 1) |> req_perform() |> resp_body_json() |> pluck("total_count")
stopifnot(nrow(nc) == nc_n)
write_lines(toJSON(list(source = nc_base, retrieved = as.character(Sys.Date()), where = nc_where, rows = nrow(nc)), auto_unbox = TRUE),
            file.path(nc_dir, sprintf("cary_query_metadata_%s.json", stamp)))
cat(sprintf("Montgomery County MD candidates: %d rows; Cary NC candidates: %d rows\n", nrow(md), nrow(nc)))
