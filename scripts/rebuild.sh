#!/usr/bin/env bash
# Rebuild the analytical estimates from public source data, in dependency order.
#
#   bash scripts/rebuild.sh --check          # report missing inputs; run nothing
#   bash scripts/rebuild.sh                  # download, then every model stage
#   bash scripts/rebuild.sh transit parking  # only the named stages, in pipeline order
#   bash scripts/rebuild.sh --list           # list the stages and what each runs
#
# Before the first run:
#   sh scripts/setup.sh              # Python environment (.venv)
#   Rscript scripts/setup-r.R        # pinned R packages (see docs/REBUILD.md)
#
# What this does not do:
#   * It does not refresh the interactive app. The app is a reviewed snapshot;
#     the "app" stage runs only when named explicitly: bash scripts/rebuild.sh app
#   * Several sources are live services (city permit portals, GTFS feeds, the
#     RTA map layers). A rerun gets their current records, so results can drift
#     from the committed reports. docs/REBUILD.md lists them.
#   * Optional cross-checks and sensitivity scripts are not run; each model's
#     README lists them.
#
# Each stage checks its inputs first and stops with the missing file and the
# command that produces it. Full details, time and storage: docs/REBUILD.md.
# Inputs: public downloads, frozen source tables in the repository and outputs from earlier stages.
# Outputs: model-stage intermediates and reports under prototypes/*/output and data/cache; app/ changes only for the explicit app stage.
# Stage order: download -> shared -> transit -> parking -> fees -> adu -> middle -> outcomes -> market; app is opt-in.
# Exit codes: 0 success/list; 1 missing-input preflight; 2 unknown argument. With set -e, child command failures stop the run and propagate their status.
# Missing middle uses the included local aggregate inputs.

set -euo pipefail
cd "$(dirname "$0")/.."

PY=.venv/bin/python
[ -x "$PY" ] || PY=python3
STAGES="download shared transit parking fees adu middle outcomes market"

# 1. Helpers centralize preflight reporting so missing inputs stop a stage before it runs.
# --- Helpers ---------------------------------------------------------------------
missing=0
need_any() {  # need_any <glob> <how to get it>: at least one file matches
  if ! compgen -G "$1" > /dev/null; then
    echo "    MISSING $1"
    echo "            from: $2"
    missing=$((missing + 1))
  fi
}
need() {  # need <path> <how to get it>
  if [ ! -e "$1" ]; then
    echo "    MISSING $1"
    echo "            from: $2"
    missing=$((missing + 1))
  fi
}
run() {
  echo "  > $*"
  if [ "$MODE" = run ]; then "$@"; fi
}
R() { run Rscript "$@"; }

# 2. Stage-specific preflight lists expose dependencies and recovery commands.
# --- Inputs each stage needs ----------------------------------------------------------
inputs_download() { :; }   # every download is public and needs no account

inputs_shared() {
  local dl="python scripts/download_data.py"
  need data/raw/census_timing                                   "$dl census_timing"
  need data/raw/chicago_permits/new_construction_status_2015_2023.json "$dl chicago_permit_status"
  need data/raw/acs/acs5_2024_table_based/5YRData.zip            "$dl acs"
  need_any "data/raw/bps/master_data_set/BPS_Compiled_File_*.zip" "$dl bps (the scripts read the newest file)"
  need data/raw/fhfa_land/land-prices_2024_20_june.xlsx          "$dl fhfa_land"
  need data/raw/fhfa_hpi                                         "$dl fhfa"
  need data/raw/bls                                              "$dl bls"
  need data/raw/addcount                                         "$dl addcount"
  need data/raw/gtfs                                             "$dl gtfs_il"
  need data/raw/sld/EPA_SmartLocationDatabase_V3_Jan_2021_Final.csv "$dl sld"
  need data/raw/tiger/cb_2020_17_bg_500k.zip                     "$dl tiger_bg_il"
  need data/raw/tiger/gz_2010_17_150_00_500k.zip                 "$dl tiger_bg_il"
  need data/raw/rta_people_over_parking/impact_area.geojson      "$dl rta_pop"
  need_any "chicago-adus/denominator_sources_*/property_site_crosswalk_2021.csv" "bash chicago-adus/scripts/rebuild_inputs.sh download (download stage)"
  need data/raw/tiger/tl_2024_17_tract.zip                       "$dl tiger_extra"
  need data/raw/cook_assessor/cook_residential_characteristics_2026.csv "python scripts/download_cook_assessor.py --year 2026"
}

