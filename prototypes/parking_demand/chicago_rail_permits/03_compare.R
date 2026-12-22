# Near-rail parking ratios by zoning pathway and policy period, 2019-2026, with one measurement rule for both halves.
#
# Run from the repo root, after 01_build_projects.R:
#   Rscript prototypes/parking_demand/chicago_rail_permits/03_compare.R
# In:  data/projects_2019_2023_text.csv, manual_checks.R, and the 2024-2026 table in
#      docs/chicago_transit_parking_screen.md (parking and tenure hand-checked there)
# Out: data/projects_2019_2026.csv (one row per project) and printed results
source("prototypes/parking_demand/chicago_rail_permits/02_zoning.R"); source(file.path(DIR, "manual_checks.R"))
source(file.path(DIR, "assessor.R"))
CCO <- as.Date("2022-07-21"); ZERO <- as.Date("2025-07-16")   # effective dates not independently verified

# ---- 2024-2026, from the hand-checked screen --------------------------------------------------------------------------
cells <- read_lines("docs/chicago_transit_parking_screen.md") |> str_subset("^\\| \\[") |> str_remove_all("^\\| | \\|$") |> str_split(" \\| ")
permit_xy <- read_csv(file.path(DATA, "permits_near_rail.csv"), col_types = cols(permit_ = "c", street_number = "c")) |>
  transmute(permit = permit_, applied = application_start_date, latitude, longitude)
screen_all <- map(cells, \(x) tibble(permit = str_match(x[1], "permit_=(\\d+)")[, 2], address = str_match(x[1], "\\[(.*?)\\]")[, 2],
                                 issued = as.Date(x[2]), units = parse_number(x[3]), raw = x[4],
                                 rail = str_extract(x[5], "^(CTA|Metra)"), dist_miles = as.numeric(str_extract(x[5], "[0-9.]+$")), tenure = x[8])) |>
  bind_rows() |>
  add_row(permit = "101051702", address = "3340 W CARROLL AVE", issued = as.Date("2024-09-25"), units = 14, raw = "14",   # omitted from the screen table
          rail = "CTA", dist_miles = 0.181, tenure = "Unknown")
screen <- screen_all |>
  filter(!permit %in% c("101072556", "100883666"), !str_detect(address, "^(2938 W FULLERTON|537 W DRUMMOND|4540 S STATE|1320 S ASHLAND)")) |>
  mutate(spaces = parse_number(raw), basis = if_else(str_detect(raw, "report"), "report", "permit_text"),
         units = case_when(str_detect(address, "^4520 S STATE") ~ 52, str_detect(address, "^1304 S ASHLAND") ~ 72,     # shared parking:
                           str_detect(address, "^520 W HOBBIE") ~ 99, .default = units),                               # complex-wide units
         condo = tenure == "Condo") |>
  left_join(permit_xy, by = "permit") |> select(-raw)

# ---- 2019-2023 -----------------------------------------------------------------------------------------------------------
old <- read_csv(file.path(DATA, "projects_2019_2023_text.csv"), col_types = cols(permit = "c", all_permits = "c")) |>
  mutate(in_screen = map_lgl(str_split(all_permits, " "), \(x) any(x %in% screen$permit)) | address %in% screen$address[screen$issued < as.Date("2024-07-01")]) |>
  filter(!permit %in% not_comparable$permit, !permit %in% merged_into$permit, !in_screen) |>
  left_join(parking_checks, by = "permit") |>
  mutate(spaces = if_else(is.na(basis), spaces_text, spaces_fix), units = coalesce(units_fix, units),
         basis = case_when(is.na(spaces) ~ "not_found", is.na(basis) ~ "permit_text", .default = basis),
         condo_text = str_detect(text, "CONDO") | permit %in% condo_checks) |>
  (\(x) left_join(x, assessor_match(x), by = "permit"))() |>
  mutate(permit_spaces = spaces, use = is.na(spaces) & !is.na(assessor_spaces),
         spaces = if_else(use, assessor_spaces, spaces), basis = if_else(use, "assessor", basis),
         condo = condo_text | !is.na(assessor_homes),
         tenure = case_when(condo_text ~ "Condo", condo ~ "Condo (assessor)", .default = "Not checked"))

