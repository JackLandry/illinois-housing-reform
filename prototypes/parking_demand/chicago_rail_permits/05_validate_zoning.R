# Checks the zoning rule in 02_zoning.R against the hand-checked 2024-2026 labels in the screen table. Run from the repo root.
source("prototypes/parking_demand/chicago_rail_permits/02_zoning.R")
cells <- read_lines("docs/chicago_transit_parking_screen.md") |> str_subset("^\\| \\[") |> str_remove_all("^\\| | \\|$") |> str_split(" \\| ")
permits <- read_csv(file.path(DATA, "permits_near_rail.csv"), col_types = cols(permit_ = "c", street_number = "c")) |> select(permit = permit_, latitude, longitude)
checked <- map(cells, \(x) tibble(permit = str_match(x[1], "permit_=(\\d+)")[, 2], address = str_match(x[1], "\\[(.*?)\\]")[, 2],
                                  issued = as.Date(x[2]), council = x[6], web = x[7])) |> bind_rows() |>
  mutate(screen_label = case_when(str_detect(council, "Passed") ~ "title passed", str_detect(web, "^Rezoned") ~ "change (web)",
                                  str_detect(web, "^PD") ~ "PD (web)", !str_detect(council, "No direct") ~ "unresolved", .default = "no change")) |>
  inner_join(permits, by = "permit") |> classify_zoning()
count(checked, screen_label, zoning_change) |> as.data.frame() |> print()
cat("\nScreen says no change, rule says change (unconfirmed disagreements)\n")
checked |> filter(screen_label == "no change", zoning_change) |> select(address, issued, zone_2016, zone_class, ord_date, in_pd) |> as.data.frame() |> print()
