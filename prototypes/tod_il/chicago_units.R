# =====================================================================================================
# chicago_units.R -- read the number of new homes from a Chicago permit's free-text work description
# =====================================================================================================
# PURPOSE: the city's `residential_unit_change` field is empty before 2024. Treating blanks as zero made the old
#   "2021-2025" calibration a 2024-2025 one. So we parse the permit text instead.
# INPUTS: none (functions only). OUTPUTS: none. Sourced by build_chicago_projects.R and by tests/ (R tests).
# STATUS: live library. Not in scripts/rebuild.sh directly; used by stage_transit via build_chicago_projects.R.
# RULES ARE HEURISTIC (ASSUMED, validated against the city field in 2024-25 by chicago_text_rule_check.csv).
#   Worked example: "ERECT NEW 4 STORY BUILDING WITH 12 DWELLING UNITS"
#     1. "4 STORY" is removed (a floor count is not a home count), 2. "12 DWELLING UNIT" matches HOME -> 12 homes,
#     3. text has NEW/ERECT so it is a new building -> 12.  "FOUNDATION ONLY" or "REVISION" permits -> 0.
#   "NEW SINGLE FAMILY RESIDENCE" with no number -> 1.
# =====================================================================================================

# Spelled-out numbers are turned into digits first so the digit patterns below can find them.
WORDS <- c(ONE = 1, TWO = 2, THREE = 3, FOUR = 4, FIVE = 5, SIX = 6, SEVEN = 7, EIGHT = 8, NINE = 9, TEN = 10,
           ELEVEN = 11, TWELVE = 12, SIXTEEN = 16, EIGHTEEN = 18, TWENTY = 20, THIRTY = 30, FORTY = 40, FIFTY = 50, SIXTY = 60)
HOME <- "(?:D\\.?\\s?U\\b|DWELLING|APARTMENT|CONDO|UNITS?\\b|FLATS?\\b|TOWN\\s?-?(?:HOME|HOUSE)S?\\b|ROW\\s?-?HOUSES?\\b)"

# Permits that do not add homes: early phases, revisions, temporary structures, and work on existing buildings.
PHASE <- "CAISSONS?( WORK)? ONLY|PILES? ONLY|FOUNDATIONS?( AND (?:CAISSONS?|CORE))? ONLY|FOUNDATION PERMIT ONLY|CAISSON PERMIT|VERTICAL PENETRATION|GRADE BEAMS PERMIT|\\bFOUNDATION AND MEP BASEMENT ONLY"
FULL <- "FULL BUILDING|\\bCOMPLETE \\d|\\bERECT (?:A )?(?:NEW )?\\d+ ?STORY"          # full permits often cite the earlier phase permit
REVISION <- "\\bREVIS(?:ION|E|ING)\\b|REINSTATE|REINST OF|MINOR CHANGE|ERECTION STARTS|TOWER CRANE|\\bTENT\\b"
ON_EXISTING <- paste(
  "\\b(?:EXISTING|EXSTING) [^.]{0,60}?(?:RESIDEN|BUILDING|UNIT|HOUSE|HOME|D\\.?U\\b|DWELLING|FLAT|SFR)",
  "INTERIOR BUILD-?\\s?OUT|INITIAL BUILD-?\\s?OUT|\\b(?:REMODEL|RENOVATION)", sep = "|")
NEW_BUILDING <- "\\bNEW\\b|ERECT|CONSTRUCT|PROPOSED|FULL BUILDING|BUILD\\b"

# text_units(): vector of work descriptions -> vector of home counts (0 when the permit adds no homes).
text_units <- function(x) {
  w <- str_squish(str_to_upper(coalesce(x, "")))
  for (i in names(WORDS)) w <- str_replace_all(w, paste0("\\b", i, "\\b"), as.character(WORDS[[i]]))
  w <- w |>
    str_remove_all("\\b(?:RETAIL|COMMERCIAL|OFFICE|CONDENSING|ROOFTOP|HVAC|A/?C|MECHANICAL) UNITS?") |>
    str_replace_all("(\\d)-?(?:STORY|STORIES|STY)\\b", "\\1 STORY") |>
    str_remove_all("\\b\\d+[\\s-]*(?:STORY|STORIES|STY|ST\\b|ND\\b|RD\\b|TH\\b|CAR\\b|FEET|FOOT|FT|HOUR|HR)")   # floors, cars, heights
  # find(noun, gap): the largest 1-3 digit number followed within `gap` words by `noun` (e.g. "12 NEW DWELLING UNITS").
  find <- \(noun, gap = 3) str_extract_all(w, paste0("\\b\\d{1,3}(?=\\)?[\\s-]*(?:[A-Z/&,]+[\\s-]+){0,", gap, "}", noun, ")")) |>
    map_dbl(\(v) if (length(v)) max(as.numeric(v)) else 0)
  # "154 EFFICIENCY UNITS & 339 DWELLING UNITS" lists two kinds of home; add them.
  eff <- find("EFFICIENCY", 0)
  main <- find(HOME)
  both <- str_detect(w, "\\d+ (?:STANDARD )?DWELLING UNITS?") & eff > 0 & eff != main
  n <- if_else(both, main + eff, pmax(main, eff))
  single <- str_detect(w, "SINGLE[\\s-]*FAMILY|\\bSFR\\b|\\bSFH\\b|1[\\s-]FAMILY|\\bRESIDENCE\\b|\\bHOUSE\\b|\\bHOME\\b")
  full <- str_detect(w, FULL)
  skip <- str_detect(w, REVISION) | (!full & (str_detect(w, PHASE) | str_detect(w, ON_EXISTING)))
  case_when(skip | !str_detect(w, NEW_BUILDING) ~ 0, n > 0 ~ n, single ~ 1, .default = 0)
}

# Links permits for one project: same address, or the same count of 10+ homes within 60 m. Returns a group id.
# link_projects(): xy are projected coordinates in metres. 60 m is the ASSUMED linking distance (source not documented).
# Repeat-merge loop: each permit takes the smallest group id among its linked permits until nothing changes.
link_projects <- function(address, units, xy, link_m = 60) {
  near <- as.matrix(dist(xy)) <= link_m
  A <- outer(address, address, "==") | (near & outer(units, units, "==") & units >= 10)
  g <- seq_along(address)
  repeat { new <- map_int(seq_along(g), \(i) min(g[A[i, ]])); if (identical(new, g)) return(g); g <- new }
}