all <- bind_rows(select(old, permit, address, issued, applied, units, spaces, basis, source, tenure, condo, rail, dist_miles, latitude, longitude),
                 select(screen, any_of(c("permit", "address", "issued", "applied", "units", "spaces", "basis", "tenure", "condo", "rail", "dist_miles", "latitude", "longitude")))) |>
  classify_zoning() |>
  mutate(ratio = spaces / units, post24 = issued >= as.Date("2024-01-01"),
         decided = case_when(map_change ~ ord_date, title_change ~ title_date, .default = applied),
         period = cut(issued, c(as.Date("2019-01-01"), CCO, ZERO, as.Date("2027-01-01")), c("Before Jul 2022", "Jul 2022-Jul 2025", "After Jul 2025"), right = FALSE),
         path = if_else(zoning_change, "Zoning change", "No change"))
write_csv(all, file.path(DATA, "projects_2019_2026.csv"))
d <- filter(all, !is.na(ratio))

# ---- tables -------------------------------------------------------------------------------------------------------------
summ <- \(x, ...) x |> summarise(n = n(), mean = mean(ratio), median = median(ratio), pooled = sum(spaces) / sum(units), zero = mean(spaces == 0), .by = c(...)) |> arrange(...)
show <- \(title, x) { cat("\n## ", title, "\n", sep = ""); print(as.data.frame(mutate(x, across(where(is.double), \(v) round(v, 3)))), row.names = FALSE) }
show("Assessor deeded spaces against known counts", old |> filter(!is.na(assessor_homes)) |>
       select(address, units, assessor_homes, known = permit_spaces, assessor_deeded, assessor_spaces))
show("Condo flags, 2019-2023", count(old, tenure))
show("Coverage", count(all, post24, basis))
show("By period and pathway", summ(d, period, path))
show("By period", summ(d, period))
show("Zero-parking by evidence, permit text only", summ(filter(d, basis == "permit_text"), period))

# ---- regressions: HC2 robust standard errors --------------------------------------------------------------------------------
fit <- function(label, data, rhs, keep) {
  m <- lm(as.formula(paste("ratio ~", rhs)), data); X <- model.matrix(m); b <- solve(crossprod(X)); h <- rowSums((X %*% b) * X)
  se <- sqrt(diag(b %*% crossprod(X * (resid(m) / sqrt(1 - h))) %*% b)); cf <- coef(m); t <- qt(.975, m$df.residual)
  tibble(model = label, n = nrow(X), term = names(cf), est = cf, se = se, lo = cf - t * se, hi = cf + t * se) |> filter(str_detect(term, keep))
}
ctl <- "condo + log(units) + dist_miles + rail"
d <- mutate(d, change = as.integer(zoning_change), post = as.integer(issued >= CCO), post_dec = as.integer(decided >= CCO))
k <- "^change|^post"
res <- bind_rows(
  fit("Main", d, paste("change * post +", ctl), k),
  fit("Permit text only", filter(d, basis == "permit_text"), paste("change * post +", ctl), k),
  fit("Drop search-only counts", filter(d, basis != "search_only"), paste("change * post +", ctl), k),
  fit("Drop assessor count", filter(d, basis != "assessor"), paste("change * post +", ctl), k),
  fit("Drop condos", filter(d, !condo), "change * post + log(units) + dist_miles + rail", k),
  fit("Drop ratios above 2", filter(d, ratio <= 2), paste("change * post +", ctl), k),
  fit("Period by decision date", d, paste("change * post_dec +", ctl), k),
  fit("2024-26 only", filter(d, post24), paste("change +", ctl), k))
show("Regressions", res)
