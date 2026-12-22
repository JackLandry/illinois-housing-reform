# build_lihtc.R -- EXPLORATORY (not in stage_fees). Reads LIHTC (IHDA and HUD) data (O) and county BPS permits (O);
#   writes il_lihtc_ihda.csv, il_lihtc_hud.csv and lihtc_by_region/county_2021_2025.csv. Also referenced by
#   parking_il/build_places.R. Does not change the fee estimate.
# Build clean Illinois LIHTC development tables and compare 2021-2025 new-construction
# awards against the fee model's 2+ unit baseline permits. Run from repository root.
suppressPackageStartupMessages(library(tidyverse))

root <- "prototypes/fees_il"
source(file.path(root, "fees_lib.R"))
source(file.path(root, "lihtc_lib.R"))

data_dir <- file.path(root, "data")
out_dir <- file.path(root, "output")
dir.create(data_dir, recursive = TRUE, showWarnings = FALSE)
dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)

ihda <- read_ihda_lihtc()
hud <- read_hud_lihtc()

write_csv(ihda, file.path(data_dir, "il_lihtc_ihda.csv"))
write_csv(hud, file.path(data_dir, "il_lihtc_hud.csv"))

# Compare 2021-2025 IHDA awards against the fee model's scaled 2+ unit baseline permits.
a <- yaml::read_yaml(file.path(root, "assumptions.yml"))
permits <- map(a$permit_years, read_county_units) |> list_rbind()
total_observed <- sum(permits$units)
scale_factor <- (5 * a$baseline_per_year) / total_observed

county_bps <- permits |>
  filter(type == "multi") |>
  summarise(observed_multi_21_25 = sum(units), name = first(name), .by = county) |>
  mutate(baseline_multi_21_25 = observed_multi_21_25 * scale_factor)

# Split Cook County 2+ unit permits into Chicago vs Suburban Cook using Cook 5+ place share
# (same approach as prototypes/new_construction_values_il/costs.R).
cook_places_path <- "data/cache/il_bps_places_2021_2025.csv"
stopifnot(file.exists(cook_places_path))
cook_places <- read_csv(cook_places_path, show_col_types = FALSE) |> filter(county == "Cook County")
stopifnot(!any(str_detect(cook_places$PLACE_NAME, "^Chicago( city)?$")))
cook_five <- map_dbl(a$permit_years, \(y) {
  read_csv(sprintf("data/raw/bps/county/co%da.txt", y), skip = 3, col_names = FALSE,
           col_types = cols(.default = "c")) |>
    filter(X2 == "17", X3 == "031") |>
    pull(X17) |>
    as.numeric() |>
    sum()
}) |> sum()
chicago_share <- 1 - sum(cook_places$units_5plus_21_25) / cook_five
stopifnot(between(chicago_share, 0.3, 0.99))

cook_multi <- county_bps |> filter(county == "17031")
bps_by_region <- bind_rows(
  tibble(region = "Chicago",
         observed_multi_21_25 = cook_multi$observed_multi_21_25 * chicago_share,
         baseline_multi_21_25 = cook_multi$baseline_multi_21_25 * chicago_share),
  tibble(region = "Suburban Cook",
         observed_multi_21_25 = cook_multi$observed_multi_21_25 * (1 - chicago_share),
         baseline_multi_21_25 = cook_multi$baseline_multi_21_25 * (1 - chicago_share)),
  county_bps |>
    filter(county != "17031") |>
    mutate(region = if_else(county %in% COLLAR_COUNTIES, "Collar", "Other Illinois")) |>
    summarise(across(c(observed_multi_21_25, baseline_multi_21_25), sum), .by = region)
)

region_order <- c("Chicago", "Suburban Cook", "Collar", "Other Illinois")

ihda_21_25_board <- ihda |>
  filter(board_year %in% a$permit_years) |>
  summarise(
    new_projects_board = sum(is_new_construction),
    new_units_board = sum(units[is_new_construction]),
    new_4pct_units_board = sum(units[is_new_construction & credit_type == "4%"]),
    new_9pct_units_board = sum(units[is_new_construction & credit_type == "9%"]),
    rehab_projects_board = sum(!is_new_construction),
    rehab_units_board = sum(units[!is_new_construction]),
    .by = region
  )

ihda_21_25_closed <- ihda |>
  filter(closing_year %in% a$permit_years) |>
  summarise(
    new_projects_closed = sum(is_new_construction),
    new_units_closed = sum(units[is_new_construction]),
    .by = region
  )

by_region <- bps_by_region |>
  left_join(ihda_21_25_board, by = "region") |>
  left_join(ihda_21_25_closed, by = "region") |>
  mutate(across(-region, \(x) replace_na(x, 0)),
         lihtc_new_share_of_baseline_board = new_units_board / baseline_multi_21_25,
         lihtc_new_share_of_baseline_closed = new_units_closed / baseline_multi_21_25,
         region = factor(region, levels = region_order)) |>
  arrange(region)

