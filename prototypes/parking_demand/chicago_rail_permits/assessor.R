# Cook County Assessor checks on past projects (approved for this use only; never a prediction input).
#
# The assessor lists condo parking spaces only where they are deeded separately, so a low or zero count says nothing
# about the building's parking. A count is therefore used only if (a) the building dates from 2019 or later, (b) its
# homes are within 10% of the permit's units, and (c) it has at least 5 deeded spaces. Rentals have no parking count.
# Sourced by 03_compare.R, after helpers.R.
assessor_match <- function(p) {   # p: permit, address, units
  pins  <- read_csv(file.path(DATA, "assessor_addresses.csv"), col_types = cols(.default = "c")) |> mutate(pin10 = str_sub(pin, 1, 10))
  condo <- read_csv(file.path(DATA, "assessor_condo_units.csv"), col_types = cols(pin = "c", pin10 = "c")) |>
    distinct(pin, .keep_all = TRUE) |>
    summarise(homes = sum(!is_parking_space & !is_common_area, na.rm = TRUE), deeded = sum(is_parking_space, na.rm = TRUE),
              built = max(char_yrblt, na.rm = TRUE), .by = pin10) |>
    filter(built >= 2019)
  p |> select(permit, address, units) |>
    mutate(pin10 = map(address, \(a) unique(pins$pin10[str_starts(paste0(pins$prop_address_full, " "), fixed(paste0(a, " ")))]))) |>
    unnest(pin10) |> inner_join(condo, by = "pin10") |>
    summarise(homes = sum(homes), deeded = sum(deeded), .by = c(permit, units)) |>
    filter(abs(homes / units - 1) <= .10) |>                          # all of these are treated as condo buildings
    transmute(permit, assessor_homes = homes, assessor_deeded = deeded, assessor_spaces = if_else(deeded >= 5, deeded, NA))
}
