#!/usr/bin/env Rscript

suppressPackageStartupMessages({
  library(sf)
  library(ggplot2)
  library(patchwork)
})

script_arg <- grep("^--file=", commandArgs(trailingOnly = FALSE), value = TRUE)
script_path <- normalizePath(sub("^--file=", "", script_arg[[1]]))
map_dir <- file.path(dirname(dirname(script_path)), "maps_20261016")

read_geo <- function(filename) {
  sf::st_read(file.path(map_dir, filename), quiet = TRUE, stringsAsFactors = FALSE)
}

pilots <- read_geo("adu_pilot_areas_20261016.geojson")
rs_areas <- read_geo("adu_allowed_rs_areas_20261016.geojson")
zoning <- read_geo("adu_expanded_zoning_districts_20261016.geojson")
communities <- read_geo("community_areas_20261016.geojson")

target_crs <- 3435 # Chicago / Illinois StatePlane East (feet)
to_map_crs <- function(x) st_transform(x, target_crs)
pilots <- to_map_crs(pilots)
rs_areas <- to_map_crs(rs_areas)
zoning <- to_map_crs(zoning)
communities <- to_map_crs(communities)
city_outline <- st_sf(geometry = st_union(communities))

# Simplify only the zoning layer used for the overview graphic; keep the
# downloaded GeoJSON untouched for GIS use.
zoning_map <- st_simplify(zoning, dTolerance = 30, preserveTopology = TRUE)

pilot_labels <- suppressWarnings(st_point_on_surface(pilots))
rs_labels <- suppressWarnings(st_point_on_surface(rs_areas))

base_map <- function() {
  ggplot() +
    coord_sf(crs = st_crs(target_crs), datum = NA, expand = FALSE) +
    geom_sf(
    data = communities,
    fill = "#f8fafc",
    color = "#cbd5e1",
    linewidth = 0.18
  ) +
    geom_sf(
      data = city_outline,
      fill = NA,
      color = "#64748b",
      linewidth = 0.35
    ) +
    theme_void(base_size = 10) +
    theme(
      plot.background = element_rect(fill = "white", color = NA),
      panel.background = element_rect(fill = "white", color = NA),
      panel.grid.major = element_line(color = "#e5e7eb", linewidth = 0.2),
      axis.title = element_blank(),
      plot.title = element_text(face = "bold", size = 13, color = "#0f172a"),
      plot.subtitle = element_text(size = 9, color = "#475569"),
      legend.position = "bottom",
      legend.title = element_blank(),
      legend.text = element_text(size = 8),
      plot.margin = margin(8, 8, 4, 8)
    )
}

pilot_map <- base_map() +
  geom_sf(
    data = pilots,
    fill = "#31a354",
    color = "#006d2c",
    linewidth = 0.35,
    alpha = 0.88
  ) +
  geom_sf_text(
    data = pilot_labels,
    aes(label = area),
    size = 2.5,
    fontface = "bold",
    color = "#123b25"
  ) +
  labs(
    title = "Stage 1 · Five ADU pilot areas",
    subtitle = "Initial ordinance effective May 1, 2021"
  ) +
  theme(legend.position = "none")

expanded_map <- base_map() +
  geom_sf(
    data = zoning_map,
    aes(fill = "RT/RM and B1–B3/C1–C2 districts"),
    color = NA,
    alpha = 0.92
  ) +
  geom_sf(
    data = rs_areas,
    aes(fill = "RS-allowed areas (Zones 1–10)"),
    color = "#c2410c",
    linewidth = 0.28,
    alpha = 0.92
  ) +
  geom_sf(
    data = pilots,
    fill = NA,
    color = "#166534",
    linewidth = 0.45,
    linetype = "dashed"
  ) +
  geom_sf_text(
    data = rs_labels,
    aes(label = gsub("Zone ", "", ZONE)),
    size = 2.2,
    fontface = "bold",
    color = "#7c2d12"
  ) +
  scale_fill_manual(
    values = c(
      "RT/RM and B1–B3/C1–C2 districts" = "#9ecae1",
      "RS-allowed areas (Zones 1–10)" = "#fdae6b"
    )
  ) +
  labs(
    title = "Stage 2 · Expanded ADU eligibility",
    subtitle = "Final expansion effective April 1, 2026",
    fill = NULL
  ) +
  guides(fill = guide_legend(nrow = 2, byrow = TRUE))

stage_map <- pilot_map + expanded_map +
  plot_layout(ncol = 2, widths = c(1, 1), guides = "collect") +
  plot_annotation(
    title = "Chicago ADU ordinance: mapped geographic stages",
    subtitle = "Pilot geography compared with the final 2026 expansion",
    caption = paste(
      "2021 pilot polygons: Chicago Open Data, Additional Dwelling Unit Areas (ttjb-ayff).",
      "2026 RS areas: City of Chicago Zoning MapServer, ADU Area layer (17).",
      "RT/RM and B/C district context: City of Chicago current zoning layer (15), snapshot 2026-10-16.",
      "Dashed green outlines on the right mark the original pilot footprints.",
      "This is a zoning-area overview, not a parcel-level eligibility determination; building, lot, overlay, and code conditions still apply.",
      sep = "\n"
    ),
    theme = theme(
      plot.title = element_text(face = "bold", size = 18, color = "#0f172a"),
      plot.subtitle = element_text(size = 11, color = "#475569"),
      plot.caption = element_text(size = 7, color = "#475569", hjust = 0),
      legend.position = "bottom"
    )
  )

ggsave(file.path(map_dir, "adu_pilot_areas_2021.png"), pilot_map,
       width = 8, height = 8.5, dpi = 240, bg = "white", device = "png")
ggsave(file.path(map_dir, "adu_expanded_areas_2026.png"), expanded_map,
       width = 8, height = 8.5, dpi = 240, bg = "white", device = "png")
ggsave(file.path(map_dir, "adu_stage_comparison_2021_2026.png"), stage_map,
       width = 16, height = 9.5, dpi = 240, bg = "white", device = "png")
ggsave(file.path(map_dir, "adu_stage_comparison_2021_2026.pdf"), stage_map,
       width = 16, height = 9.5, bg = "white", device = cairo_pdf)

cat("Saved ADU stage maps to", map_dir, "\n")
