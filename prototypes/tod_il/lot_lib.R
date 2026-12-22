# =====================================================================================================
# lot_lib.R -- shared helpers for the lot- and block-level Chicago calibration
# =====================================================================================================
# PURPOSE: keep the rules that translate Cook assessor classes and Chicago zoning codes into "what stood on the lot"
#   and "how many homes zoning allows" in ONE place, so lot and block scripts agree.
# INPUTS: data/chicago_density_limits.csv via read_limits() (lot sq ft per home, FAR, max homes; read from a third-party
#   mirror of the Chicago Zoning Ordinance, see the file's header). OUTPUTS: none (functions and constants only).
# USED BY: build_chicago_lots.R, fit_lot_model.R, fit_block_model.R, project_blocks_il.R and tests. Not run directly.
# Worked example: zone "RT-4" -> density_code "RT4" -> 1,000 sq ft per home; a 4,000 sq ft lot -> floor(4000/1000) = 4 homes.
# =====================================================================================================
CRS_M <- 26916      # NAD83 / UTM 16N, metres
SF_PER_M2 <- 10.7639  # square feet per square metre (unit conversion)

# Cook County assessor class -> what stood on the lot
use_group <- function(class) {
  k <- str_sub(class, 1, 1)
  case_when(
    class %in% c("100", "190", "241") ~ "vacant",
    class %in% c("299", "399") ~ "condo",
    class %in% c("211", "212") ~ "2-6 flat",
    k == "2" ~ "single-family",
    k == "3" | k == "9" ~ "apartments",
    k %in% c("4", "5", "6", "7", "8") ~ "commercial or industrial",
    class %in% c("0", "000", "EX", "RR") ~ "exempt or rail",
    .default = "unknown")
}

# Zoning class -> lookup code in data/chicago_density_limits.csv. NA = homes not allowed, or set case by case (PD).
density_code <- function(zone) {
  z <- str_remove(str_to_upper(zone), "^(RS|RT|RM)-?") |> str_extract("[0-9.]+A?")
  case_when(
    str_detect(zone, "^R[STM]") ~ paste0(str_sub(zone, 1, 2), z),
    str_detect(zone, "^(B[123]|C[12])-") ~ paste0("BC", str_extract(zone, "(?<=-)[0-9.]+")),
    str_detect(zone, "^(DX|DR|DC)-") ~ paste0("D", str_extract(zone, "(?<=-)[0-9.]+")),
    .default = NA)
}

# Homes a lot may hold by right. Every buildable residential lot allows at least one.
homes_allowed <- function(zone, lot_sf, limits) {
  l <- limits[match(density_code(zone), limits$code), ]
  n <- pmax(1, floor(lot_sf / l$lot_sf_per_home))
  if_else(is.na(l$code), 0, pmin(n, coalesce(l$max_homes, Inf)))
}
read_limits <- \(path = "prototypes/tod_il/data/chicago_density_limits.csv") read_csv(path, comment = "#", show_col_types = FALSE)

# Run build() and save the result to f, unless f was already built from the same input files and the same code.
# The fingerprint is kept beside the file in f.key. A cache with no fingerprint is rebuilt.
cached_rds <- function(f, inputs, build) {
  stopifnot("missing input file for cache" = all(file.exists(inputs)))
  key <- c(unname(tools::md5sum(inputs)), deparse(body(build)))
  keyfile <- paste0(f, ".key")
  if (file.exists(f) && file.exists(keyfile) && identical(readLines(keyfile), key)) return(invisible(FALSE))
  dir.create(dirname(f), showWarnings = FALSE, recursive = TRUE)
  unlink(keyfile)                # so that an interrupted build is not taken for a finished one
  saveRDS(build(), f)
  writeLines(key, keyfile)
  invisible(TRUE)
}
