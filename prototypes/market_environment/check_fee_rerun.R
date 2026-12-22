# Does scaling the fee result in proportion match a real rerun of the fee model?
#
# The presets scale the fee model's extra homes by building type (apply_market.R). The fee
# model also has a statewide price feedback: more new homes lower prices a little, which
# trims the response. With fewer baseline permits the feedback is weaker, so proportional
# scaling should slightly understate the rerun in downturns. This script measures by how much.
#
# It evaluates prototypes/fees_il/run_fees.R only up to the definition of its run() function,
# so it builds the same inputs and writes none of the fee model's outputs. Then it calls run()
# with baseline permits scaled by type for each preset.
# INPUTS   fees_il/run_fees.R (evaluated up to run()), assumptions.yml, output/il_five_year_windows_by_type.csv.
# OUTPUTS  output/fee_rerun_check.csv (gap_pct = scaled minus rerun, as a share of the rerun; apply_market.R reports it).
# Not run by scripts/rebuild.sh; run by hand when the fee model changes.
# Run from the repository root, after il_permit_cycle.R:
#   Rscript prototypes/market_environment/check_fee_rerun.R
suppressPackageStartupMessages(library(tidyverse))
source("prototypes/market_environment/market_lib.R")

fee_env <- new.env()
exprs <- parse("prototypes/fees_il/run_fees.R")
stop_at <- which(map_lgl(as.list(exprs), \(e) is.call(e) && identical(e[[1]], as.name("<-")) &&
                                          identical(e[[2]], as.name("run"))))
stopifnot(length(stop_at) == 1)
for (e in exprs[seq_len(stop_at)]) eval(e, fee_env)

a <- yaml::read_yaml("prototypes/market_environment/assumptions.yml")
windows <- read_csv("prototypes/market_environment/output/il_five_year_windows_by_type.csv", show_col_types = FALSE)
presets <- preset_multipliers(a$presets, windows)

current <- fee_env$run()
cur <- current |> summarise(net = sum(net), completed = sum(completed), .by = type)

check <- presets |> pmap(\(preset, window, m_sf, m_mf) {
  m <- c(single = m_sf, multi = m_mf)
  rerun <- fee_env$run(data = mutate(fee_env$d, base = base * m[type]))
  tibble(preset, m_sf, m_mf,
         rerun_net = sum(rerun$net), rerun_finished = sum(rerun$completed),
         scaled_net = sum(cur$net * m[cur$type]), scaled_finished = sum(cur$completed * m[cur$type]),
         price_ratio = unique(rerun$price_ratio))
}) |> list_rbind() |>
  mutate(gap_net = scaled_net - rerun_net, gap_pct = gap_net / rerun_net)

write_csv(check, "prototypes/market_environment/output/fee_rerun_check.csv")
print(check, width = Inf)
