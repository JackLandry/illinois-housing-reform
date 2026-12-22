# Shared by the benchmark script and the small fixture tests.
vars <- c("log_value", "owner_share", "share_sf_detached", "share_ba_plus", "median_yr_built", "share_no_vehicle")
pilot_years <- 2022:2025

# Normalize parcel/site keys across formatting differences (e.g., dashed vs plain PINs).
normalize_site_id <- function(x, fallback = NULL) {
  k <- gsub("[^0-9A-Za-z]", "", as.character(x))
  k[is.na(x)] <- ""
  if (!is.null(fallback)) {
    fb <- as.character(fallback)
    fb[is.na(fb)] <- ""
    use_fb <- !nzchar(k) & nzchar(fb)
    k[use_fb] <- fb[use_fb]
  }
  k
}

parse_ms_date <- function(x) {
  if (inherits(x, "Date")) return(x)
  if (is.numeric(x) || is.integer(x)) {
    return(as.Date(as.POSIXct(x / 1000, origin = "1970-01-01", tz = "UTC")))
  }
  as.Date(x)
}

anniversary_period <- function(dates, effective_date, n = 5L) {
  dates <- parse_ms_date(dates)
  start <- parse_ms_date(effective_date)
  stopifnot(length(start) == 1L, !is.na(start), length(n) == 1L, n >= 1L, n == as.integer(n))
  boundaries <- seq(start, by = "year", length.out = as.integer(n) + 1L)
  period <- findInterval(dates, boundaries)
  as.integer(ifelse(!is.na(dates) & period >= 1L & period <= n, period, NA_integer_))
}

check_in_polygon <- function(dt, x_col, y_col, poly_sf, crs_in = 4326) {
  has_xy <- is.finite(dt[[x_col]]) & is.finite(dt[[y_col]])
  inside <- rep(NA, nrow(dt))
  if (!is.null(poly_sf) && any(has_xy)) {
    pts <- sf::st_transform(sf::st_as_sf(dt[has_xy], coords = c(x_col, y_col), crs = crs_in), sf::st_crs(poly_sf))
    inside[has_xy] <- lengths(sf::st_intersects(pts, poly_sf)) > 0L
  } else if (is.null(poly_sf)) {
    inside[has_xy] <- TRUE
  }
  list(has_xy = has_xy, in_city = inside)
}

norm_addr <- function(x) {
  k <- gsub("[^0-9A-Z]", "", toupper(trimws(as.character(x))))
  k[is.na(x)] <- ""
  k
}

classify_new_home_method <- function(same_permit, sfd_diff_days) {
  if (length(same_permit) == 1L) same_permit <- rep(same_permit, length(sfd_diff_days))
  fifelse(
    same_permit, "same_permit_sfd",
    fifelse(
      !is.na(sfd_diff_days) & sfd_diff_days <= 180L, "parcel_match_180d",
      fifelse(
        !is.na(sfd_diff_days) & sfd_diff_days <= 365L, "parcel_match_365d",
        "description_new_sfr"
      )
    )
  )
}

portland_new_houses <- function(sfd_export) {
  d <- copy(sfd_export)
  d[, `:=`(
    house_date = parse_ms_date(ISSUEDATE),
    site_id = normalize_site_id(PROPGISID1, PROPERTYRO),
    desc_clean = gsub("[\r\n]+", " ", fifelse(is.na(FOLDER_DES), "", FOLDER_DES)),
    is_rev = (!is.na(REV) & nzchar(trimws(as.character(REV)))) | grepl("-REV-", FOLDERNUMB, ignore.case = TRUE),
    is_adu_flag = tolower(as.character(IS_ADU)) == "true"
  )]
  # Older standalone ADUs were sometimes coded under NEWTYPE = 'Single Family Dwelling' with 1 unit.
  d[, is_standalone_adu := is_adu_flag & (is.na(NEW_UNITS) | NEW_UNITS <= 1L) &
      grepl("ACCESSORY\\s+DWELLING|\\bADU\\b", desc_clean, ignore.case = TRUE) &
      !grepl("SINGLE\\s+FAMILY|\\bNSFR\\b|\\bNFSR\\b|\\bSFR\\b", desc_clean, ignore.case = TRUE)]
  d[, is_negated_adu := grepl("NOT\\s+AN\\s+ADU|NO\\s+ADU\\b", desc_clean, ignore.case = TRUE)]
  d[, same_permit := !is_negated_adu & !is_standalone_adu &
      ((is_adu_flag & !is.na(NEW_UNITS) & NEW_UNITS >= 2L) |
       (is_adu_flag & grepl("SINGLE\\s+FAMILY|\\bNSFR\\b|\\bNFSR\\b|\\bSFR\\b", desc_clean, ignore.case = TRUE)) |
       grepl("\\b(W/|WITH)\\s*(DET\\.?\\s*|DETACHED\\s*|ATTACHED\\s*|BASEMENT\\s*)?(ADU|ACCESSORY\\s+DWELLING)|\\bADU\\s+IN\\s+BASEMENT|\\bWITH\\s+2ND\\s+STORY\\s+ADU|\\bBASEMENT\\s+ADU|\\bATTACHED\\s+\\d*\\s*ADU",
             desc_clean, ignore.case = TRUE))]
  d[PDXBND == "YES" & STATUS %in% c("Final", "Issued", "Under Inspection") &
      !is_rev & !is_standalone_adu & NEWCLASS %in% c("New Construction", "Replacement") &
      nzchar(site_id) & !is.na(house_date)]
}

raleigh_new_houses <- function(sfd_export, adu_export = NULL) {
  d <- copy(sfd_export)
  d[, `:=`(
    house_date = parse_ms_date(issueddate),
    site_id = normalize_site_id(pin),
    desc_clean = gsub("[\r\n]+", " ", fifelse(is.na(proposedworkdescription), "", proposedworkdescription)),
    adu_tag = fifelse(is.na(adu_type), "", trimws(as.character(adu_type)))
  )]
  adu_pnums <- if (!is.null(adu_export)) as.character(adu_export$permitnum) else character(0)
  d[, is_new_house_text := grepl("\\bnew\\s+(single\\s+family|sfd|construction.*single-family)", desc_clean, ignore.case = TRUE)]
  d[, is_standalone_adu := (nzchar(adu_tag) | permitnum %in% adu_pnums |
                              grepl("^Accessory Dwelling Unit|^Pool Cabana ADU|^New Detached Garage & 2nd Floor ADU|^Add new detached ADU",
                                    desc_clean, ignore.case = TRUE)) & !is_new_house_text]
  d[, same_permit := !is_standalone_adu & nzchar(adu_tag) & is_new_house_text &
      !grepl("applied for separately|permitted separately|separate permit|does not include adu", desc_clean, ignore.case = TRUE)]
  d[jurisdiction_inout_ral == "Inside City Limits" &
      statuscurrentmapped %in% c("Permit Finaled", "Permit Issued") &
      !is_standalone_adu & nzchar(site_id) & !is.na(house_date)]
}

