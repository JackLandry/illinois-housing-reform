analysis_root <- function(path) {
  normalizePath(file.path(dirname(path), ".."), mustWork = TRUE)
}

latest_dated_file <- function(root, prefix, fallback = NULL) {
  candidates <- list.files(
    root,
    pattern = paste0("^", prefix, "_[0-9]{8}\\.csv$"),
    full.names = TRUE
  ) |>
    sort()
  if (length(candidates)) return(tail(candidates, 1))
  if (!is.null(fallback)) return(file.path(root, fallback))
  NULL
}

read_chicago_permits <- function(path) {
  readr::read_csv(
    path,
    col_select = tidyselect::all_of(c(
      "PERMIT#", "APPLICATION_START_DATE", "ISSUE_DATE", "STREET_NUMBER",
      "STREET_DIRECTION", "STREET_NAME", "PERMIT_TYPE", "WORK_TYPE",
      "WORK_DESCRIPTION", "WARD", "PERMIT_STATUS", "PERMIT_MILESTONE",
      "SUBTOTAL_PAID", "SUBTOTAL_UNPAID", "PIN_LIST", "LATITUDE", "LONGITUDE"
    )),
    col_types = readr::cols(
      .default = readr::col_skip(),
      `PERMIT#` = readr::col_character(),
      APPLICATION_START_DATE = readr::col_character(),
      ISSUE_DATE = readr::col_character(),
      STREET_NUMBER = readr::col_character(),
      STREET_DIRECTION = readr::col_character(),
      STREET_NAME = readr::col_character(),
      PERMIT_TYPE = readr::col_character(),
      WORK_TYPE = readr::col_character(),
      WORK_DESCRIPTION = readr::col_character(),
      WARD = readr::col_character(),
      PERMIT_STATUS = readr::col_character(),
      PERMIT_MILESTONE = readr::col_character(),
      SUBTOTAL_PAID = readr::col_double(),
      SUBTOTAL_UNPAID = readr::col_double(),
      PIN_LIST = readr::col_character(),
      LATITUDE = readr::col_double(),
      LONGITUDE = readr::col_double()
    ),
    show_col_types = FALSE,
    progress = FALSE
  )
}

adu_permits_path <- function(root) {
  full <- latest_dated_file(root, "Building_Permits", "Building_Permits_20260405.csv")
  scoped <- latest_dated_file(root, "Building_Permits_ADU_Candidates")
  if (is.null(scoped)) return(full)
  file_date <- function(path) sub(".*_([0-9]{8})\\.csv$", "\\1", path)
  if (file_date(scoped) >= file_date(full)) scoped else full
}

analysis_output_dir <- function(root, default_snapshot = NULL) {
  configured <- Sys.getenv("ADU_OUTPUT_DIR", "")
  if (nzchar(configured)) {
    return(if (grepl("^/", configured)) configured else file.path(root, configured))
  }
  if (!is.null(default_snapshot) && nzchar(default_snapshot)) {
    return(file.path(root, paste0("processed_", default_snapshot)))
  }
  candidates <- list.dirs(root, full.names = TRUE, recursive = FALSE)
  candidates <- candidates[grepl("/processed_[0-9]{8}$", candidates)]
  if (length(candidates)) return(tail(sort(candidates), 1))
  file.path(root, "processed")
}
