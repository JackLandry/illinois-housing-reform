# Refresh only Tacoma's rows in the frozen pooled donor snapshot after expanded_panel.R.
suppressPackageStartupMessages(library(tidyverse))

snapshot_path <- "prototypes/adu_uptake_benchmarks/pooled_donors.tsv.gz"
panel_path <- "data/cache/adu_benchmarks/expanded.rds"
snapshot <- read_tsv(snapshot_path, col_types=cols(tract=col_character(),.default=col_guess()),
                     show_col_types=FALSE)
panel <- readRDS(panel_path) |> filter(city=="Tacoma")
tacoma_tracts <- snapshot |> filter(city=="Tacoma") |> distinct(tract)
replacement <- panel |> semi_join(tacoma_tracts,by="tract") |>
  select(all_of(names(snapshot)))

period_counts <- replacement |> count(tract)
stopifnot(nrow(tacoma_tracts)>0,
          n_distinct(replacement$tract)==nrow(tacoma_tracts),
          nrow(replacement)==5L*nrow(tacoma_tracts),
          all(period_counts$n==5L),
          setequal(replacement$calendar,2019:2023),
          setequal(replacement$phase,1:3),
          sum(replacement$events[replacement$phase==1L])>0,
          sum(replacement$events[replacement$phase==2L])>0,
          !anyDuplicated(replacement[c("city","tract","calendar")]))

updated <- bind_rows(snapshot |> filter(city!="Tacoma"),replacement) |>
  arrange(city,tract,calendar) |> select(all_of(names(snapshot)))
stopifnot(nrow(updated)==nrow(snapshot),
          !anyDuplicated(updated[c("city","tract","calendar")]))
write_tsv(updated,snapshot_path)
print(replacement |> summarise(tracts=n_distinct(tract),events=sum(events),.by=phase))
