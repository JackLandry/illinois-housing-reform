# Inventory the R packages this repository uses, pinned to a dated CRAN snapshot.
#
# What it does
#   1. Scans every tracked .R file for library(), require(), requireNamespace()
#      and pkg:: calls to find the packages the code uses directly.
#   2. Reads the package index of a dated Posit Package Manager CRAN snapshot
#      (the same snapshot scripts/setup-r.R installs from), so versions and
#      licenses are what a new user or CI actually gets, not whatever happens
#      to be installed on one laptop.
#   3. Follows Depends, Imports and LinkingTo recursively to list every package
#      that would be installed, and classifies each license.
#
# Outputs
#   scripts/r-packages.csv   direct packages: pinned version, license, role
#   docs/R_DEPENDENCIES.md   direct and transitive inventory with license classes
#
# Run from the repository root (needs network access to the snapshot):
#   Rscript scripts/r_dependencies.R

# Purpose: inventory direct and transitive R packages from tracked source and the pinned snapshot.
# Inputs: observed repository source files and the dated Posit snapshot named in scripts/r-snapshot-date.txt.
# Outputs: scripts/r-packages.csv and docs/R_DEPENDENCIES.md (generated inventories).
# Pipeline: documentation/maintenance tool; not an analytical rebuild stage.
# Documentation: docs/R_DEPENDENCIES.md. Run from repository root: Rscript scripts/r_dependencies.R.
# Exit status: 0 after writing the inventories; nonzero if required git/network/package-index steps fail.

suppressPackageStartupMessages({
  library(dplyr)
  library(purrr)
  library(readr)
  library(stringr)
  library(tibble)
})

snapshot_date <- readLines("scripts/r-snapshot-date.txt", warn = FALSE)[1] |> str_trim()
snapshot_url  <- paste0("https://packagemanager.posit.co/cran/", snapshot_date)

# Packages that ship with every R installation. They are never downloaded, so
# they are listed with R itself rather than with the snapshot.
base_pkgs <- rownames(installed.packages(priority = "base"))

# Packages the test suite needs (scripts/test-r.R and the files the tests source).
test_pkgs <- c("data.table", "dplyr", "jsonlite", "lubridate", "purrr", "readr",
               "readxl", "sf", "testthat", "tibble", "tidyr", "tidyverse", "yaml")

# --- 1. Direct use, from the code ------------------------------------------------
r_files <- system2("git", c("ls-files", "*.R"), stdout = TRUE)

pkg_pattern <- paste0(
  "(?:library|require|requireNamespace)\\(\\s*[\"']?([A-Za-z][A-Za-z0-9.]*)",
  "|\\b([A-Za-z][A-Za-z0-9.]*)::"
)

uses <- map(r_files, \(f) {
  code <- readLines(f, warn = FALSE) |> str_remove("#.*$")  # drop comments
  m <- str_match_all(code, pkg_pattern) |> keep(\(x) nrow(x) > 0)
  if (!length(m)) return(NULL)
  hits <- do.call(rbind, m)
  tibble(package = coalesce(hits[, 2], hits[, 3]), file = f)
}) |>
  list_rbind() |>
  distinct()

# Area of the repository each file belongs to, used to say where a package matters.
area_of <- function(f) {
  case_when(
    str_starts(f, "prototypes/") ~ str_extract(f, "^prototypes/[^/]+") |> str_remove("prototypes/"),
    TRUE ~ str_extract(f, "^[^/]+")
  )
}

direct <- uses |>
  filter(!package %in% base_pkgs) |>
  mutate(area = area_of(file)) |>
  summarise(used_in = paste(sort(unique(area)), collapse = "; "), .by = package)

# --- 2. The snapshot index -------------------------------------------------------
db <- read.dcf(url(paste0(snapshot_url, "/src/contrib/PACKAGES")),
               fields = c("Package", "Version", "License", "Depends", "Imports", "LinkingTo"))
db <- db[!duplicated(db[, "Package"]), , drop = FALSE]
rownames(db) <- db[, "Package"]

missing <- setdiff(direct$package, rownames(db))
if (length(missing)) {
  # e.g. "period::" inside a regular expression string; not a package.
  message("Not CRAN packages, skipped (likely matched inside a string): ",
          paste(missing, collapse = ", "))
  direct <- filter(direct, !package %in% missing)
}

