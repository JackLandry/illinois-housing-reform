# Share of permitted homes that get built, from Chicago's own permit records.
#
# The national ratio used before (FRED completions / permits) divides two totals and counts homes built
# where no permit is needed. Chicago records the current status of each new-construction permit, so here
# each permitted project is followed to its status and the homes are counted by building size.
#
# Built (observed):  status COMPLETE, or a certificate of occupancy issued or temporary/partial occupancy approved.
# Not built:         cancelled, revoked or suspended.
# Unclear:           expired while still at inspections. The permit lapsed before the final inspection: the
#                    building may be finished without the permit being closed, or never built. Reported both ways.
# Still open:        active or phased permitting. Left out of the shares, and counted.
#
# Run from the repo root after `python3 scripts/download_data.py chicago_permit_status`:
#   Rscript prototypes/completion_timing/chicago_ever_built.R
#
# INPUTS   data/raw/chicago_permits/new_construction_status_2015_2023.json  OBSERVED (City of Chicago
#          permit portal: status, milestone, issue date, address, work description). Homes per permit are
#          ESTIMATED from the work-description text by text_units() (tod_il/chicago_units.R).
# OUTPUTS  output/chicago_ever_built.csv (by size; read by completion_timing.R), _by_cohort.csv,
#          _projects.csv and chicago_ever_built.md (written summary).
# WHERE    scripts/rebuild.sh stage_shared, BEFORE completion_timing.R. Supports
#          docs/permit_to_completion_validation.md and docs/permits_completions_demolitions.md.
# Worked example: a 3-home project whose permit is COMPLETE counts 3 homes as "built"; a 40-home project
# whose only permit EXPIRED counts 40 homes as not built in the LOW share and built in the HIGH share.
# Shares divide by CLOSED homes (everything except still-open permits).
suppressPackageStartupMessages({library(tidyverse); library(jsonlite)})
source("prototypes/tod_il/chicago_units.R")   # text_units(): homes from the permit's work description
OUT <- "prototypes/completion_timing/output"
COHORTS <- 2016:2021   # shown by cohort
MAIN <- 2016:2020      # used: at least six calendar years of follow-up. 2021 still has many permits that expired
                       # recently or remain open, so its status has not settled (see the cohort table).

permits <- fromJSON("data/raw/chicago_permits/new_construction_status_2015_2023.json") |> as_tibble() |>
  transmute(permit = permit_, status = permit_status, milestone = coalesce(permit_milestone, ""),
            issued = as.Date(str_sub(issue_date, 1, 10)), year = year(issued),
            address = str_squish(paste(street_number, street_direction, street_name)),
            units = text_units(work_description), lat = as.numeric(latitude), lon = as.numeric(longitude)) |>
  filter(units > 0)   # phase-only, revision and existing-building permits add no homes

# 1. Link permits into projects. One project per site: permits at the same address, plus 10+ unit permits with the same count of homes
# within about 60 m (the rule in prototypes/tod_il/chicago_units.R, applied without a full distance matrix).
# 60 m is the matching distance already used in tod_il/chicago_units.R. 111320 and 110540 are metres per
# degree of longitude (at the equator, scaled by cos(latitude)) and of latitude near Chicago (standard
# geodesy approximations); the distance is a flat-earth approximation, fine at this scale.
big <- permits |> filter(units >= 10, !is.na(lat)) |> mutate(i = row_number())
pairs <- big |> cross_join(big, suffix = c("", "_b")) |>
  filter(i < i_b, units == units_b,
         sqrt(((lon - lon_b) * 111320 * cos(lat * pi / 180))^2 + ((lat - lat_b) * 110540)^2) <= 60)
alias <- setNames(big$address, big$address)
for (k in seq_len(nrow(pairs))) alias[alias == alias[[pairs$address_b[k]]]] <- alias[[pairs$address[k]]]
permits <- permits |> mutate(site = coalesce(unname(alias[address]), address))

