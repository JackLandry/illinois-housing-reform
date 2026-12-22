# STATUS: descriptive plots only (not in scripts/rebuild.sh; nothing reads the PNGs). Input: acs_vehicles_tract.R output (observed ACS).
# Distribution of vehicles per household across Illinois tracts (ACS 2020-2024 5-year).
# Reads the output of acs_vehicles_tract.R. Run from the repo root:
#   Rscript prototypes/parking_demand/plot_vehicles_per_hh_distribution.R

library(tidyverse)

in_csv  <- "prototypes/parking_demand/output/il_tract_vehicles_tenure_structure.csv"
out_dir <- "prototypes/parking_demand/output"

tract <- read_csv(in_csv, show_col_types = FALSE) |>
  filter(!low_count_flag, all_hh > 0)

# Household-weighted quantiles, so the cutoffs describe households, not tracts.
wq <- function(x, w, p) {
  o <- order(x); x <- x[o]; w <- w[o]
  x[findInterval(p * sum(w), cumsum(w)) + 1]
}

long <- tract |>
  select(geoid, all_veh_per_hh, owner_veh_per_hh, renter_veh_per_hh,
         all_hh, owner_hh, renter_hh) |>
  pivot_longer(c(all_veh_per_hh, owner_veh_per_hh, renter_veh_per_hh),
               names_to = "tenure", values_to = "veh_per_hh") |>
  mutate(
    hh = case_when(tenure == "all_veh_per_hh" ~ all_hh,
                   tenure == "owner_veh_per_hh" ~ owner_hh, TRUE ~ renter_hh),
    tenure = recode_values(tenure, "all_veh_per_hh" ~ "All households",
                           "owner_veh_per_hh" ~ "Owners", "renter_veh_per_hh" ~ "Renters")
  ) |>
  filter(!is.na(veh_per_hh), hh >= 20)

cuts <- tract |>
  summarise(across(all_veh_per_hh, list(p10 = \(x) wq(x, all_hh, .10),
                                        p25 = \(x) wq(x, all_hh, .25),
                                        median = \(x) wq(x, all_hh, .50))))
print(cuts)

p <- ggplot(filter(long, tenure == "All households"), aes(veh_per_hh, weight = hh)) +
  geom_histogram(binwidth = 0.1, boundary = 0, fill = "#3b6ea5", colour = "white") +
  geom_vline(xintercept = c(cuts$all_veh_per_hh_p25, cuts$all_veh_per_hh_median),
             linetype = c("dashed", "solid")) +
  annotate("text", x = cuts$all_veh_per_hh_p25, y = Inf, vjust = 1.5, hjust = 1.1,
           label = sprintf("25th pct\n%.2f", cuts$all_veh_per_hh_p25), size = 3) +
  annotate("text", x = cuts$all_veh_per_hh_median, y = Inf, vjust = 1.5, hjust = -0.1,
           label = sprintf("median\n%.2f", cuts$all_veh_per_hh_median), size = 3) +
  scale_y_continuous(labels = scales::label_comma()) +
  labs(title = "Vehicles per household, Illinois tracts",
       subtitle = "Bars count households by their tract's rate. ACS 2020-2024, tracts with 50+ households",
       x = "Vehicles per household", y = "Households") +
  theme_minimal(base_size = 12)
ggsave(file.path(out_dir, "il_tract_vehicles_per_hh_hist.png"), p, width = 8, height = 5, dpi = 200)

p2 <- ggplot(long, aes(veh_per_hh, weight = hh, fill = tenure)) +
  geom_histogram(binwidth = 0.1, boundary = 0, colour = "white", show.legend = FALSE) +
  facet_wrap(~tenure, ncol = 1, scales = "free_y") +
  coord_cartesian(xlim = c(0, 3.2)) +
  scale_y_continuous(labels = scales::label_comma()) +
  scale_fill_manual(values = c("All households" = "#3b6ea5", Owners = "#6a9f58", Renters = "#c2703d")) +
  labs(title = "Vehicles per household by tenure, Illinois tracts",
       subtitle = "Weighted by households in each tract-tenure group; groups under 20 households dropped",
       x = "Vehicles per household", y = "Households") +
  theme_minimal(base_size = 12)
ggsave(file.path(out_dir, "il_tract_vehicles_per_hh_by_tenure.png"), p2, width = 8, height = 8, dpi = 200)

# Low-vehicle tracts: counts and shares at a few thresholds
tract |>
  crossing(thr = c(0.5, 0.75, 1.0, 1.25)) |>
  group_by(thr) |>
  summarise(tracts = sum(all_veh_per_hh < thr), hh = sum(all_hh[all_veh_per_hh < thr]),
            share_of_il_hh = hh / sum(tract$all_hh)) |>
  print()