# --- 3. Transitive closure and license classes ------------------------------------
closure <- tools::package_dependencies(direct$package, db = db, recursive = TRUE,
                                       which = c("Depends", "Imports", "LinkingTo"))
all_pkgs <- union(direct$package, unlist(closure)) |> setdiff(base_pkgs) |> sort()

# A license field can offer alternatives ("GPL-2 | MIT"). The user may pick the
# most permissive, so classify each alternative and keep the best.
classify_one <- function(x) {
  case_when(
    str_detect(x, "AGPL")                                  ~ 3L,
    str_detect(x, "LGPL|MPL|EPL|CDDL")                     ~ 2L,
    str_detect(x, "GPL")                                   ~ 3L,
    str_detect(x, "MIT|BSD|Apache|ISC|Unlimited|CC0|Artistic|BSL|Zlib|X11") ~ 1L,
    TRUE                                                   ~ 4L
  )
}
classify <- function(license) {
  map_chr(license, \(l) {
    best <- str_split(l, "\\|")[[1]] |> str_trim() |> classify_one() |> min()
    c("Permissive", "Weak copyleft", "Strong copyleft", "Unclassified")[best]
  })
}

inventory <- tibble(
  package = all_pkgs,
  version = db[all_pkgs, "Version"],
  license = db[all_pkgs, "License"] |> str_squish(),
  class   = classify(license),
  direct  = package %in% direct$package
) |>
  left_join(direct, by = "package") |>
  mutate(
    role = case_when(
      package %in% test_pkgs ~ "tests and models",
      direct                 ~ "models only",
      TRUE                   ~ "dependency of another package"
    )
  )

# --- Write outputs ---------------------------------------------------------------
inventory |>
  filter(direct) |>
  transmute(package, version, license, class, role, used_in) |>
  write_csv("scripts/r-packages.csv")

md_table <- function(d) {
  header <- paste0("| ", paste(names(d), collapse = " | "), " |")
  rule   <- paste0("|", paste(rep("---", ncol(d)), collapse = "|"), "|")
  rows   <- apply(d, 1, \(r) paste0("| ", paste(str_replace_all(r, "\\|", "&#124;"), collapse = " | "), " |"))
  c(header, rule, rows)
}

counts <- inventory |> count(class, direct) |>
  mutate(direct = if_else(direct, "Used directly", "Pulled in by others"))

summary_tbl <- counts |>
  tidyr::pivot_wider(names_from = direct, values_from = n, values_fill = 0) |>
  rename(`License class` = class)

lines <- c(
  "# R dependency inventory",
  "",
  sprintf("*Generated by `Rscript scripts/r_dependencies.R` from the Posit Package Manager CRAN snapshot of %s. Do not edit by hand.*", snapshot_date),
  "",
  "**What this is.** Every R package the repository's code calls directly (found by scanning all tracked `.R` files), plus every package those depend on, at the version the pinned snapshot installs. Licenses are the `License` field of each package's CRAN index entry: observed metadata, not a reading of each license file. Where a package offers alternatives (for example `GPL-2 | MIT`), it is classed by the most permissive one. R itself (GPL-2 | GPL-3) and its base packages ship with every R installation and are not listed.",
  "",
  "**How the license question is handled** is explained in [Disclosures](DISCLOSURES.md#r-packages-and-the-dependency-license-rule). In short: none of these packages is distributed with the submission or needed by the interactive app; they are installed by the user from CRAN to rebuild the estimates.",
  "",
  "## Summary",
  "",
  md_table(summary_tbl),
  "",
  "## Packages the code uses directly",
  "",
  md_table(inventory |> filter(direct) |> transmute(Package = package, Version = version, License = license, Class = class, Role = role, `Used in` = used_in)),
  "",
  "## Packages pulled in by those",
  "",
  md_table(inventory |> filter(!direct) |> transmute(Package = package, Version = version, License = license, Class = class))
)
writeLines(lines, "docs/R_DEPENDENCIES.md")

message(sprintf("%d direct and %d transitive packages; classes: %s",
                sum(inventory$direct), sum(!inventory$direct),
                paste(names(table(inventory$class)), table(inventory$class), collapse = ", ")))
