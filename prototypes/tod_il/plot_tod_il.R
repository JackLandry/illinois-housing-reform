# =====================================================================================================
# plot_tod_il.R -- figures for the TOD write-ups
# =====================================================================================================
# PURPOSE: charts of the Chicago calibration and the statewide sensitivity. Presentation only; no estimation.
# INPUTS: output/chicago_uplift_gaps.csv (calibrate_chicago_tod.R) and block_projection_demolition_sensitivity.csv (project_blocks_il.R). OUTPUTS: output/fig_*.png.
# PIPELINE: NOT in stage_transit of scripts/rebuild.sh (manual, README.md "Pipeline"). RUN: Rscript prototypes/tod_il/plot_tod_il.R
# Note: figure 1 shows the Chicago tract-level gap; figure 2 shows the block-model headline under each demolition case.
# =====================================================================================================
# Generate publication-quality figures for the Illinois TOD prototype
# following Kieran Healy's data visualization standards.
#
# Run from repo root: Rscript prototypes/tod_il/plot_tod_il.R

suppressPackageStartupMessages({
  library(ggplot2)
  library(dplyr)
  library(readr)
  library(scales)
})

OUT <- "prototypes/tod_il/output"

theme_tod <- function() {
  theme_minimal(base_size = 11) +
    theme(
      panel.grid.minor = element_blank(),
      panel.grid.major.x = element_blank(),
      plot.title.position = "plot",
      plot.caption.position = "plot",
      plot.title = element_text(face = "bold", size = 13),
      plot.subtitle = element_text(color = "grey30", size = 10, margin = margin(b = 10)),
      plot.caption = element_text(color = "grey45", size = 8.5, hjust = 0, margin = margin(t = 10)),
      strip.text = element_text(face = "bold"),
      legend.position = "top"
    )
}

# ---- Figure 1: Chicago gap between multifamily-zoned and restricted transit tracts ---------------------
gaps <- read_csv(file.path(OUT, "chicago_uplift_gaps.csv"), show_col_types = FALSE) |>
  mutate(feasibility = factor(feasibility, c("infeasible", "near_cost", "pencils", "all"),
                              c("Infeasible", "Near cost", "Pencils", "All transit tracts")),
         measure = factor(measure, c("by-right only", "all projects"), c("By-right projects only", "All projects")))

p1 <- ggplot(gaps, aes(x = feasibility, y = gap, color = measure)) +
  geom_hline(yintercept = 0, color = "grey60") +
  geom_pointrange(aes(ymin = lo, ymax = hi), position = position_dodge(width = 0.45), linewidth = 0.8) +
  scale_y_continuous(labels = label_number(scale = 100, suffix = " pts")) +
  scale_color_manual(values = c("By-right projects only" = "#1f5a7a", "All projects" = "#d95f02"), name = NULL) +
  labs(
    title = "By-Right Building Is Higher Where Zoning Allows Apartments, Even in 'Infeasible' Tracts",
    subtitle = "Homes permitted 2021\u20132025 per 2020 home: multifamily-zoned minus restricted transit tracts, with 95% ranges",
    x = "Pro-forma screen result", y = "Gap in five-year building rate",
    caption = "Tracts grouped by January 2016 zoning. Compares places, not before and after a reform.\nSource: Chicago building permits and zoning maps; totals checked against the Census Building Permits Survey."
  ) +
  theme_tod()

ggsave(file.path(OUT, "fig_chicago_calibration.png"), p1, width = 8.5, height = 5.2, dpi = 300, bg = "white")

# ---- Figure 2: statewide headline by allowed density and demolition assumption ---------------------------------
sens <- read_csv(file.path(OUT, "block_projection_demolition_sensitivity.csv"), show_col_types = FALSE) |>
  filter(target != "300 or less") |>
  mutate(
    target = factor(target, c("1,000-1,350", "400-700"), c("About 3-4 stories\n(1 home per 1,000 sq ft of lot)", "About 4-5 stories\n(1 home per 400 sq ft of lot)")),
    case = factor(case, c("as_observed", "fixed_mix", "homes_only"),
                  c("Raw Chicago shares", "Same mix of lots as today (central)", "Every project replaces homes"))
  )

p2 <- ggplot(sens, aes(x = target, y = net_permits, color = case)) +
  geom_pointrange(aes(ymin = net_lo, ymax = net_hi), position = position_dodge(width = 0.45), linewidth = 0.8) +
  geom_text(aes(label = comma(round(net_permits, -2))), position = position_dodge(width = 0.45), hjust = -0.25, size = 3.2, show.legend = FALSE) +
  scale_y_continuous(labels = comma_format(), limits = c(0, NA), expand = expansion(mult = c(0, 0.08))) +
  scale_color_manual(values = c("#7a8fb8", "#1f5a7a", "#d95f02"), name = "Demolitions") +
  labs(
    title = "The density allowed matters far more than the demolition assumption",
    subtitle = "Net extra homes permitted in Illinois over five years, with 95% ranges for the density effect",
    x = NULL, y = "Net extra homes permitted",
    caption = "Compares Chicago lots in the same tract under different zoning; not a measured reform effect. Ranges leave out suburban carryover and relocation."
  ) +
  theme_tod()

ggsave(file.path(OUT, "fig_tod_statewide_sensitivity.png"), p2, width = 9.6, height = 4.8, dpi = 300, bg = "white")
cat("Saved fig_chicago_calibration.png and fig_tod_statewide_sensitivity.png\n")
