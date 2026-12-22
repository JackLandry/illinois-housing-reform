# From repository root after expanded_panel.R. No production or app writes.
source("prototypes/adu_uptake_benchmarks/compare_expanded.R")
schemes <- c("uniform","city","state","cap50","cap25")
markets <- filter(panel,state!="CA")
design <- map_dfr(schemes,function(s){
  w <- observation_weights(panel,s)
  ca <- panel$state=="CA"
  tibble(scheme=s,ca_weight=weighted.mean(ca,w),
         ca_events=weighted.mean(ca,w*panel$events))
})
stopifnot(max(abs(design$ca_weight-c(mean(panel$state=="CA"),296/303,1/6,.5,.25)))<1e-8)
tasks <- bind_rows(tibble(kind="full",omit=""),tibble(kind="state",omit=unique(markets$state)),
                   tibble(kind="city",omit=unique(markets$city))) |>
  crossing(scheme=schemes,k=c(5,6))
run_weights <- function(){
  workers <- parallel::makeCluster(4)
  on.exit(parallel::stopCluster(workers))
  parallel::clusterEvalQ(workers,{source("prototypes/adu_uptake_benchmarks/compare_expanded.R");NULL})
  parallel::clusterExport(workers,"tasks")
  rows <- parallel::parLapplyLB(workers,seq_len(nrow(tasks)),function(i){
    j <- tasks[i,]
    fit_one(j$k,j$kind,j$omit,weighting=j$scheme) |> mutate(scheme=j$scheme)
  })
  full <- bind_rows(rows[tasks$kind=="full"])
  cv <- bind_rows(rows[tasks$kind!="full"]) |> mutate(error=1000*abs(actual-predicted)/homes)
  stopifnot(nrow(full)==10,nrow(cv)==140,!anyNA(cv),!anyDuplicated(cv[c("scheme","model","city","holdout")]),
    !any(cv$city %in% excluded_regimes),all(is.finite(full$permits)))
  results <- cv |> group_by(scheme,model,holdout) |> summarise(mae=mean(error),.groups="drop") |>
    pivot_wider(names_from=holdout,values_from=mae,names_prefix="error_") |>
    left_join(full,by=c("scheme","model")) |> left_join(design,by="scheme") |>
    arrange(model,match(scheme,schemes)) |> select(-theta)
  stopifnot(round(results$permits[1])==12118,round(results$permits[6])==5919,
            round(results$permits[8])==4220)
  write_csv(results,paste0(out,"weight_comparison.csv"))
  write_csv(cv,paste0(out,"weight_holdouts.csv"))
  print(results,width=Inf)
}
run_weights()
