# Chicago 10+ unit new-construction projects near rail, 2019-2023, built from permit text.
#
# Why: `residential_unit_change` is empty before 2024, and large projects are split over several permits
# (caissons, foundation, full building). The parking count is often only in one of them, so permits are first
# linked into projects and the count is then read from ANY linked permit.
#
# Run from the repo root: Rscript prototypes/parking_demand/chicago_rail_permits/01_build_projects.R
# In:  data/permits_near_rail.csv and the station points (in this folder)
# Out: data/projects_2019_2023_text.csv, one row per project
source("prototypes/parking_demand/chicago_rail_permits/helpers.R")
LINK_M <- 60                         # same unit count within this distance = same project
LINK_YEARS <- 3                      # permits at different addresses issued further apart than this are different buildings

# A full permit often cites another permit: "CAISSONS ONLY PERMITTED UNDER 100921017", "[SEE REVISION #100896420 ...]".
# Remove those citations first, so a permit is judged on its own scope and not on the one it cites.
PHASE_WORD <- "(?:CAISSONS?|PILES?|FOUNDATIONS?)"
CITATION <- str_c(
  str_c(PHASE_WORD, " ONLY[^0-9.;]{0,45}#?\\s?10\\d{7}"),                           # caissons only permit under 10...
  str_c("PERMIT #?\\s?10\\d{7} FOR (?:\\w+ ){0,2}", PHASE_WORD, " ONLY"),           # see permit #10... for deep foundations only
  "SEE REVISION[^\\])]*", sep = "|")
PHASE <- str_c("CAISSONS? ONLY|PILES? ONLY|FOUNDATIONS?( AND CAISSONS?)? ONLY|FOUNDATION PERMIT ONLY|VERTICAL PENETRATION ONLY|CAISSONS \\(VERTICAL",
               "FOUNDATION AND MEP BASEMENT ONLY", sep = "|")
# Foundation and lower-floor permits that do not say "only". Full permits cite these too, but only after describing the
# building, so the words count as a phase only when they come before the story count.
LOWER <- "^(?:(?!STOR(?:Y|IES)).)*?(?:SHALLOW (?:FOUNDATIONS?|CONCRETE)|PARTIAL SUPERSTRUCTURE|FOUNDATIONS? (?:&|AND) SUPERSTRUCTURE \\(EXCLUDING)"

permits <- read_csv(file.path(DATA, "permits_near_rail.csv"), col_types = cols(permit_ = "c", street_number = "c")) |>
  mutate(issue = issue_date, applied = application_start_date, text = str_squish(str_to_upper(work_description)),
         address = str_squish(paste(street_number, street_direction, street_name)),
         units = parse_units(text), spaces = parse_parking(text),
         scope = str_remove_all(text, CITATION),
         partial = str_detect(scope, PHASE) | str_detect(scope, LOWER),
         # Not a new building: revisions, temporary structures, and fit-outs of space in a finished building.
         revision = str_detect(scope, "\\bREVIS|MINOR CHANGE|REINSTATE|TENT\\b|STAGE\\b|ERECTION STARTS|TOWER CRANE|INITIAL BUILD-?\\s?OUT")) |>
  filter(units >= 10) |> add_rail()

# ---- link phases into projects ------------------------------------------------------------------------------------
# Same address; or, within LINK_YEARS, one permit cites the other's number or has the same unit count within LINK_M.
d  <- st_distance(permits) |> units::drop_units()
same_addr <- outer(permits$address, permits$address, "==")
same_unit <- outer(permits$units, permits$units, "==") & d <= LINK_M
cites <- map(permits$text, \(t) permits$permit_ %in% str_extract_all(t, "\\b10\\d{7}\\b")[[1]]) |> do.call(what = rbind)
near_date <- abs(outer(as.numeric(permits$issue), as.numeric(permits$issue), "-")) <= 365.25 * LINK_YEARS
reused <- str_detect(permits$text, "PROTOTYPE PLAN")        # one design built at several addresses: separate buildings
A <- same_addr | (near_date & !outer(reused, reused, "&") & (same_unit | cites | t(cites)))
grp <- seq_len(nrow(A))
repeat { new <- map_int(seq_along(grp), \(i) min(grp[A[i, ]])); if (identical(new, grp)) break; grp <- new }

first_num <- \(x) if (any(!is.na(x))) x[!is.na(x)][1] else NA_real_
projects <- permits |> st_drop_geometry() |> mutate(grp = grp) |>
  arrange(grp, revision, partial, desc(issue)) |>               # full-building permits first
  summarise(
    permit = first(permit_), address = first(address), issued = first(issue), applied = min(applied, na.rm = TRUE),
    full_permit = any(!partial & !revision), n_permits = n(), all_permits = str_c(permit_, collapse = " "),
    units = first(units), spaces_text = first_num(spaces),
    spaces_single_permit = first(spaces), spaces_conflict = n_distinct(spaces, na.rm = TRUE) > 1,
    mentions_parking = any(str_detect(text, "PARKING|GARAGE|CARPORT")),
    rail = first(rail), dist_miles = first(dist_m) / 1609.344, latitude = first(latitude), longitude = first(longitude),
    text = str_c(unique(text), collapse = " || "), .by = grp) |>
  filter(full_permit, between(issued, as.Date("2019-01-01"), as.Date("2023-12-31"))) |>
  select(-grp, -full_permit) |> arrange(issued)

write_csv(projects, file.path(DATA, "projects_2019_2023_text.csv"))
message(sprintf("%d projects; parking count in the kept permit: %d; in any linked permit: %d; conflicting counts: %d",
                nrow(projects), sum(!is.na(projects$spaces_single_permit)), sum(!is.na(projects$spaces_text)), sum(projects$spaces_conflict)))
