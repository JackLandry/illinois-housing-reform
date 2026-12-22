# =====================================================================================================
# project_blocks_il.R -- HEADLINE statewide 5-year TOD projection (block level, parcel-free)
# =====================================================================================================
# PURPOSE: turns the Chicago evidence (how much more gets built where zoning allows more homes per sq ft of land) into
#   a statewide estimate of NET extra homes permitted and finished in five years if apartments were allowed by right
#   near transit, at three density limits (1 home per 1,000 / 400 / 200-300 sq ft of lot). Also writes the tested
#   range, the timing cases, and the policy-facing summary (output/block_projection_summary.md).
# HOW IT WORKS (steps)
#   1. Cut every Illinois block (with homes) to the transit area.        2. Fit a Poisson "building now" model on Chicago's real 2016
#   zoning (block_baseline.R). 3. Infer each non-Chicago block's current density band from land per existing home.
#   4. Extra homes = homes expected now x (rate at new limit / rate now - 1), net of demolitions.
#   5. Add uncertainty (2,000 draws of the density ratios), the tested range, then timing (permits -> completions).
# INPUTS: assumptions.yml `extrapolation:` (ASSUMED); output/chicago_demolition_cases.csv, block_vs_lot_ratios.csv,
#   block_holdout_areas.csv, lot_density_ratios.csv, block_density_specs.csv, il_tract_tod_screen.csv (this folder);
#   data/cache/tod_il/chicago_block_pieces.rds (fit_block_model.R); act_coverage_strict.geojson and Census blocks;
#   prototypes/completion_timing/timing_lib.R (Census Midwest build times).
# OUTPUTS (output/): block_projection_il.csv (the headline), block_projection_range.csv, block_projection_timing.csv,
#   block_projection_demolition_sensitivity.csv, block_inferred_zoning_check.csv, block_method_changes.csv,
#   block_specifications.csv, block_projection_summary.md. Cache: data/cache/tod_il/il_block_transit.rds.
# PIPELINE: last script of stage_transit in scripts/rebuild.sh. Docs: README.md, docs/transit_policy_and_evidence.md,
#   docs/transit_response_timing.md.
# RUN: Rscript prototypes/tod_il/project_blocks_il.R   (after fit_block_model.R)
# WORKED EXAMPLE of the net-gain formula: a block's low-density land is expected to yield now = 10 homes over five years.
#   The rate multiple at the new limit is ratio = 3. Chicago demolition shares: 20% of homes replace existing ones at the new
#   limit, 10% today. Net = 10 x [3 x (1 - 0.20) - (1 - 0.10)] = 10 x (2.4 - 0.9) = 15 extra net homes.
#   (Gross extra = 10 x (3 - 1) = 20.) All numbers here are illustrative.
# =====================================================================================================
# HEADLINE statewide five-year projection by Census block, at three density limits. PARCEL-FREE: reads no Cook parcel file.
#
# For each block's land near transit, extra gross homes = homes expected now x (building rate at the new limit / rate now - 1).
# Net homes subtract demolitions on both sides: now x [ratio x (1 - share demolished under the new limit) - (1 - share now)].
# Those shares are citywide Chicago figures from chicago_demolitions.R, not parcel records.
# Current limits outside Chicago are unknown, so they are inferred from how much land each existing home uses. Blocks already
# denser than one home per 2,500 sq ft are left out. The same inference is run on Chicago, where the real map can check it.
#
# Run from repo root: Rscript prototypes/tod_il/project_blocks_il.R   (after fit_block_model.R)
suppressPackageStartupMessages({library(sf); library(tidyverse); library(fixest)})
source("prototypes/tod_il/lot_lib.R")
OUT <- "prototypes/tod_il/output"; CACHE <- "data/cache/tod_il"; limits <- read_limits(); setFixest_notes(FALSE)
ex <- yaml::read_yaml("prototypes/tod_il/assumptions.yml")$extrapolation
demo <- read_csv(file.path(OUT, "chicago_demolition_cases.csv"), show_col_types = FALSE) |> filter(model == "block")
NET <- 0.75                      # share of block land that is in lots rather than streets and alleys (judgment; varied below)
                                 # Used to infer land per home: sf_home = NET x block land / homes. Tested at 0.65 and 0.85 in block_inferred_zoning_check.csv.
