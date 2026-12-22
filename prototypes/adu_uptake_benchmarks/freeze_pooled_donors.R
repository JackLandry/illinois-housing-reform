# Optional refresh from the expanded and Wake/Boise research panels, run from repo root.
# Freeze only extra markets. The original six and Illinois are rebuilt by the adu stage.
source("prototypes/adu_uptake_benchmarks/hierarchical_common.R")
extra <- main_data |> filter(source!="Original") |> select(-open_share)
stopifnot(n_distinct(extra$city)==299,!anyNA(extra))
write_tsv(extra,file.path(base,"pooled_donors.tsv.gz"))
