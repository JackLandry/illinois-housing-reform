library(testthat)
suppressPackageStartupMessages(library(tidyverse))
source(if(file.exists("../values.R")) "../values.R" else "prototypes/new_construction_values_il/values.R")

test_that("county, city and survey geographies use the same buckets", {
  expect_equal(market(c("Cook","Cook","Will","Adams"),c(" Chicago ","Oak Park","Joliet","Quincy")),
               puma_market(c("Chicago City","Cook County","Will County","Adams County")))
  expect_equal(puma_market("Williamson, Jackson, Franklin & Perry Counties PUMA"),"Other Illinois")
  expect_equal(pin14(c("01-22-333-444-0000","bad")), c("01223334440000",NA_character_))
})
test_that("sales screens retain whole, single-parcel transactions and honor unit counts", {
  d <- tibble(declaration_id=as.character(1:6), date_recorded="2024-05-01",line_1_county="Cook",
    line_1_city="Chicago",line_1_primary_pin="01223334440000",line_2_total_parcels=c(1,1,1,1,2,1),
    line_8_current_use=c("B","D","E","D","B","E"),line_8_current_number_of=c(0,3,12,8,0,8),
    line_9_new_construction="true",line_9_major_remodeling="false",
    line_10b_sale_between_related=c(rep("false",5),"true"),line_13_net_consideration=600000)
  d[["_203_a_line_8_fair_reflection"]] <- NA_character_
  z <- sales_data(d)
  expect_equal(z$usable,rep(c(TRUE,FALSE),each=3))
  expect_equal(z$value[1:3], c(600000,200000,50000))
  expect_error(sales_data(bind_rows(d,d)))
})
test_that("income method separates property taxes and uses annual rent", {
  expect_equal(rent_value(2000,.06,.02), 2000*12*.95*.76/.08)
  expect_equal(real24(315605,2024),315605)
  expect_gt(real24(100,2021),100)
})
test_that("building weights and replicate weights are applied", {
  expect_equal(wquant(c(100,200,300),c(8,1,1),.5),100)
  d <- tibble(x=c(100,200),WGTP=c(1,3),year=c(2022,2023),BDSP=1)
  for (k in 1:80) d[[paste0("WGTP",k)]] <- d$WGTP
  expect_equal(weighted_stats(d)$mean,175)
  expect_equal(weighted_stats(d)$se,0)
  d$WGTP1[1] <- 2
  expect_equal(weighted_stats(d)$se,15*sqrt(4/80))
})
test_that("valuation cohort guards against missing units and double-counted commercial income", {
  z <- tibble(year=2024,yearbuilt=c(2023,2023,2024,2023,2023),sheet="Multifamily",keypin="01223334440000",
    tot_units=c(10,0,10,10,10),finalmarketvalue_unit=200000,finalmarketvalue=2000000,
    noi=100000,caprate=.05,vacancy=.05,aprx_comm_sf=c(0,0,0,500,500),
    permit_partial_demovalue=NA_character_,property_type_use=c("Market","Market","Market","Market","Affordable"))
  x <- commercial_data(z)
  expect_equal(x$plausible,c(TRUE,FALSE,FALSE,TRUE,TRUE))
  expect_equal(x$cohort[c(1,4,5)], c("Residential proxy","Mixed use","Special"))
})
test_that("building sales match any parcel but must cover the whole building", {
  pins <- c("01-01-101-001-0000","01-01-101-002-0000")
  cook <- tibble(pin=c("a","a","b"),year=c(2025,2024,2022),yearbuilt=2020,tot_units=c(0,20,NA),
    pins=c(rep(paste(pins,collapse=", "),2),"01-01-101-003-0000"),sheet="Multifamily",special=FALSE,
    cohort="Residential proxy",value=2e5,plausible=TRUE)
  b <- building_parcels(cook)
  expect_equal(b$tot_units[b$building=="a"],c(20,20))
  d <- tibble(declaration_id=as.character(1:7),date_recorded=c(rep("2024-05-01",6),"2020-05-01"),
    line_1_county="Cook",line_1_city="Chicago",
    line_1_primary_pin=c(pins[2],pins[1],pins[1],pins[1],rep("01-01-101-003-0000",2),pins[1]),
    line_2_total_parcels=c(5,5,2,3,1,2,2),line_8_current_use=c("E","E","K","K","E","E","E"),
    line_8_current_number_of=c(21,40,0,0,10,10,20),line_9_major_remodeling="false",
    line_10b_sale_between_related="false",line_13_net_consideration=4e6)
  d[["_203_a_line_8_fair_reflection"]] <- NA_character_
  z <- building_sales(d,b)
  # Units agree, units conflict, parcels agree, parcels conflict, deed units only (twice), sold in build year
  expect_equal(z$usable,c(TRUE,FALSE,TRUE,FALSE,TRUE,FALSE,FALSE))
  expect_equal(z$value[c(1,5)],c(200000,400000))
})