BANDS <- c("5,000+", "2,500", "1,000-1,350", "400-700", "300 or less")
TARGETS <- c("1,000-1,350" = "One home per 1,000 sq ft (about 3-4 stories)", "400-700" = "One home per 400 sq ft (about 4-5 stories)", "300 or less" = "One home per 200-300 sq ft (about 6+ stories)")
screen <- read_csv(file.path(OUT, "il_tract_tod_screen.csv"), col_types = cols(geoid = "c", county = "c"), show_col_types = FALSE) |> select(tract = geoid, value = median_value_acs, area_group)

f <- file.path(CACHE, "il_block_transit.rds")
# Slow step, cached: Illinois blocks with homes, clipped to the transit area. m2 = transit part of the block's land
# (capped at the block's land area so rounding in the clip cannot exceed it).
inputs <- c(act = "prototypes/parking_demand/output/act_coverage_strict.geojson", blocks = "data/raw/tiger/tl_2020_17_tabblock20.zip",
            lib = "prototypes/tod_il/lot_lib.R")
cached_rds(f, inputs, function() {
  act <- st_read("prototypes/parking_demand/output/act_coverage_strict.geojson", quiet = TRUE) |> st_transform(CRS_M) |> st_make_valid() |> st_union()
  bl <- st_read("/vsizip/data/raw/tiger/tl_2020_17_tabblock20.zip", quiet = TRUE) |> filter(HOUSING20 > 0) |> st_transform(CRS_M) |> transmute(block = GEOID20, homes20 = HOUSING20, land = ALAND20)
  bl <- bl[lengths(st_intersects(bl, act)) > 0, ]
  st_agr(bl) <- "constant"; inside <- lengths(st_within(bl, act)) > 0
  part <- st_intersection(bl[!inside, ], act)
  bind_rows(bl[inside, ], part) |> mutate(m2 = pmin(as.numeric(st_area(geometry)), land)) |> st_drop_geometry() |> summarise(m2 = sum(m2), .by = c(block, homes20, land))
})
band_of <- \(x) case_when(x >= 5000 ~ BANDS[1], x >= 2500 ~ BANDS[2], x >= 1000 ~ BANDS[3], x >= 400 ~ BANDS[4], .default = BANDS[5])

# ---- model, fitted on Chicago's real 2016 zoning ---------------------------------------------------------------------------------
source("prototypes/tod_il/block_places.R", local = TRUE)
places <- block_places()
city_blocks <- filter(places, place_key == "14000")
chi_raw <- readRDS(file.path(CACHE, "chicago_block_pieces.rds")) |> filter(m2 > 50)
chi <- chi_raw |> semi_join(city_blocks, by = "block") |>
  mutate(tract = str_sub(block, 1, 11), band = band_of(limits$lot_sf_per_home[match(code, limits$code)]), low = str_detect(code, "^R[ST]"), density = homes20 / (land / 4046.86)) |> left_join(screen, by = "tract")
source("prototypes/tod_il/block_baseline.R", local = TRUE)
fit <- fit_baseline(chi)
rr <- read_csv(file.path(OUT, "block_vs_lot_ratios.csv"), show_col_types = FALSE)
logr <- c("2,500" = 0, setNames(log(rr$block), rr$band)); se <- c("2,500" = 0, setNames(log(rr$block_hi / rr$block_lo) / 3.92, rr$band))
# logr: log density ratios vs the 2,500 band (the reference). se: standard error recovered from the 95% interval
# (width on the log scale / (2 x 1.96) = / 3.92). Used to draw uncertainty below.

# extra(): gross extra homes for cells d (rows have `now` = homes expected now, `band` = current density band) if
# moved to `target`: now x (rate at target / rate now - 1), counted only where the target is denser.
extra <- function(d, target, lr = logr) sum(d$now * pmax(exp(lr[[target]] - lr[d$band]) - 1, 0))
# The same, after homes demolished. Land already at or above the new limit does not change.
extra_net <- function(d, target, lr = logr, case = ex$demolition_case) {
  k <- demo[demo$target == target & demo$case == case, ]; i <- match(d$band, k$current); ratio <- exp(lr[[target]] - lr[d$band])
  stopifnot("no demolition share for a band that gains homes" = !any(ratio > 1 & is.na(i)))
  # Teardown floor (ASSUMED): looser zoning never removes fewer homes than today, so the gain is at most the extra gross homes.
  # Without it, 4-5 stories on RS-3 land showed fewer teardowns (42 against 50 per 100 homes today), because the two shares
  # come from different Chicago projects.
  sum(if_else(ratio > 1, d$now * pmin(ratio * (1 - k$share_new[i]) - (1 - k$share_now[i]), ratio - 1), 0))
}
il <- readRDS(f) |> filter(m2 > 50) |> mutate(tract = str_sub(block, 1, 11), density = homes20 / (land / 4046.86)) |> left_join(screen, by = "tract") |>
  left_join(select(places, block, place_key), by = "block") |>
  mutate(in_chicago = place_key == "14000", old_city = tract %in% str_sub(chi_raw$block, 1, 11),
         value = coalesce(value, median(value, na.rm = TRUE))) |>
  select(-place_key)
