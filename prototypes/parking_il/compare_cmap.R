# STATUS: EXPLORATORY. Not run by scripts/rebuild.sh and nothing in the central model reads its outputs.
# Supports docs/parking_suburban_projects.md. Inputs: output of download_cmap.R (O, CMAP project records), il_municipal_parking_minimums.csv (O, hand-compiled survey), RTA impact-area GeoJSON (O). Output: output/cmap_projects_vs_rule.csv, cmap_vs_rule_summary.csv.
# Inputs are labelled O = observed, E = estimated by an earlier script, A = assumed.
# Do suburban apartment projects build below, at or above their town's parking minimum?
# Run from the repo root, after download_cmap.R: Rscript prototypes/parking_il/compare_cmap.R
# Projects: CMAP records. Rules: the 60-place survey (44 with a numeric ratio) (search summaries, townwide typical apartment rate, not the rate for the project's own district).
suppressPackageStartupMessages({library(tidyverse); library(sf)})
OUT <- "prototypes/parking_il/output"
key <- \(x) str_remove_all(str_to_lower(x), "[^a-z]")

rules <- read_csv("prototypes/parking_il/il_municipal_parking_minimums.csv", show_col_types = FALSE) |>
  transmute(town = key(municipality), rule = rep_spaces_per_unit)
law <- st_read("data/raw/rta_people_over_parking/impact_area.geojson", quiet = TRUE) |> st_transform(26916) |> st_union() |> st_make_valid()

p <- read_csv("data/raw/cmap_ndd/ndd_components.csv", show_col_types = FALSE) |>
  filter(landuse_id == "Multi family", action_id == "New construction", units >= 20, start_year >= 2015, Municipality != "Chicago", parkingspaces > 0) |>
  mutate(town = key(Municipality), spaces_per_unit = parkingspaces / units,
         senior = coalesce(agetarget, "No") == "Yes" | str_detect(str_to_lower(paste(Development, component)), "senior|independent living"))
p$near_transit <- lengths(st_intersects(st_transform(st_as_sf(p, coords = c("lon", "lat"), crs = 4326), 26916), law)) > 0
p <- p |> left_join(rules, by = "town") |>
  mutate(vs_rule = spaces_per_unit / rule,
         result = case_when(vs_rule < 0.95 ~ "below", vs_rule <= 1.10 ~ "at (95-110%)", vs_rule > 1.10 ~ "above"))

write_csv(p |> transmute(Municipality, Development, component, units, parkingspaces, spaces_per_unit = round(spaces_per_unit, 2), rule, result, senior, near_transit, start_year, development_status) |>
            arrange(Municipality, start_year), file.path(OUT, "cmap_projects_vs_rule.csv"))

tally <- function(d, label) d |> filter(!is.na(result)) |> summarise(projects = n(), units = sum(units), .by = result) |>
  mutate(sample = label, project_share = round(projects / sum(projects), 2), unit_share = round(units / sum(units), 2), .before = 1)
core <- p |> filter(!senior)
summary <- bind_rows(tally(p, "all with a rule"), tally(core, "not senior"), tally(filter(core, !near_transit), "not senior, outside state-law area"),
                     tally(filter(core, !near_transit, start_year >= 2021), "  ...starting 2021 or later"),
                     tally(filter(core, !near_transit, units < 100), "  ...20-99 units"), tally(filter(core, !near_transit, units >= 100), "  ...100+ units")) |>
  arrange(match(sample, unique(sample)), match(result, c("below", "at (95-110%)", "above")))
write_csv(summary, file.path(OUT, "cmap_vs_rule_summary.csv"))

cat("projects:", nrow(p), " with a surveyed rule:", sum(!is.na(p$rule)), " senior:", sum(p$senior), " near transit:", sum(p$near_transit), "\n")
print(as.data.frame(summary))
print(p |> filter(!senior) |> summarise(n = n(), median_spaces = median(spaces_per_unit), weighted = sum(parkingspaces) / sum(units), median_rule = median(rule, na.rm = TRUE), .by = near_transit))
print(p |> filter(!senior, !near_transit, !is.na(rule)) |> transmute(Municipality, Development = str_trunc(Development, 30), units, s = round(spaces_per_unit, 2), rule, result) |> arrange(Municipality) |> as.data.frame())