by_county <- il_county_lookup() |>
  left_join(select(county_bps, county, observed_multi_21_25, baseline_multi_21_25),
            by = c("county_fips" = "county")) |>
  left_join(
    ihda |>
      filter(board_year %in% a$permit_years) |>
      summarise(
        new_projects_board = sum(is_new_construction),
        new_units_board = sum(units[is_new_construction]),
        rehab_projects_board = sum(!is_new_construction),
        rehab_units_board = sum(units[!is_new_construction]),
        .by = county_fips
      ),
    by = "county_fips"
  ) |>
  left_join(
    ihda |>
      filter(closing_year %in% a$permit_years) |>
      summarise(
        new_projects_closed = sum(is_new_construction),
        new_units_closed = sum(units[is_new_construction]),
        .by = county_fips
      ),
    by = "county_fips"
  ) |>
  mutate(across(c(observed_multi_21_25, baseline_multi_21_25, new_projects_board, new_units_board,
                  rehab_projects_board, rehab_units_board, new_projects_closed, new_units_closed),
                \(x) replace_na(x, 0)),
         region = if_else(county_fips == "17031", "Cook (Chicago + Suburban)",
                          if_else(county_fips %in% COLLAR_COUNTIES, "Collar", "Other Illinois")),
         lihtc_new_share_of_baseline_board = if_else(baseline_multi_21_25 > 0,
                                                     new_units_board / baseline_multi_21_25, NA_real_)) |>
  arrange(desc(new_units_board), county_name)

write_csv(by_region, file.path(out_dir, "lihtc_by_region_2021_2025.csv"))
write_csv(by_county, file.path(out_dir, "lihtc_by_county_2021_2025.csv"))

fmt_n <- scales::label_comma(accuracy = 1)
pct <- scales::label_percent(accuracy = 0.1)

totals_row <- by_region |>
  summarise(
    region = "Illinois total (IHDA)",
    observed_multi_21_25 = sum(observed_multi_21_25),
    baseline_multi_21_25 = sum(baseline_multi_21_25),
    new_projects_board = sum(new_projects_board),
    new_units_board = sum(new_units_board),
    new_4pct_units_board = sum(new_4pct_units_board),
    new_9pct_units_board = sum(new_9pct_units_board),
    rehab_projects_board = sum(rehab_projects_board),
    rehab_units_board = sum(rehab_units_board),
    new_projects_closed = sum(new_projects_closed),
    new_units_closed = sum(new_units_closed),
    lihtc_new_share_of_baseline_board = sum(new_units_board) / sum(baseline_multi_21_25),
    lihtc_new_share_of_baseline_closed = sum(new_units_closed) / sum(baseline_multi_21_25)
  )

region_tbl <- bind_rows(mutate(by_region, region = as.character(region)), totals_row)

twinned_21_26 <- ihda |>
  filter(same_address_other_credit, coalesce(board_year, closing_year, ppa_year) >= 2021) |>
  select(credit_type, development, address, city, construction, units, board_year, project_status)

pipeline_2026 <- ihda |>
  filter(is_new_construction, board_year == 2026 | (is.na(board_year) & ppa_year %in% 2023:2026)) |>
  summarise(projects = n(), units = sum(units), .by = credit_type)

top_other_counties <- by_county |>
  filter(region == "Other Illinois", new_units_board > 0) |>
  slice_head(n = 12)