stopifnot(!anyNA(il$in_chicago), !anyDuplicated(il$block))
# infer(): outside Chicago the zoning map is not available, so each block's allowed density is guessed from land per home:
# sf_home = NET x block land (sq ft) / existing homes. Example: 100,000 sq ft of block land and 20 homes -> 0.75 x 100,000 / 20
# = 3,750 sq ft per home -> band "2,500". Only bands "5,000+" and "2,500" are kept: blocks with under 2,500 sq ft of
# land per home are already denser than the limits tested and are left out.
# expect(): predicted homes now (`now`) per cell from the fitted baseline model; split_density() (block_places.R) interpolates
# between the 2,500 and 5,000+ bands when smooth = TRUE.
infer <- function(d, net = NET) d |> mutate(sf_home = net * land * SF_PER_M2 / homes20, band = band_of(sf_home)) |> filter(band %in% BANDS[1:2])
# refine(): the proxy keeps blocks with tens of thousands of sq ft of land per home (parks, industry, campuses). Against 17 mapped
# suburbs it overstated gain by about 19% on the same land. refine_proxy.R fits the share of a block's transit land that the maps treat
# as eligible (quasi-binomial on log land per home and its square, log homes, transit share of the block, log tract median value);
# this scales each kept block's land by that share. Coefficients: data/proxy_eligibility_coefs.csv. Leave-one-town-out bias was -3%.
elig <- deframe(read_csv("prototypes/tod_il/data/proxy_eligibility_coefs.csv", show_col_types = FALSE))
refine <- function(d) {
  x <- with(d, cbind(1, log(sf_home), log(sf_home)^2, log(homes20), m2 / land, log(value)))
  p <- plogis(drop(x %*% elig[c("(Intercept)", "lsf", "I(lsf^2)", "lhomes", "tshare", "lval")]))
  stopifnot(!anyNA(p))
  mutate(d, m2 = m2 * p)
}
expect <- function(d, smooth = TRUE) {
  cells <- split_density(d, smooth)
  mutate(cells, now = predict(fit, newdata = cells, type = "response"))
}

real <- chi |> filter(low) |> mutate(now = y)                                                    # Chicago: real zoning, real building
# Validation: run the statewide inference on Chicago itself at three NET values and compare to the real zoning map (ratio near 1 = good).
chk <- map_dfr(c(0.65, NET, 0.85), function(n) {
  d <- il |> filter(in_chicago) |> infer(n)
  smooth <- expect(d)
  coarse <- expect(d, FALSE)
  map_dfr(names(TARGETS), function(t) tibble(net = n, target = t,
    inferred = extra(smooth, t), coarse = extra(coarse, t), real_map = extra(real, t)))
}) |> mutate(ratio = inferred / real_map)
write_csv(chk, file.path(OUT, "block_inferred_zoning_check.csv"))

rest <- il |> filter(!in_chicago) |> infer() |> refine() |> expect()
stopifnot(!any(rest$block %in% city_blocks$block), !anyNA(rest$area_group),
          !anyDuplicated(rest[c("block","band")]),
          sum(rest$m2) <= sum(infer(filter(il,!in_chicago))$m2) + 1e-6)
# Keep the re-fitted Chicago coefficients fixed to isolate each projection change.
steps <- list(tract = filter(il,!old_city) |> infer() |> expect(FALSE),
              block = filter(il,!in_chicago) |> infer() |> expect(FALSE),
              continuous = filter(il,!in_chicago) |> infer() |> expect(),
              refined = rest)
