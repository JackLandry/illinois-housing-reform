# run_proforma.R -- driver for the per-unit fee pro forma (a cross-check on the fee model; NOT in scripts/rebuild.sh
#   stage_fees). Inputs: fee_proforma/assumptions.yml (A; the rental block is placeholder, see that file) plus tract
#   costs/prices from cost_gap_il (E). Outputs: prototypes/fee_proforma/output/*.csv (e.g. for_sale_by_regime.csv,
#   for_sale_sensitivity.csv). The arithmetic is in proforma_lib.R. Documented in prototypes/fee_proforma/README.md.
# Development-fee pro forma: per-unit budgets (for-sale, rental) and a tract-level for-sale run for Illinois.
# Run from the repo root:  Rscript prototypes/fee_proforma/run_proforma.R
library(tidyverse)

args <- commandArgs(trailingOnly = FALSE)
here <- dirname(sub("^--file=", "", args[grepl("^--file=", args)]))
if (length(here) == 0 || here == "") here <- "prototypes/fee_proforma"
source(file.path(here, "proforma_lib.R"))
a <- yaml::read_yaml(file.path(here, "assumptions.yml"))
out <- file.path(here, "output"); dir.create(out, showWarnings = FALSE)

fee0 <- a$fees$total_per_unit
fee1 <- fees_after_cut(a)
money <- scales::label_dollar(accuracy = 1)
pct <- scales::label_percent(accuracy = 0.1)

# ---- 1. Rental unit: budget, break-even rent, sensitivity -------------------------------------
budget <- bind_rows(baseline = rental_budget(fee0, a), `fee cut` = rental_budget(fee1, a), .id = "case") |>
  mutate(break_even_rent = rental_break_even_rent(total, a),
         yield_at_reference_rent = rental_yield_on_cost(a$rental$reference_rent_per_month, total, a))
write_csv(budget, file.path(out, "rental_budget.csv"))

rental_sens <- crossing(hard = a$sensitivity$rental_hard_cost_per_sqft, yield = a$sensitivity$rental_required_yield) |>
  rowwise() |>
  mutate(rent_base = rental_break_even_rent(rental_budget(fee0, a, hard)$total, a, yield),
         rent_cut = rental_break_even_rent(rental_budget(fee1, a, hard)$total, a, yield),
         drop = rent_base - rent_cut, drop_pct = drop / rent_base) |>
  ungroup()
write_csv(rental_sens, file.path(out, "rental_sensitivity.csv"))

# ---- 2. Tract-level for-sale run (reads the cost-gap prototype's output) ----------------------
tr <- read_csv("prototypes/cost_gap_il/output/il_tract_cost_gap.csv", show_col_types = FALSE) |>
  filter(!is.na(R), !is.na(sf_detached)) |>
  mutate(
    price = R * mppc_std,                                   # implied new-home price, standard 2,000 sq ft house
    base_cost_ex_fees = mppc_std * (1 - a$for_sale$soft_cost_share_of_price - a$for_sale$profit_share_of_price) - fee0
  )

flip <- function(d, cut_share, cost_factor = 1) {
  f1 <- fees_after_cut(a, cut_share)
  b <- d$base_cost_ex_fees * cost_factor
  d |> mutate(pencils0 = for_sale_pencils(price, b, fee0, a), pencils1 = for_sale_pencils(price, b, f1, a))
}
tr0 <- flip(tr, a$fees$cut_share)
stopifnot(all(tr0$pencils1 >= tr0$pencils0))   # a fee cut can only help

headline <- tr0 |>
  summarise(homes = sum(sf_detached),
            pencil_base = sum(sf_detached[pencils0]), pencil_cut = sum(sf_detached[pencils1]),
            newly_pencil = sum(sf_detached[!pencils0 & pencils1]),
            tracts_newly = sum(!pencils0 & pencils1),
            median_profit_base = median(for_sale_profit_share(price, base_cost_ex_fees, fee0, a)),
            median_profit_cut = median(for_sale_profit_share(price, base_cost_ex_fees, fee1, a)))
by_regime <- tr0 |> group_by(regime) |>
  summarise(homes = sum(sf_detached), pencil_base = sum(sf_detached[pencils0]),
            newly_pencil = sum(sf_detached[!pencils0 & pencils1]), .groups = "drop")
write_csv(by_regime, file.path(out, "for_sale_by_regime.csv"))

sens <- crossing(cut_share = a$sensitivity$cut_share, cost_factor = a$sensitivity$cost_factor) |>
  mutate(res = map2(cut_share, cost_factor, \(cs, cf) {
    d <- flip(tr, cs, cf)
    tibble(pencil_base = sum(d$sf_detached[d$pencils0]), newly_pencil = sum(d$sf_detached[!d$pencils0 & d$pencils1]))
  })) |> unnest(res) |> mutate(share_newly = newly_pencil / sum(tr$sf_detached))
