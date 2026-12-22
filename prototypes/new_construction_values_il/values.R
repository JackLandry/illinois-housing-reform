# values.R -- shared helpers for run.R, costs.R, fees_il/build_alt_values.R (cleaning and price adjustment).
#   cpi (below) is the table that real24() uses to restate dollars in 2024 terms: price x 315.605 / CPI(year).
#   Example: $300,000 in 2021 -> 300,000 x 315.605 / 278.802 = about $339,600 in 2024 dollars.
#   The CPI source is not documented in this file (labelled "December CPI-U"; 2026 uses November).
# December CPI-U, annual approximation. 2026 uses November, the latest month available.
cpi <- c("2019"=256.974, "2020"=260.474, "2021"=278.802, "2022"=296.797, "2023"=306.746,
         "2024"=315.605, "2025"=324.054, "2026"=336.040)
real24 <- function(x, year) x * 315.605 / unname(cpi[as.character(year)])
pin14 <- function(x) {
  p <- str_remove_all(x, "[- ]")
  if_else(str_detect(p, "^[0-9]{14}$"), p, NA_character_)
}
market <- function(county, city) case_when(
  county == "Cook" & str_to_upper(str_trim(city)) == "CHICAGO" ~ "Chicago",
  county == "Cook" ~ "Suburban Cook",
  county %in% c("DuPage","Kane","Lake","McHenry","Will") ~ "Collar",
  .default = "Other Illinois")
puma_market <- function(label) case_when(
  str_detect(label, "^Chicago City") ~ "Chicago",
  str_detect(label, "^Cook County") ~ "Suburban Cook",
  str_detect(label, "^(DuPage|Kane|Lake|McHenry|Will) County") ~ "Collar",
  .default = "Other Illinois")
size_band <- function(n) case_when(n < 5 ~ "2-4", n < 20 ~ "5-19", n < 100 ~ "20-99", .default = "100+")
wquant <- function(x, w, p) {
  i <- order(x)
  x[i][which(cumsum(w[i]) >= p * sum(w))[1]]
}
local_data <- function(name) {
  x <- read_csv(file.path(raw, name), col_types = cols(.default = "c"))
  stopifnot(nrow(x) > 0, nrow(x) < 50000, nrow(problems(x)) == 0)
  x
}
sales_data <- function(x) {
  stopifnot(!anyDuplicated(x$declaration_id))
  x |> transmute(
    year = as.integer(substr(date_recorded,1,4)), county = line_1_county,
    region = market(county, line_1_city), pin = pin14(line_1_primary_pin),
    type = line_8_current_use, units = as.numeric(line_8_current_number_of),
    new = line_9_new_construction == "true", parcels = as.numeric(line_2_total_parcels),
    price = real24(as.numeric(line_13_net_consideration),year),
    unusual = if_any(starts_with("line_10"), ~ .x == "true") |
      line_9_major_remodeling == "true" | coalesce(.data[["_203_a_line_8_fair_reflection"]] == "false", FALSE),
    usable = !unusual & price > 0 & parcels == 1 &
      (type == "B" | (type == "D" & between(units,2,6)) | (type == "E" & units >= 7)),
    value = if_else(type == "B", price, price / units))
}
commercial_data <- function(x) {
  x |> mutate(across(c(year,yearbuilt,tot_units,finalmarketvalue_unit,finalmarketvalue,
                        caprate,noi,vacancy,aprx_comm_sf), as.numeric),
    pin = pin14(keypin), region = if_else(year == 2024, "Chicago", "Suburban Cook"),
    value = real24(finalmarketvalue_unit,year), size = size_band(tot_units),
    partial = !is.na(permit_partial_demovalue) & permit_partial_demovalue != "0",
    special = str_detect(coalesce(property_type_use,""),"Affordable|Mixed Income|SAP|Senior|Student"),
    mixed = str_detect(coalesce(property_type_use,""),"Mixed Use") | coalesce(aprx_comm_sf > 0,FALSE),
    plausible = str_detect(sheet,"Multifamily") & year %in% 2023:2024 & yearbuilt < year &
      !is.na(pin) & tot_units >= 7 & value > 0 &
      abs(finalmarketvalue_unit * tot_units / finalmarketvalue - 1) < .02,
    cohort = case_when(special ~ "Special", partial ~ "Partial flag", mixed ~ "Mixed use",
                       .default = "Residential proxy"))
}
read_housing <- function(y) {
  zip <- file.path(raw, paste0("housing", y, ".zip"))
  used <- c("PUMA","ADJHSG","WGTP","TEN","BLD","YRBLT","RNTP","VALP","BDSP",
            "FYRBLTP","FRNTP",paste0("WGTP",1:80))
  x <- read_csv(unz(zip, "psam_h17.csv"), col_select = all_of(used), col_types = cols(.default = "d"))
  stopifnot(nrow(problems(x)) == 0)
  x |> filter(between(YRBLT, 2020, y), between(BLD,2,9), WGTP > 0) |>
    mutate(year = y, rent = real24(RNTP * ADJHSG / 1e6, year),
           owner = real24(VALP,year),
           size = case_when(BLD <= 3 ~ "1", BLD <= 5 ~ "2-4", BLD <= 7 ~ "5-19", .default = "20+"))
}
# Vary each year's replicate weights separately, retaining all other years.
weighted_stats <- function(d) {
  m <- weighted.mean(d$x,d$WGTP)
  variance <- split(d,d$year) |> map_dbl(function(z) {
    wr <- as.matrix(z[paste0("WGTP",1:80)])
    change <- as.numeric(crossprod(z$x - m,wr - z$WGTP))
    denom <- sum(d$WGTP) + colSums(wr) - sum(z$WGTP)
    4 / 80 * sum((change / denom)^2)
  }) |> sum()
  tibble(n=nrow(d), mean=m, median=wquant(d$x,d$WGTP,.5), se=sqrt(variance),
         bedrooms=weighted.mean(d$BDSP,d$WGTP,na.rm=TRUE))
}
rent_value <- function(rent, cap, tax, vacancy=.05, expenses=.24)
  rent * 12 * (1 - vacancy) * (1 - expenses) / (cap + tax)

