# =====================================================================================================================
# build_new_homes.R  --  evidence for WHERE inside a municipality new homes are being built
# =====================================================================================================================
# PURPOSE (plain English)
#   BPS permits (build_places.R) are only known per city. The parking cut depends on the neighbourhood (how many
#   commuters do not drive, whether state law already bars minimums there), so each city's permits are spread over
#   its Census block groups. This script prepares the evidence used to spread them: where homes already are, and
#   where new addresses appeared. placement_evidence() in parking_lib.R turns this into weights; test_placement.R
#   showed address growth weighted by recent building size (`addresses_sized`) works best.
#
# INPUTS
#   data/raw/decennial_pl/il2020.pl.zip       OBSERVED. 2020 Census redistricting file; block rows give the place code and
#                                             homes (HU100). Field positions are noted at the read below.
#   data/raw/addcount/2020/...062022.txt,
#   data/raw/addcount/2026/...072026.txt      OBSERVED. Census Address Count Listing: housing-unit addresses per block.
#                                             The difference (2026 - 2020) is the proxy for new homes. Addresses are not
#                                             permits: some growth is vacant units re-entering the list (see
#                                             test_placement_acs.R, which tested whether income explains that).
#   data/raw/acs/acs5_2024_table_based/5YRData.zip   OBSERVED (survey estimate). ACS 2020-2024 table B25127.
#
# OUTPUTS (prototypes/parking_il/output/)
#   block_group_place_homes.csv   one row per block group x municipality piece:
#                                   homes      homes in the 2020 Census
#                                   added      new addresses, July 2026 minus June 2020, summed over blocks that grew
#                                   added_big  the same, only blocks that gained 5 or more (a sign of apartment buildings)
#   tract_homes_by_size.csv       one row per tract: occupied homes by size (one / small / large) in total (all), built since
#                                 2020 (since2020) and built since 2000 (since2000), from ACS B25127.
#
# WHERE IT RUNS   scripts/rebuild.sh -> stage_parking (second). Supports docs/parking_model_explained.md (step 1).
# HOW TO RUN      Rscript prototypes/parking_il/build_new_homes.R   (from the repo root)
#
# place_key = 5-digit Census place code for incorporated places; "county" plus the county code for everything outside them
# (unincorporated areas, townships, and census-designated places, which have no permit office of their own).
# =====================================================================================================================
suppressPackageStartupMessages(library(tidyverse))
OUT <- "prototypes/parking_il/output"
dir.create(OUT, recursive = TRUE, showWarnings = FALSE)  # not in git; absent on a clean checkout

# ---- 1. Homes per block (2020 Census) and new addresses per block (2026 minus 2020) ----
# Redistricting file, block rows: place code (field 30), place class (31; C = incorporated), homes (92 = HU100).
blocks <- read_delim(pipe("unzip -p data/raw/decennial_pl/il2020.pl.zip ilgeo2020.pl | LC_ALL=C awk -F'|' '$3==\"750\"{print $10\"|\"$30\"|\"$31\"|\"$92}'"),
                     delim = "|", col_names = c("block", "place", "class", "homes"), col_types = "cccd", progress = FALSE)
addresses <- \(path, name) read_delim(path, delim = "|", col_types = cols(.default = "c"), progress = FALSE) |>
  rename_with(\(n) str_replace_all(n, " ", "_")) |> filter(!is.na(BLOCK_GEOID), BLOCK_GEOID != "", STATE == "17") |>   # the newer files end with a statewide total
  mutate(block = str_sub(BLOCK_GEOID, 1, 15)) |>
  summarise(!!name := sum(as.numeric(TOTAL_HOUSING_UNITS)), .by = block)   # blocks split since 2020 carry an extra letter
growth <- full_join(addresses("data/raw/addcount/2020/17_Illinois_AddressBlockCountList_062022.txt", "a20"),
                    addresses("data/raw/addcount/2026/17_Illinois_AddressBlockCountList_072026.txt", "a26"), by = "block") |>
  mutate(change = coalesce(a26, 0) - coalesce(a20, 0))
cat("Addresses 2020:", sum(growth$a20, na.rm = TRUE), " 2026:", sum(growth$a26, na.rm = TRUE), " gained in growing blocks:", sum(pmax(growth$change, 0)),
    " blocks not in the redistricting file:", sum(!growth$block %in% blocks$block), "\n")
# ---- 2. Roll blocks up to "pieces": block group x municipality ----
# A block group can straddle a city boundary, so it is split into one row per municipality it touches. Only growth counts
# (pmax(change, 0)); blocks that lost addresses are ignored rather than netted off. Example: three blocks change +12, -3, +2
# -> added = 14; added_big (blocks gaining 5+) = 12.
pieces <- blocks |> left_join(select(growth, block, change), by = "block") |>
  mutate(bg = str_sub(block, 1, 12), geoid = str_sub(block, 1, 11), county = str_sub(block, 1, 5), change = coalesce(change, 0),
         place_key = if_else(str_starts(class, "C"), place, paste0("county", county))) |>
  summarise(homes = sum(homes), added = sum(pmax(change, 0)), added_big = sum(change[change >= 5]), .by = c(bg, geoid, county, place_key)) |>
  filter(homes + added > 0)
write_csv(pieces, file.path(OUT, "block_group_place_homes.csv"))

# ---- 3. Tract homes by building size, by decade built (ACS B25127) ----
# B25127: occupied homes by tenure, year built and units in structure. Each period has 7 rows; the first period starts at 003 (owners) and 046 (renters).
# `fields()` builds the column names for a set of year-built periods and size lines, owners and renters together. The six
# periods are 1 = built 2020 or later, 2 = 2000-2019, then 1980-99, 1960-79, 1940-59 and 1939 or earlier (per
# docs/DATA_PROVENANCE.md and the 7-rows-per-period layout; the full table shell was not re-read here), so periods 1:2 = built
# since 2000 and 1:6 = all. Size lines: 1 = one unit, 2 = 2-4 units, 3:5 = 5+ units.
fields <- \(periods, sizes) outer(c(3, 46), 7 * (periods - 1), `+`) |> outer(sizes, `+`) |> as.vector() |> sprintf(fmt = "B25127_E%03d")
size <- list(one = 1, small = 2, large = 3:5)
acs <- read_delim(pipe("unzip -p data/raw/acs/acs5_2024_table_based/5YRData.zip data/prt01/prod/sumfile_new/output/2024/5YRData/acsdt5y2024-b25127.dat | LC_ALL=C grep -E '^(GEO_ID|1400000US17)'"),
                  delim = "|", col_types = cols(GEO_ID = "c", .default = "d"), progress = FALSE)
total <- \(periods, name) imap_dfc(size, \(s, n) set_names(tibble(rowSums(acs[fields(periods, s)])), paste0(name, "_", n)))
bind_cols(geoid = str_remove(acs$GEO_ID, "^1400000US"), total(1:6, "all"), total(1, "since2020"), total(1:2, "since2000")) |>
  write_csv(file.path(OUT, "tract_homes_by_size.csv"))
print(summarise(pieces, across(c(homes, added, added_big), sum)))
print(read_csv(file.path(OUT, "tract_homes_by_size.csv"), show_col_types = FALSE) |> summarise(across(-geoid, sum)) |> as.data.frame())