seattle_new_houses <- function(sfd_export) {
  d <- copy(sfd_export)
  if ("source_layer" %in% names(d)) setorder(d, source_layer, PRMT_NR)
  d <- d[!duplicated(PRMT_NR)]
  d[, `:=`(
    house_date = parse_ms_date(ISS_DATE),
    dev_key = normalize_site_id(DEVSITE_ID),
    addr_key = norm_addr(ADDRESS),
    desc_clean = gsub("[\r\n]+", " ", fifelse(is.na(COMMENTS), "", COMMENTS))
  )]
  d[, site_id := fifelse(nzchar(dev_key), paste0("DEV_", dev_key),
                         fifelse(nzchar(addr_key), paste0("ADR_", addr_key), ""))]
  d[, is_neg_adu := grepl("not\\s+an\\s+adu|no\\s+adu\\b|without\\s+adu", desc_clean, ignore.case = TRUE)]
  d[, desc_mentions_adu := !is_neg_adu &
      grepl("with\\s+(an?\\s+)?(attached|detached)\\s+accessory\\s+dwelling|with\\s+(a?dadu|aadu|adu)|\\b(dadus?|aadus?)\\b",
            desc_clean, ignore.case = TRUE)]
  d[nzchar(site_id) & !is.na(house_date)]
}

minneapolis_new_houses <- function(sfd_export) {
  d <- copy(sfd_export)
  d[, `:=`(
    house_date = parse_ms_date(issueDate),
    site_id = normalize_site_id(APN),
    comm = gsub("[\r\n]+", " ", fifelse(is.na(comments), "", comments))
  )]
  d[, is_neg_adu := grepl("no request received|not an adu|no adu\\b", comm, ignore.case = TRUE)]
  d[, same_permit := !is_neg_adu & grepl("\\bADU\\b|accessory\\s+dwelling", comm, ignore.case = TRUE)]
  d[!status %in% c("Expired", "Cancelled") & nzchar(site_id) & !is.na(house_date)]
}

raleigh_permits <- function(export, sfd_export = NULL, non_sf_export = NULL, years = 2021:2025, sfd_window_days = 365L) {
  # The city also issues permits outside its limits. Rental intent is immaterial.
  d <- copy(export)[issueddate_yr %in% years & jurisdiction_inout_ral == "Inside City Limits" &
                      is.finite(X) & is.finite(Y)]
  d[, `:=`(
    adu_date = as.Date(substr(issueddate, 1, 10)),
    site_id = normalize_site_id(pin),
    desc_clean = if ("proposedworkdescription" %in% names(d)) gsub("[\r\n]+", " ", fifelse(is.na(proposedworkdescription), "", proposedworkdescription)) else rep("", nrow(d))
  )]
  clu_code <- if ("censuslandusecode" %in% names(d)) suppressWarnings(as.integer(d$censuslandusecode)) else rep(NA_integer_, nrow(d))
  clu_txt <- if ("censuslanduse" %in% names(d)) fifelse(is.na(d$censuslanduse), "", as.character(d$censuslanduse)) else rep("", nrow(d))
  d[, is_non_construction := grepl("change\\s*\\(\\d+\\)\\s*window\\s*panes", desc_clean, ignore.case = TRUE)]
  d[, is_non_sf_host := (clu_code %in% c(103L, 104L, 105L)) |
      grepl("DUPLEX|TWO FAMILY|TOWNHOUSE|TOWNHOME|MULTI", clu_txt, ignore.case = TRUE) |
      grepl("\\bduplex\\b|\\btownh(ome|ouse)\\b|\\btriplex\\b|\\bfourplex\\b|\\bmulti[- ]?family\\b|\\b2[- ]?unit\\s+adu\\b|stacked\\s+double\\s+adu",
            desc_clean, ignore.case = TRUE)]
  if (!is.null(non_sf_export) && nrow(non_sf_export) > 0L) {
    nsf <- copy(non_sf_export)
    nsf_ok <- rep(TRUE, nrow(nsf))
    if ("jurisdiction_inout_ral" %in% names(nsf)) nsf_ok <- nsf_ok & (nsf$jurisdiction_inout_ral == "Inside City Limits")
    if ("statuscurrentmapped" %in% names(nsf)) nsf_ok <- nsf_ok & (nsf$statuscurrentmapped %in% c("Permit Issued", "Permit Finaled"))
    nsf_pins <- unique(normalize_site_id(nsf[nsf_ok]$pin))
    nsf_pins <- nsf_pins[nzchar(nsf_pins)]
    d[, is_non_sf_host := is_non_sf_host | (nzchar(site_id) & site_id %in% nsf_pins)]
  }

  if (is.null(sfd_export)) {
    d[, `:=`(same_permit_sfd = FALSE, sfd_diff_days = NA_integer_, is_new_primary_180 = FALSE,
             is_new_primary_365 = FALSE, is_new_primary = FALSE)]
  } else {
    houses <- raleigh_new_houses(sfd_export, export)
    m <- merge(d[nzchar(site_id), .(permitnum, site_id, adu_date)],
               houses[, .(site_id, house_date)], by = "site_id", allow.cartesian = TRUE)
    m[, diff_days := abs(as.integer(adu_date - house_date))]
    min_diff <- m[, .(sfd_diff_days = min(diff_days)), by = permitnum]
    d[min_diff, on = "permitnum", sfd_diff_days := i.sfd_diff_days]
    d[, same_permit_sfd := permitnum %in% houses$permitnum]
    d[, is_new_primary_180 := same_permit_sfd | (!is.na(sfd_diff_days) & sfd_diff_days <= 180L)]
    d[, is_new_primary_365 := same_permit_sfd | (!is.na(sfd_diff_days) & sfd_diff_days <= 365L)]
    d[, is_new_primary := same_permit_sfd | (!is.na(sfd_diff_days) & sfd_diff_days <= sfd_window_days)]
  }

  d[, base_ok := !is_non_construction & !is_non_sf_host & !is_new_primary]
  setorder(d, adu_date, permitnum)
  d[, dup_site := FALSE]
  d[base_ok == TRUE & nzchar(site_id), dup_site := duplicated(site_id)]
  d[, new_home_ok := !is_non_construction & !is_non_sf_host & is_new_primary]
  d[, dup_site_nh := FALSE]
  d[new_home_ok == TRUE & nzchar(site_id), dup_site_nh := duplicated(site_id)]
  d[, new_home_method := fifelse(new_home_ok, classify_new_home_method(same_permit_sfd, sfd_diff_days), "existing_home")]
  out <- d[base_ok & !dup_site]
  setattr(out, "screen", list(
    pre_screen = d,
    new_home_adus = d[new_home_ok & !dup_site_nh],
    non_sf_excluded = d[is_non_sf_host == TRUE, .N],
    non_construction_excluded = d[!is_non_sf_host & is_non_construction == TRUE, .N],
    dup_site_excluded = d[base_ok == TRUE & dup_site == TRUE, .N],
    excluded_180 = d[!is_non_sf_host & !is_non_construction & is_new_primary_180 == TRUE, .N],
    excluded_365 = d[!is_non_sf_host & !is_non_construction & is_new_primary_365 == TRUE, .N],
    excluded = d[!is_non_sf_host & !is_non_construction & is_new_primary == TRUE, .N]
  ))
  out
}