inputs_transit() {
  local dl="python scripts/download_data.py"
  need data/raw/tiger/tl_2020_17_tabblock20.zip                  "$dl tiger_extra"
  need data/raw/cook_assessor/ptaxsim.db                         "$dl ptaxsim"
  need data/raw/chicago_permits/new_construction_2017_2026.json  "Rscript prototypes/parking_demand/chicago_rail_permits/00_get_data.R (download stage)"
  need data/raw/chicago_permits/zoning_2016_01.geojson           "Rscript prototypes/parking_demand/chicago_rail_permits/00_get_data.R (download stage)"
  need_any "chicago-adus/denominator_sources_*/zoning_current.geojson" "bash chicago-adus/scripts/rebuild_inputs.sh download (download stage)"
  need_any "chicago-adus/denominator_sources_*/assessor_buildings_2021.csv" "bash chicago-adus/scripts/rebuild_inputs.sh download (download stage)"
  need prototypes/cost_gap_il/output/il_tract_cost_gap.csv       "shared stage"
  need prototypes/parking_demand/output/act_coverage_strict.geojson "shared stage"
  need prototypes/completion_timing/output/completion_rates.csv  "shared stage"
}

inputs_parking() {
  need data/raw/decennial_pl                                     "python scripts/download_data.py decennial_pl"
  need data/raw/addcount/2020/17_Illinois_AddressBlockCountList_062022.txt "python scripts/download_data.py addcount"
  need data/raw/addcount/2026/17_Illinois_AddressBlockCountList_072026.txt "python scripts/download_data.py addcount"
  need data/raw/tiger/tl_2024_17_tract.zip                       "python scripts/download_data.py tiger_extra"
  need prototypes/parking_demand/output/il_tract_vehicles_per_adult.csv "shared stage"
  need prototypes/tod_il/output/chicago_projects_2021_2025.csv   "transit stage"
  need prototypes/tod_il/output/il_tract_tod_screen.csv          "transit stage"
}

inputs_fees() {
  need data/raw/nlcd                                             "python scripts/download_data.py nlcd"
  need data/raw/bps/county/co2025a.txt                           "python scripts/download_data.py bps"
  need data/cache/il_bps_places_2021_2025.csv                    "parking stage (build_places.R)"
  need data/cache/tod_il/project_lots.csv                        "transit stage"
  need prototypes/parking_il/output/il_tract_parking.csv         "parking stage"
  need prototypes/parking_il/output/permits_by_place.csv         "parking stage"
}

inputs_adu() {
  need prototypes/adu_uptake_benchmarks/pooled_donors.tsv.gz "included pooled ADU donor snapshot"
  need data/raw/tiger/cb_2024_us_tract_500k.zip                  "python scripts/download_data.py tiger_extra"
  need data/cache/chicago_adu_tract_panel.csv                    "shared stage (adu_uptake_chicago/build_panel.py)"
  need data/raw/adu_benchmarks/portland/portland_adu_permits.csv "shared stage (prepare_inputs.py)"
  need data/raw/adu_benchmarks/raleigh/raleigh_adu_permits.csv   "shared stage (prepare_inputs.py)"
  need data/raw/adu_benchmarks/minneapolis/minneapolis_adu_permits.csv "shared stage (prepare_inputs.py)"
}

inputs_middle() {
  need prototypes/missing_middle/statewide/height_fit.csv "included lot aggregates"
  need prototypes/missing_middle/statewide/profit_values.csv "included ACS estimates"
  need prototypes/completion_timing/output/completion_rates.csv "shared stage"
}

