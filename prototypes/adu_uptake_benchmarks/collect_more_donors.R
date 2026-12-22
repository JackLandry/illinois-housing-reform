# STATUS: EXPLORATORY. Not run by scripts/rebuild.sh; nothing in the central ADU model reads it.
# Purpose: Download permit rows for five more candidate donors with lower home values and more open land than the six live donors:
#   Greensboro NC, Wake County NC (county permit jurisdiction), Tucson AZ, Albuquerque NM and Boise ID. Public ArcGIS layers; no key needed.
# Outputs (gitignored): data/raw/adu_benchmarks/{greensboro,wake,tucson,albuquerque,boise}/*_<date>.csv plus a query-metadata json each.
#   Rows are ADU candidates plus the new-house rows needed to screen out ADUs built together with a new house.
# Run: Rscript prototypes/adu_uptake_benchmarks/collect_more_donors.R from the repository root. Needs internet.
suppressPackageStartupMessages({library(tidyverse);library(httr2);library(jsonlite)})
stamp <- format(Sys.Date(),"%Y%m%d")


# Page through an ArcGIS layer query. Geometry is returned as WGS84 lon/lat so tracts can be assigned later.
arc_fetch <- function(layer,where,fields="*") {
  meta <- request(layer) |> req_url_query(f="json") |> req_perform() |> resp_body_json()
  oid <- keep(meta$fields,\(f) f$type=="esriFieldTypeOID")[[1]]$name
  PAGE <- min(meta$maxRecordCount %||% 1000,2000)
  n <- request(paste0(layer,"/query")) |> req_url_query(where=where,returnCountOnly="true",f="json") |> req_perform() |> resp_body_json() |> pluck("count")
  pages <- map(seq(0,max(n-1,0),by=PAGE),\(o) {
    r <- request(paste0(layer,"/query")) |> req_url_query(where=where,outFields=fields,outSR=4326,returnGeometry="true",orderByFields=oid,
           resultOffset=o,resultRecordCount=PAGE,f="json") |> req_retry(max_tries=4) |> req_perform() |> resp_body_string() |> fromJSON(simplifyVector=FALSE)
    stopifnot(is.null(r$error))
    map_dfr(r$features,\(f) as_tibble(c(map(f$attributes,\(v) if(is.null(v)) NA_character_ else as.character(v)),geo_lon=as.character(f$geometry$x %||% NA),geo_lat=as.character(f$geometry$y %||% NA))))
  })
  out <- bind_rows(pages) |> type_convert(col_types=cols(.default=col_guess()))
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

root <- "data/raw/adu_benchmarks"
since <- "timestamp '2015-01-01 00:00:00'"
save_set(file.path(root,"greensboro"),"greensboro_residential","https://gis.greensboro-nc.gov/arcgis/rest/services/OpenGateCity/OpenData_HRES_DS/MapServer/2",
  paste0("PermitType='Residential' AND IssuedDate >= ",since))
save_set(file.path(root,"wake"),"wake_residential","https://services1.arcgis.com/a7CWfuGP5ZnLYE7I/arcgis/rest/services/BuildingPermits/FeatureServer/0",
  paste0("PERMIT_TYPE IN ('Residential Building','Residential Accessory Building Structure','Manufactured Home Permit') AND ISSUE_DATE >= ",since))
save_set(file.path(root,"tucson"),"tucson_new_and_adu","https://mapdata.tucsonaz.gov/arcgis/rest/services/PublicMaps/PermitsCode/MapServer/85",
  "WORKCLASS IN ('New Dwelling Permit','Residential ADU - Casitas') OR UPPER(DESCRIPTION) LIKE '%ADU%' OR UPPER(DESCRIPTION) LIKE '%CASITA%' OR UPPER(DESCRIPTION) LIKE '%ACCESSORY DWELLING%' OR UPPER(DESCRIPTION) LIKE '%GUEST HOUSE%'")
save_set(file.path(root,"albuquerque"),"albuquerque_residential","https://coageo.cabq.gov/cabqgeo/rest/services/agis/city_building_permits/FeatureServer/0",
  paste0("GeneralCategory='Residential' AND DateIssued >= ",since))
save_set(file.path(root,"boise"),"boise_new_residential","https://services1.arcgis.com/WHM6qC35aMtyAAlN/arcgis/rest/services/Housing_OpenData/FeatureServer/0","1=1")
