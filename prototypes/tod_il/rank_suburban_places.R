# =====================================================================================================
# rank_suburban_places.R -- which suburban places matter most for the TOD projection, and how much is map-verified
# =====================================================================================================
# PURPOSE: the headline infers each non-Chicago block's zoning band from land per home (infer() in project_blocks_il.R). That guess
#   is only worth replacing with real zoning maps where it moves the statewide total. This ranks every suburban Cook, DuPage, Kane,
#   Lake, McHenry and Will place (and the unincorporated remainder of each county) by its share of the strong-policy gain, so map
#   collection (docs/tod_suburban_zoning_plan.md) can start with the places that matter.
# HOW: reuses the headline's blocks (`rest`: transit-footprint blocks with the density proxy applied), expected building now
#   (`now`), extra_net() (net of demolitions) and the central ramp, so place totals reconcile exactly to the headline. A town that
#   crosses a county line is split into one row per county (block GEOID digits 1-5 = state + county FIPS).
# INPUTS: runs project_blocks_il.R in memory; data/cook_zoning_sources.csv (the map register); output/cook_zoning_coverage.csv
#   (share of each audited town's transit land the overlay covered; OBSERVED, from compare_cook_zoning.R).
# OUTPUTS: output/suburban_place_ranking.csv (one row per place-county, ranked by strong-policy permits),
#   output/suburban_map_progress.csv (share of strong-policy gain on reviewed land, by county and policy).
# CAVEATS: gains are model estimates, not observations. "Reviewed" counts only the covered share of a town's gain (a town mapped
#   over 70% of its transit land counts 70%). Dense-older-housing places (audit_sample) are flagged because the proxy drops blocks
#   with under 2,500 sq ft of land per home, so any wrongly dropped land is invisible in the gain column.
# RUN: Rscript prototypes/tod_il/rank_suburban_places.R   (after fit_block_model.R)
# =====================================================================================================
suppressPackageStartupMessages({library(tidyverse); library(sf)})
invisible(capture.output(source("prototypes/tod_il/project_blocks_il.R", local = TRUE)))
COUNTY <- c("17031" = "Cook", "17043" = "DuPage", "17089" = "Kane", "17097" = "Lake", "17111" = "McHenry", "17197" = "Will")
AC <- 4046.86
ok <- c(ex$moderate_target, ex$strong_target)
names_tbl <- place_names()
label <- function(place_key, county) if_else(str_starts(place_key, "county"), paste0("Unincorporated ", county, " County"),
                                              names_tbl$place[match(place_key, names_tbl$place_key)])

blocks <- il |> filter(!in_chicago) |> mutate(county_fips = str_sub(block, 1, 5), place_key = places$place_key[match(block, places$block)]) |>
  filter(county_fips %in% names(COUNTY))
cells <- rest |> mutate(county_fips = str_sub(block, 1, 5), place_key = places$place_key[match(block, places$block)]) |>
  filter(county_fips %in% names(COUNTY))

# Gain by place and county: extra_net() looks up demolition shares by band, so it is applied to each place's band totals.
by_place <- cells |> group_by(place_key, county_fips) |> group_modify(\(d, k) {
  bc <- summarise(d, now = sum(now), .by = band)
  tibble(eligible_acres = sum(d$m2) / AC, baseline_homes = sum(bc$now),
         moderate_net = extra_net(bc, ok[1]), strong_net = extra_net(bc, ok[2]))
}) |> ungroup()

# Transit land the proxy drops (already denser than 2,500 sq ft of land per home), by place.
dropped <- blocks |> anti_join(cells, by = "block") |> summarise(dense_dropped_acres = sum(m2) / AC, .by = c(place_key, county_fips))
total <- blocks |> summarise(transit_acres = sum(m2) / AC, .by = c(place_key, county_fips))

register <- read_csv("prototypes/tod_il/data/cook_zoning_sources.csv", col_types = cols(.default = "c")) |>
  mutate(place_key = str_pad(place_key, 5, pad = "0"))
coverage <- read_csv(file.path(OUT, "suburban_zoning_coverage.csv"), col_types = cols(place_key = "c"), show_col_types = FALSE) |>
  mutate(place_key = str_pad(place_key, 5, pad = "0"), mapped_share = pmin(1, covered / acres)) |> select(place_key, mapped_share)

