#!/bin/sh
# fetch.sh -- step 1 of the Freemark (Chicago TOD) replication: downloads City of Chicago open data (permits shapefile
#   zip, one GeoJSON layer) into replication/freemark/cache (not committed). Then run, in order: build.R (clean permits),
#   area.R (same R session), estimate.R, estimate_long.R (needs cache/clean.csv). See README.md. Style: data.table, not tidyverse.
set -eu
mkdir -p cache
base=https://data.cityofchicago.org
curl -fsSL --retry 3 "$base/download/p8va-airx/application%2Fzip" -o cache/z.zip
unzip -oq cache/z.zip -d cache
for id in v6kn-gc9b; do
 curl -fsSL --retry 3 "$base/resource/$id.geojson?%24limit=10000" -o cache/$id.geojson
done
curl -fsSLG --retry 3 "$base/resource/ydr8-5enu.csv" --data-urlencode '$limit=100000' --data-urlencode '$select=permit_,issue_date,street_number,street_direction,street_name,work_description,latitude,longitude,residential_unit_change' --data-urlencode "\$where=permit_type='PERMIT - NEW CONSTRUCTION' AND issue_date between '2010-01-01' and '2025-12-31'" -o cache/permits.csv
curl -fsSL --retry 3 "$base/resource/igwz-8jzy.geojson?%24limit=100" -o cache/areas.geojson
