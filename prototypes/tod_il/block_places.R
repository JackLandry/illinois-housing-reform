# =====================================================================================================
# block_places.R -- helpers: which Census place each block is in, and density interpolation
# =====================================================================================================
# PURPOSE: (1) block_places() labels every Illinois block with its place (e.g. "14000" = City of Chicago) from the
#   OBSERVED 2020 Census PL 94-171 geography file, so the model can separate Chicago from other places. Blocks outside
#   incorporated places are labelled by county. (2) split_density() spreads blocks between the "5,000+" and "2,500"
#   density bands so the prediction does not jump at a cutoff.
#   Worked example of split_density: sf_home = 3,750 -> weight (3,750 - 2,500)/2,500 = 0.5 -> half the block's land is
#   treated as "5,000+" and half as "2,500". At 5,000 or more all is "5,000+"; at 2,500 all is "2,500".
# INPUTS: data/raw/decennial_pl/il2020.pl.zip (OBSERVED). OUTPUT: cache data/cache/tod_il/block_places.rds.
# USED BY: fit_block_model.R, project_blocks_il.R (sourced; not run directly). Needs cached_rds() from lot_lib.R already loaded.
# =====================================================================================================
# Census PL 94-171 geography, 750 = tabulation block, fields 10, 30 and 31.
# (awk keeps only block-level records; field 10 = block GEOID, 30 = place code, 31 = place class; class "C" = incorporated place.)
block_places <- function() {
  path <- "data/cache/tod_il/block_places.rds"
  zip <- "data/raw/decennial_pl/il2020.pl.zip"
  cached_rds(path, zip, function() {
    x <- read_delim(pipe("unzip -p data/raw/decennial_pl/il2020.pl.zip ilgeo2020.pl | LC_ALL=C awk -F'|' '$3==\"750\"{print $10\"|\"$30\"|\"$31}'"),
      delim = "|", col_names = c("block","place_key","class"), col_types = "ccc", progress = FALSE)
    stopifnot(!anyDuplicated(x$block), any(x$place_key == "14000"))
    x |> mutate(place_key = if_else(str_starts(class, "C"), place_key, paste0("county", str_sub(block, 1, 5))))
  })
  readRDS(path)
}

# Only the two endpoints are observed in Chicago's lower-density sample.
# Interpolate expected outcomes per square meter, including demolitions,
# by splitting exposure, never counting the same land twice.
split_density <- function(d, smooth = TRUE) {
  stopifnot(all(is.finite(d$sf_home)), all(d$sf_home >= 2500))
  w <- if (smooth) pmin(1, (d$sf_home - 2500) / 2500) else as.numeric(d$sf_home >= 5000)
  bind_rows(mutate(d, band = "5,000+", weight = w),
            mutate(d, band = "2,500", weight = 1 - w)) |>
    filter(weight > 0) |> mutate(m2 = m2 * weight)
}

# Place names from the same PL 94-171 geography file (OBSERVED). Summary level 160 = place; field 30 = place code,
# field 31 = class (C* = incorporated), field 87 = short name (e.g. "Oak Park"). Returns place_key and place.
place_names <- function() {
  x <- read_delim(pipe("unzip -p data/raw/decennial_pl/il2020.pl.zip ilgeo2020.pl | LC_ALL=C awk -F'|' '$3==\"160\"{print $30\"|\"$31\"|\"$87}'"),
    delim = "|", col_names = c("place_key","class","place"), col_types = "ccc", progress = FALSE)
  x |> filter(str_starts(class, "C")) |> select(place_key, place)
}