# One row per parcel of each recently built Cook apartment building. Prefer the latest record with a unit count.
building_parcels <- function(cook) {
  cook |> filter(yearbuilt >= 2018) |>
    mutate(tot_units = if_else(coalesce(tot_units,0) > 0, tot_units, NA_real_),
           special = special | str_detect(sheet,"Class9|Affordable"),
           cohort = if_else(special,"Special",cohort)) |>
    arrange(is.na(tot_units), desc(year)) |> distinct(pin,.keep_all=TRUE) |>
    mutate(parcel = str_extract_all(pins,"[0-9]{2}-[0-9]{2}-[0-9]{3}-[0-9]{3}-[0-9]{4}"),
           assessed_parcels = lengths(parcel)) |>
    select(building=pin,parcel,assessed_parcels,assessed=year,built=yearbuilt,tot_units,
           assessor=value,plausible,cohort) |>
    unnest(parcel) |> distinct(building,parcel,.keep_all=TRUE) |>
    filter(n() == 1,.by=parcel)
}
# A deed lists one parcel and a parcel count. Accept it as a whole-building sale only if its units
# agree with the assessor within 10%, or, when either unit count is missing, its parcel count agrees.
building_sales <- function(x, buildings) {
  x |> transmute(id=declaration_id, year=as.integer(substr(date_recorded,1,4)),
      region=market(line_1_county,line_1_city), parcel=line_1_primary_pin,
      parcels=as.numeric(line_2_total_parcels), use=line_8_current_use,
      deed_units=na_if(as.numeric(line_8_current_number_of),0),
      price=real24(as.numeric(line_13_net_consideration),year),
      unusual=if_any(starts_with("line_10"), ~ coalesce(.x == "true",FALSE)) |
        coalesce(line_9_major_remodeling == "true",FALSE) |
        coalesce(.data[["_203_a_line_8_fair_reflection"]] == "false",FALSE)) |>
    inner_join(buildings,by="parcel",relationship="many-to-one") |>
    mutate(deed_units=if_else(use == "E",deed_units,NA_real_),
      units=coalesce(tot_units,deed_units), value=price/units,
      sold=coalesce(price > 0,FALSE), arms=sold & !unusual, after=arms & year > built,
      whole=after & coalesce(if_else(is.na(tot_units) | is.na(deed_units),
        parcels == assessed_parcels, abs(deed_units/tot_units-1) <= .1),FALSE),
      usable=whole & coalesce(units >= 7 & between(value,25000,2000000),FALSE),
      group=case_when(use == "E" ~ "Apartment", use %in% c("F","G","H","K") ~ "Other commercial",
                      .default="Excluded"))
}
