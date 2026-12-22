# State-agnostic helpers shared by every state under states/<abbr>/.
# Legend for labels used in comments and docs (search for these to find what a new state must review):
#   STATE-INPUT:           a value or file you must supply for each state (config, local data).
#   STATE-ASSUMPTION:      a modeling choice that may need a local judgment call.
#   CHECK-LOCAL:           a place where local law or market facts could change the result materially.
#   BORROWED-FROM-ILLINOIS: a parameter measured in Illinois and reused here until a local value exists.
suppressPackageStartupMessages({library(tidyverse); library(yaml)})

load_state <- function(abbr, root = ".") {
  dir <- file.path(root, "states", abbr)
  cfg <- read_yaml(file.path(dir, "state.yml"))
  cfg$dir <- dir
  cfg$out <- file.path(dir, "output")
  cfg$cache <- file.path(root, "data", "cache", "states", abbr)
  cfg$root <- root
  dir.create(cfg$out, showWarnings = FALSE, recursive = TRUE)
  dir.create(cfg$cache, showWarnings = FALSE, recursive = TRUE)
  cfg$borrowed <- read_yaml(file.path(root, "states", "_template", "borrowed", "illinois_parameters.yml"))
  local_parameters <- file.path(dir, "local_parameters.yml")
  if (file.exists(local_parameters)) {
    local <- read_yaml(local_parameters)
    cfg$borrowed <- utils::modifyList(cfg$borrowed, local$borrowed)
  }
  cfg
}

# Statewide net outcomes always carry the unit and the label of how each input is known.
fmt <- function(x, d = 0) formatC(x, format = "f", digits = d, big.mark = ",")
