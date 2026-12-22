transit_thresholds <- seq(10, 40, 5)
transit_commute <- function() {
  read_delim(pipe("unzip -p data/raw/acs/acs5_2024_table_based/5YRData.zip data/prt01/prod/sumfile_new/output/2024/5YRData/acsdt5y2024-b08301.dat"),
    delim = "|", col_select = c(GEO_ID, B08301_E001, B08301_E010, B08301_E021),
    col_types = cols(.default = "c"), progress = FALSE) |>
    filter(str_starts(GEO_ID, "1400000US17")) |>
    transmute(tract = str_sub(GEO_ID, -11), commuters = as.numeric(B08301_E001) - as.numeric(B08301_E021),
              riders = as.numeric(B08301_E010))
}