rank <- total |> left_join(by_place, by = c("place_key", "county_fips")) |> left_join(dropped, by = c("place_key", "county_fips")) |>
  mutate(across(c(eligible_acres, baseline_homes, moderate_net, strong_net, dense_dropped_acres), \(x) coalesce(x, 0))) |>
  left_join(select(register, place_key, map_status = status, vintage, review_status), by = "place_key") |>
  left_join(coverage, by = "place_key") |>
  mutate(place = label(place_key, COUNTY[county_fips]), county = COUNTY[county_fips],
         moderate_permits = moderate_net * rc$permit_share, strong_permits = strong_net * rc$permit_share,
         moderate_completions = moderate_net * rc$finished_share, strong_completions = strong_net * rc$finished_share,
         dense_share_of_transit = dense_dropped_acres / transit_acres,
         map_availability = coalesce(map_status, "not yet searched"), review_status = coalesce(review_status, "not reviewed"),
         vintage = coalesce(vintage, "none"), mapped_share = coalesce(mapped_share, 0),
         reviewed_share = if_else(review_status == "reviewed", mapped_share, 0)) |>
  arrange(desc(strong_permits)) |>
  mutate(rank_strong = row_number(), rank_moderate = min_rank(desc(moderate_permits)),
         share_of_strong = strong_permits / sum(strong_permits), cumulative_share = cumsum(share_of_strong),
         moderate_omission = rank_strong > 25 & rank_moderate <= 25)

# Reconcile to the headline: all six counties' place rows must sum to the suburban groups.
suburban <- bind_rows(groups[setdiff(names(groups), "Chicago")]) |>
  mutate(county_fips = str_sub(block, 1, 5)) |> filter(county_fips %in% names(COUNTY))
stopifnot(abs(sum(rank$eligible_acres) - sum(suburban$m2) / AC) < 1e-6,
          abs(sum(rank$baseline_homes) - sum(suburban$now)) < 1e-6)
by_county_check <- suburban |> summarise(now = list(summarise(pick(now, band), now = sum(now), .by = band)), .by = county_fips)
stopifnot(all(map2_lgl(by_county_check$county_fips, by_county_check$now,
  \(f, b) abs(extra_net(b, ok[2]) - sum(rank$strong_net[rank$county_fips == f])) < 1e-6)))

# Waves: 0 = six towns already audited; 1 = the Cook towns named in the plan plus the three largest collar places;
# 2 = next places in rank order until mapped (reviewed) gain would reach half; A = low-ranked dense-older-housing audit sample.
cook_first <- c("Winnetka", "Glencoe", "Des Plaines", "Kenilworth", "Glenview", "Niles")
incorporated <- !str_starts(rank$place_key, "county")
collar_top <- rank |> filter(incorporated, county != "Cook") |> slice_head(n = 3) |> pull(place_key)
needs <- cumsum(if_else(incorporated & rank$review_status != "reviewed", rank$share_of_strong, 0))
audited_share <- sum(rank$share_of_strong * rank$reviewed_share)
rank <- rank |> mutate(wave = case_when(
  review_status == "reviewed" ~ "0",
  place %in% cook_first | place_key %in% collar_top ~ "1",
  incorporated & audited_share + needs <= 0.55 ~ "2",
  .default = NA_character_))
sample_keys <- rank |> filter(incorporated, rank_strong > 25, dense_dropped_acres >= 50) |>
  slice_max(dense_share_of_transit, n = 5) |> pull(place_key)
rank <- rank |> mutate(audit_sample = place_key %in% sample_keys, wave = if_else(is.na(wave) & audit_sample, "A", wave))
dups <- rank |> count(place_key, county_fips) |> filter(n > 1); stopifnot(nrow(dups) == 0)

write_csv(rank |> transmute(rank = rank_strong, place_key, place, county, county_fips, transit_acres, eligible_acres, dense_dropped_acres,
    dense_share_of_transit, baseline_homes_5yr = baseline_homes, moderate_permits, strong_permits, moderate_completions, strong_completions,
    share_of_strong, cumulative_share, rank_moderate, moderate_omission, map_availability, vintage, review_status, mapped_share, wave, audit_sample),
  file.path(OUT, "suburban_place_ranking.csv"))

# Progress toward "verified land accounting for at least half of suburban strong-policy gains" (reviewed share only).
progress <- bind_rows(
  rank |> summarise(scope = "All six counties", strong = sum(strong_permits), moderate = sum(moderate_permits),
                    strong_reviewed = sum(strong_permits * reviewed_share), moderate_reviewed = sum(moderate_permits * reviewed_share),
                    strong_unavailable = sum(strong_permits[map_availability == "no public map found"]), strong_not_searched = sum(strong_permits[map_availability == "not yet searched"])),
  rank |> summarise(strong = sum(strong_permits), moderate = sum(moderate_permits), strong_reviewed = sum(strong_permits * reviewed_share),
                    moderate_reviewed = sum(moderate_permits * reviewed_share), strong_unavailable = sum(strong_permits[map_availability == "no public map found"]), strong_not_searched = sum(strong_permits[map_availability == "not yet searched"]),
                    .by = county) |> rename(scope = county)) |>
  mutate(strong_reviewed_share = strong_reviewed / strong, moderate_reviewed_share = moderate_reviewed / moderate, goal = 0.5)
write_csv(progress, file.path(OUT, "suburban_map_progress.csv"))
print(progress); print(as_tibble(head(rank |> select(rank_strong, place, county, strong_permits, cumulative_share, wave), 20)), n = 20)