changes <- imap_dfr(steps, function(d, method) {
  cells <- bind_rows(real, d) |> summarise(now = sum(now), .by = band)
  tibble(method, moderate = extra_net(cells, ex$moderate_target), strong = extra_net(cells, ex$strong_target))
})
write_csv(changes, file.path(OUT, "block_method_changes.csv"))
groups <- c(list(Chicago = real), split(rest, if_else(rest$area_group == "Cook (incl. Chicago)", "Suburban Cook", rest$area_group)))
# Uncertainty: 2,000 draws of every log density ratio from Normal(estimate, se); the 2.5th/97.5th percentiles of the
# resulting totals are the "statistical" range (lo/hi). 2,000 is a convention; the seed makes it reproducible.
set.seed(20261214); draws <- map(1:2000, \(i) setNames(rnorm(length(logr), logr, se), names(logr)))
rng <- \(x) quantile(x, c(.025, .975), names = FALSE)
proj <- map(names(TARGETS), \(t) {
  by <- imap(groups, \(d, g) tibble(target = t, label = TARGETS[[t]], area = g, extra_permits = extra(d, t), net_permits = extra_net(d, t)))
  cells <- imap(groups, \(d, g) summarise(d, now = sum(now), .by = band)) |> bind_rows()
  g <- rng(map_dbl(draws, \(l) extra(cells, t, l))); n <- rng(map_dbl(draws, \(l) extra_net(cells, t, l)))
  bind_rows(bind_rows(by), tibble(target = t, label = TARGETS[[t]], area = "Illinois", extra_permits = extra(cells, t), lo = g[1], hi = g[2],
                                  net_permits = extra_net(cells, t), net_lo = n[1], net_hi = n[2]))
}) |> bind_rows() |> mutate(net_completions = net_permits * ex$completion_ratio)

# ---- tested range: the size of the response in Chicago, and how much of it carries over elsewhere (assumptions.yml, range) ----
# Not a confidence interval: moves two JUDGMENT multipliers (chicago_high = 2; outside_low/high = 0.5 / 1.5) around the central case.
# "low" = bottom of the Chicago 95% range plus half response outside Chicago; "high" = twice Chicago plus 1.5x outside.
cells_of <- \(d) summarise(d, now = sum(now), .by = band)
chi_cells <- cells_of(real); out_cells <- cells_of(rest); k <- ex$range
tested <- map_dfr(names(TARGETS), function(t) {
  ch <- extra_net(chi_cells, t); ou <- extra_net(out_cells, t)
  low_at <- \(m) rng(map_dbl(draws, \(l) extra_net(chi_cells, t, l) + m * extra_net(out_cells, t, l)))[1]
  tribble(~case, ~net,
    "low", low_at(k$outside_low),
    "outside_low", ch + k$outside_low * ou,
    "chicago_low", low_at(1),
    "central", ch + ou,
    "outside_high", ch + k$outside_high * ou,
    "chicago_high", k$chicago_high * (ch + ou),
    "high", k$chicago_high * (ch + k$outside_high * ou)) |> mutate(target = t, .before = 1)
})
end_of <- \(x) tested |> filter(case == x) |> select(target, net) |> deframe()
proj <- mutate(proj, range_lo = if_else(area == "Illinois", end_of("low")[target], NA), range_hi = if_else(area == "Illinois", end_of("high")[target], NA))
stopifnot(isTRUE(all.equal(unname(end_of("central")), proj$net_permits[proj$area == "Illinois"])))

# ---- timing: how fast builders respond, and when those permits finish --------------------------------------------------------
# The columns above assume the full yearly pace from day one. A ramp gives year t a share w[t] of that pace. Permits arrive
# evenly within each year and finish a fixed build time later (Census Midwest, 2+ unit buildings); only the share ever built
# finishes. Demolitions are assumed to follow the same schedule. Shared with parking and fees: completion_timing/timing_lib.R.
source("prototypes/completion_timing/timing_lib.R")
build <- filter(build_times(), type == "multi")
by_year <- \(w) ramp_by_year(w, build$months, build$ever_completed)
timing <- imap_dfr(ex$ramp_cases, \(w, k) by_year(unlist(w)) |> mutate(case = k, .before = 1))
ramp <- timing |> summarise(permit_share = sum(permits) / 5, finished_share = sum(finished) / 5, .by = case)
# The immediate case must reproduce the completion ratio used elsewhere (1 - months / 60, times the share ever built).
stopifnot(abs(ramp$finished_share[ramp$case == "immediate"] - ex$completion_ratio) < 0.005,
          abs(ramp$permit_share[ramp$case == "linear"] - 0.5) < 1e-9,
          abs(ramp$permit_share[ramp$case == "quick3"] - 0.85) < 1e-9)
