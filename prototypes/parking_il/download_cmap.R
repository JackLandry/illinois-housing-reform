# STATUS: EXPLORATORY. Not run by scripts/rebuild.sh and nothing in the central model reads its outputs.
# Supports docs/parking_suburban_projects.md. Fetches data/raw/cmap_ndd/ndd_components.csv (O; raw data, not committed). Needs internet access.
# Inputs are labelled O = observed, E = estimated by an earlier script, A = assumed.
# Download CMAP's Northeastern Illinois Development Database (project records for the seven-county Chicago region, January 2025 layer).
# Staff names and contact fields are left out. Run from the repo root: Rscript prototypes/parking_il/download_cmap.R
# Landing page: https://cmap.illinois.gov/data/land-use/development-database/
suppressPackageStartupMessages(library(tidyverse))
URL <- "https://services5.arcgis.com/LcMXE3TFhi1BSaCY/arcgis/rest/services/NDD_Developments_and_Components_012025/FeatureServer/1/query"
fields <- c("OBJECTID", "development_id", "component_id", "County", "Municipality", "Development", "component", "action_id", "landuse_id", "rental", "agetarget",
            "units", "xunits", "affordable_units", "sqft", "floors", "parkingspaces", "tod", "incentive", "start_year", "status_id", "development_status",
            "constructionfinishdate_edit", "streetnumber", "streetdirection", "street", "streettype_id", "crossstreet", "Notes", "notes_1", "abstract")

page <- function(offset) {
  q <- c(where = "1=1", outFields = paste(fields, collapse = ","), returnGeometry = "false", returnCentroid = "true", outSR = "4326",
         orderByFields = "OBJECTID", resultOffset = offset, resultRecordCount = 1000, f = "json")
  r <- jsonlite::fromJSON(paste0(URL, "?", paste(names(q), map_chr(as.character(q), \(x) URLencode(x, reserved = TRUE)), sep = "=", collapse = "&")))
  stopifnot(is.null(r$error))
  if (length(r$features) == 0) return(NULL)
  bind_cols(r$features$attributes, lon = r$features$centroid$x, lat = r$features$centroid$y)
}

out <- list(); offset <- 0
repeat { p <- page(offset); if (is.null(p)) break; out <- append(out, list(mutate(p, across(everything(), as.character)))); offset <- offset + nrow(p) }
all <- bind_rows(out)
stopifnot(!anyDuplicated(all$OBJECTID))
dir.create("data/raw/cmap_ndd", showWarnings = FALSE)
write_csv(all, "data/raw/cmap_ndd/ndd_components.csv")
cat(nrow(all), "records,", round(file.size("data/raw/cmap_ndd/ndd_components.csv") / 1e6, 1), "MB\n")
