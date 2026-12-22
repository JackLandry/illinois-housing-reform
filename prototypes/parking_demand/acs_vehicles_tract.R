# POSITION: scripts/rebuild.sh -> stage_shared (first). Feeds plot_vehicles_per_adult.R, plot_vehicles_per_hh_distribution.R,
#   plot_vehicles_per_person.R, tod_il, and parking_il/run_parking.R. Docs: parking_demand/README.md, docs/parking_model_explained.md.
# INPUTS are OBSERVED ACS survey estimates (sampling error is largest in small tracts: see low_count_flag).
#   Vehicles per household = sum(households with k vehicles x k) / households, with the open-ended "5 or more" counted as 5 (a lower bound).
#   Example: 100 households, 20 with none, 50 with one, 30 with two -> (0 + 50 + 60) / 100 = 1.10 vehicles per household.
# OUTPUT: prototypes/parking_demand/output/il_tract_vehicles_tenure_structure.csv
# Tract-level vehicles per household by tenure, plus structure-type mix, Illinois.
#
# Source: ACS 2020-2024 5-year, table-based Summary File (local copy under data/raw/acs).
#   B25044 Tenure by Vehicles Available
#   B25032 Tenure by Units in Structure
#
# LIMITATION: the ACS publishes no tract-level table that crosses vehicles with units in
# structure. B25044 gives vehicles by tenure; B25032 gives structure type by tenure. This
# script produces both side by side. A true tenure x structure x vehicles rate needs ACS PUMS
# (PUMA level) and a bridge to tracts; see docs in prototypes/parking_demand/README.md.
#
# Run from the repo root:  Rscript prototypes/parking_demand/acs_vehicles_tract.R

library(tidyverse)

zip_path <- "data/raw/acs/acs5_2024_table_based/5YRData.zip"
member   <- \(tbl) glue::glue("data/prt01/prod/sumfile_new/output/2024/5YRData/acsdt5y2024-{tbl}.dat")
state_fips <- "17"  # Illinois
out_dir  <- "prototypes/parking_demand/output"
dir.create(out_dir, showWarnings = FALSE, recursive = TRUE)

read_acs_table <- function(tbl) {
  # Stream one table out of the zip; keep Illinois tracts only (GEO_ID 1400000US + 11-digit FIPS).
  readr::read_delim(
    pipe(glue::glue("unzip -p '{zip_path}' '{member(tbl)}'")),
    delim = "|", col_types = cols(.default = col_character()), progress = FALSE
  ) |>
    filter(str_starts(GEO_ID, paste0("1400000US", state_fips))) |>
    mutate(geoid = str_remove(GEO_ID, "^1400000US"), .before = 1) |>
    select(-GEO_ID) |>
    mutate(across(-geoid, \(x) suppressWarnings(as.numeric(x))))
}

veh <- read_acs_table("b25044")
str <- read_acs_table("b25032")

# ---- Vehicles per household by tenure ------------------------------------------------------
# Vehicle counts: 0,1,2,3,4 and "5 or more" (coded as 5; a lower bound, so means are slightly low
# in tracts with many 5+ vehicle households).
veh_long <- veh |>
  select(geoid, matches("^B25044_E")) |>
  pivot_longer(-geoid, names_to = "line", values_to = "hh") |>
  mutate(line = as.integer(str_extract(line, "\\d+$"))) |>
  mutate(
    tenure   = case_when(line == 1 ~ "all", line %in% 2:8 ~ "owner", line %in% 9:15 ~ "renter"),
    vehicles = case_when(line %in% c(3, 10) ~ 0, line %in% c(4, 11) ~ 1, line %in% c(5, 12) ~ 2,
                         line %in% c(6, 13) ~ 3, line %in% c(7, 14) ~ 4, line %in% c(8, 15) ~ 5)
  )

veh_tenure <- veh_long |>
  filter(!is.na(vehicles)) |>
  group_by(geoid, tenure) |>
  summarise(
    n_hh        = sum(hh),
    veh_per_hh  = if_else(n_hh > 0, sum(hh * vehicles) / n_hh, NA_real_),
    pct_no_veh  = if_else(n_hh > 0, sum(hh[vehicles == 0]) / n_hh, NA_real_),
    pct_2plus   = if_else(n_hh > 0, sum(hh[vehicles >= 2]) / n_hh, NA_real_),
    .groups = "drop"
  ) |>
  pivot_wider(names_from = tenure, values_from = c(n_hh, veh_per_hh, pct_no_veh, pct_2plus),
              names_glue = "{tenure}_{.value}") |>
  rename_with(\(x) str_replace(x, "_n_hh$", "_hh"))