portland_permits <- function(export, sfd_export = NULL, years = 2018:2025, sfd_window_days = 365L) {
  # Look up locations across the full export, including permits outside the fit window.
  d <- copy(export)
  d[, located := is.finite(OR_STP_X) & is.finite(OR_STP_Y) &
      OR_STP_X > 0 & OR_STP_X < 1e7 & OR_STP_Y > 0 & OR_STP_Y < 1e7]
  lookup <- unique(d[located & !is.na(TAXLOT_STATE_ID) & nzchar(trimws(TAXLOT_STATE_ID)),
                     .(TAXLOT_STATE_ID, OR_STP_X, OR_STP_Y)])
  lookup <- lookup[, if (.N == 1L) .SD, by = TAXLOT_STATE_ID]

  d[, iss_yr := as.integer(substr(ISSUED_DATE, 1, 4))]
  d <- d[iss_yr %in% years & PERMIT_STATUS %in% c("Final", "Issued", "Under Inspection") &
           !grepl("3 or more units|townhouse|row\\s*house", SUB_TYPE, ignore.case = TRUE) & NEW_UNIT_COUNT >= 1]
  d[, revision := grepl("-REV-", APPLICATION, ignore.case = TRUE)]
  revisions <- d[, sum(revision)]
  d <- d[revision == FALSE]
  stopifnot(!anyNA(d$APPLICATION), !anyDuplicated(d$APPLICATION))
  missing <- d[located == FALSE]
  missing[lookup, on = "TAXLOT_STATE_ID", `:=`(OR_STP_X = i.OR_STP_X, OR_STP_Y = i.OR_STP_Y, located = TRUE)]
  combined <- rbind(d[located == TRUE], missing[located == TRUE])
  combined[, `:=`(
    adu_date = as.Date(substr(ISSUED_DATE, 1, 10)),
    site_id = normalize_site_id(TAXLOT_STATE_ID),
    app_short = sub("^20(\\d{2}-)", "\\1", APPLICATION),
    desc_clean = if ("FOLDER_DESCRIPTION" %in% names(combined)) gsub("[\r\n]+", " ", fifelse(is.na(FOLDER_DESCRIPTION), "", FOLDER_DESCRIPTION)) else rep("", nrow(combined))
  )]
  combined[, is_non_sf_host := grepl(
    "\\bduplex\\b|\\btriplex\\b|\\bfourplex\\b|\\bmulti[- ]?family\\b|\\bmultifamily\\b|\\btownh(ome|ouse)\\b|\\brow\\s*house\\b|2\\s+existing\\s+houses",
    paste(SUB_TYPE, desc_clean), ignore.case = TRUE
  )]
  combined[, desc_new_sfr := grepl("\\bnsfr\\b|see\\s+primary\\s+dwelling", desc_clean, ignore.case = TRUE)]

  if (is.null(sfd_export)) {
    combined[, `:=`(same_permit_sfd = FALSE, sfd_diff_days = NA_integer_,
                    is_new_primary_180 = desc_new_sfr, is_new_primary_365 = desc_new_sfr,
                    is_new_primary = desc_new_sfr)]
  } else {
    houses <- portland_new_houses(sfd_export)
    m <- merge(combined[nzchar(site_id), .(APPLICATION, site_id, adu_date)],
               houses[, .(site_id, house_date)], by = "site_id", allow.cartesian = TRUE)
    m[, diff_days := abs(as.integer(adu_date - house_date))]
    min_diff <- m[, .(sfd_diff_days = min(diff_days)), by = APPLICATION]
    combined[min_diff, on = "APPLICATION", sfd_diff_days := i.sfd_diff_days]
    combined[, same_permit_sfd := (app_short %in% houses$FOLDERNUMB) | (APPLICATION %in% houses$FOLDERNUMB)]
    combined[, is_new_primary_180 := same_permit_sfd | desc_new_sfr | (!is.na(sfd_diff_days) & sfd_diff_days <= 180L)]
    combined[, is_new_primary_365 := same_permit_sfd | desc_new_sfr | (!is.na(sfd_diff_days) & sfd_diff_days <= 365L)]
    combined[, is_new_primary := same_permit_sfd | desc_new_sfr | (!is.na(sfd_diff_days) & sfd_diff_days <= sfd_window_days)]
  }

  combined[, base_ok := !is_non_sf_host & !is_new_primary]
  setorder(combined, adu_date, APPLICATION)
  combined[, dup_site := FALSE]
  combined[base_ok == TRUE & nzchar(site_id), dup_site := duplicated(site_id)]
  combined[, new_home_ok := !is_non_sf_host & is_new_primary]
  combined[, dup_site_nh := FALSE]
  combined[new_home_ok == TRUE & nzchar(site_id), dup_site_nh := duplicated(site_id)]
  combined[, new_home_method := fifelse(new_home_ok, classify_new_home_method(same_permit_sfd, sfd_diff_days), "existing_home")]

  list(
    data = combined[base_ok & !dup_site],
    new_home_adus = combined[new_home_ok & !dup_site_nh],
    pre_screen = combined,
    revisions = revisions,
    recovered = sum(missing$located),
    unresolved = sum(!missing$located),
    non_sf_excluded = combined[is_non_sf_host == TRUE, .N],
    dup_site_excluded = combined[base_ok == TRUE & dup_site == TRUE, .N],
    same_permit_excluded = combined[same_permit_sfd == TRUE, .N],
    new_house_excluded_180 = combined[!is_non_sf_host & is_new_primary_180 == TRUE, .N],
    new_house_excluded_365 = combined[!is_non_sf_host & is_new_primary_365 == TRUE, .N],
    new_house_excluded = combined[!is_non_sf_host & is_new_primary == TRUE, .N]
  )
}