# 2. Classify each permit's status (rules in the header), then collapse permits to one class per site.
status_class <- \(status, milestone) case_when(
  status == "COMPLETE" | str_detect(milestone, "CERTIFICATE OF OCCUPANCY ISSUED|OCCUPANCY APPROVED") ~ "built",
  status %in% c("CANCELLED", "REVOKED", "SUSPENDED") ~ "not_built",
  status == "EXPIRED" ~ "expired",
  .default = "open")
rank <- c(built = 1, open = 2, expired = 3, not_built = 4)   # a site counts as built if any of its permits was

projects <- permits |> mutate(class = status_class(status, milestone)) |>
  summarise(cohort = min(year), units = max(units), n_permits = n(),
            class = names(rank)[min(rank[class])], .by = site) |>
  filter(cohort %in% COHORTS) |>
  mutate(size = case_when(units == 1 ~ "one", units <= 4 ~ "small", .default = "multi"))

# 3. Share built, by building size, counting homes (not permits). The 2021 cohort is shown but excluded from MAIN.
shares <- function(d) d |>
  summarise(projects = n(), homes = sum(units),
            built = sum(units[class == "built"]), expired = sum(units[class == "expired"]),
            not_built = sum(units[class == "not_built"]), open = sum(units[class == "open"]), .by = c(size)) |>
  mutate(closed = homes - open,
         built_low = built / closed,                 # expired permits never built
         built_high = (built + expired) / closed)    # expired permits built but never closed
by_size <- shares(filter(projects, cohort %in% MAIN)) |> arrange(match(size, c("one", "small", "multi")))
by_cohort <- projects |> mutate(group = if_else(size == "multi", "multi", "one_to_four")) |>
  summarise(homes = sum(units), built = sum(units[class == "built"]), expired = sum(units[class == "expired"]),
            open = sum(units[class == "open"]), .by = c(group, cohort)) |>
  mutate(built_low = built / (homes - open), built_high = (built + expired) / (homes - open)) |> arrange(group, cohort)

write_csv(projects, file.path(OUT, "chicago_ever_built_projects.csv"))
write_csv(by_size, file.path(OUT, "chicago_ever_built.csv"))
write_csv(by_cohort, file.path(OUT, "chicago_ever_built_by_cohort.csv"))
print(by_size, width = 200); print(by_cohort, n = 20, width = 200)

# ---- 4. Summary (chicago_ever_built.md) ----
pct <- \(x) sprintf("%.1f%%", 100 * x); fmt <- \(x) format(x, big.mark = ",", trim = TRUE)
label <- c(one = "Single-family (1 unit)", small = "2-4 units", multi = "5+ units")
multi_bands <- projects |> filter(cohort %in% MAIN, size == "multi", class != "open") |>
  mutate(band = cut(units, c(4, 9, 49, Inf), labels = c("5-9", "10-49", "50+"))) |>
  summarise(projects = n(), homes = sum(units), built = sum(units[class == "built"]) / sum(units), .by = band) |> arrange(band)
