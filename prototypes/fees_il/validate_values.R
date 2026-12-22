# validate_values.R -- OPTIONAL check (not in stage_fees): holdout test of the value method against the former benchmark.
#   Sources build_values.R and run_fees.R (sys.source), so it needs all their inputs. Changes no model output.
# Run from the repository root. "current" in historical comparisons means the pre-blend benchmark.
source("prototypes/fees_il/build_values.R")
model <- new.env()
sys.source("prototypes/fees_il/run_fees.R",model)
d <- model$previous
run <- model$run
out <- model$out
validate <- function(z,old,mf) {
  last <- 2023
  future <- predict_values(filter(z,year<=last),filter(old,year<=last),
                           aggregate_local(filter(z,year>last),mf),mf)
  # Chicago alone defines its SF region, so it has no region-only geographic holdout.
  areas <- aggregate_local(z,mf) |> filter(mf | region!="Chicago") |>
    arrange(region,county,town) |> mutate(fold=sample(rep_len(1:5,n())),.by=region)
  spatial <- map(1:5,function(i) {
    test <- filter(areas,fold==i)
    predict_values(anti_join(z,test,by=keys),old,test,mf)
  }) |> list_rbind()
  bind_rows(time=future,geography=spatial,.id="test") |>
    mutate(type=if(mf) "apartments" else "houses",
           error=abs(pred-actual),fee_error=25000*100*abs(1/pred-1/actual)/
             if(mf) rent_value(1,a$cap_rate,.022) else 1)
}
set.seed(1712)
results <- bind_rows(validate(sf,resales,FALSE),validate(apt,older,TRUE))
scores <- results |> summarise(areas=n(),mae=weighted.mean(error,weight),
  fee_pp=weighted.mean(fee_error,weight),bias=weighted.mean(pred-actual,weight),
  .by=c(type,test,method)) |> arrange(type,test,fee_pp)
print(scores,n=Inf)
write_csv(scores,file.path(out,"value_holdouts.csv"))

scenario <- function(house,apartment) {
  x <- d |> left_join(filter(sf_values,method==house) |> select(county,h=price),by="county") |>
    left_join(filter(ap_values,method==apartment) |> select(county,r=price),by="county") |>
    mutate(value=case_when(type=="single" & house!="current" & base>0~h,
                           type=="multi" & apartment!="current" & base>0~r,TRUE~value))
  stopifnot(all(x$value[x$base>0]>0))
  run(x) |> summarise(house=house,apartment=apartment,single=sum(net[type=="single"]),
                      multi=sum(net[type=="multi"]),total=sum(net))
}
cases <- bind_rows(map(unique(sf_values$method),\(m) scenario(m,"current")),
                   map(c("regional","stock","uniform","linear","adjusted","blend"),\(m) scenario("current",m)),
                   scenario("blend","uniform"),scenario("blend","linear")) |>
  mutate(change=total-total[house=="current" & apartment=="current"])
stopifnot(near(cases$total[cases$house=="blend" & cases$apartment=="uniform"],model$total$net,tol=1e-6))
print(cases,n=Inf)
write_csv(cases,file.path(out,"value_scenarios.csv"))

for (mf in c(FALSE,TRUE)) {
  z <- if(mf) apt else sf
  old <- if(mf) older else resales
  pred <- predict_values(z,old,aggregate_local(z,mf),mf)
  print(filter(pred,method=="uniform") |> summarise(mult=first(pred/reference_price)))
  early <- predict_values(filter(z,year<=2022),filter(old,year<=2022),
    aggregate_local(filter(z,year==2023),mf),mf)
  print(early |> summarise(mae=weighted.mean(abs(actual-pred),weight),
    pp=2500000*weighted.mean(abs(1/actual-1/pred),weight)/(if(mf) rent_value(1,a$cap_rate,.022) else 1),.by=method))
}
diagnostic <- predict_values(sf,resales,towns,FALSE) |> filter(method=="blend")
print(diagnostic |> summarise(min=min(pred),permits=sum(units),low=sum(units*(pred<200000)),.by=region))
print(diagnostic |> arrange(pred) |> select(town,region,n,reference_price,pred,units) |> head())
print(sf_values |> filter(method=="blend") |> arrange(price) |> head())
floored <- diagnostic |> summarise(price=weighted.mean(pmax(pred,200000),units),.by=county) |>
  mutate(method="floor_test")
sf_values <- bind_rows(sf_values,floored)
print(scenario("floor_test","current"))