seattle_permits <- function(dadu_export, aadu_export, sfd_export = NULL, years = 2020:2025, sfd_window_days = 365L) {
  norm_sea_cols <- function(dt, kind) {
    x <- copy(as.data.table(dt))
    setnames(x, make.names(names(x)))
    data.table(
      Permit.Number = as.character(x$Permit.Number),
      Year.Issued = as.integer(x$Year.Issued),
      GEOID20 = as.character(x$GEOID20),
      Zoning.Class = as.character(x$Zoning.Class),
      New.Units.Permitted = as.numeric(x$New.Units.Permitted),
      Issued.Date = as.character(x$Issued.Date),
      DevSite_ID = if ("DevSite_ID" %in% names(x)) as.character(x$DevSite_ID) else rep("", nrow(x)),
      Project.Address = if ("Project.Address" %in% names(x)) as.character(x$Project.Address) else rep("", nrow(x)),
      Condo = if ("Condo.Parcel.or.Plat..Y.N." %in% names(x)) as.character(x$Condo.Parcel.or.Plat..Y.N.) else rep("", nrow(x)),
      desc_clean = if ("Description.of.Work" %in% names(x)) gsub("[\r\n]+", " ", fifelse(is.na(x$Description.of.Work), "", as.character(x$Description.of.Work))) else rep("", nrow(x)),
      type = kind
    )
  }
  s_all <- rbind(norm_sea_cols(dadu_export, "DADU"), norm_sea_cols(aadu_export, "AADU"))
  s_all <- s_all[!is.na(Year.Issued) & Year.Issued %in% years &
                   Zoning.Class %in% c("NR", "SF") & New.Units.Permitted >= 1]
  s_all <- unique(s_all, by = c("Permit.Number", "type"))
  s_all[, tract := substr(GEOID20, 1, 11)]
  s_all[, is_non_sf_host := (
    grepl("\\bduplex\\b|\\btriplex\\b|\\bfourplex\\b|\\btownh(ome|ouse)\\b|\\brow\\s*house\\b|multi[- ]?family|\\bapartment\\b",
          desc_clean, ignore.case = TRUE) |
      (grepl("two[- ]?family", desc_clean, ignore.case = TRUE) &
         !grepl("single[- ]?family|one[- ]?family|\\bsfr\\b", desc_clean, ignore.case = TRUE))
  ) & !grepl("convert.*duplex.*(to|into).*single|change.*duplex.*to.*single|not\\s+a\\s+duplex|not\\s+duplex", desc_clean, ignore.case = TRUE)]
  s_all[, desc_new_sfr := grepl(
    "one[- ]?\\s*and\\s+two[- ]?family|construct\\s+(new\\s+)?(east\\s+|west\\s+|north\\s+|south\\s+)?(single[- ]?family|one[- ]?family|\\bsfr\\b)\\s+(residence|dwelling|home).*with\\s+(attached|detached|(an?\\s+)?(aadu|dadu|adu))|construct\\s+(new\\s+)?(east\\s+|west\\s+|north\\s+|south\\s+)?two[- ]?family\\s+dwelling",
    desc_clean, ignore.case = TRUE
  ) & !grepl("existing\\s+(single|one)[- ]?family\\s+(residence|dwelling|use).*per\\s+plan|to\\s+existing\\s+(single|one)[- ]?family|for\\s+an?\\s+existing\\s+(single|one)[- ]?family",
             desc_clean, ignore.case = TRUE)]
  if (is.null(sfd_export)) {
    s_all[, `:=`(same_permit_sfd = FALSE, sfd_diff_days = NA_integer_,
                 is_new_primary_180 = desc_new_sfr, is_new_primary_365 = desc_new_sfr,
                 is_new_primary = desc_new_sfr)]
    return(list(data = s_all[!is_non_sf_host & !is_new_primary], pre_screen = s_all,
                non_sf_excluded = s_all[is_non_sf_host == TRUE, .N]))
  }

  houses <- seattle_new_houses(sfd_export)
  s_all[, `:=`(
    adu_date = as.Date(lubridate::parse_date_time(Issued.Date, orders = c("mdy HMS p", "mdy"))),
    dev_key = normalize_site_id(DevSite_ID),
    addr_key = norm_addr(Project.Address)
  )]
  m_dev <- merge(s_all[nzchar(dev_key) & !is.na(adu_date), .(Permit.Number, type, dev_key, adu_date)],
                 houses[nzchar(dev_key), .(dev_key, house_date)],
                 by = "dev_key", allow.cartesian = TRUE)
  m_adr <- merge(s_all[nzchar(addr_key) & !is.na(adu_date), .(Permit.Number, type, addr_key, adu_date)],
                 houses[nzchar(addr_key), .(addr_key, house_date)],
                 by = "addr_key", allow.cartesian = TRUE)
  m_both <- rbind(
    m_dev[, .(Permit.Number, type, diff = abs(as.integer(adu_date - house_date)))],
    m_adr[, .(Permit.Number, type, diff = abs(as.integer(adu_date - house_date)))]
  )
  if (nrow(m_both) > 0L) {
    min_diff <- m_both[, .(sfd_diff_days = min(diff)), by = .(Permit.Number, type)]
    s_all[min_diff, on = c("Permit.Number", "type"), sfd_diff_days := i.sfd_diff_days]
  } else {
    s_all[, sfd_diff_days := NA_integer_]
  }
  s_all[, same_permit_sfd := Permit.Number %in% houses$PRMT_NR]
  s_all[, is_new_primary_180 := same_permit_sfd | desc_new_sfr | (!is.na(sfd_diff_days) & sfd_diff_days <= 180L)]
  s_all[, is_new_primary_365 := same_permit_sfd | desc_new_sfr | (!is.na(sfd_diff_days) & sfd_diff_days <= 365L)]
  s_all[, is_new_primary := same_permit_sfd | desc_new_sfr | (!is.na(sfd_diff_days) & sfd_diff_days <= sfd_window_days)]
  s_all[, new_home_method := fifelse(!is_non_sf_host & is_new_primary,
                                     classify_new_home_method(same_permit_sfd, sfd_diff_days),
                                     "existing_home")]
  list(
    data = s_all[!is_non_sf_host & !is_new_primary],
    new_home_adus = s_all[!is_non_sf_host & is_new_primary],
    pre_screen = s_all,
    non_sf_excluded = s_all[is_non_sf_host == TRUE, .N],
    same_permit_excluded = s_all[!is_non_sf_host & same_permit_sfd == TRUE, .N],
    new_house_excluded_180 = s_all[!is_non_sf_host & is_new_primary_180 == TRUE, .N],
    new_house_excluded_365 = s_all[!is_non_sf_host & is_new_primary_365 == TRUE, .N],
    new_house_excluded = s_all[!is_non_sf_host & is_new_primary == TRUE, .N]
  )
}

