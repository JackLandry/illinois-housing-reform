# Refit with and without Chicago under the same Illinois scoring assumptions.
source("prototypes/adu_uptake_benchmarks/compare_expanded.R")
panel <- all_regimes # Reproduce the historical unscreened comparison.
run_set <- function() map_dfr(2:8,fit_one)
with_chicago <- run_set()
panel <- filter(panel,city!="Chicago")
without_chicago <- run_set()
comparison <- inner_join(with_chicago,without_chicago,by="model",suffix=c("_with","_without")) |>
  select(model,starts_with("permits"),starts_with("completions"),starts_with("log_value"))
print(comparison,width=Inf)
write_csv(comparison,paste0(out,"chicago_influence.csv"))

panel <- all_regimes
rates <- panel |> filter(phase==3) |> group_by(city,state,source) |>
  summarise(events=sum(events),home_years=sum(sf_homes_elig),
            rate=1000*events/home_years,.groups="drop")
write_csv(rates,paste0(out,"regime_rates.csv"))
narrow <- excluded_regimes
full_panel <- panel
by_regime <- map_dfr(c(as.list(narrow),list(narrow)),function(drop){
  map_dfr(c(2,5),fit_one,sample_panel=filter(full_panel,!city %in% drop)) |>
    mutate(omitted=paste(drop,collapse=" / "))
})
print(select(by_regime,omitted,model,permits,completions))
write_csv(by_regime,paste0(out,"regime_sensitivity.csv"))