rc <- filter(ramp, case == ex$ramp_case)
proj <- proj |> mutate(ramp_case = ex$ramp_case,
                       net_permits_ramp = net_permits * rc$permit_share, net_lo_ramp = net_lo * rc$permit_share, net_hi_ramp = net_hi * rc$permit_share,
                       net_completions_ramp = net_permits * rc$finished_share,
                       range_lo_ramp = range_lo * rc$permit_share, range_hi_ramp = range_hi * rc$permit_share,
                       range_completions_lo_ramp = range_lo * rc$finished_share, range_completions_hi_ramp = range_hi * rc$finished_share,
                       net_completions_lo_ramp = net_lo * rc$finished_share, net_completions_hi_ramp = net_hi * rc$finished_share)
write_csv(proj, file.path(OUT, "block_projection_il.csv"))
tested <- mutate(tested, permits = net * rc$permit_share, finished = net * rc$finished_share)
write_csv(tested, file.path(OUT, "block_projection_range.csv"))
# Year-by-year headline and every timing case, for the write-ups.
il_net <- \(t) proj$net_permits[proj$area == "Illinois" & proj$target == t]
timing_out <- timing |> cross_join(tibble(target = c(ex$moderate_target, ex$strong_target))) |>
  mutate(annual = map_dbl(target, il_net) / 5, net_permits = annual * permits, net_finished = annual * finished) |>
  select(case, target, year, pace = permits, net_permits, net_finished)
write_csv(timing_out, file.path(OUT, "block_projection_timing.csv"))

all_cells <- bind_rows(groups) |> summarise(now = sum(now), .by = band)
demo_sens <- expand_grid(target = names(TARGETS), case = ex$demolition_cases) |>
  mutate(r = map2(target, case, \(t, k) { n <- rng(map_dbl(draws, \(l) extra_net(all_cells, t, l, k))); tibble(net_permits = extra_net(all_cells, t, logr, k), net_lo = n[1], net_hi = n[2]) })) |> unnest(r)
write_csv(demo_sens, file.path(OUT, "block_projection_demolition_sensitivity.csv"))

# Stress test only. Offset the net gain once, after demolitions and timing.
shift <- proj |> filter(area == "Illinois", target %in% c(ex$moderate_target, ex$strong_target)) |>
  select(target, ramp_case, net_permits_ramp, net_completions_ramp) |>
  cross_join(tibble(shifted_share = c(0, .1, .25, .5))) |>
  mutate(permits = net_permits_ramp * (1 - shifted_share),
         finished = net_completions_ramp * (1 - shifted_share))
write_csv(shift, file.path(OUT, "block_projection_displacement.csv"))
shift_fmt <- function(x) format(round(x, -1), big.mark = ",", trim = TRUE, scientific = FALSE)

# ---- write-up ---------------------------------------------------------------------------------------------------------------------
num <- \(x) format(round(x, -2), big.mark = ",", trim = TRUE, scientific = FALSE)
il_row <- \(t) filter(proj, area == "Illinois", target == t); h <- il_row(ex$moderate_target); s <- il_row(ex$strong_target)
line <- \(r) sprintf("%s net extra homes permitted over 2027–2031 (tested range %s to %s), and %s finished by 2031 (%s to %s)", num(r$net_permits_ramp), num(r$range_lo_ramp), num(r$range_hi_ramp), num(r$net_completions_ramp), num(r$range_completions_lo_ramp), num(r$range_completions_hi_ramp))
case_text <- c(as_observed = "Raw Chicago shares at each limit", fixed_mix = "Central: same mix of lots as today", homes_only = "Every project replaces existing homes")
ok <- c(ex$moderate_target, ex$strong_target)
pct0 <- \(x) paste0(format(round(100 * x, 1), trim = TRUE, drop0trailing = TRUE), "%")
tcase <- c(slow = "Slow: rises to half the full pace by year five", linear = "Straight line from zero to the full pace in year five (earlier central)",
           auckland = "Auckland attached homes alone", upzonings = "**Central: average of Auckland and São Paulo**",
           sao_paulo = "São Paulo alone (year five assumed equal to year four)",
           fast = "Fast: starts at half the full pace", quick3 = "Faster: full pace by year three (assumed)",
           immediate = "Immediate: full pace from day one (the model's raw output)")
timing_rows <- map_chr(names(ex$ramp_cases), \(k) { r <- filter(ramp, case == k); x <- \(t, v) num(sum(timing_out[[v]][timing_out$case == k & timing_out$target == t]))
  sprintf("| %s | %s | %s | %s | %s | %s | %s |", tcase[[k]], paste(pct0(unlist(ex$ramp_cases[[k]])), collapse = ", "), pct0(r$permit_share), pct0(r$finished_share),
          x(ok[1], "net_permits"), x(ok[1], "net_finished"), x(ok[2], "net_finished")) })