durham_permits <- function(export, city_poly = NULL, years = 2020:2025, sfd_window_days = 180L) {
  d <- copy(export)
  d[, issue_date := parse_ms_date(ISSUE_DATE)]
  d[, issue_yr := as.integer(format(issue_date, "%Y"))]
  d[, site_id := normalize_site_id(PIN15, PID)]
  d[!nzchar(site_id), site_id := paste0("PMT_", PermitNum)]
  d[, desc_clean := gsub("[\r\n]+", " ", fifelse(is.na(DESCRIPTION), "", DESCRIPTION))]
  d[, pname_clean := gsub("[\r\n]+", " ", fifelse(is.na(PROJECT_NAME), "", PROJECT_NAME))]
  d[, ptype_clean := fifelse(is.na(PROJECT_TYPE), "", PROJECT_TYPE)]

  d[, is_issued := !PmtStatus %in% c("Void", "On Hold") & !is.na(PmtStatus) & nzchar(trimws(PmtStatus))]
  d[, is_bld_adu := BLD_Type == "Accessory Dwelling"]
  d[, is_pt_adu := grepl("\\bADU\\b", ptype_clean, ignore.case = TRUE)]
  d[, is_desc_adu := grepl(
    "\\bADU\\b|accessory\\s+dwelling|auxil+ary\\s+dwelling|accessory\\s+unit|garage\\s+apart|carriage\\s+house|in-?law|granny\\s+flat|backyard\\s+cottage|2nd\\s+dwelling|second\\s+dwelling|casita",
    paste(desc_clean, pname_clean), ignore.case = TRUE
  )]
  cand <- d[is_bld_adu | is_pt_adu | is_desc_adu]

  # Separate parcel-level reference sets from all building permits since Oct 2019.
  new_sfd <- d[is_issued & BLD_Type == "Single Family House" & BLDB_ACTIVITY == "NEW" & nzchar(site_id),
               .(site_id, PermitNum_sf = PermitNum, sf_date = issue_date)]
  non_sf_parcels <- unique(d[is_issued & BLD_Type %in% c("Duplex", "Townhouse", "3-4 Residential Units") & nzchar(site_id)]$site_id)

  m_sf <- merge(cand[, .(PermitNum, site_id, issue_date)], new_sfd, by = "site_id", allow.cartesian = TRUE)
  m_sf <- m_sf[PermitNum != PermitNum_sf]
  m_sf[, diff_days := abs(as.integer(issue_date - sf_date))]
  min_diff <- m_sf[, .(sfd_diff_days = min(diff_days)), by = PermitNum]
  cand[min_diff, on = "PermitNum", sfd_diff_days := i.sfd_diff_days]

  cand[, is_negated := grepl(
    "not\\s+(an?\\s+|approved\\s+(as\\s+)?(an?\\s+)?)?adu|no\\s+adu\\b|adu\\s+(scope\\s+)?removed|without\\s+adu|remove\\s+adu|non-?adu|not\\s+for\\s+habitation|no\\s+new\\s+dwelling\\s+unit|storage\\s+only|will\\s+only\\s+be\\s+for\\s+storage|no\\s+permanent\\s+cooking|adu\\?\\?\\?",
    paste(desc_clean, pname_clean), ignore.case = TRUE
  )]
  cand[, is_non_construction := BLDB_ACTIVITY %in% c("DEM", "R_DECK", "FO") | grepl(
    "change\\s+of\\s+contractor|solar\\s+(pv|installation)|roof-?mounted.*pv|\\bpv\\s+system\\b|revisions?\\s+to.*permit|permit\\s+revision|addendum\\s+to\\s+permit|change\\s+in\\s+plot\\s+plan|only\\s+to\\s+assign|demolition|demo\\s+of\\b|demo\\s+existing.*stairs|deck\\s+and\\s+stairs|renovation\\s+of\\s+existing.*adu|replace.*kitchen\\s+cabinets|carriage\\s+house\\s+restoration|repair.*damage",
    desc_clean, ignore.case = TRUE
  )]
  cand[, is_new_primary := (BLD_Type == "Single Family House" & BLDB_ACTIVITY == "NEW") |
         grepl("\\bnew\\s+sfd\\b|\\bsfd\\s*[-/]+\\s*new\\b|\\bnew\\s+sf\\s+home\\b|\\bnew\\s+home\\s+with\\b|\\bnew\\s+duplex\\b", desc_clean, ignore.case = TRUE) |
         (!is.na(sfd_diff_days) & sfd_diff_days <= sfd_window_days)]
  cand[, is_new_primary_90 := (BLD_Type == "Single Family House" & BLDB_ACTIVITY == "NEW") |
         grepl("\\bnew\\s+sfd\\b|\\bsfd\\s*[-/]+\\s*new\\b|\\bnew\\s+sf\\s+home\\b|\\bnew\\s+home\\s+with\\b|\\bnew\\s+duplex\\b", desc_clean, ignore.case = TRUE) |
         (!is.na(sfd_diff_days) & sfd_diff_days <= 90L)]
  cand[, is_non_sf_host := BLD_Type %in% c("Duplex", "Townhouse", "3-4 Residential Units", "Non-Residential", "Mobile Home") |
         Occupancy %in% c("Duplex", "Townhouse") |
         grepl("\\bduplex\\b|\\btownh(ome|ouse)\\b|\\bunit\\s*c\\b|units?\\s+a\\s*[,&]\\s*b|\\b2[- ]?unit\\s+adu\\b", desc_clean, ignore.case = TRUE) |
         site_id %in% non_sf_parcels]
  cand[, is_conversion := !is_new_primary & !is_non_sf_host & !is_negated & !is_non_construction &
         (BLDB_ACTIVITY %in% c("ALT", "I_ALT", "ADD") |
            grepl("convert|conversion|existing\\s+(garage|shed|basement|house|outbuilding|structure|workshop|bonus)|in-?law|mother-?in-?law|basement\\s+adu|interior\\s+finish", desc_clean, ignore.case = TRUE))]
  cand[, is_legalization := grepl("legaliz|unpermitted|without\\s+(a\\s+)?permit|already\\s+exist|qualif|recognize", desc_clean, ignore.case = TRUE)]
  cand[, is_ehc_tagged := grepl("EHC", paste(ptype_clean, pname_clean), ignore.case = TRUE)]

  loc <- check_in_polygon(cand, "X", "Y", city_poly)
  cand[, `:=`(has_xy = loc$has_xy, in_city = loc$in_city)]
  cand[, is_unresolved := !has_xy]

  cand[, base_ok := is_issued & !is_negated & !is_non_construction & !is_new_primary & !is_non_sf_host & has_xy & in_city]
  setorder(cand, issue_date, PermitNum)
  cand[, dup_site := FALSE]
  cand[base_ok == TRUE, dup_site := duplicated(site_id)]
  cand[, qualifies := base_ok & !dup_site & issue_yr %in% years]
  cand[, same_permit_sfd := (BLD_Type == "Single Family House" & BLDB_ACTIVITY == "NEW")]
  cand[, new_home_ok := is_issued & !is_negated & !is_non_construction & is_new_primary & !is_non_sf_host & has_xy & in_city]
  cand[, dup_site_nh := FALSE]
  cand[new_home_ok == TRUE, dup_site_nh := duplicated(site_id)]
  cand[, new_home_method := fifelse(new_home_ok, classify_new_home_method(same_permit_sfd, sfd_diff_days), "existing_home")]

  # Official EHC report window reconciliation: Oct 1, 2019 - Oct 1, 2023.
  ehc_win <- cand[issue_date >= as.Date("2019-10-01") & issue_date <= as.Date("2023-10-01") & is_issued]
  ehc_rec <- list(
    prelim_type_or_tag_all = ehc_win[is_bld_adu == TRUE | is_pt_adu == TRUE, .N],
    prelim_type_or_tag_in_city = ehc_win[(is_bld_adu == TRUE | is_pt_adu == TRUE) & in_city == TRUE, .N],
    combined_non_neg_all = ehc_win[is_negated == FALSE, .N],
    combined_non_neg_in_city = ehc_win[is_negated == FALSE & has_xy == TRUE & in_city == TRUE, .N],
    standalone_sf_qualifying_in_city = ehc_win[base_ok == TRUE & dup_site == FALSE, .N],
    ehc_tagged_non_neg = ehc_win[is_negated == FALSE & is_ehc_tagged == TRUE, .N],
    ehc_report_standalone = 232L,
    ehc_report_amended = 95L
  )

  list(data = cand[qualifies == TRUE],
       new_home_adus = cand[new_home_ok & !dup_site_nh & issue_yr %in% years],
       all_candidates = cand, ehc_reconciliation = ehc_rec)
}