write_csv(sens, file.path(out, "for_sale_sensitivity.csv"))

# ---- 3. Markdown summary ----------------------------------------------------------------------
b0 <- budget |> filter(case == "baseline"); b1 <- budget |> filter(case == "fee cut")
md <- c(
  "# Development-fee pro forma: summary", "",
  sprintf("Challenge scenario 5: fees of %s per unit cut by %s, to %s.", money(fee0), pct(a$fees$cut_share), money(fee1)), "",
  "## Rental unit (illustrative; every cost and rent input is a placeholder)", "",
  sprintf("%s sq ft unit, hard cost %s per sq ft, required yield on cost %s.", a$rental$unit_sqft, money(a$rental$hard_cost_per_sqft), pct(a$rental$required_yield_on_cost)), "",
  "| Line | Baseline | Fee cut |", "|---|---|---|",
  sprintf("| Hard cost | %s | %s |", money(b0$hard), money(b1$hard)),
  sprintf("| Land | %s | %s |", money(b0$land), money(b1$land)),
  sprintf("| Development fees | %s | %s |", money(b0$fees), money(b1$fees)),
  sprintf("| Soft costs (%s of hard + fees) | %s | %s |", pct(a$rental$soft_cost_share_of_hard_and_fees), money(b0$soft), money(b1$soft)),
  sprintf("| **Total development cost** | **%s** | **%s** |", money(b0$total), money(b1$total)),
  sprintf("| Fees as share of total cost | %s | %s |", pct(b0$fee_share), pct(b1$fee_share)),
  sprintf("| Break-even rent per month | %s | %s |", money(b0$break_even_rent), money(b1$break_even_rent)),
  sprintf("| Yield on cost at %s rent (required %s) | %s | %s |", money(a$rental$reference_rent_per_month), pct(a$rental$required_yield_on_cost), pct(b0$yield_at_reference_rent), pct(b1$yield_at_reference_rent)), "",
  "Break-even rent drop from the fee cut, by hard cost and required yield:", "",
  "| Hard cost per sq ft | Required yield | Break-even rent, baseline | With fee cut | Drop | Drop % |", "|---|---|---|---|---|---|",
  sprintf("| %s | %s | %s | %s | %s | %s |", money(rental_sens$hard), pct(rental_sens$yield), money(rental_sens$rent_base), money(rental_sens$rent_cut), money(rental_sens$drop), pct(rental_sens$drop_pct)), "",
  "## For-sale single-family house, Illinois tracts", "",
  "Uses the cost-gap prototype's implied new-home price and cost in each tract. A project pencils when price covers cost, fees, soft costs and a normal 11% profit.", "",
  sprintf("- Detached single-family homes in tracts with a price estimate: %s.", scales::comma(headline$homes)),
  sprintf("- In tracts that pencil at baseline: %s (%s).", scales::comma(headline$pencil_base), pct(headline$pencil_base / headline$homes)),
  sprintf("- In tracts that pencil after the cut: %s (%s). Newly pencilling: %s homes in %s tracts (%s).", scales::comma(headline$pencil_cut), pct(headline$pencil_cut / headline$homes), scales::comma(headline$newly_pencil), scales::comma(headline$tracts_newly), pct(headline$newly_pencil / headline$homes)),
  sprintf("- Median builder profit as share of price: %s baseline, %s after the cut.", pct(headline$median_profit_base), pct(headline$median_profit_cut)), "",
  "| Cost-gap regime | SF homes | Pencil at baseline | Newly pencil |", "|---|---|---|---|",
  sprintf("| %s | %s | %s | %s |", by_regime$regime, scales::comma(by_regime$homes), scales::comma(by_regime$pencil_base), scales::comma(by_regime$newly_pencil)), "",
  "Share of homes that newly pencil, by cut size and non-fee cost level:", "",
  "| Fee cut | Non-fee cost vs. default | Pencil at baseline | Newly pencil | Share of homes |", "|---|---|---|---|---|",
  sprintf("| %s | %s | %s | %s | %s |", pct(sens$cut_share), pct(sens$cost_factor), scales::comma(sens$pencil_base), scales::comma(sens$newly_pencil), pct(sens$share_newly)), "",
  "## What this does not say", "",
  "- 'Newly pencils' counts homes that already exist in those tracts, not new units. It is a feasibility screen, not a production forecast; a baseline and an uptake model are still needed to turn it into units.",
  "- The $50,000 is assumed to be inside the cost-gap model's hard cost plus land allowance, so the baseline matches that model. If fees are in addition, baseline feasibility falls everywhere.",
  "- The rental inputs are placeholders, and there is no tract-level rental run yet.",
  "- Fees are treated as a flat $50,000 everywhere, as the challenge specifies. Real fees vary widely by municipality."
)
writeLines(md, file.path(out, "summary.md"))
cat(md, sep = "\n")