inputs_outcomes() {
  for year in 2022 2025; do need "data/raw/acs1_b25001/acsdt1y$year-b25001.dat" "$PY scripts/download_data.py acs_b25001"; done
  need prototypes/missing_middle/statewide/output/implied_scaled_summary.csv "middle stage"
  need prototypes/adu_uptake_benchmarks/output/statewide_scenarios.json "adu stage"
  need prototypes/tod_il/output/block_projection_il.csv          "transit stage"
  need prototypes/parking_il/output/sensitivity.csv              "parking stage"
  need prototypes/fees_il/output/by_county.csv                   "fees stage"
  need data/raw/bps/state                                        "python scripts/download_data.py bps"
  need prototypes/missing_middle/statewide/output/policy_range.csv "middle stage"
}

inputs_market() {
  need prototypes/parking_il/output/annual_inputs.csv "parking stage"
  need prototypes/adu_uptake_benchmarks/output/statewide_scenarios.json "adu stage"
  need prototypes/missing_middle/statewide/output/policy_annual.csv "middle stage"
  need prototypes/outcomes_il/output/baseline_cohorts.csv "outcomes stage"
  need prototypes/completion_timing/output/completion_rates.csv "shared stage"
  need prototypes/fees_il/output/fee_range.csv "fees stage"
  need prototypes/missing_middle/statewide/output/policy_range.csv "middle stage"
  need prototypes/outcomes_il/output/outcomes.csv                "outcomes stage"
}

inputs_app() {
  inputs_middle
  need prototypes/cost_gap_il/output/il_tract_cost_gap.csv "shared stage"
  need prototypes/fees_il/output/demolition_rates.csv "fees stage"
  need data/cache/adu_benchmarks/challenge_panel.rds "adu stage"
  need data/cache/adu_benchmarks/validation.rds "adu stage"
  need prototypes/outcomes_il/output/outcomes.csv                "outcomes stage"
  need prototypes/market_environment/output                      "market stage"
}

# 3. Stage commands run only after preflight, in the declared dependency order.
# --- What each stage runs ------------------------------------------------------------
stage_download() {
  # Every source the model stages read. Large: ptaxsim (about 10 GB unpacked) and
  # the compiled BPS file (0.65 GB). Already-downloaded files are skipped.
  run "$PY" scripts/download_data.py acs acs_b25001 bps fhfa fhfa_land bls addcount \
      census_timing chicago_permit_status decennial_pl gtfs_il tiger_bg_il tiger_extra \
      sld nlcd ptaxsim rta_pop
  run "$PY" scripts/download_cook_assessor.py --year 2026
  R prototypes/parking_demand/chicago_rail_permits/00_get_data.R  # Chicago permits and zoning (live portal)
  R prototypes/tod_il/get_cook_parcels.R                           # Cook County 2020 parcels
  R prototypes/fees_il/download_lots.R                             # vacant-lot sales
  R prototypes/new_construction_values_il/download.R               # new-home sales and rents
  R prototypes/fees_il/download_resales.R                          # resale cache for home values
  run bash chicago-adus/scripts/rebuild_inputs.sh download         # Chicago ADU applications, permits, parcels, zoning
}

stage_shared() {
  # Inputs used by several reforms: completion timing, the tract cost screen,
  # vehicles per adult, transit frequency and the 2026 parking-law footprint,
  # and the ADU city panels, with the Chicago ADU pilot records they use.
  R prototypes/completion_timing/chicago_ever_built.R   # completion_timing.R reads its output
  R prototypes/completion_timing/completion_timing.R
  R prototypes/cost_gap_il/cost_gap.R
  R prototypes/parking_demand/acs_vehicles_tract.R
  R prototypes/parking_demand/plot_vehicles_per_adult.R
  R prototypes/transit_frequency_il/build_frequency.R
  R prototypes/parking_demand/pop_act_coverage.R
  run bash chicago-adus/scripts/rebuild_inputs.sh build             # Chicago ADU permit matches and eligible sites
  run "$PY" -I prototypes/adu_uptake_chicago/build_panel.py         # Chicago tract panel
  run "$PY" -I prototypes/adu_uptake_benchmarks/prepare_inputs.py   # live city permit portals
}