bend_permits <- function(adu_export, sfd_export, non_sf_export = NULL, city_poly = NULL, years = 2020:2024, sfd_window_days = 180L) {
  d <- copy(adu_export)
  d[, issue_date := parse_ms_date(IssueDate)]
  d[, issue_yr := as.integer(format(issue_date, "%Y"))]
  d[, desc_clean := gsub("[\r\n]+", " ", fifelse(is.na(ApplicationDescription), "", ApplicationDescription))]
  d[, site_id := trimws(as.character(TAXLOT))]
  d[is.na(site_id), site_id := ""]

  sf <- copy(sfd_export)
  sf[, sf_date := parse_ms_date(IssueDate)]
  sf <- sf[StatusDesc %in% c("Closed", "Permit(s) Issued", "Finaled", "Expired") & nzchar(trimws(TAXLOT))]
  sf[, site_id := trimws(as.character(TAXLOT))]

  # Initial UseDesc ADU new-construction benchmark vs expanded building types (incl. manufactured ADUs).
  d[, is_adu_use := UseDesc == "Accessory Dwelling Unit"]
  d[, is_mfg_adu := UseDesc == "Manufactured Home/Tiny Home" &
      TypeDesc == "Manufactured or Tiny Home Placement or Park" &
      grepl("\\badu\\b|accessory\\s+dwelling", desc_clean, ignore.case = TRUE)]
  d[, is_bldg_type := TypeDesc %in% c("New Construction/Installation", "Manufactured or Tiny Home Placement or Park", "Addition", "Renovation/Alteration")]
  d[, is_issued := StatusDesc %in% c("Closed", "Permit(s) Issued", "Finaled")]

  cand <- d[(is_adu_use | is_mfg_adu) & is_bldg_type]
  m_sf <- merge(cand[nzchar(site_id), .(ApplicationNumber, site_id, issue_date)],
                sf[, .(site_id, ApplicationNumber_sf = ApplicationNumber, sf_date)],
                by = "site_id", allow.cartesian = TRUE)
  m_sf[, diff_days := abs(as.integer(issue_date - sf_date))]
  min_diff <- m_sf[, .(sfd_diff_days = min(diff_days)), by = ApplicationNumber]
  cand[min_diff, on = "ApplicationNumber", sfd_diff_days := i.sfd_diff_days]

  cand[, is_negated := grepl(
    "not\\s+an\\s+adu|not\\s+for\\s+a\\s+new\\s+dwelling\\s+unit|no\\s+bathrooms,\\s+bedrooms\\s+or\\s+sinks|for\\s+storage\\s+only",
    desc_clean, ignore.case = TRUE
  )]
  cand[, is_non_new_unit := TypeDesc %in% c("Renovation/Alteration", "Addition") &
         grepl("tear\\s+off\\s*&?\\s*re\\s*roof|skylight\\s+to\\s+an\\s+existing\\s+adu|deck\\s+to\\s+an\\s+existing|minor\\s+addition\\s+to\\s+existing|displaced\\s+long\\s+term\\s+tenants|not\\s+for\\s+a\\s+new\\s+dwelling", desc_clean, ignore.case = TRUE)]
  cand[, is_reissue := grepl("was\\s+issued\\s+PRNC|reissue", desc_clean, ignore.case = TRUE)]
  cand[, is_new_primary := (!is.na(sfd_diff_days) & sfd_diff_days <= sfd_window_days) |
         grepl("\\bnew\\s+sfd\\b|sfd/adu|small\\s+development\\s+consisting\\s+of|in\\s+conjunction\\s+with\\s+construction\\s+of\\s+new\\s+sfd", desc_clean, ignore.case = TRUE)]
  cand[, is_new_primary_90 := (!is.na(sfd_diff_days) & sfd_diff_days <= 90L) |
         grepl("\\bnew\\s+sfd\\b|sfd/adu|small\\s+development\\s+consisting\\s+of|in\\s+conjunction\\s+with\\s+construction\\s+of\\s+new\\s+sfd", desc_clean, ignore.case = TRUE)]
  cand[, is_non_sf_host := grepl("\\btriplex\\b|detached\\s+duplex|\\bfourplex\\b|\\btownh(ome|ouse)\\b|\\bmulti[- ]?family\\b", desc_clean, ignore.case = TRUE)]
  if (!is.null(non_sf_export) && nrow(non_sf_export) > 0L) {
    nsf <- copy(non_sf_export)
    nsf[, nsf_date := parse_ms_date(IssueDate)]
    nsf <- nsf[TypeDesc == "New Construction/Installation" & StatusDesc %in% c("Closed", "Permit(s) Issued", "Finaled") & nzchar(trimws(TAXLOT))]
    nsf[, site_id := trimws(as.character(TAXLOT))]
    m_nsf <- merge(cand[nzchar(site_id), .(ApplicationNumber, site_id, issue_date)],
                   nsf[, .(site_id, nsf_date)], by = "site_id", allow.cartesian = TRUE)
    nsf_hits <- unique(m_nsf[!is.na(nsf_date) & nsf_date <= issue_date + sfd_window_days]$ApplicationNumber)
    cand[, is_non_sf_host := is_non_sf_host | (ApplicationNumber %in% nsf_hits)]
  }
  cand[, is_conversion := !is_new_primary & !is_non_sf_host & !is_negated & !is_non_new_unit &
         grepl("convert|conversion|existing\\s+(garage|shop|living|home|dwelling|bonus|studio|space)|mother-?in-?law|2nd\\s+flr\\s+to\\s+adu", desc_clean, ignore.case = TRUE)]
  cand[, is_legalization := grepl("unpermitted|already\\s+exist|without\\s+a\\s+building\\s+permit|qualification\\s+of\\s+an\\s+existing|legally\\s+permitted|permitted\\s+under\\s+01-|built\\s+without", desc_clean, ignore.case = TRUE)]
  cand[, post_ns2532 := !is.na(issue_date) & issue_date >= as.Date("2025-07-18")]

  loc <- check_in_polygon(cand, "X", "Y", city_poly)
  cand[, `:=`(has_xy = loc$has_xy, in_city = loc$in_city)]
  cand[, is_unresolved := !has_xy | !nzchar(site_id)]

  cand[, base_ok := is_issued & !is_negated & !is_non_new_unit & !is_reissue & !is_new_primary & !is_non_sf_host & has_xy & in_city & nzchar(site_id)]
  setorder(cand, issue_date, ApplicationNumber)
  cand[, dup_site := FALSE]
  cand[base_ok == TRUE, dup_site := duplicated(site_id)]
  cand[, qualifies := base_ok & !dup_site & issue_yr %in% years]
  cand[, new_home_ok := is_issued & !is_negated & !is_non_new_unit & !is_reissue & is_new_primary & !is_non_sf_host & has_xy & in_city & nzchar(site_id)]
  cand[, dup_site_nh := FALSE]
  cand[new_home_ok == TRUE, dup_site_nh := duplicated(site_id)]
  cand[, new_home_method := fifelse(new_home_ok, classify_new_home_method(FALSE, sfd_diff_days), "existing_home")]

  # Track the 297 initial New Construction ADU records (2020-2024) for plan reconciliation.
  init_297 <- cand[UseDesc == "Accessory Dwelling Unit" & TypeDesc == "New Construction/Installation" & issue_yr %in% 2020:2024]
  screen_90_rem <- init_297[is_issued & !is_new_primary_90, .N]
  screen_180_rem <- init_297[is_issued & (is.na(sfd_diff_days) | sfd_diff_days > 180L), .N]

  list(data = cand[qualifies == TRUE],
       new_home_adus = cand[new_home_ok & !dup_site_nh & issue_yr %in% years],
       all_candidates = cand,
       screen = list(initial_new_adu_2020_2024 = nrow(init_297),
                     issued_new_adu_2020_2024 = init_297[is_issued == TRUE, .N],
                     remain_after_180d = screen_180_rem,
                     remain_after_90d = screen_90_rem,
                     post_ns2532_2025 = cand[issue_yr == 2025 & is_issued & !is_negated & !is_non_new_unit & !is_new_primary & post_ns2532, .N],
                     pre_ns2532_2025 = cand[issue_yr == 2025 & is_issued & !is_negated & !is_non_new_unit & !is_new_primary & !post_ns2532, .N]))
}

