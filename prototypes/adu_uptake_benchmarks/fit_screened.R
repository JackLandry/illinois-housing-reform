# Selected expanded ADU model. Run from repository root after expanded_panel.R.
source("prototypes/adu_uptake_benchmarks/compare_expanded.R")
policy <- match("Policy",specs)
selected <- fit_one(policy)
stopifnot(selected$markets==n_distinct(panel$city), selected$events==sum(panel$events),
          !any(excluded_regimes %in% panel$city))
annual <- tibble(year=1:5,share=c(selected$Y1,selected$Y2,1,1,1),
                 permits=(selected$gross-selected$deduction)*share,
                 completions=map_dbl(year,function(i)sum(rev(permits[1:i])*lag_share[1:i])))
stopifnot(abs(sum(annual$permits)-selected$permits)<1e-6,
          abs(sum(annual$completions)-selected$completions)<1e-6)
# Refit the same specification, including year and state terms, for each omission.
# Without North Carolina no first-year coefficient can be estimated. Keep the
# selected first-year factor for that sensitivity only.
sensitivity <- map_dfr(sort(unique(panel$state)),function(s){
  sample <- filter(panel,state!=s)
  fit_one(policy,sample_panel=sample,first_fallback=selected$Y1) |> mutate(omitted=s)
})
results <- bind_rows(mutate(selected,omitted="None"),sensitivity)
write_csv(results,paste0(out,"screened_policy.csv"))
write_csv(annual,paste0(out,"screened_annual.csv"))
print(select(results,omitted,markets,events,permits,completions,log_value))
print(annual)