writeLines(c(
  "# Share of permitted homes that get built: Chicago", "",
  sprintf("Chicago new-construction permits issued %d-%d, linked into %s projects and followed to their status in December 2026. Homes come from each permit's work description (`prototypes/tod_il/chicago_units.R`), because the city's unit field is empty before 2024. Shares count homes, not permits, and leave out the few projects still open.",
          min(MAIN), max(MAIN), fmt(sum(by_size$projects))), "",
  "| Building | Projects | Homes | Built | Expired before final inspection | Cancelled, revoked or suspended | Still open | **Built, low (used)** | Built, high |",
  "|---|---:|---:|---:|---:|---:|---:|---:|---:|",
  with(by_size, sprintf("| %s | %s | %s | %s | %s | %s | %s | **%s** | %s |", label[size], fmt(projects), fmt(homes), fmt(built), fmt(expired),
                        fmt(not_built), fmt(open), pct(built_low), pct(built_high))), "",
  "- **Built:** a permit for the site is complete, a certificate of occupancy was issued, or temporary or partial occupancy was approved (observed).",
  "- **Low:** homes on permits that expired before the final inspection count as never built. **High:** they count as built but never closed out. The truth is between; the low case is used because it counts only what the city recorded.",
  "- **The low case is a floor.** A 2022 City of Chicago Inspector General audit ([report](https://igchicago.org/wp-content/uploads/2022/08/Audit-of-the-Department-of-Buildings-Permit-Inspections-Process.pdf)) found that the city inspects only when the permit holder asks, and for buildings that need no certificate of occupancy (fewer than four homes) nothing forces the request. As of April 2021, only 16.7% of the 5,351 new-construction permits issued 2017-2019 had all their inspections done. In a targeted sample of 80 of the rest, checked on Google Street View, 42 buildings were fully built (35 of them single-family homes, some already sold), 20 could not be determined and 18 had not started or were voided. The sample was not random and the audit says it cannot be extrapolated, but it shows that an expired or open permit is often a finished, occupied building. Buildings that need a certificate of occupancy were almost always inspected (98.9% of required inspections done), so the gap between low and high should be smallest for large apartment buildings and largest for 2-4 unit buildings.",
  "- **A site counts as built if any of its permits was.** An expired permit that was reissued and completed is one built project. Permits at one address, and 10+ unit permits with the same number of homes within about 60 m, are one project.",
  "", "## 5+ unit buildings by size", "",
  "| Homes in the building | Projects | Homes | Built, low |", "|---|---:|---:|---:|",
  with(multi_bands, sprintf("| %s | %s | %s | %s |", band, fmt(projects), fmt(homes), pct(built))), "",
  "Large buildings dominate the 5+ total. Smaller apartment buildings were built less often.", "",
  "## By year issued", "",
  "| Building | Year | Homes | Built, low | Built, high |", "|---|---:|---:|---:|---:|",
  with(by_cohort, sprintf("| %s | %d | %s | %s | %s |", if_else(group == "multi", "5+ units", "1-4 units"), cohort, fmt(homes), pct(built_low), pct(built_high))), "",
  sprintf("Permits issued in %d are left out of the estimate: many expired recently or are still open, so their status has not settled.", max(COHORTS)), "",
  "## Limits", "",
  "- **Chicago, not Illinois.** Chicago may issue its full building permit closer to construction than other places, so more of its permits may be built. No other Illinois place with permit status has been checked.",
  "- **Status is administrative.** A complete permit closed after the final inspections, which under the building code must pass before anyone may occupy the building, so COMPLETE is good evidence of a finished building. It is not a count of occupied homes. The audit above found that the city does not close permits consistently and that its divisions use \"closed\" differently; it uses the older system's open/closed wording, so matching it to the portal's COMPLETE and EXPIRED labels is our inference. Closeouts also lag: 16.7% of 2017-2019 permits were fully inspected in April 2021, against about 95% of projects marked built here in December 2026, so recent cohorts look less built than they are.",
  "- **Source read:** the audit's report pages 1-19 in full (findings, methodology and the city's response as quoted by the Inspector General); pages 20-39, the rest of the city's response letter, were not read. A 2024 follow-up ([report](https://igchicago.org/wp-content/uploads/2024/06/Follow-up-to-OIGs-Audit-of-DOBs-Permit-Inspections-Process.pdf)) reportedly found the city had not carried out the corrective actions; it was not read, only seen in a search summary.",
  "- **Homes come from permit text**, which came to 0.88 to 1.26 times the Census permit count for Chicago, depending on the year, (`prototypes/tod_il/output/chicago_units_vs_bps.csv`).",
  "- **Only issued permits are counted.** Applications that never got a permit are outside both this and the Census permit counts.", "",
  "Reproduce: `python3 scripts/download_data.py chicago_permit_status`, then `Rscript prototypes/completion_timing/chicago_ever_built.R`."),
  file.path(OUT, "chicago_ever_built.md"))