minneapolis_permits <- function(export, sfd_export = NULL, city_poly = NULL, years = 2022:2025, sfd_window_days = 365L) {
  d <- copy(export)
  d[, issue_date := parse_ms_date(issueDate)]
  d[, issue_yr := as.integer(format(issue_date, "%Y"))]
  d[, comm := gsub("[\r\n]+", " ", fifelse(is.na(comments), "", comments))]
  d[, site_id := normalize_site_id(APN, permitNumber)]

  d[, is_trade := permitType %in% c("Plumbing", "Mechanical")]
  d[, is_issued := !status %in% c("Expired", "Cancelled")]
  d[, is_commercial_daycare := permitType == "Commercial" |
      grepl("adult\\s+day\\s*care|adult\\s+daycare|adult\\s+skill|adult\\s+changing|daycare", comm, ignore.case = TRUE)]
  d[, is_negated := grepl(
    "not\\s+an\\s+adu|not\\s+a\\s+(new\\s+)?dwelling\\s+unit\\s+or\\s+adu|not\\s+creating\\s+an\\s+adu|not\\s+a\\s+bedroom\\s+or\\s+adu|no\\s+adu\\b|does\\s+not\\s+allow\\s+future\\s+adu|not\\s+for\\s+an\\s+adu|not\\s+habitable",
    comm, ignore.case = TRUE
  )]
  d[, is_repair_or_nonunit := workType == "Misc" | grepl(
    "water\\s+damage\\s+repairs|replace\\s+old/damaged\\s+roof|tear\\s+off\\s+old\\s+shingles|platform\\s+entry\\s+to\\s+detached\\s+adu|reconstruct\\s+north\\s+wall.*on\\s+adu|change\\s+in\\s+contractor|remodel\\s+existing\\s+rec\\s+room|non-structural\\s+remod.*existing.*adu",
    comm, ignore.case = TRUE
  )]
  d[, desc_new_sfr := workType %in% c("New", "NewRes") & occupancyType == "SFD" &
      grepl("single\\s+family\\s+(house|dwelling|home)|existing\\s+alley\\s+house\\s+becomes", comm, ignore.case = TRUE)]
  if (is.null(sfd_export)) {
    d[, `:=`(same_permit_sfd = desc_new_sfr, sfd_diff_days = NA_integer_,
             is_new_primary = desc_new_sfr)]
  } else {
    houses <- minneapolis_new_houses(sfd_export)
    m <- merge(d[nzchar(site_id), .(permitNumber, site_id, issue_date)],
               houses[, .(site_id, sfd_num = permitNumber, house_date)],
               by = "site_id", allow.cartesian = TRUE)
    m <- m[permitNumber != sfd_num]
    if (nrow(m) > 0L) {
      m[, diff_days := abs(as.integer(issue_date - house_date))]
      min_diff <- m[, .(sfd_diff_days = min(diff_days)), by = permitNumber]
      d[min_diff, on = "permitNumber", sfd_diff_days := i.sfd_diff_days]
    } else {
      d[, sfd_diff_days := NA_integer_]
    }
    d[, same_permit_sfd := desc_new_sfr | (permitNumber %in% houses$permitNumber)]
    d[, is_new_primary := same_permit_sfd | (!is.na(sfd_diff_days) & sfd_diff_days <= sfd_window_days)]
  }
  d[, is_duplex_host := occupancyType %in% c("TFD", "MFD", "3to4", "Mixed", "TH") |
      grepl("convert\\s+duplex\\s+to\\s+sfd|conversion\\s+to\\s+duplex", comm, ignore.case = TRUE)]
  d[, is_legalization := grepl("l(?:ea|e)galize|recognize.*adu|work\\s+already\\s+done|establish\\s+existing", comm, ignore.case = TRUE)]
  d[, is_internal := workType != "Accessory" &
      !grepl("detached\\s+adu|detached\\s+garage|garage\\s+apartment|portal\\s+frame|above\\s+(existing\\s+)?garage|above\\s+garage|carriage\\s+house|rear\\s+addition.*adu|new\\s+attached\\s+adu|rear\\s+yard\\s+additions.*adu|studio\\s+space\\s+above|alley\\s+house|new\\s+garage\\s+w/\\s*adu",
             comm, ignore.case = TRUE)]
  d[, is_conversion := is_internal | grepl("convert|existing\\s+(garage|carriage|basement|studio|guest)", comm, ignore.case = TRUE)]

  loc <- check_in_polygon(d, "Longitude", "Latitude", city_poly)
  d[, `:=`(has_xy = loc$has_xy, in_city = loc$in_city)]
  d[, is_unresolved := !has_xy | !nzchar(site_id)]

  # Note: APNs with a prior qualifying or new-SFD+ADU permit before 2022 are excluded by parcel dedup.
  d[, parcel_claimed := !is_trade & is_issued & !is_commercial_daycare & !is_negated & !is_repair_or_nonunit & !is_duplex_host & has_xy & in_city]
  d[, base_ok := parcel_claimed & !is_new_primary]
  setorder(d, issue_date, permitNumber)
  d[, dup_site := FALSE]
  d[parcel_claimed == TRUE, dup_site := duplicated(site_id)]
  d[, qualifies := base_ok & !dup_site & issue_yr %in% years]
  d[, new_home_ok := parcel_claimed & is_new_primary]
  d[, dup_site_nh := FALSE]
  d[new_home_ok == TRUE, dup_site_nh := duplicated(site_id)]
  d[, new_home_method := fifelse(new_home_ok, classify_new_home_method(same_permit_sfd, sfd_diff_days), "existing_home")]

  list(data = d[qualifies == TRUE],
       new_home_adus = d[new_home_ok & !dup_site_nh & issue_yr %in% years],
       all_candidates = d)
}

