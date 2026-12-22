# elasticity_il.R -- OPTIONAL, not in stage_fees: the one-off derivation of the Illinois elasticities frozen into
#   fees_il/assumptions.yml (`census_permits`/`elasticity`). See the source notes below.
# Illinois housing supply elasticities from Baum-Snow and Han, converted to the form our models use.
# Run from the repository root. Needs data/raw/baum_snow_han/gammas_hat_all.dta (manual download, see output/summary.md)
# and the Census permit files (`python3 scripts/download_data.py bps`).
suppressPackageStartupMessages({library(dplyr); library(readr); library(haven); library(purrr)})
OUT <- "prototypes/supply_elasticity/output"
HOMES_2000 <- 4885615   # Illinois housing units, Census 2000 (figure confirmed from search results only)

il <- read_dta("data/raw/baum_snow_han/gammas_hat_all.dta") |>
  filter(substr(ctracts2000, 1, 2) == "17") |>
  mutate(weight = occhu0 * wgt,   # occupied homes in 2000; wgt splits tracts listed under two metros
         area = if_else(cbdname == "Chicago", "Chicago metro", "Other Illinois metros"))

permits <- map_dbl(2001:2010, \(y) {
  d <- read.csv(sprintf("data/raw/bps/state/st%da.txt", y), skip = 2, header = FALSE)
  d <- d[which(d[[2]] == 17), ]
  sum(d[[7]], d[[10]], d[[13]], d[[16]])   # units in 1, 2, 3-4 and 5+ unit buildings
})
build_rate <- sum(permits) / HOMES_2000   # new homes 2001-2010 per home in 2000

specs <- c("Recommended by the authors (finite mixture, curved)" = "01b_%s_FMM", "Same, straight-line" = "01a_%s_FMM",
           "Same, 2011 development" = "11b_%s_FMM", "Simpler IV, curved" = "01b_%s_IV", "Simpler IV, straight-line" = "01a_%s_IV")
average <- \(d) imap(specs, \(spec, label) {
  col <- \(what) paste0("gamma", sprintf(spec, what))
  tibble(estimate = label, all_homes = weighted.mean(d[[col("units")]], d$weight),
         new_homes = weighted.mean(d[[col("newunits")]], d$weight))
}) |> list_rbind() |> mutate(permit_elasticity = new_homes / build_rate)

results <- bind_rows(mutate(average(il), area = "Illinois metro tracts"),
                     imap(split(il, il$area), \(d, a) mutate(average(d), area = a)) |> list_rbind())
write_csv(results, file.path(OUT, "elasticity_il.csv"))

row <- \(d) sprintf("| %s | %s | %.2f | %.2f | **%.1f** |", d$area, d$estimate, d$all_homes, d$new_homes, d$permit_elasticity)
writeLines(c(
  "# Illinois housing supply elasticities", "",
  "A supply elasticity says how many percent more homes get built when prices rise 1% relative to cost.", "",
  "| Area | Estimate | All homes (stock) | New homes, share of stock | Converted to permits |",
  "|---|---|---:|---:|---:|",
  row(results), "",
  sprintf("- **Coverage (observed):** %d Illinois tracts in metro areas, %.1f million occupied homes in 2000. Rural areas are not covered.", n_distinct(il$ctracts2000), sum(il$weight) / 1e6),
  "- **Stock versus permits:** the paper measures change in homes relative to all existing homes over 2000-2010. Our fee and parking models apply elasticity to new permits, a much smaller base. A stock figure cannot be used directly.",
  sprintf("- **Conversion (our estimate):** new-home figure / share of stock newly built. Illinois permitted %s homes in 2001-2010, %.1f%% of the 2000 stock. The paper does a similar conversion tract by tract (its section 5.5) and reports a national median of 1.9.", format(sum(permits), big.mark = ","), 100 * build_rate),
  sprintf("- **Sensitivity to the base:** a share of 6%% or 12%% instead of %.1f%% would multiply the converted figures by %.1f or %.1f. The chosen base includes the 2008-2010 collapse.", 100 * build_rate, build_rate / .06, build_rate / .12),
  "- **Limits:** the authors say their setup is not the right one for new-construction elasticities and that differences between metros are less reliable than differences within them. The data are 2000-2010, over ten years, not five. Chicago's figure uses the statewide building share. Averages are weighted by existing homes, not by where permits are.", "",
  "**Source.** Baum-Snow and Han, *The Microgeography of Housing Supply*; September 2023 working-paper version and data explanation. Read: the introduction, parts of the data, method, results (section 5) and the data explanation; not the whole paper.", "",
  "**Manual step.** Download `gamma_estimates_sep2023.zip` from [the author's page](https://sites.google.com/site/baumsnow/research) and unzip the `.dta` files into `data/raw/baum_snow_han/`. License not stated; the files are not redistributed here."),
  file.path(OUT, "summary.md"))
print(as.data.frame(results), digits = 3); cat(build_rate, permits, "\n")
