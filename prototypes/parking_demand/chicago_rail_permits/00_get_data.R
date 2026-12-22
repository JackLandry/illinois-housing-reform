# Downloads the sources and writes the compact extracts in data/ that 01-04 run from.
# The extracts are kept in the repo, so this is needed only to refresh them. Full downloads are cached in data/raw
# (gitignored; the Challenge rules forbid embedding large source datasets).
#
# Run from the repo root: Rscript prototypes/parking_demand/chicago_rail_permits/00_get_data.R
# Writes: permits_near_rail.csv, zoning_current_sites.geojson, zoning_2016_sites.geojson, clerk_rezonings_passed.csv,
#         assessor_addresses.csv, assessor_condo_units.csv   (see data/README.md)
# The station points are copied from the RTA download described in prototypes/parking_demand/README.md.
source("prototypes/parking_demand/chicago_rail_permits/helpers.R")
suppressPackageStartupMessages(library(jsonlite))
options(timeout = 900)
RAW <- "data/raw/chicago_permits"; dir.create(RAW, showWarnings = FALSE, recursive = TRUE)
soda_url <- function(host, id, q, ext = "json") paste0("https://", host, "/resource/", id, ".", ext, "?",
  paste(names(q), map_chr(q, \(v) URLencode(as.character(v), reserved = TRUE)), sep = "=", collapse = "&"))
cached <- function(url, file) { file <- file.path(RAW, file); if (!file.exists(file)) download.file(url, file, quiet = TRUE); file }

# ---- permits: new construction within half a mile of rail whose text names 10+ units, plus the 2024-2026 screen --------
f <- cached(soda_url("data.cityofchicago.org", "ydr8-5enu", list(
  `$select` = "permit_,application_start_date,issue_date,street_number,street_direction,street_name,work_description,residential_unit_change,latitude,longitude",
  `$where` = "permit_type='PERMIT - NEW CONSTRUCTION' AND issue_date>='2017-01-01' AND issue_date<'2026-12-15'",
  `$order` = "permit_", `$limit` = 50000)), "new_construction_2017_2026.json")
screen_ids <- c(str_match(read_lines("docs/chicago_transit_parking_screen.md"), "^\\| \\[.*?permit_=(\\d+)")[, 2], "101051702")
permits <- fromJSON(f) |> as_tibble() |> filter(!is.na(latitude), !is.na(work_description)) |>
  mutate(across(c(application_start_date, issue_date), as.Date), across(c(latitude, longitude), as.numeric)) |>
  filter(coalesce(parse_units(str_squish(str_to_upper(work_description))) >= 10, FALSE) | permit_ %in% screen_ids) |>
  add_rail() |> filter(dist_m <= HALF) |> select(-dist_m, -rail)
permits |> st_drop_geometry() |> write_csv(file.path(DATA, "permits_near_rail.csv"))

# ---- zoning: only the districts that contain one of those permits ---------------------------------------------------------
walk2(c("dj47-wfun", "xfyf-x4kx"), c("zoning_current", "zoning_2016"), \(id, name) {
  src <- c(zoning_current = "zoning_current.geojson", zoning_2016 = "zoning_2016_01.geojson")[[name]]
  z <- st_read(cached(soda_url("data.cityofchicago.org", id, list(`$limit` = 50000), "geojson"), src), quiet = TRUE)
  hit <- unique(st_nearest_feature(permits, st_make_valid(st_transform(z, CRS_M))))
  out <- file.path(DATA, paste0(name, "_sites.geojson")); unlink(out)
  z[hit, ] |> select(any_of(c("zone_class", "pd_num", "ordinance", "ordinance_1", "clerk_docn"))) |>
    mutate(across(any_of("ordinance_1"), \(x) str_sub(as.character(x), 1, 10))) |> st_write(out, quiet = TRUE)
})

# ---- City Council rezonings that passed, introduced 2010 onward -------------------------------------------------------------
clerk_raw <- file.path(RAW, "clerk_rezonings.csv")
if (!file.exists(clerk_raw)) {
  page <- \(y, skip) fromJSON(sprintf("https://api.chicityclerkelms.chicago.gov/matter?search=%s&filter=%s&top=500&skip=%d&sort=%s",
    URLencode("\"Zoning Reclassification\"", TRUE), URLencode(sprintf("introductionDate ge %d-01-01T00:00:00Z and introductionDate lt %d-01-01T00:00:00Z", y, y + 1), TRUE),
    skip, URLencode("introductionDate asc", TRUE)))
  map(2010:2026, \(y) { p <- page(y, 0); more <- if (p$meta$count > 500) map(seq(500, p$meta$count - 1, 500), \(s) page(y, s)$data)
    bind_rows(map(c(list(p$data), more), \(x) as_tibble(x) |> select(recordNumber, title, status, subStatus, introductionDate, finalActionDate) |> mutate(across(everything(), as.character)))) }) |>
    bind_rows() |> filter(str_detect(title, regex("zoning reclassification", ignore_case = TRUE))) |> distinct(recordNumber, .keep_all = TRUE) |> write_csv(clerk_raw)
}
read_csv(clerk_raw, col_types = cols(.default = "c")) |> filter(str_detect(subStatus, "^Passed")) |>
  transmute(recordNumber, title, subStatus, introductionDate = str_sub(introductionDate, 1, 10), finalActionDate = str_sub(finalActionDate, 1, 10)) |>
  write_csv(file.path(DATA, "clerk_rezonings_passed.csv"))

# ---- Cook County Assessor: condo parking units at these addresses -------------------------------------------------------------
# Used only to check past projects, never as a prediction input. Owner and mailing fields are not requested.
cook <- "datacatalog.cookcountyil.gov"
get_json <- function(url, tries = 4) {
  for (i in seq_len(tries)) { r <- tryCatch(fromJSON(url), error = \(e) e); if (!inherits(r, "error")) return(as_tibble(r)); Sys.sleep(2 * i) }
  stop("Assessor query failed after retries: ", conditionMessage(r))
}
query_all <- function(id, q, values, build, size = 40) map(split(values, ceiling(seq_along(values) / size)), \(v)
  get_json(soda_url(cook, id, c(q, list(`$where` = build(v), `$limit` = 50000))))) |> bind_rows()
addr <- permits |> st_drop_geometry() |> transmute(a = str_squish(paste(street_number, street_direction, street_name))) |> distinct() |> pull(a)
pins <- query_all("3723-97qp", list(`$select` = "pin,year,prop_address_full"), addr,
                  \(v) paste0("year in('2025') AND (", paste0("starts_with(upper(prop_address_full), '", v, "')", collapse = " OR "), ")"), 8)
write_csv(pins, file.path(DATA, "assessor_addresses.csv"))
pin10 <- unique(str_sub(pins$pin, 1, 10))
condo <- query_all("3r7i-mrz4", list(`$select` = "pin,pin10,year,char_yrblt,char_building_pins,char_building_non_units,is_parking_space,is_common_area"), pin10,
                   \(v) paste0("year='2025' AND pin10 in(", paste0("'", v, "'", collapse = ","), ")"))
write_csv(condo, file.path(DATA, "assessor_condo_units.csv"))
message(nrow(permits), " permits; ", nrow(pins), " assessor addresses; ", nrow(condo), " condo records")
