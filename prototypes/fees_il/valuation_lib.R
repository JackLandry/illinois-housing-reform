# valuation_lib.R -- library sourced by build_values.R and validate_values.R: fits local-premium models and scores them.
# Both evaluation and production must fit premiums from training observations only.
# The "current" comparator is the former town/region benchmark in the original holdouts.
keys <- c("county","town","region")
# Targets match the model's town medians and survey-weighted mean rents.
aggregate_local <- function(z,mf) z |>
  summarise(actual=if(mf) weighted.mean(y,w) else median(y),weight=sum(w),.by=all_of(keys))
predict_values <- function(train,old,test,mf) {
  local <- old |> summarise(stock=if(mf) weighted.mean(y,w) else median(y),count=dplyr::n(),.by=all_of(keys))
  fallback <- old |> summarise(ref=if(mf) weighted.mean(y,w) else median(y),.by=region)
  attach_stock <- function(x) x |> left_join(local,by=keys) |> left_join(fallback,by="region") |>
    mutate(stock=if_else(coalesce(count,0L)>=10,stock,ref))
  fit <- attach_stock(train)
  m <- lm(y~stock,fit,weights=w)
  regional_fit <- lm(y~stock+region,fit,weights=w)
  uplift <- weighted.mean(fit$y,fit$w)/weighted.mean(fit$stock,fit$w)
  reg <- train |> summarise(regional=if(mf) weighted.mean(y,w) else median(y),.by=region)
  county_stats <- train |> summarise(cn=dplyr::n(),cv=median(y),.by=county)
  own <- train |> summarise(n=dplyr::n(),v=if(mf) weighted.mean(y,w) else median(y),.by=all_of(keys))
  x <- attach_stock(test) |> left_join(reg,by="region") |> left_join(county_stats,by="county") |>
    left_join(own,by=keys) |> mutate(n=coalesce(n,0L),
      current=case_when(mf~regional,n>=10~v,county!="17031" & cn>=30~cv,TRUE~regional),
      uniform=stock*uplift,linear=predict(m,newdata=pick(everything())),
      adjusted=predict(regional_fit,newdata=pick(everything())),
      blend=(n*coalesce(v,0)+10*adjusted)/(n+10),
      hybrid=if_else(n>=10,v,adjusted))
  stopifnot(all(x$adjusted>0),all(x$linear>0))
  x |> mutate(reference_price=stock) |> pivot_longer(c(current,regional,stock,uniform,linear,adjusted,blend,hybrid),
                    names_to="method",values_to="pred")
}