stage_transit() {
  R prototypes/tod_il/build_tod_screen.R
  R prototypes/tod_il/build_chicago_projects.R
  R prototypes/tod_il/calibrate_chicago_tod.R
  R prototypes/tod_il/build_chicago_lots.R
  R prototypes/tod_il/chicago_demolitions.R   # reads the city permit portal
  R prototypes/tod_il/fit_lot_model.R
  R prototypes/tod_il/fit_block_model.R
  R prototypes/tod_il/project_blocks_il.R
}

stage_parking() {
  R prototypes/parking_il/build_places.R      # reads a 3.6 GB file inside a zip
  R prototypes/parking_il/build_new_homes.R
  R prototypes/parking_il/calibrate_voluntary.R
  R prototypes/parking_il/calibrate_curve.R
  R prototypes/parking_il/run_parking.R
}

stage_fees() {
  # Regional supply elasticities are frozen in prototypes/fees_il/assumptions.yml.
  # Re-deriving them (prototypes/supply_elasticity/check_census.R) needs the
  # Baum-Snow and Han replication files, a manual download (docs/REBUILD.md).
  R prototypes/fees_il/build_passthrough.R
  R prototypes/fees_il/build_demolition.R     # about 3 GB of temporary space
  R prototypes/fees_il/build_apartment_sites.R
  R prototypes/new_construction_values_il/run.R
  R prototypes/new_construction_values_il/costs.R
  R prototypes/fees_il/build_values.R
  R prototypes/fees_il/run_fees.R
}

stage_adu() {
  R prototypes/adu_uptake_benchmarks/model_non_ca_adus.R
  R prototypes/adu_uptake_benchmarks/challenge_multilevel.R
  R prototypes/adu_uptake_benchmarks/statewide_scenarios.R
}

stage_middle() { R prototypes/missing_middle/statewide/run_policy.R; }

stage_outcomes() { R prototypes/outcomes_il/outcomes.R; }

stage_market() {
  R prototypes/market_environment/il_permit_cycle.R
  R prototypes/market_environment/apply_market.R
  R prototypes/market_environment/results_table.R
}

stage_app() {
  # Rewrites the app's generated data files. Run only when an app refresh is
  # intended, then run the app tests with CHECK_MODEL_OUTPUTS=1 (app/README.md).
  R app/export_middle.R
  R app/export_app_data.R
  R app/export_tax.R
  R prototypes/adu_uptake_benchmarks/statewide_scenarios.R --app
  R prototypes/outcomes_il/outcomes.R --app
  R prototypes/market_environment/apply_market.R --app
}

# 4. CLI dispatch preserves pipeline order even when stages are requested in another order.
# --- Main -----------------------------------------------------------------------------
MODE=run
selected=""
for a in "$@"; do
  case "$a" in
    --check) MODE=check ;;
    --list)  MODE=list ;;
    -h|--help) sed -n '2,24p' "$0"; exit 0 ;;
    download|shared|transit|parking|fees|adu|middle|outcomes|market|app) selected="$selected $a" ;;
    *) echo "Unknown argument: $a (stages: $STAGES app)" >&2; exit 2 ;;
  esac
done

# Keep pipeline order whatever order the stages were named in.
order="$STAGES app"
if [ -n "$selected" ]; then
  todo=""
  for s in $order; do case " $selected " in *" $s "*) todo="$todo $s" ;; esac; done
else
  todo="$STAGES"
fi

if [ "$MODE" = list ]; then
  for s in $todo; do echo "[$s]"; MODE=list_quiet; "stage_$s"; MODE=list; done
  exit 0
fi

for s in $todo; do
  echo "[$s] checking inputs"
  before=$missing
  "inputs_$s"
  if [ "$MODE" = run ]; then
    if [ "$missing" -gt "$before" ]; then
      echo "[$s] stopped: inputs missing (listed above)." >&2
      exit 1
    fi
    echo "[$s] running"
    "stage_$s"
  fi
done

if [ "$MODE" = check ]; then
  # Inputs made by earlier stages are reported too, so on a clean checkout
  # everything after the download stage shows as missing until it runs.
  if [ "$missing" -gt 0 ]; then
    echo "$missing input(s) missing. Stages produce them in order; see docs/REBUILD.md."
    exit 1
  fi
  echo "All checked inputs present."
fi
