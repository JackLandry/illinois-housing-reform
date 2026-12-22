#!/usr/bin/env bash
# Download and build the Chicago ADU files that the transit and ADU models read.
# scripts/rebuild.sh calls this; it can also be run on its own.
#
#   bash chicago-adus/scripts/rebuild_inputs.sh download   # City and County source files (about 360 MB)
#   bash chicago-adus/scripts/rebuild_inputs.sh build      # application-to-permit matches and eligible sites
#
# All files from one rebuild carry one date (YYYYMMDD), kept in
# chicago-adus/.rebuild_snapshot so an interrupted run resumes the same snapshot.
# If a finished snapshot is already present, both steps leave it alone. For a new
# snapshot, delete .rebuild_snapshot and set ADU_REFRESH=1 on both steps.
#
# The models read the newest dated folder that holds each file, so a new snapshot
# takes over from older ones without any path changes. The other scripts in this
# folder write reports that no model reads; README.md describes them.

set -euo pipefail
ADU=$(cd "$(dirname "$0")/.." && pwd)
PY="$ADU/../.venv/bin/python"
[ -x "$PY" ] || PY=python3
MARK="$ADU/.rebuild_snapshot"
S="$ADU/scripts"

finished() {
  compgen -G "$ADU/denominator_sources_*/property_site_crosswalk_2021.csv" > /dev/null &&
  compgen -G "$ADU/processed_*/denominator_application_crosswalk.csv" > /dev/null &&
  compgen -G "$ADU/processed_*/construction_assumed_projects.csv" > /dev/null
}

step=${1:-}
case "$step" in download|build) ;; *) sed -n '2,17p' "$0"; exit 2 ;; esac

if [ -z "${ADU_REFRESH:-}" ] && finished; then
  echo "Chicago ADU inputs already built; keeping them (ADU_REFRESH=1 makes a new snapshot)."
  exit 0
fi

# Step 1: take a consistent dated snapshot of applications, permits, property stock, and geography.
if [ "$step" = download ]; then
  if [ ! -f "$MARK" ]; then
    # Applications and permits must share a date: the matcher rejects permits issued
    # after it. The date is recorded only once both are in.
    SNAP=$(TZ=America/Chicago date +%Y%m%d)
    "$PY" "$S/download_latest_data.py" --applications-only --as-of "$SNAP"
    "$PY" "$S/download_adu_permit_candidates.py" --as-of "$SNAP"
    echo "$SNAP" > "$MARK"
  fi
  SNAP=$(cat "$MARK")
  "$PY" "$S/download_denominator_data.py" --as-of "$SNAP"            # 2021 and 2026 parcels, buildings, zoning
  "$PY" "$S/download_denominator_commercial_age.py" --as-of "$SNAP"  # apartment-building ages
  "$PY" "$S/build_property_site_crosswalk.py"                        # condo and tied parcels to one site
  exit 0
fi

# Step 2: clean applications, link permit activity, classify housing, and build denominators.
[ -f "$MARK" ] || { echo "No Chicago ADU download found; run: bash chicago-adus/scripts/rebuild_inputs.sh download" >&2; exit 1; }
SNAP=$(cat "$MARK")
export ADU_OUTPUT_DIR="processed_$SNAP"
mkdir -p "$ADU/$ADU_OUTPUT_DIR"
Rscript "$S/prepare_adu_analysis.R"                     # clean the application records
Rscript "$S/match_strict_permits_to_preapprovals.R"     # earlier matching recipe, quoted in the next script's report
Rscript "$S/track_application_construction.R"           # applications matched to construction permits
"$PY" "$S/download_application_housing_data.py" --as-of "$SNAP" --tax-year 2026 \
  --applications "$ADU/$ADU_OUTPUT_DIR/applications_clean.csv"   # assessor records at application addresses
"$PY" "$S/classify_application_housing.py" --sources "$ADU/housing_sources_$SNAP"
Rscript "$S/build_property_denominators.R"              # eligible sites by ordinance stage (about 375 MB)
