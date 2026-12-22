# STATUS: descriptive output only (not in scripts/rebuild.sh; the model uses vehicles per ADULT instead, see plot_vehicles_per_adult.R).
# Input: ACS B25033 (OBSERVED) and acs_vehicles_tract.R output.
# Vehicles per person vs. per household, Illinois tracts (ACS 2020-2024 5-year).
# Person counts: B25033 (population in occupied housing units, by tenure). Vehicles: households x
# vehicles-per-household from acs_vehicles_tract.R output. Population excludes group quarters.
# Run from the repo root:  Rscript prototypes/parking_demand/plot_vehicles_per_person.R

library(tidyverse)

zip_path <- "data/raw/acs/acs5_2024_table_based/5YRData.zip"
member   <- "data/prt01/prod/sumfile_new/output/2024/5YRData/acsdt5y2024-b25033.dat"
out_dir  <- "prototypes/parking_demand/output"

pop <- readr::read_delim(pipe(glue::glue("unzip -p '{zip_path}' '{member}'")), delim = "|",
                         col_types = cols(.default = col_character()), progress = FALSE) |>
  filter(str_starts(GEO_ID, "1400000US17")) |>
  transmute(geoid = str_remove(GEO_ID, "^1400000US"),
            all_pop = as.numeric(B25033_E001), owner_pop = as.numeric(B25033_E002),
            renter_pop = as.numeric(B25033_E008))

tract <- read_csv(file.path(out_dir, "il_tract_vehicles_tenure_structure.csv"),
                  col_types = cols(geoid = col_character(), .default = col_guess())) |>
  left_join(pop, by = "geoid") |>
  filter(!low_count_flag, all_hh > 0, all_pop > 0) |>
  mutate(all_veh        = all_veh_per_hh * all_hh,
         veh_per_person = all_veh / all_pop,
         persons_per_hh = all_pop / all_hh)

write_csv(select(tract, geoid, all_hh, all_pop, all_veh_per_hh, veh_per_person, persons_per_hh),
          file.path(out_dir, "il_tract_vehicles_per_person.csv"))

wq <- function(x, w, p) { o <- order(x); x <- x[o]; w <- w[o]; x[findInterval(p * sum(w), cumsum(w)) + 1] }

# Side-by-side summary, household-weighted for per-household and population-weighted for per-person
tract |>
  summarise(
    hh_p10 = wq(all_veh_per_hh, all_hh, .1), hh_p25 = wq(all_veh_per_hh, all_hh, .25),
    hh_med = wq(all_veh_per_hh, all_hh, .5),
    pp_p10 = wq(veh_per_person, all_pop, .1), pp_p25 = wq(veh_per_person, all_pop, .25),
    pp_med = wq(veh_per_person, all_pop, .5),
    il_per_hh = sum(all_veh) / sum(all_hh), il_per_person = sum(all_veh) / sum(all_pop)
  ) |>
  print(width = Inf)

# Do the two measures pick out the same tracts? Bottom quartile (by household count) under each.
tract |>
  mutate(low_hh = all_veh_per_hh <= wq(all_veh_per_hh, all_hh, .25),
         low_pp = veh_per_person   <= wq(veh_per_person, all_pop, .25)) |>
  count(low_hh, low_pp) |> print()
cat("rank correlation:", cor(tract$all_veh_per_hh, tract$veh_per_person, method = "spearman"), "\n")

# Plot 1: per-person distribution
cut_pp <- wq(tract$veh_per_person, tract$all_pop, c(.25, .5))
p1 <- ggplot(tract, aes(veh_per_person, weight = all_pop)) +
  geom_histogram(binwidth = 0.05, boundary = 0, fill = "#7a5ea8", colour = "white") +
  geom_vline(xintercept = cut_pp, linetype = c("dashed", "solid")) +
  scale_y_continuous(labels = scales::label_comma()) +
  labs(title = "Vehicles per person, Illinois tracts",
       subtitle = sprintf("Bars count people in households. Dashed = 25th pct (%.2f), solid = median (%.2f)",
                          cut_pp[1], cut_pp[2]),
       x = "Vehicles per person (people in households)", y = "People") +
  theme_minimal(base_size = 12)
ggsave(file.path(out_dir, "il_tract_vehicles_per_person_hist.png"), p1, width = 8, height = 5, dpi = 200)

# Plot 2: per household vs per person, by tract
p2 <- ggplot(tract, aes(all_veh_per_hh, veh_per_person, colour = persons_per_hh)) +
  geom_point(alpha = .5, size = 1) +
  scale_colour_viridis_c(name = "Persons\nper HH", limits = c(1, 4), oob = scales::squish) +
  labs(title = "Per household vs. per person, Illinois tracts",
       subtitle = "Household size drives the gap: big-household tracts look car-rich per HH, not per person",
       x = "Vehicles per household", y = "Vehicles per person") +
  theme_minimal(base_size = 12)
ggsave(file.path(out_dir, "il_tract_vehicles_hh_vs_person.png"), p2, width = 8, height = 6, dpi = 200)
