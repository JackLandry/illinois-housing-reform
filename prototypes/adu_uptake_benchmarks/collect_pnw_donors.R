# STATUS: EXPLORATORY. Not run by scripts/rebuild.sh; nothing in the central ADU model reads it.
# Purpose: Download parcel/address-level permit rows for four additional Pacific Northwest places that look more like Illinois than the
#   current donors (lower home values, suburban and exurban edges): Thurston County WA (incl. Olympia, Lacey, Tumwater, Yelm),
#   Pierce County WA, Medford OR and Jackson County OR. Each is a public ArcGIS FeatureServer layer; no API key is needed.
# Outputs (gitignored): data/raw/adu_benchmarks/{thurston,pierce,medford,jackson_or}/*_<date>.csv plus a query-metadata json each.
#   Rows are ADU candidates plus the new single-family-house rows needed to screen out ADUs built together with a new house.
# Run: Rscript prototypes/adu_uptake_benchmarks/collect_pnw_donors.R from the repository root. Needs internet; about 5 minutes.
suppressPackageStartupMessages({library(tidyverse);library(httr2);library(jsonlite)})
stamp <- format(Sys.Date(),"%Y%m%d")
PAGE <- 2000   # server maxRecordCount for all four layers

# Page through an ArcGIS layer query. Geometry is returned as WGS84 lon/lat so tracts can be assigned later.
arc_fetch <- function(layer,where,fields="*") {
  n <- request(paste0(layer,"/query")) |> req_url_query(where=where,returnCountOnly="true",f="json") |> req_perform() |> resp_body_json() |> pluck("count")
  pages <- map(seq(0,max(n-1,0),by=PAGE),\(o) {
    r <- request(paste0(layer,"/query")) |> req_url_query(where=where,outFields=fields,outSR=4326,returnGeometry="true",orderByFields="OBJECTID",
           resultOffset=o,resultRecordCount=PAGE,f="json") |> req_retry(max_tries=4) |> req_perform() |> resp_body_string() |> fromJSON(simplifyVector=FALSE)
    stopifnot(is.null(r$error))
    map_dfr(r$features,\(f) as_tibble(c(map(f$attributes,\(v) if(is.null(v)) NA else v),lon=f$geometry$x %||% NA_real_,lat=f$geometry$y %||% NA_real_)))
  })
  out <- bind_rows(pages)
  stopifnot(nrow(out)==n)
  out
}
save_set <- function(dir,name,layer,where,fields="*") {
  dir.create(dir,recursive=TRUE,showWarnings=FALSE)
  d <- arc_fetch(layer,where,fields)
  write_csv(d,file.path(dir,sprintf("%s_%s.csv",name,stamp)))
  write_lines(toJSON(list(source=layer,where=where,retrieved=as.character(Sys.Date()),rows=nrow(d)),auto_unbox=TRUE),file.path(dir,sprintf("%s_query_metadata_%s.json",name,stamp)))
  cat(sprintf("%s: %d rows\n",name,nrow(d)))
}
root <- "data/raw/adu_benchmarks"

# Thurston County regional permits (TRPC; includes Olympia, Lacey, Tumwater, Yelm, Tenino, unincorporated). Clean ADU type and parcel number.
# Single-family and ADU rows from 1995 on; ADUs issued before 2019 are kept so the rate history is visible.
save_set(file.path(root,"thurston"),"thurston_permits_sf_adu",
  "https://services1.arcgis.com/MA2nPVLxVTdAZLej/arcgis/rest/services/Residential_Building_Permits/FeatureServer/0",
  "BPTYPE_Desc IN ('Accessory Dwelling','Single-family')")

# Pierce County (unincorporated permits). ADU flag exists only for late 2024 on, so text matches are added; new structures kept for pairing.
pierce <- "https://services2.arcgis.com/1UvBaQ5y1ubjUPmd/arcgis/rest/services/Permits_Pierce_County/FeatureServer/0"
save_set(file.path(root,"pierce"),"pierce_permits_adu_candidates",pierce,
  "housingType='Accessory Dwelling Unit' OR UPPER(workDescription) LIKE '%ADU%' OR UPPER(workDescription) LIKE '%ACCESSORY DWELLING%'")
save_set(file.path(root,"pierce"),"pierce_permits_new_structures",pierce,
  "workType='New Structure' AND issuedDate >= DATE '2015-01-01' AND (UPPER(buildingType) LIKE '%SINGLE%' OR UPPER(buildingType) LIKE '%RESIDENT%' OR dwellingUnits >= 1)")

# Medford OR (TRAKiT). All permits from 2020; residential new and ADU rows are used.
save_set(file.path(root,"medford"),"medford_permits_res_adu",
  "https://maps.medfordmaps.org/arcgis/rest/services/TRAKiTExport/TRAKiTPermits_service/FeatureServer/1",
  "PermitType LIKE 'RESIDENTIAL%' OR PermitType LIKE 'ADU%' OR PermitType='MANUFACTURED HOME' OR UPPER(DESCRIPTION) LIKE '%ADU%' OR UPPER(DESCRIPTION) LIKE '%ACCESSORY DWELLING%'")

# Jackson County OR. No parcel id and no permit-subtype flag: ADU text candidates plus new-dwelling text matches.
save_set(file.path(root,"jackson_or"),"jackson_permits_adu_and_new_dwellings",
  "https://jcportal.jacksoncountyor.gov/server/rest/services/Property/Permits_Building/FeatureServer/1",
  "UPPER(PERMITDESC) LIKE '%ADU%' OR UPPER(PERMITDESC) LIKE '%ACCESSORY DWELLING%' OR UPPER(PERMITDESC) LIKE '%NEW%DWELLING%' OR UPPER(PERMITDESC) LIKE '%NEW SFD%' OR UPPER(PERMITDESC) LIKE '%NEW HOME%' OR UPPER(PERMITDESC) LIKE '%SINGLE FAMILY DWELLING%' OR UPPER(PERMITDESC) LIKE '%NEW SINGLE%'")
