# Slide figure: annual ADU permit rate in the benchmark places and in Illinois.
# Run from the repository root. Reads the table written by challenge_multilevel.R / fit_challenge.R.
library(dplyr)
library(ggplot2)

dir <- "prototypes/adu_uptake_benchmarks/output"
report <- readLines(file.path(dir, "challenge_multilevel.md"))

# Parse one Markdown table: the first table after a given heading.
read_table <- function(heading) {
  rest <- report[seq(match(heading, report) + 1, length(report))]
  start <- grep("^\\|", rest)[1]
  rows <- rest[start:length(rest)]
  rows <- rows[cumall(grepl("^\\|", rows))][-2]
  cells <- lapply(strsplit(sub("^\\|", "", rows), "|", fixed = TRUE), trimws)
  as.data.frame(do.call(rbind, cells[-1])) |> setNames(cells[[1]])
}

cities <- read_table("## If Illinois behaved like one city") |>
  transmute(place = City, observed = as.numeric(`Observed rate`), illinois = as.numeric(`Rate in Illinois`))
central <- as.numeric(filter(read_table("## Model and timing"), label == "Multilevel")$rate)

d <- bind_rows(cities, tibble(place = "Illinois estimate", observed = NA, illinois = central)) |>
  arrange(illinois) |>
  mutate(place = factor(place, place))

blue <- "#2a78d6"; grey <- "#8a8984"; ink <- "#0b0b0b"; muted <- "#52514e"
keys <- c("Observed in the city", "Model: Illinois neighborhoods + that city's effect")
# Each city's effect multiplies the typical-city rate, so it is the ratio of the two model rates.
effects <- filter(d, !is.na(observed)) |> mutate(effect = sprintf("\u00d7%.1f", illinois / central))

p <- ggplot(d, aes(y = place)) +
  geom_blank() +
  geom_vline(xintercept = central, colour = blue, linewidth = 0.6, linetype = "dashed") +
  geom_text(data = effects, aes(x = 19.3, label = effect), size = 5.6, colour = ink) +
  annotate("text", x = 19.3, y = nrow(d) + 0.75, label = "City effect", size = 4.8, fontface = "bold", colour = muted) +
  geom_segment(aes(x = illinois, xend = observed, yend = place), data = ~ filter(.x, !is.na(observed)),
               colour = "#d6d5d0", linewidth = 1.6) +
  geom_point(aes(x = observed, colour = keys[1]), size = 6, na.rm = TRUE) +
  geom_point(aes(x = illinois, colour = keys[2]), size = 6) +
  geom_text(aes(x = observed, label = sprintf("%.1f", observed), hjust = ifelse(place == "Minneapolis", 0.75, 0.5)), vjust = -1.15, size = 5.6, colour = muted, na.rm = TRUE) +
  geom_label(aes(x = illinois, label = sprintf("%.1f", illinois)), vjust = 1.55, size = 5.6, colour = ink, fontface = "bold",
             linewidth = 0, label.padding = unit(0.1, "lines"), fill = "white") +
  scale_colour_manual(NULL, values = setNames(c(grey, blue), keys), breaks = keys) +
  scale_x_continuous(limits = c(0, 20.5), breaks = seq(0, 16, 4), expand = expansion(mult = c(0.01, 0.01))) +
  scale_y_discrete(limits = levels(d$place), expand = expansion(add = c(0.85, 1))) +
  labs(title = sprintf("Illinois ADU estimate: about %.0f permits a year per 10,000 single-family homes", central),
       subtitle = "Multilevel model: neighborhood traits set a rate, then each city runs above or below it",
       caption = paste0("The model learns how six neighborhood traits and a separate effect for each of six places relate to ADU permits. The estimate (dashed line)\n",
                        "applies the traits to Illinois with a typical city effect of \u00d71.0. City effects are pulled partway toward \u00d71.0, more so where data are thin.\n",
                        "Blue dots are what-ifs, not a confidence interval. Permits, not completions, before deducting ADUs expected under current law."),
       x = NULL, y = NULL) +
  theme_minimal(base_size = 18) +
  theme(panel.grid.major.y = element_blank(), panel.grid.minor = element_blank(),
        panel.grid.major.x = element_line(colour = "#ecebe7"),
        axis.text.y = element_text(colour = ink, size = 18, face = ifelse(levels(d$place) == "Illinois estimate", "bold", "plain")),
        plot.title = element_text(face = "bold", size = 23, colour = ink),
        plot.subtitle = element_text(colour = muted, margin = margin(b = 8)),
        plot.caption = element_text(colour = muted, hjust = 0, size = 13, lineheight = 1.15, margin = margin(t = 16)),
        plot.title.position = "plot", plot.caption.position = "plot",
        legend.position = "top", legend.justification = "left", legend.location = "plot",
        plot.margin = margin(28, 32, 22, 28))

