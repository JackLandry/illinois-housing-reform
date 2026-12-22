# POSITION: scripts/rebuild.sh -> stage_shared (second; needs acs_vehicles_tract.R). Docs: parking_demand/README.md.
# INPUTS: ACS B01001, B26001 (OBSERVED survey estimates) and acs_vehicles_tract.R output. ESTIMATED: vehicles = households x vehicles per household.
# OUTPUTS: output/il_tract_vehicles_per_adult.csv (read by parking_il/run_parking.R and calibrate_voluntary.R) and a histogram PNG.
# Example: 1,000 adults 18+ minus 50 in group quarters = 950 adults in households; 600 vehicles -> 0.63 vehicles per adult.
# Vehicles per adult (18+) in households, Illinois tracts (ACS 2020-2024 5-year).
# Adults in households = adults 18+ (B01001) minus group-quarters population (B26001, all ages;
# the few GQ residents under 18 are ignored). Vehicles = households x vehicles-per-household
# from acs_vehicles_tract.R output. All-tenure only: adults are not published by tenure at tract level.
# Run from the repo root:  Rscript prototypes/parking_demand/plot_vehicles_per_adult.R

library(tidyverse)

zip_path <- "data/raw/acs/acs5_2024_table_based/5YRData.zip"
member   <- \(tbl) glue::glue("data/prt01/prod/sumfile_new/output/2024/5YRData/acsdt5y2024-{tbl}.dat")
out_dir  <- "prototypes/parking_demand/output"

read_il <- function(tbl) {
  readr::read_delim(pipe(glue::glue("unzip -p '{zip_path}' '{member(tbl)}'")), delim = "|",
                    col_types = cols(.default = col_character()), progress = FALSE) |>
    filter(str_starts(GEO_ID, "1400000US17")) |>
    mutate(geoid = str_remove(GEO_ID, "^1400000US"), .before = 1) |>
    select(geoid, matches("_E\\d+$")) |>
    mutate(across(-geoid, \(x) suppressWarnings(as.numeric(x))))
}

age  <- read_il("b01001") |>
  transmute(geoid, total_pop = B01001_E001,
            under18 = B01001_E003 + B01001_E004 + B01001_E005 + B01001_E006 +
                      B01001_E027 + B01001_E028 + B01001_E029 + B01001_E030,
            adults  = total_pop - under18)
gq   <- read_il("b26001") |> transmute(geoid, gq_pop = B26001_E001)
pop  <- read_il("b25033") |> transmute(geoid, hh_pop = B25033_E001)

tract <- read_csv(file.path(out_dir, "il_tract_vehicles_tenure_structure.csv"),
                  col_types = cols(geoid = col_character(), .default = col_guess())) |>
  left_join(age, by = "geoid") |> left_join(gq, by = "geoid") |> left_join(pop, by = "geoid") |>
  mutate(adults_hh      = adults - replace_na(gq_pop, 0),
         all_veh        = all_veh_per_hh * all_hh,
         veh_per_adult  = all_veh / adults_hh,
         veh_per_person = all_veh / hh_pop) |>
  filter(!low_count_flag, all_hh > 0, adults_hh > 0)

cat("adults per household (IL):", sum(tract$adults_hh) / sum(tract$all_hh), "\n")
cat("tracts with vehicles per adult > 1.5:", sum(tract$veh_per_adult > 1.5), "\n")

write_csv(select(tract, geoid, all_hh, hh_pop, adults_hh, gq_pop, all_veh_per_hh, veh_per_person,
                 veh_per_adult), file.path(out_dir, "il_tract_vehicles_per_adult.csv"))

wq <- function(x, w, p) { o <- order(x); x <- x[o]; w <- w[o]; x[findInterval(p * sum(w), cumsum(w)) + 1] }

cuts <- wq(tract$veh_per_adult, tract$adults_hh, c(.10, .25, .50))
tibble(pct = c("p10", "p25", "median"), veh_per_adult = cuts) |> print()
cat("IL overall vehicles per adult:", sum(tract$all_veh) / sum(tract$adults_hh), "\n")
cat("rank corr with per-HH:", cor(tract$veh_per_adult, tract$all_veh_per_hh, method = "spearman"),
    " with per-person:", cor(tract$veh_per_adult, tract$veh_per_person, method = "spearman"), "\n")

tract |>
  crossing(thr = c(0.4, 0.6, 0.8, 1.0)) |>
  group_by(thr) |>
  summarise(tracts = sum(veh_per_adult < thr), adults = sum(adults_hh[veh_per_adult < thr]),
            share_of_il_adults = adults / sum(tract$adults_hh)) |>
  print()

p <- ggplot(tract, aes(veh_per_adult, weight = adults_hh)) +
  geom_histogram(binwidth = 0.05, boundary = 0, fill = "#2f8f83", colour = "white") +
  geom_vline(xintercept = cuts[2:3], linetype = c("dashed", "solid")) +
  scale_y_continuous(labels = scales::label_comma()) +
  labs(title = "Vehicles per adult, Illinois tracts",
       subtitle = sprintf("Bars count adults in households. Dashed = 25th pct (%.2f), solid = median (%.2f)",
                          cuts[2], cuts[3]),
       x = "Vehicles per adult (18+, excluding group quarters)", y = "Adults") +
  theme_minimal(base_size = 12)
ggsave(file.path(out_dir, "il_tract_vehicles_per_adult_hist.png"), p, width = 8, height = 5, dpi = 200)
