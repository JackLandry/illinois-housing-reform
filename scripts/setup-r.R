# Install the R packages this repository needs, at pinned versions.
#
# Pinning works through a dated CRAN snapshot. Posit Package Manager keeps a
# frozen copy of CRAN for every day; installing from the snapshot named in
# scripts/r-snapshot-date.txt gives exactly the versions listed in
# scripts/r-packages.csv, on any machine, on any later date. On Linux it also
# serves prebuilt binaries, which makes CI fast.
#
# Usage, from the repository root:
#   Rscript scripts/setup-r.R            # every package the models and tests use
#   Rscript scripts/setup-r.R --tests    # only what scripts/test-r.R needs
#   Rscript scripts/setup-r.R --check    # report differences, install nothing
#
# Packages already installed at the pinned version are left alone. Packages at
# another version are reinstalled from the snapshot (except with --check).
# Spatial packages (sf, terra, units) need system libraries first:
#   macOS:  brew install gdal geos proj udunits
#   Ubuntu: sudo apt-get install libgdal-dev libgeos-dev libproj-dev libudunits2-dev
# The R version used for development and CI is recorded in README.md.
# 1. Read the selected mode and pinned package inventory so setup and check use the same declared versions.

# Purpose: install or check R packages pinned by the repository snapshot.
# Inputs: scripts/r-snapshot-date.txt, scripts/r-packages.csv, and local R package state.
# Outputs: installed R packages; --check writes no package changes.
# Pipeline: setup prerequisite, before scripts/rebuild.sh or scripts/test-r.R.
# Documentation: README.md and docs/REBUILD.md. Run: Rscript scripts/setup-r.R [--tests|--check].
# Exit status: 0 when requested setup/check completes; nonzero on dependency installation or validation failure.

# 2. Select the matching frozen snapshot endpoint before comparing or installing packages.
args <- commandArgs(trailingOnly = TRUE)
tests_only <- "--tests" %in% args
check_only <- "--check" %in% args

snapshot_date <- trimws(readLines("scripts/r-snapshot-date.txt", warn = FALSE)[1])
pinned <- utils::read.csv("scripts/r-packages.csv", stringsAsFactors = FALSE)
if (tests_only) pinned <- pinned[pinned$role == "tests and models", ]

# On Linux, ask the snapshot for binaries built for this distribution.
repo <- paste0("https://packagemanager.posit.co/cran/", snapshot_date)
if (Sys.info()[["sysname"]] == "Linux" && file.exists("/etc/os-release")) {
  os <- readLines("/etc/os-release")
  codename <- sub("^VERSION_CODENAME=", "", grep("^VERSION_CODENAME=", os, value = TRUE))
  if (length(codename) == 1 && nzchar(codename)) {
    repo <- paste0("https://packagemanager.posit.co/cran/__linux__/", codename, "/", snapshot_date)
    # Package Manager serves binaries only to clients that identify their R build.
    options(HTTPUserAgent = sprintf("R/%s R (%s)", getRversion(),
      paste(getRversion(), R.version[["platform"]], R.version[["arch"]], R.version[["os"]])))
  }
}
options(repos = c(CRAN = repo))
# Large binaries (sf, terra) can take longer than R's default 60-second
# download limit from the snapshot server; a timeout leaves them uninstalled.
options(timeout = max(1800, getOption("timeout")))

installed_version <- function(p) {
  tryCatch(as.character(utils::packageVersion(p)), error = function(e) NA_character_)
}
# Compare as versions, so "0.9-40" and "0.9.40" count as the same.
same_version <- function(a, b) {
  !is.na(a) & mapply(function(x, y) !is.na(x) && package_version(x) == package_version(y), a, b)
}
pinned$installed <- vapply(pinned$package, installed_version, character(1))
todo <- pinned[!same_version(pinned$installed, pinned$version), ]

# The packages they depend on, all the way down, are pinned to the same snapshot.
# install.packages() installs a missing dependency but leaves an installed one
# alone even when it is older than a pinned package requires (for example rlang
# 1.1.7 under httr2 1.3.0, which needs rlang >= 1.3.0), and the package then
# fails to load. So compare every dependency with the snapshot as well.
avail <- utils::available.packages()
base_pkgs <- rownames(utils::installed.packages(priority = "base"))
deps <- unlist(tools::package_dependencies(pinned$package, db = avail,
  which = c("Depends", "Imports", "LinkingTo"), recursive = TRUE), use.names = FALSE)
deps <- setdiff(intersect(unique(deps), rownames(avail)), c(pinned$package, base_pkgs))
dep <- data.frame(package = deps, version = unname(avail[deps, "Version"]), stringsAsFactors = FALSE)
dep$installed <- vapply(dep$package, installed_version, character(1))
dep_todo <- dep[!same_version(dep$installed, dep$version), ]

cat(sprintf("CRAN snapshot %s: %d pinned packages, %d already at the pinned version.\n",
            snapshot_date, nrow(pinned), nrow(pinned) - nrow(todo)))
if (nrow(todo)) {
  print(todo[, c("package", "version", "installed")], row.names = FALSE)
}
cat(sprintf("Their dependencies: %d packages, %d already at the snapshot version.\n",
            nrow(dep), nrow(dep) - nrow(dep_todo)))
if (nrow(dep_todo)) {
  print(dep_todo[, c("package", "version", "installed")], row.names = FALSE)
}
all_todo <- rbind(todo[, c("package", "version")], dep_todo[, c("package", "version")])
if (check_only || !nrow(all_todo)) quit(status = 0)

utils::install.packages(all_todo$package, dependencies = c("Depends", "Imports", "LinkingTo"),
                        Ncpus = max(1L, parallel::detectCores() - 1L))

now <- vapply(all_todo$package, installed_version, character(1))
still <- all_todo$package[!same_version(now, all_todo$version)]
if (length(still)) {
  stop("Not installed at the snapshot version: ", paste(still, collapse = ", "), call. = FALSE)
}
cat("All pinned R packages and their dependencies installed.\n")