year_rows <- with(filter(timing_out, case == ex$ramp_case, target == ok[2]), sprintf("| %d | %s | %s | %s |", 2026 + year, pct0(pace), format(round(net_permits, -1), big.mark = ",", trim = TRUE), format(round(net_finished, -1), big.mark = ",", trim = TRUE)))
# Substitute only the fitted density ratios. All scenarios use the same statewide sites.
hold <- read_csv(file.path(OUT, "block_holdout_areas.csv"), show_col_types = FALSE)
validation <- sprintf(
  "Across %d Chicago areas held out in turn, predictions ranged from %.2f to %.2f times the observed number of homes permitted. The model predicted %.0f homes against %.0f observed. Mean absolute error was %.0f homes per area, compared with %.0f using a uniform rate per acre.",
  nrow(hold), min(hold$ratio), max(hold$ratio), sum(hold$predicted), sum(hold$built),
  mean(abs(hold$predicted - hold$built)), mean(abs(hold$flat_rate - hold$built)))
lot_labels <- c("+ same tract (main)" = "Lots with existing use",
                "Lot size and rail distance" = "Lots with use, size and rail distance",
                "Main, residential zones only" = "Residential lots with existing use",
                "Residential lot size and rail distance" = "Residential lots with use, size and rail distance",
                "+ PTAXSIM & bldg controls | tract" = "Lots with use and property controls")
lot_specs <- read_csv(file.path(OUT, "lot_density_ratios.csv"), show_col_types = FALSE) |>
  filter(model %in% names(lot_labels)) |> mutate(model = lot_labels[model])
specs <- bind_rows(read_csv(file.path(OUT, "block_density_specs.csv"), show_col_types = FALSE), lot_specs)
sensitivity <- specs |> group_by(model) |> group_modify(function(d, key) {
  lr <- c("2,500" = 0, setNames(log(d$ratio), d$band))
  corridor <- key$model == "Business and commercial only"
  stopifnot(all(ok %in% names(lr)), corridor || all(all_cells$band %in% names(lr)))
  tibble(target = ok, ratio = exp(lr[ok]),
         net = if (corridor) NA_real_ else map_dbl(ok, function(t) extra_net(all_cells, t, lr)))
}) |> ungroup() |> arrange(match(model, unique(specs$model)))
stopifnot(isTRUE(all.equal(sensitivity$net[1:2], c(h$net_permits, s$net_permits))))
write_csv(sensitivity, file.path(OUT, "block_specifications.csv"))
rows <- sensitivity |> summarise(
  row = sprintf("| %s | %.2f | %.2f | %s | %s |", model[1], ratio[1], ratio[2],
                ifelse(is.na(net[1]), "—", num(net[1])), ifelse(is.na(net[2]), "—", num(net[2]))),
  .by = model)
range_text <- c(low = "**Low:** weak Chicago effect, and half of it outside Chicago", outside_low = "Half the effect outside Chicago only",
                chicago_low = "Weak Chicago effect only (bottom of its 95% range)", central = "**Central**",
                outside_high = "One and a half times the effect outside Chicago only", chicago_high = "Twice the effect everywhere",
                high = "**High:** twice the effect in Chicago, and one and a half times that outside")
stopifnot(k$chicago_high == 2, k$outside_low == .5, k$outside_high == 1.5)   # range_text states these values
range_rows <- map_chr(names(range_text), \(c) { x <- \(t, v) num(tested[[v]][tested$case == c & tested$target == t])
  sprintf("| %s | %s | %s | %s |", range_text[[c]], x(ok[2], "permits"), x(ok[2], "finished"), x(ok[1], "finished")) })