tempe_permits <- function(export, sfd_export = NULL, city_poly = NULL, years = 2025L, sfd_window_days = 365L) {
  d <- copy(export)
  d[, issue_date := as.Date(IssuedDate)]
  d[, issue_yr := as.integer(format(issue_date, "%Y"))]
  d[, desc_clean := gsub("[\r\n]+", " ", fifelse(is.na(Description), "", Description))]
  d[, addr_key := gsub("[^0-9A-Z]", "", toupper(fifelse(is.na(OriginalAddress1), "", OriginalAddress1)))]

  d[, is_removed := RemoveFromDataset == 1L]
  d[, is_issued := StatusBucket %in% c("Issued", "Completed")]
  d[, is_sf_zone := Zone %in% c("R1-4", "R1-6", "R1-7", "R1-10", "R1-15", "AG")]
  d[, is_mf_or_test_zone := Zone %in% c("R-2", "CC", "TEST")]
  d[, is_zone_missing := is.na(Zone) | !nzchar(trimws(Zone))]
  d[, desc_new_sfr := grepl("new\\s+sf[dr]\\s+w/|new\\s+single\\s+family\\s+residence\\s+w/|new\\s+sfr\\s+attached\\s+townhomes|construct\\s+three\\s*\\(3\\)\\s*new\\s+sfr", desc_clean, ignore.case = TRUE)]
  if (is.null(sfd_export)) {
    d[, `:=`(same_permit_sfd = desc_new_sfr, sfd_diff_days = NA_integer_, is_new_primary = desc_new_sfr)]
  } else {
    sf <- copy(sfd_export)
    sf_desc <- fifelse(is.na(sf$Description), "", gsub("[\r\n]+", " ", sf$Description))
    sf_is_standalone_adu <- (sf$PermitNum %in% d[desc_new_sfr == FALSE]$PermitNum) |
      (grepl("\\badu\\b|accessory\\s+dwelling|casita|guest\\s+house", sf_desc, ignore.case = TRUE) &
       !grepl("new\\s+(sf[dr]|single\\s+family|1-story\\s+residence|residence)", sf_desc, ignore.case = TRUE))
    sf <- sf[Type == "New Single Family Residential" & !sf_is_standalone_adu &
               !StatusCurrent %in% c("Void", "Expired", "Cancelled", "Withdrawn", "Pending", "Submitted", "In Review", "")]
    sf[, `:=`(addr_key = norm_addr(OriginalAddress1), house_date = as.Date(IssuedDate))]
    sf <- sf[!is.na(house_date) & nzchar(addr_key)]
    m <- merge(d[nzchar(addr_key) & !is.na(issue_date), .(PermitNum, addr_key, issue_date)],
               sf[, .(addr_key, sfd_num = PermitNum, house_date)], by = "addr_key", allow.cartesian = TRUE)
    m <- m[PermitNum != sfd_num]
    if (nrow(m) > 0L) {
      m[, diff_days := abs(as.integer(issue_date - house_date))]
      min_diff <- m[, .(sfd_diff_days = min(diff_days)), by = PermitNum]
      d[min_diff, on = "PermitNum", sfd_diff_days := i.sfd_diff_days]
    } else {
      d[, sfd_diff_days := NA_integer_]
    }
    d[, same_permit_sfd := desc_new_sfr | (PermitNum %in% sf$PermitNum)]
    d[, is_new_primary := same_permit_sfd | (!is.na(sfd_diff_days) & sfd_diff_days <= sfd_window_days)]
  }
  d[, is_non_adu := grepl("renewal\\s+of\\s+expired\\s+permit|new\\s+garage,\\s+living\\s+room\\s+addition|construct\\s+new\\s+rv\\s+garage|remodel/addition\\s*-\\s*reconstruct", desc_clean, ignore.case = TRUE)]
  d[, is_conversion := grepl("convert|conversion|enclose\\s+carport|converted\\s+to", desc_clean, ignore.case = TRUE)]
  d[, is_additional_ref := grepl("\\(RE:\\s*BP", desc_clean, ignore.case = TRUE) & !grepl("RE:\\s*RA|RE:\\s*BP242218", desc_clean, ignore.case = TRUE)]

  loc <- check_in_polygon(d, "X", "Y", city_poly)
  d[, `:=`(has_xy = loc$has_xy, in_city = loc$in_city)]
  d[, is_unresolved := !has_xy | !nzchar(addr_key)]

  d[, base_ok := !is_removed & is_issued & !is_non_adu & !is_new_primary & !is_mf_or_test_zone]
  setorder(d, issue_date, PermitNum)
  d[, dup_addr := FALSE]
  d[base_ok == TRUE & nzchar(addr_key), dup_addr := duplicated(addr_key)]
  d[, is_second_adu := is_additional_ref | dup_addr]
  d[, qualifies_sf_located := base_ok & is_sf_zone & !is_second_adu & has_xy & in_city & issue_yr %in% years]
  d[, qualifies_incl_unlocated_or_blank_zone := base_ok & (is_sf_zone | is_zone_missing) & !is_second_adu & issue_yr %in% years]
  d[, new_home_ok := !is_removed & is_issued & !is_non_adu & is_new_primary & !is_mf_or_test_zone &
      !grepl("townhome|three\\s*\\(3\\)\\s*new\\s+sfr", desc_clean, ignore.case = TRUE)]
  d[, dup_addr_nh := FALSE]
  d[new_home_ok == TRUE & nzchar(addr_key), dup_addr_nh := duplicated(addr_key)]
  d[, new_home_method := fifelse(new_home_ok, classify_new_home_method(same_permit_sfd, sfd_diff_days), "existing_home")]

  list(data = d[qualifies_sf_located == TRUE],
       new_home_adus = d[new_home_ok & is_sf_zone & !is_additional_ref & !dup_addr_nh & has_xy & in_city & issue_yr %in% years],
       all_candidates = d)
}

illinois_target <- function(acs) {
  # Same median imputation as apply_il.prepare_covariates(clip=False).
  d <- acs[sf_homes > 0]
  d[, log_value := log(median_value)]
  for (v in vars) {
    x <- d[[v]]
    x[!is.finite(x)] <- median(x[is.finite(x)])
    set(d, j = v, value = x)
  }
  d[, `:=`(year = 2025L, sf_homes_elig = sf_homes)]
  d
}

chicago_target <- function(counts, panel) {
  full <- panel[stage == "Pilot" & housing_group == "Single-family" & year %in% pilot_years]
  # Check all five areas before selecting two. A tract may straddle a pilot boundary.
  totals <- counts[, .(sites = sum(sites), events = sum(observed)), by = .(tract, year)]
  matched <- merge(full, totals, by = c("tract", "year"), all = TRUE)
  stopifnot(!anyDuplicated(full, by = c("tract", "year")),
            !anyDuplicated(counts, by = c("area", "tract", "year")),
            setequal(full$year, pilot_years), all(matched$observed_years == 1),
            all(matched$eligible_sites == matched$sites), all(matched$permit_events == matched$events))
  target <- merge(counts[area %in% c("North", "Northwest")], full, by = c("tract", "year"))
  stopifnot(setequal(target$area, c("North", "Northwest")),
            all(target[, .N, by = .(area, tract)]$N == length(pilot_years)),
            all(complete.cases(target[, ..vars])))
  target[, sf_homes_elig := sites * observed_years]
  target
}

# Both targets start with unbounded covariates. Only the training city defines the
# percentile limits and standardization. Preserve the actual year on each pilot row.
project <- function(model, training, target, mu, sdv, clip) {
  d <- copy(target)
  for (v in vars) {
    x <- d[[v]]
    if (clip) {
      bounds <- quantile(training[[v]], c(.01, .99))
      x <- pmin(pmax(x, bounds[1]), bounds[2])
    }
    set(d, j = paste0("z_", v), value = (x - mu[v]) / sdv[v])
  }
  d[, yr := factor(year, levels = levels(training$yr))]
  predicted <- predict(model, newdata = d, type = "response")
  stopifnot(length(predicted) == nrow(target), all(is.finite(predicted)))
  predicted
}

project_pooled <- function(model, training, target, mu, sdv, city_ref, clip = TRUE) {
  d <- copy(target)
  for (v in vars) {
    x <- d[[v]]
    if (clip) {
      bounds <- quantile(training[[v]], c(.01, .99))
      x <- pmin(pmax(x, bounds[1]), bounds[2])
    }
    set(d, j = paste0("z_", v), value = (x - mu[v]) / sdv[v])
  }
  d[, yr := factor(year, levels = levels(training$yr))]
  d[, city := factor(city_ref, levels = levels(training$city))]
  predicted <- predict(model, newdata = d, type = "response")
  stopifnot(length(predicted) == nrow(target), all(is.finite(predicted)))
  predicted
}

age_out_of_sample <- function(training, target) {
  rng <- range(training$median_yr_built)
  q <- quantile(training$median_yr_built, c(.01, .99))
  w <- target$sf_homes_elig
  tot <- sum(w)
  list(
    min_train = unname(rng[1]),
    max_train = unname(rng[2]),
    p01_train = unname(q[1]),
    p99_train = unname(q[2]),
    pct_below_min = 100 * sum(w[target$median_yr_built < rng[1]]) / tot,
    pct_below_p01 = 100 * sum(w[target$median_yr_built < q[1]]) / tot,
    pct_outside_range = 100 * sum(w[target$median_yr_built < rng[1] | target$median_yr_built > rng[2]]) / tot
  )
}