ggsave(file.path(dir, "fig_adu_build_rate.png"), p, width = 13.333, height = 7.5, dpi = 200, bg = "white")

# Small version, laid out like the app's slider: each city's own observed rate on one line.
# Evanston is not used to fit the rate. 28 ADUs, 2021-25, per ACS single-family home
# (README.md; portal pull in data/raw/adu_benchmarks/evanston/ matched to 2020 assessor classes).
local <- tibble(place = "Evanston", observed = 4.39, illinois = NA)

s <- bind_rows(mutate(d, place = recode(as.character(place), Chicago = "Chicago pilot")), local) |>
  mutate(rate = coalesce(observed, illinois), ours = place == "Illinois estimate",
         local = place == "Evanston",
         label = sprintf("%s\n%.1f", ifelse(ours, "Illinois estimate", as.character(place)), rate),
         # Alternate above and below the line so close values do not collide.
         # Label height: a second row, with a leader line, where neighbors are close.
         height = case_match(as.character(place), "Evanston" ~ 1.25, "Chicago pilot" ~ -1.25,
                             c("Minneapolis", "Raleigh", "Durham", "Bend") ~ 0.55, .default = -0.55))

small <- ggplot(s, aes(x = rate, y = 0)) +
  annotate("segment", x = 0, xend = 17, y = 0, yend = 0, colour = "#d6d5d0", linewidth = 2, lineend = "round") +
  geom_segment(aes(xend = rate, y = 0, yend = sign(height) * 0.85), data = ~ filter(.x, abs(height) > 1),
               colour = "#b5b4ae", linewidth = 0.4) +
  geom_point(aes(colour = ours, shape = local), size = 5, fill = "white", stroke = 1.6) +
  scale_shape_manual(values = c(`FALSE` = 16, `TRUE` = 21), guide = "none") +
  geom_text(aes(y = height, label = label, hjust = case_match(as.character(place), "Minneapolis" ~ 0.6, "Raleigh" ~ 0.4, .default = 0.5), fontface = ifelse(ours, "bold", "plain")),
            size = 4.6, lineheight = 0.95, colour = ink) +
  scale_colour_manual(values = c(`FALSE` = grey, `TRUE` = blue), guide = "none") +
  scale_x_continuous(limits = c(-0.6, 17.6), expand = c(0, 0)) +
  scale_y_continuous(limits = c(-1.6, 1.6)) +
  labs(title = "ADU permits a year per 10,000 single-family homes",
       caption = paste0("Filled gray: observed rates in the places used to fit the model. Open: not used to fit it.\n",
                        "Blue: model estimate. ADU permits at existing homes, not completions.")) +
  coord_cartesian(clip = "off") +
  theme_void() +
  theme(plot.title = element_text(face = "bold", size = 17, colour = ink),
        plot.caption = element_text(size = 10, colour = muted, hjust = 0),
        plot.title.position = "plot", plot.caption.position = "plot",
        plot.margin = margin(14, 18, 12, 18))

ggsave(file.path(dir, "fig_adu_build_rate_small.png"), small, width = 10, height = 3.6, dpi = 250, bg = "white")

# Shorter version: observed rates only, for the places used to fit the model.
obs <- s |> filter(!ours, !local) |> arrange(rate) |>
  mutate(height = case_match(place, c("Raleigh", "Portland") ~ -0.55, .default = 0.55))

short <- ggplot(obs, aes(x = rate, y = 0)) +
  annotate("segment", x = 0, xend = 17, y = 0, yend = 0, colour = "#d6d5d0", linewidth = 2, lineend = "round") +
  geom_point(colour = grey, size = 5) +
  geom_text(aes(y = height, label = label), size = 4.6, lineheight = 0.95, colour = ink) +
  scale_x_continuous(limits = c(-0.6, 17.6), expand = c(0, 0)) +
  scale_y_continuous(limits = c(-0.9, 0.9), expand = c(0, 0)) +
  coord_cartesian(clip = "off") +
  labs(title = "Single-family ADU permits a year per 10k single-family homes",
       caption = "Observed rates for ADUs at existing homes. Permits, not completions.") +
  theme_void() +
  theme(plot.title = element_text(face = "bold", size = 17, colour = ink),
        plot.caption = element_text(size = 10, colour = muted, hjust = 0),
        plot.title.position = "plot", plot.caption.position = "plot",
        plot.margin = margin(10, 18, 8, 18))

ggsave(file.path(dir, "fig_adu_build_rate_cities.png"), short, width = 10, height = 2.3, dpi = 250, bg = "white")