summary_lines <- c(
  "# Illinois LIHTC developments and 2021–2025 multifamily permits",
  "",
  "This note summarizes the Illinois Low-Income Housing Tax Credit (LIHTC) datasets added from the Illinois Housing Development Authority (IHDA, updated 2026-10-13) and the HUD ArcGIS LIHTC layer (placed in service through 2020). It checks how much of the baseline 2+ unit permitting in the fee and cost-check models coincides with new subsidized LIHTC construction.",
  "",
  "## Cleaned datasets",
  "",
  sprintf("- `prototypes/fees_il/data/il_lihtc_ihda.csv` — **%s** IHDA 4%% and 9%% awards (1985–2026; **%s** 9%% and **%s** 4%%).",
          fmt_n(nrow(ihda)), fmt_n(sum(ihda$credit_type == "9%")), fmt_n(sum(ihda$credit_type == "4%"))),
  sprintf("- `prototypes/fees_il/data/il_lihtc_hud.csv` — **%s** HUD LIHTC properties in Illinois through 2020 placed in service (**%s** IHDA `ILA*` and **%s** City of Chicago DOH `ILB*`), including census tract GEOIDs and coordinates.",
          fmt_n(nrow(hud)), fmt_n(sum(hud$allocating_agency == "IHDA")), fmt_n(sum(hud$allocating_agency == "Chicago DOH"))),
  "",
  "## 2021–2025 IHDA new-construction LIHTC vs. 2+ unit baseline permits",
  "",
  "IHDA new-construction approvals (`NEW` or mixed `NEW, REHAB`) are compared below against the fee model's 5-year scaled 2+ unit baseline (`45,149` units statewide, split between Chicago and Suburban Cook using suburban Cook's share of 5+ unit place permits). Rehab/acquisition LIHTC deals are shown separately because they generally do not add new-construction units.",
  "",
  "| Region | 2+ unit baseline permits | IHDA new LIHTC projects (board 2021–25) | IHDA new LIHTC units (board 2021–25) | 4% new units | 9% new units | New LIHTC share of baseline | IHDA new LIHTC units (closed 2021–25) | Rehab/acq LIHTC units (board 2021–25) |",
  "|---|---:|---:|---:|---:|---:|---:|---:|---:|",
  with(region_tbl, sprintf(
    "| %s | %s | %s | %s | %s | %s | %s | %s | %s |",
    region, fmt_n(baseline_multi_21_25), fmt_n(new_projects_board), fmt_n(new_units_board),
    fmt_n(new_4pct_units_board), fmt_n(new_9pct_units_board), pct(lihtc_new_share_of_baseline_board),
    fmt_n(new_units_closed), fmt_n(rehab_units_board)
  )),
  "",
  "### Key takeaways for the fee reduction model",
  "",
  sprintf("1. **Substantial subsidized share outside Chicago's unsubsidized core.** Statewide, IHDA new-construction approvals in 2021–2025 total **%s units** (**%s** of 2+ unit baseline permits), with **%s units** closing in 2021–2025. Outside Chicago, IHDA new-construction approvals equal **%s** of 2+ unit baseline permits in Suburban Cook, **%s** in the Collar counties, and **%s** in Other Illinois.",
          fmt_n(totals_row$new_units_board), pct(totals_row$lihtc_new_share_of_baseline_board),
          fmt_n(totals_row$new_units_closed),
          pct(by_region$lihtc_new_share_of_baseline_board[by_region$region == "Suburban Cook"]),
          pct(by_region$lihtc_new_share_of_baseline_board[by_region$region == "Collar"]),
          pct(by_region$lihtc_new_share_of_baseline_board[by_region$region == "Other Illinois"])),
  "2. **Why unsubsidized rent screens miss baseline permits.** In `prototypes/new_construction_values_il/output/cost_check.md`, market-rent valuations fall well short of unsubsidized walk-up construction costs in Other Illinois (54.4% of benchmark cost) and Suburban Cook (76.7%). New LIHTC projects bridge that gap through federal tax-credit equity and soft financing, rather than market rents.",
  "3. **Chicago count is a lower bound.** IHDA's spreadsheet covers Chicago developments that received IHDA allocations (such as IHDA's City of Chicago set-aside and IHDA-financed 4% deals), but **excludes** projects funded solely through the City of Chicago Department of Housing's separate QAP and municipal bond allocations.",
  sprintf("4. **Timing and pipeline.** Board approval precedes closing and building-permit issuance, so 2021–2025 board approvals include deals permitted toward the end of the window (or in 2026), while 2021–2025 closings include some 2019–2020 board approvals. In addition, IHDA lists **%s** additional 2026 new-construction board approvals and pending 4%% PPA/application pipeline deals (**%s units**) outside the 2021–2025 window.",
          fmt_n(sum(pipeline_2026$projects)), fmt_n(sum(pipeline_2026$units))),
  "",
  "## Largest Other Illinois counties by 2021–2025 IHDA new-construction units",
  "",
  "County ratios above 100% (e.g., Peoria, Macon, Winnebago) reflect timing lags between LIHTC board approval and permit issuance, townhome or scattered-site LIHTC projects permitted as 1-unit structures rather than 2+ units, or incomplete multi-unit permit reporting in BPS.",
  "",
  "| County | Observed 2+ permits (2021–25) | Baseline 2+ permits | IHDA new projects (board) | IHDA new units (board) | Share of baseline | IHDA new units (closed) |",
  "|---|---:|---:|---:|---:|---:|---:|",
  with(top_other_counties, sprintf(
    "| %s | %s | %s | %s | %s | %s | %s |",
    county_name, fmt_n(observed_multi_21_25), fmt_n(baseline_multi_21_25), fmt_n(new_projects_board),
    fmt_n(new_units_board), pct(lihtc_new_share_of_baseline_board), fmt_n(new_units_closed)
  )),
  "",
  "## Twinned 4%/9% addresses (2021–2026)",
  "",
  "Several IHDA projects pair a 4% and a 9% allocation at the same street address. Most report separate unit counts by tranche (e.g., 44 + 20 at 3959 N. Lincoln Ave), though `1201 N. California Avenue Family Apartments` lists 32 units on both rows; check before summing if combining across years.",
  "",
  "| Credit | Development | Address | City | Construction | Units | Board year | Status |",
  "|---|---|---|---|---|---:|---:|---|",
  with(twinned_21_26, sprintf(
    "| %s | %s | %s | %s | %s | %s | %s | %s |",
    credit_type, development, address, city, construction, fmt_n(units),
    ifelse(is.na(board_year), "—", as.character(board_year)), project_status
  )),
  ""
)

writeLines(summary_lines, file.path(out_dir, "lihtc_summary.md"))
message("Wrote ", nrow(ihda), " IHDA rows and ", nrow(hud), " HUD rows.")
