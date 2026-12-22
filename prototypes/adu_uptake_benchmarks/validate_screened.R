# Compare on identical seven established-uptake markets, changing one sample at a time.
source("prototypes/adu_uptake_benchmarks/compare_expanded.R")
markets <- filter(panel,state!="CA")
samples <- list(Screened=panel,Without_CA=markets,Before_screen=all_regimes)
policy <- match("Policy",specs)
scores <- imap_dfr(samples,function(d,label){
  map_dfr(c("state","city"),function(kind){
    map_dfr(unique(markets[[kind]]),function(key){
      fit_one(policy,kind,key,sample_panel=d) |> filter(city %in% markets$city)
    })
  }) |> mutate(sample=label,error=abs(actual-predicted)*1000/homes)
})
stopifnot(nrow(scores)==42,!anyNA(scores),!anyDuplicated(scores[c("sample","holdout","city")]))
write_csv(scores,paste0(out,"screened_validation.csv"))
print(scores |> group_by(sample,holdout) |> summarise(mae=mean(error),.groups="drop"))