# All-tenure rates (weighted combination of owner and renter)
veh_all <- veh_long |>
  filter(!is.na(vehicles)) |>
  group_by(geoid) |>
  summarise(
    n_hh       = sum(hh),
    veh_per_hh = if_else(n_hh > 0, sum(hh * vehicles) / n_hh, NA_real_),
    pct_no_veh = if_else(n_hh > 0, sum(hh[vehicles == 0]) / n_hh, NA_real_),
    .groups = "drop"
  ) |>
  rename(all_hh = n_hh, all_veh_per_hh = veh_per_hh, all_pct_no_veh = pct_no_veh)

# ---- Structure mix by tenure ---------------------------------------------------------------
# B25032 lines: 3-12 owner, 14-23 renter. Group to the types that matter for parking rules.
struct_map <- tribble(
  ~offset, ~struct,
  1, "sf_detached",   # 1, detached
  2, "sf_attached",   # 1, attached
  3, "units_2",       # 2
  4, "units_3_4",     # 3 or 4
  5, "units_5_9",     # 5 to 9
  6, "units_10_19",   # 10 to 19
  7, "units_20_49",   # 20 to 49
  8, "units_50plus",  # 50 or more
  9, "mobile_home",
  10, "other"
)

struct_long <- str |>
  select(geoid, matches("^B25032_E")) |>
  pivot_longer(-geoid, names_to = "line", values_to = "hh") |>
  mutate(line = as.integer(str_extract(line, "\\d+$"))) |>
  filter(!line %in% c(1, 2, 13)) |>
  mutate(tenure = if_else(line <= 12, "owner", "renter"),
         offset = if_else(tenure == "owner", line - 2L, line - 13L)) |>
  left_join(struct_map, by = "offset")

struct_wide <- struct_long |>
  mutate(group = case_when(
    struct %in% c("sf_detached", "sf_attached") ~ "1unit",
    struct %in% c("units_2", "units_3_4")       ~ "2_4",
    struct %in% c("units_5_9", "units_10_19")   ~ "5_19",
    struct %in% c("units_20_49", "units_50plus") ~ "20plus",
    TRUE                                         ~ "mobile_other")) |>
  group_by(geoid, tenure, group) |>
  summarise(hh = sum(hh), .groups = "drop") |>
  pivot_wider(names_from = c(tenure, group), values_from = hh, names_glue = "{tenure}_hh_{group}")

# ---- Combine -------------------------------------------------------------------------------
tract <- veh_all |>
  left_join(veh_tenure, by = "geoid") |>
  left_join(struct_wide, by = "geoid") |>
  mutate(
    renter_share           = renter_hh / all_hh,
    renter_5plus_share     = (renter_hh_5_19 + renter_hh_20plus) / all_hh,
    low_count_flag         = all_hh < 50 | renter_hh < 20   # rates for tiny cells are noisy
  )

out <- file.path(out_dir, "il_tract_vehicles_tenure_structure.csv")
write_csv(tract, out)
cat("wrote", out, "\n"); cat("Illinois tracts:", nrow(tract), "\n")

# ---- Sanity checks -------------------------------------------------------------------------
tract |>
  filter(all_hh > 0) |>
  summarise(
    il_veh_per_hh_all    = sum(all_veh_per_hh * all_hh, na.rm = TRUE) / sum(all_hh),
    il_veh_per_hh_owner  = weighted.mean(owner_veh_per_hh, owner_hh, na.rm = TRUE),
    il_veh_per_hh_renter = weighted.mean(renter_veh_per_hh, renter_hh, na.rm = TRUE),
    tracts_low_count     = sum(low_count_flag, na.rm = TRUE)
  ) |>
  print(width = Inf)

# Cross-structure check: renter vehicles per HH in tracts grouped by their large-multifamily share.
# This is an ecological proxy for structure-type differences, NOT a household-level rate.
tract |>
  filter(!low_count_flag, renter_hh > 0) |>
  mutate(renter_mf_bin = cut(renter_hh_5_19 / renter_hh + renter_hh_20plus / renter_hh,
                             breaks = c(-Inf, .25, .5, .75, Inf),
                             labels = c("<25% in 5+ units", "25-50%", "50-75%", ">75%"))) |>
  group_by(renter_mf_bin) |>
  summarise(tracts = n(), renter_hh_total = sum(renter_hh),
            veh_per_renter_hh = weighted.mean(renter_veh_per_hh, renter_hh, na.rm = TRUE)) |>
  print()
