puma_reporting_group <- function(puma) {
  puma <- stringr::str_pad(as.character(puma), width = 5, side = "left", pad = "0")
  dplyr::case_when(
    is.na(puma) ~ NA_character_,
    puma %in% sprintf("031%02d", 51:68) ~ "Chicago",
    puma %in% sprintf("031%02d", 1:18) ~ "Suburban Cook",
    puma %in% sprintf("043%02d", 1:7) ~ "DuPage",
    puma %in% c(sprintf("089%02d", 1:4), "09300", sprintf("097%02d", 1:5),
                sprintf("111%02d", 1:2), sprintf("197%02d", 1:5)) ~
      "Kane, Kendall, Lake, McHenry and Will",
    .default = "Rest of Illinois"
  )
}
