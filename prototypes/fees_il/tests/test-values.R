library(testthat)
library(tidyverse)
source(if (file.exists("../valuation_lib.R")) "../valuation_lib.R" else "prototypes/fees_il/valuation_lib.R")

# Ten sales in a, none in e. All locations have older stock.
places <- tibble(county=rep(c("01","02"),each=3), town=letters[1:6],
                 region=rep(c("north","south"),each=3))
old <- places |> mutate(y=100*seq_len(n()), w=1) |> uncount(10)
recent <- places |> mutate(y=c(150,300,400,550,700,860), w=c(1,1,1,2,1,3)) |>
  filter(town!="e") |> uncount(10)

test_that("town blend gives equal weight at ten sales and uses prediction alone at zero", {
  x <- predict_values(recent,old,places,FALSE) |>
    select(town,method,pred) |> pivot_wider(names_from=method,values_from=pred)
  expect_equal(x$blend[x$town=="a"],(150+x$adjusted[x$town=="a"])/2)
  expect_equal(x$blend[x$town=="e"],x$adjusted[x$town=="e"])
})

test_that("rent multiplier weights older rents by recent locations and survey weights", {
  x <- predict_values(recent,old,places,TRUE) |> filter(method=="uniform")
  target <- sum(c(150,300,400,550*2,860*3))/sum(c(100,200,300,400*2,600*3))
  expect_equal(unname(x$pred), target*100*(1:6))
  sparse <- filter(old,town!="e")
  fallback <- predict_values(recent,sparse,places,TRUE) |> filter(method=="uniform",town=="e")
  expect_equal(fallback$reference_price,500)
})