# Auckland's measured gain per existing home, applied to homes on the land this scenario opens up.
eligible_homes <- il |> infer() |> summarise(h = sum(homes20 * pmin(1, m2 / land))) |> pull()
auckland <- ex$auckland_share_of_homes * eligible_homes
gross5 <- s$extra_permits * rc$permit_share
writeLines(c(
  "# Transit-oriented density: statewide headline", "",
  sprintf("- **Headline, about 4-5 stories (one per 400 sq ft):** %s.", line(s)),
  sprintf("- **Comparison, about 3-4 stories (one home per 1,000 sq ft of lot):** %s.", line(h)),
  sprintf("- **If builders responded in full from day one** (3-4 then 4-5 stories): %s and %s net permits, %s and %s finished.", num(h$net_permits), num(s$net_permits), num(h$net_completions), num(s$net_completions)), "",
  "Homes are permits for new homes less existing homes demolished on the same sites, beyond what would happen without the reform. The tested range moves two assumptions together at the central timing. It is not a confidence interval.", "",
  "## How much construction would have happened elsewhere in Illinois?", "",
  "If 25 of every 100 extra homes near transit would otherwise have been built elsewhere in Illinois, the statewide gain is 75. We apply the same share to net permits and completions, assuming the displaced projects would have finished at the same pace. Demolitions are already deducted. These scenarios leave local gains unchanged and do not change the headline or its tested range. The shares are illustrative.", "",
  "| Reform | Share shifted from elsewhere | Additional Illinois homes permitted | Finished by 2031 |",
  "|---|---:|---:|---:|",
  with(shift, sprintf("| %s | %.0f%% | %s | %s |", if_else(target == ex$moderate_target, "3–4 stories", "4–5 stories"),
    100 * shifted_share, shift_fmt(permits), shift_fmt(finished))), "",
  "## Tested range", "",
  "The two assumptions are how much more gets built when Chicago land is upzoned, and how much of that response carries over outside Chicago.", "",
  "| Case | 4-5 stories, net permits | 4-5 stories, finished | 3-4 stories, finished |", "|---|---:|---:|---:|", range_rows, "",
  "- **Low.** The Chicago effect sits at the bottom of its 95% statistical range, and places outside Chicago respond half as strongly. The half is a judgment.",
  "- **High.** A real reform adds twice what comparing existing zoning implies, and places outside Chicago respond one and a half times as strongly as that. Both numbers are judgments. Land zoned for apartments long ago may already be built out, so its recent building can understate what newly upzoned land would add.",
  sprintf("- **Check on the high end.** Auckland's 2016 upzoning added an estimated 21,808 permits in five years, %.1f%% of its homes. The same share of the %s Illinois homes on eligible land (estimated) would be about %s permits before demolitions. The central case has %s before demolitions, %.1f%% of those homes. The high case has %s net. Auckland's market was much stronger than most of Illinois, so this is a check, not a forecast.", 100 * ex$auckland_share_of_homes, num(eligible_homes), num(auckland), num(gross5), 100 * gross5 / eligible_homes, num(s$range_hi_ramp)),
  "- **The evidence also cuts the other way.** Looser zoning may sit on streets builders already prefer, which would overstate the effect. Chicago's own 2013 and 2015 transit ordinances and many New York rezonings produced little. Using only residential streets halves the 4-5 story gain.",
  sprintf("- **Statistical range alone.** The 95%% range of the Chicago effect, carried over in full, gives %s to %s net permits and %s to %s finished at 4-5 stories.", num(s$net_lo_ramp), num(s$net_hi_ramp), num(s$net_completions_lo_ramp), num(s$net_completions_hi_ramp)), "",
  "## Timing", "",
  sprintf("The model estimates a full yearly pace of extra building from settled differences between Chicago zoning groups. Builders need time to assemble sites, design, finance and file, so the headline follows two measured permit series after large upzonings, read from published charts: Auckland's attached homes (7%%, 28%%, 43%%, 68%% and 100%% of the year-five level) and São Paulo (0%%, 41%%, 57%%, then 100%% from year four; year five is assumed to stay there). Their average is the central pace each year. New York showed the same slow start at a later stage ([evidence](../../../docs/transit_response_timing.md)). Each year's permits finish %.1f months later (Census Midwest, 2+ unit buildings), and %s are ever built. Late permits miss the five-year window, so finished homes fall by more than permits. The timing cases are assumptions, not statistical bounds.", build$months, pct0(build$ever_completed)), "",
  "| Timing case | Yearly pace, years 1-5 | Permits, share of immediate | Finished, share of immediate permits | 3-4 stories, net permits | 3-4 stories, finished | 4-5 stories, finished |",
  "|---|---|---:|---:|---:|---:|---:|", timing_rows, "",
  "Calendar year by year at the central timing, 4-5 stories (rounded to tens):", "",
  "| Calendar year | Pace | Net permits | Net homes finished that year |", "|---:|---:|---:|---:|", year_rows, "",
  "## Boundary and density checks", "",
  "Each row uses the refitted Chicago model. The first two retain the old cutoff. The last interpolates the expected gains per acre between 2,500 and 5,000 square feet per home. Other eligibility thresholds stay fixed.", "",
  "| Geographic rule and density treatment | 3–4 stories, net | 4–5 stories, net |", "|---|---:|---:|",
  sprintf("| %s | %.0f | %.0f |", c("Tracts, cutoff", "Municipal blocks, cutoff", "Municipal blocks, interpolation", "Municipal blocks, interpolation and map-eligibility share (headline)"), changes$moderate, changes$strong), "",
  sprintf("The block rule returns %d blocks to the suburban screen and assigns %d to Chicago before density screening. Chicago estimates use its mapped districts and observed building.",
          sum(il$old_city & !il$in_chicago), sum(!il$old_city & il$in_chicago)), "",
  "As a check, replace Chicago zoning and observed building with the statewide inference procedure. These are gross additional permits before demolitions. Interpolation removes a jump at 5,000 but widens the gap in this check.", "",
  "| Chicago comparison | Inferred, cutoff | Inferred, interpolation | Mapped and observed |", "|---|---:|---:|---:|",
  with(filter(chk, net == NET, target %in% ok), sprintf("| %s | %.0f | %.0f | %.0f |", c("3–4 stories","4–5 stories"), coarse, inferred, real_map)), "",
  "See the [six suburban map checks](cook_zoning_comparison.md) for a comparison holding the construction model fixed.", "",
  "## By area", "", "| Area | 3-4 stories, gross | 3-4 stories, net | 4-5 stories, gross | 4-5 stories, net |", "|---|---:|---:|---:|---:|",
  map_chr(c(names(groups), "Illinois"), \(g) { x <- \(t, v) num(proj[[v]][proj$target == t & proj$area == g])
    sprintf("| %s | %s | %s | %s | %s |", g, x(ok[1], "extra_permits"), x(ok[1], "net_permits"), x(ok[2], "extra_permits"), x(ok[2], "net_permits")) }), "",
  "## If demolitions differ", "", "| Demolition assumption | 3-4 stories, net | 4-5 stories, net |", "|---|---:|---:|",
  map_chr(ex$demolition_cases, \(k) { x <- \(t) { r <- filter(demo_sens, target == t, case == k); sprintf("%s (%s to %s)", num(r$net_permits), num(r$net_lo), num(r$net_hi)) }
    sprintf("| %s | %s | %s |", case_text[[k]], x(ok[1]), x(ok[2])) }), "",
  "## How the comparison sites affect the result", "",
  "Each row compares building rates within Chicago tracts against the rate at one home per 2,500 sq ft. Only the density multipliers change. The statewide sites, baseline activity and demolition shares stay fixed. Net gains are additional Illinois homes permitted over five years, rounded to hundreds.", "",
  "| Chicago calibration | 3-4 stories, rate multiple | 4-5 stories, rate multiple | 3-4 stories, net gain | 4-5 stories, net gain |",
  "|---|---:|---:|---:|---:|", rows$row, "",
  "Business and commercial zoning approximates corridor locations. Its reference group has little construction and there is no 5,000+ band to estimate gains on the least dense sites. The large multiples are diagnostic only.", "",
  "Removing downtown alone leaves the stronger estimate high. Restricting the sample to residential zoning reduces it substantially even after accounting for rail distance. The low case covers this result.", "",
  "## Predicting current construction", "", validation, "",
  "Each area is excluded from both fits before prediction. Errors can cancel across areas. This checks baseline activity within Chicago, leaving the effect of reform and transfer to other markets untested.", "",
  "## What this cannot say", "",
  "- It compares lots in the same Chicago tract under different zoning. It is not a measured effect of a reform.",
  "- The carryover outside Chicago is assumed, not measured. Home value and existing density adjust how much each block would build anyway; the boost from upzoning is the same multiplier everywhere.",
  "- The range leaves out inferred zoning outside Chicago, homes that would have been built elsewhere anyway, and how fast builders respond (shown separately under Timing).",
  "- Six stories or more is not reported: the estimate rests on 25 projects, mostly downtown or on business streets."
), file.path(OUT, "block_projection_summary.md"))
options(width = 170); print(as.data.frame(chk), digits = 3); print(as.data.frame(select(proj, -label)), digits = 3)
print(bind_rows(groups, .id = "area") |> summarise(acres = sum(m2) / 4046.86, now = sum(now), .by = c(area, band)) |> as.data.frame(), digits = 3)
print(il |> filter(!in_chicago) |> summarise(homes = sum(homes20 * pmin(1, m2 / land)), .by = area_group))
