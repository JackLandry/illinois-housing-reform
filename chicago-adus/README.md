# Script map: live inputs versus supporting analyses

The wrapper `scripts/rebuild_inputs.sh` is the only Chicago-ADU script called by `scripts/rebuild.sh`. It runs a subset of the Python download/build utilities and R cleaning/matching/denominator steps. The other scripts are reproducible reports, maps, validation samples, or supplementary downloads; they are not extra stages in the statewide model rebuild.

| Group | Scripts | Pipeline use |
|---|---|---|
| Download (`rebuild_inputs.sh download`) | `download_latest_data.py`, `download_adu_permit_candidates.py`, `download_denominator_data.py`, `download_denominator_commercial_age.py`, `build_property_site_crosswalk.py` | Live source downloads and parcel-to-site crosswalk |
| Build (`rebuild_inputs.sh build`) | `prepare_adu_analysis.R`, `match_strict_permits_to_preapprovals.R`, `track_application_construction.R`, `download_application_housing_data.py`, `classify_application_housing.py`, `build_property_denominators.R` | Live matched project outcomes and eligible-site stock |
| Shared helper | `analysis_paths.R`, `analyze_development_rates.py`, `housing_type_helpers.py` | Imported by other scripts; helper functions, not standalone model outputs |
| Reports / checks | remaining `analyze_*`, `evaluate_*`, `summarize_*`, `sample_*`, `classify_later_permits.R`, `count_applications_by_ordinance_area.R`, and map scripts | Optional descriptive output; not needed by the statewide estimate |

`classify_application_housing.py` (293 lines) and the data downloaders are source-specific ETL workflows, not small model calculations. A Python-to-R conversion has not been attempted; keep the existing pinned Python implementations until a complete output-parity check is available. `download_denominator_data.py` is 199 lines, `download_latest_data.py` 138, `download_application_housing_data.py` 156, and `download_adu_permit_candidates.py` 111.

# Chicago ADU affordability and permit analysis

## What the statewide models need from here

Most scripts in this folder write reports about the pilot. The transit and ADU models read only a few of the files, and two commands make all of them from public City and County sources:

```bash
bash chicago-adus/scripts/rebuild_inputs.sh download
```

```bash
bash chicago-adus/scripts/rebuild_inputs.sh build
```

`scripts/rebuild.sh` runs both, so a full rebuild needs nothing by hand. The order is:

1. `download`: applications and ADU-related permits from the City portal; 2021 and 2026 parcels, buildings, condos and commercial building ages from the County; current and archived zoning, pilot areas and community areas. It then merges condo units and tied parcels into single property sites.
2. `build`: cleans the applications, matches them to construction permits, looks up the assessor's housing class at each application address, and decides which property sites were eligible in each ordinance stage.

Every file from one run carries the same date. The models read the newest dated folder that holds each file, so a new snapshot replaces the older one without editing any path. If a finished snapshot is already here, both commands leave it alone; `ADU_REFRESH=1`, after deleting `chicago-adus/.rebuild_snapshot`, makes a new one. The rest of this page covers the individual scripts and the reports.

## Tract-level uptake model

The [Chicago tract model](../prototypes/adu_uptake_chicago/output/chicago_adu_model.md) adapts the California Poisson approach to Chicago. It uses the October 28 permit match and the October 18 eligible-site stock, counts application-reported units at the linked permit date, and compares Census, ordinance, and assessor predictors using held-out community areas. Single-family and multifamily rates, permit-linked address counts, and sensitivity to legalization flags are reported separately. The expansion benchmark applies pilot-era rates to the expanded eligible pool; it does not estimate a causal effect.

The [California-to-pilot comparison](../prototypes/adu_uptake_chicago/output/california_pilot_comparison.md) applies the existing California fit only to eligible single-family sites in the original five pilot zones. It compares observed rates, direct California predictions, and predictions calibrated to Chicago's overall rate using only training areas. Run `compare_california.py` after preparing both tract panels.

From the repository root:

```bash
.venv/bin/python -I prototypes/adu_uptake_chicago/build_panel.py
.venv/bin/python -I prototypes/adu_uptake_chicago/fit_model.py
```

Inputs are the dated Chicago stock/permit files, the same ACS 2020–24 tables used by California, `data/raw/cook_assessor/cook_residential_characteristics_2026.csv`, and [Illinois TIGER/Line tracts](https://www2.census.gov/geo/tiger/TIGER2024/TRACT/tl_2024_17_tract.zip) (`data/raw/tiger/tl_2024_17_tract.zip`). If the full tract file is absent, the panel builder uses the repository's 2024 Census cartographic tract file. No footprint or satellite data is used.

## Refresh the source data

Run from this directory or pass the script path from the repository root:

```bash
python3 scripts/download_latest_data.py
```

The downloader creates dated CSV snapshots and a compact metadata manifest. The two application sources serve different time periods:

| Source | Socrata ID | Role |
|---|---|---|
| [Historical applications](https://data.cityofchicago.org/Buildings/Additional-Dwelling-Unit-Preapproval-Applications-/xbwc-ntpx) | `xbwc-ntpx` | Retired source, records through March 2026 |
| [Current applications](https://data.cityofchicago.org/Buildings/Additional-Dwelling-Unit-Preapproval-Applications/j4h8-ug9m) | `j4h8-ug9m` | Replacement source, records from March 2026 onward |
| [Issued historical view](https://data.cityofchicago.org/d/pzvt-tadb) | `pzvt-tadb` | Issued subset of the historical applications |
| [Building Permits](https://data.cityofchicago.org/d/ydr8-5enu) | `ydr8-5enu` | Citywide permit records used for permit text and address matching |

The downloader reads the portal's API. The bulk `rows.csv` export it used until October 2026 now returns "410 Gone". Compared on December 18, 2026, the API gave the same 1,038 historical applications and 816 issued records as the October 28 export, differing only in how dates are written.

The downloader preserves old source snapshots instead of replacing them. To set the snapshot filename date explicitly, use `python3 scripts/download_latest_data.py --as-of YYYYMMDD`.

The latest current-feed refresh is `Additional_Dwelling_Unit_Preapproval_Applications_Current_20261018.csv` (553 records; latest submission October 16, 2026).

For permit matching, refresh the applications and a focused permit extract with:

```bash
python3 scripts/download_latest_data.py --applications-only
python3 scripts/download_adu_permit_candidates.py
```

The focused extract includes every City permit matching the ADU text flags used by the matchers, plus referenced original permits. It retains current permit statuses, milestones, fee totals, parcel IDs, and coordinates. Its metadata records the query, row-count reconciliation, retrieval time, and file hash. The ADU matching scripts use the newest focused extract when it is at least as recent as the full-city snapshot; the general address-coverage exploration continues to use the full-city export.

## Rerun the analysis

```bash
Rscript scripts/prepare_adu_analysis.R
Rscript scripts/evaluate_permit_match.R
Rscript scripts/analyze_permit_descriptions.R
Rscript scripts/match_strict_permits_to_preapprovals.R
```

The scripts select the newest dated input snapshots. Prep outputs go to `processed_YYYYMMDD/`, leaving earlier processed results intact. Set `ADU_OUTPUT_DIR` to choose a different output directory; the other R scripts use the newest dated processed directory by default.

Prep writes combined application records, the historical issued records, a separate current pre-certified subset, affordable-only subsets, headline totals, and affordability breakdowns by status, year, ADU zone, and ward. The permit-matching run compares historical `Issued` and current `Pre-Certified` records as separate groups.

## Maps of ordinance stages

The dated map bundle in `maps_20261016/` compares the original five pilot areas with the final expansion effective April 1, 2026. The 2026 panel shows the current ten RS-allowed areas plus the RT/RM and B1-B3/C1-C2 zoning districts included as broader ADU geography. The December 2025 RS-area table was amended again in February 2026 before the shared April 1 effective date, so the map uses the final current boundaries rather than presenting the superseded table as a separate effective stage.

To refresh and rebuild the map bundle:

```bash
python3 scripts/download_adu_stage_maps.py
Rscript scripts/build_adu_stage_maps.R
```

Map outputs:

- `maps_20261016/adu_stage_comparison_2021_2026.png` — side-by-side stage comparison
- `maps_20261016/adu_stage_comparison_2021_2026.pdf` — print-quality version
- `maps_20261016/adu_pilot_areas_2021.png` and `maps_20261016/adu_expanded_areas_2026.png` — individual panels
- Dated GeoJSON files in the same folder — downloaded City boundaries and zoning inputs

The 2026 map is a zoning-area overview, not a parcel-level eligibility decision. Building, lot, overlay, use-specific, and other code conditions still apply. The City's [ADU eligibility map](https://www.chicago.gov/ADU) is the address-level starting point.

## Ordinance history

[ordinance_timeline.md](ordinance_timeline.md) summarizes how the ADU rules changed from the 2021 pilot to the April 2026 permanent program, with items still to verify against the code.

## Applications by ordinance area

The refreshed area-count report and CSV are in `processed_20261018/`. Recreate the CSV with:

```bash
Rscript scripts/count_applications_by_ordinance_area.R
```

The original pilot counts use the historical feed's `ADU_ZONE` field. The 2026 RS-area counts use property coordinates matched to the final City boundaries because the replacement application feed has no ADU-area field.

The dated report documents area-specific Stage 1 and Stage 2 restrictions and clarifies that the totals are raw application counts, not completed ADUs, permits, or eligibility-adjusted rates.

## Following applications into construction

The refreshed [construction follow-up report](processed_20261018/construction_followup.md) uses a matched ADU construction permit as the basis for assuming construction, with the number of units taken from the application. Completion and occupancy evidence are supporting checks and are not required for inclusion. The report also compares the original matching recipe and documents alternatives for checking the assumption. Recreate it after refreshing sources and running prep:

```bash
Rscript scripts/match_strict_permits_to_preapprovals.R
Rscript scripts/track_application_construction.R
```

The legacy algorithm remains comparable to earlier results and now exports its full candidate matches. The construction follow-up considers all application statuses, normalizes addresses, groups permit revisions, checks subsequent permit issue dates, and retains the original permit's current status and milestone. It reports application records, addresses, and permit families separately, with an ambiguity flag and a review queue for address variations. Fixed follow-up windows account for how recently applications were submitted.

The primary estimate counts each matched property once using its latest linked approved application with a positive unit count, or the latest linked application with a count if none is approved. It uses historical `NEW_ADUS` or current `adu_applying_for`. The selected application, quantity, permits, and duplicate/conflict flags are saved in `construction_assumed_projects.csv`; `construction_application_status.csv` identifies the selected records and units counted. `construction_assumed_summary.csv` and the permit-year/application-year breakdowns summarize the estimate. Missing counts are flagged rather than imputed.

Using the October 18 snapshots, this gives **448 ADUs assumed constructed across 378 properties**. Summing all 430 matched application records before removing repeats would give 506 units. Three properties have differing application quantities; the selection rule is recorded so those cases can be reviewed. Permits that only remove or deconvert an ADU are excluded as construction triggers.

Completion and occupancy milestones remain descriptive evidence. Their absence does not exclude a matched property or reduce the application-based unit count. The estimate includes existing-unit legalizations and flags later removal permits, so it measures gross assumed construction/program delivery rather than current net housing stock. The report documents permit-specific inspection/signoff review, an official DOH–DOB crosswalk, parcel matching, Cityscape comparison, and physical corroboration as optional ways to check the assumption.

The [October 18 inspection sample](inspection_audit_20261018.md) checks three properties. Two have passed construction and trade inspections following their ADU permits; a third remains unresolved in the public address lookup. The dated inspection links and limitations are preserved in that audit and reproduced in the construction report.

The [preapproval-to-permit summary and portal inventory](processed_20261018/preapproval_to_permit_and_other_data.md) reports observed construction-permit matches for 370/816 historical issued preapprovals (45.3%), 26/509 current pre-certified applications (5.1%), and 396/1,325 combined (29.9%). It includes address-deduplicated and equal-follow-up comparisons, plus an October 18 catalog/schema audit of other ADU, permit, violation and inspection resources. The historical issued-preapproval view and ADU maps are derived resources; no separate ADU construction register or official application-to-building-permit crosswalk was located.

### Incomplete permits and later filings

Linked permit families without a completion or occupancy record are listed, sampled for manual review, and checked for later permits that could show the project continued under another number. Run after construction tracking:

```bash
Rscript scripts/summarize_incomplete_permits.R
Rscript scripts/sample_incomplete_permits.R
python3 scripts/download_later_permits.py
Rscript scripts/classify_later_permits.R
```

`incomplete_linked_permits.csv` groups each incomplete family by current status: active in inspections, expired, suspended, fee due, temporary/partial occupancy, or other. `incomplete_permits_review_sample.csv` is a fixed-seed stratified sample. It balances coach houses and in-building units within each stratum, adds legalization cases, and has blank reviewer columns. The downloader saves a dated `Building_Permits_Incomplete_ADU_Addresses_YYYYMMDD.csv` with every permit sharing each incomplete permit's exact City address fields, plus any permit whose description cites its number, along with query/count/hash metadata. The classifier excludes permits the construction tracker already grouped into the family. It writes one row per later permit (`later_permits_at_incomplete_addresses.csv`), the strongest later filing per incomplete permit (`incomplete_permits_later_activity.csv`), a status-by-category summary, and adds those columns to the review sample.

With the October 28 snapshots, 313 of 383 linked families are incomplete. 146 have a later or citing permit; 167 have none, including 53 of 110 expired and 26 of 52 suspended families. Reinstatements explain 13 of the 32 families active in inspections for more than two years. The reinstatement text sets deadlines to begin work or request inspections, which indicates a stalled project rather than completion. The construction tracker's revision parser does not link reinstatements, so these remain separate permit numbers. Contractor-change filings are the most common later activity (48 families). Their COMPLETE status refers to the administrative change and is not counted as completion evidence.

Later filings are evidence about project activity, not proof of construction or abandonment. Exact address matching misses address ranges and spelling variants. A later deconversion, demolition or replacement building permit can indicate removal or a changed plan; these are flagged for review rather than subtracted from the construction estimate.

### Time from preapproval to permit activity

The [approval-to-permit report](processed_20261018/approval_permit_timing.md) measures waits from recorded approval status dates. Recreate it after construction tracking:

```bash
python3 scripts/analyze_approval_permit_timing.py
```

Among the selected matched properties with an approved application and a nonnegative interval, the median is **76.5 days to permit application start** (308 observations; middle 50%: 32–163 days) and **166 days to permit issuance** (373 observations; middle 50%: 97–269 days). The application-start date is observed retrospectively for an issued permit; unissued/pending DOB applications are not comprehensively observed here. These are waits among successful matches, not forecasts for all approvals or estimates of City review time alone.

Historical `STATUS_UPDATED_DATE` is a last-update proxy for approval; current `action_date` records assignment of the current status and can reflect an administrative adjustment. Sixty-nine selected matched records have permit starts before recorded approval, and four have issuance before it; these remain flagged and are excluded from forward-wait summaries. Both application-start and issue dates use the original permit when revisions refer to a parent. Separate files preserve all approved applications, timing review cases, feed comparisons, and equal-follow-up windows measured from approval.

The report also documents the permit requirement and its measurement implications. The official sources do not establish a general permit-free ADU route. Existing unauthorized units can physically predate legalization; a missing match can also reflect pending work, a larger project permit, or address/text mismatch. Keep those possibilities distinct from legally creating an ADU without permitting, and retain the existing permit-based construction assumption without requiring completion evidence.

## Housing type of application properties

The [housing-type report](processed_20261018/housing_types.md) and `application_housing_types.csv` classify all 1,591 application records. Two measures are retained separately:

- **Units on the lot when applying:** historical `CURRENT_DUS` and current `dwelling_units_in_lot`. There are 352 one-unit applications (22.1%), 1,210 with two or more units, 25 with zero reported units, and four missing counts. A one-unit lot is a single-family proxy; a two-unit lot does not necessarily mean a two-flat. The current feed also allows planned principal-building units, excluding proposed ADUs.
- **Latest assessor classification:** tax year 2026 public Cook County situs addresses, parcel classes, and residential-building cards. Matches cover 1,514 applications (95.2%): 320 have a single-family class, 1,023 a two-to-six-unit apartment class, and 103 a larger/corridor-apartment class. The remaining categories and unresolved matches are in the report. Single-family tax classes can include multiple building cards, and assessor records can lag construction.

To refresh and reproduce after application prep and construction tracking:

```bash
python3 scripts/download_application_housing_data.py
python3 scripts/classify_application_housing.py
```

The downloader saves dated `housing_sources_YYYYMMDD/` extracts and metadata with source refresh times, selected fields, queries, and hashes. It matches normalized base addresses, including apartment suffix variants, and uses City permit PINs for an additional 15 application records. It keeps all candidate PINs and flags conflicting uses; it does not assign the nearest parcel. `--tax-year`, `--as-of`, and `--applications` can select the source year, filename date, and prepared application input explicitly.

The classifier writes an all-application file, application-time and assessor summary tables, a review list, a latest-application-per-address file, and `construction_assumed_housing.csv`. The construction join preserves the 448 ADUs assumed constructed across 378 selected properties. Of these, 53 properties and 53 assumed ADUs have a one-unit application baseline. The report documents source definitions, duplicate handling, multiple building cards, and differences between application-time and current tax records.

## Eligible-property denominators by area and housing type

The [property-denominator report](processed_20261018/property_denominators.md) and `eligible_properties_by_area_housing_type.csv` give single-family and multifamily property-site counts for all five pilot areas, all ten current expansion areas, and the eligible RT/RM and B/C areas outside those numbered polygons. Both all-eligible-zoning and RS-only counts are provided within the ten expansion polygons: RS area restrictions apply to the RS-only subset. Rowhouse/townhome and mixed-use categories are kept separately, with an additional single-family-plus-rowhouse count.

The pilot estimate uses 2021 assessor stock and an archived December 2021 City zoning map. A May 2020 zoning sensitivity applies the last available pre-pilot snapshot to the same stock. The expansion estimate uses 2026 assessor stock and current City zoning/RS-area layers downloaded October 18. A separate sensitivity counts current stock in the old pilot footprints; these vintages are labeled rather than treated as exact launch-day inventories.

These denominators count properties potentially eligible in principle under observable geography, zoning, age, and unit-count rules. They do not certify owner occupancy, annual block-cap availability, administrative adjustments, existing ADU capacity, unit legality/age, or physical/code feasibility. Condition and missing-information counts are retained. The pilot's four-unit principal-building ceiling for coach houses is applied only to that stage; the current coach-house provision does not retain it.

Condo-unit PINs are collapsed to their PIN10 building/site identifier. Explicit assessor tieback links merge parcels across PIN10s where assessment is prorated, and identified parking/common-only condo sites are removed. This avoids counting each condo unit or building card as a separate ADU opportunity. Each site's member identifiers, type, age, zoning, geography, and condition flags remain in the audit files. Tax sites and representative centroids approximate legal zoning lots.

Reproduce with:

```bash
python3 scripts/download_denominator_data.py
python3 scripts/download_denominator_commercial_age.py
python3 scripts/build_property_site_crosswalk.py
Rscript scripts/build_property_denominators.R
python3 scripts/summarize_property_denominators.py
```

The dated source bundle retains 2021/2026 Chicago parcel, building-card and condo records, supplementary commercial-building ages, original pilot/current RS boundaries, current full zoning, archived zoning snapshots, and query/count/hash metadata. Commercial ages use the latest observation no later than the stock year; Chicago's available valuation years here are 2021 and 2024.

`applications_per_eligible_property.csv` adds distinct application sites and rates per 1,000 properties, using the same stock-based housing definition in numerator and denominator. All-status and approved-only numerators are separate. The crosswalk and coverage files show unmatched and out-of-screen applications. These are matched application-site rates over different exposure periods, rather than complete or directly comparable take-up rates among verified eligible owners.

## ADU development per year per eligible site

The [development-rate report](processed_20261018/development_per_eligible_site.md) combines permit-linked application unit counts with the matching stage's property-site denominators. It reports **ADU units per 1,000 potentially eligible sites per year**, separately for single-family and multifamily properties, every ordinance area, and the RS-zoned subset. Calendar-year tables include zero-output areas and split 2026 at the April 1 expansion. Partial years use their observed fraction of a calendar year.

Development retains the agreed assumption that a matched ADU construction permit implies construction, using the selected application's unit quantity. The earliest qualifying permit issue linked to that application supplies the timing proxy. Completion evidence is not required. Pilot-period permits use 2021 property stock; expansion-period permits use 2026 stock, including permits arising from older pilot applications. The carryover quantities are flagged so expansion-period activity is not automatically attributed to the expansion policy.

Recreate after construction tracking, housing classification and denominator preparation:

```bash
python3 scripts/analyze_development_rates.py
```

`development_rates_by_stage.csv` gives annualized stage averages; `development_rates_by_year.csv` gives calendar-year rates. `development_project_site_audit.csv` retains every selected address project, application and permit stages, site/type mappings and exclusions. `development_rate_coverage.csv` reconciles the full unit estimate, and `development_rates_metadata.json` records dates, conventions and input hashes. These fixed-stock rates describe gross assumed delivery, including legalizations; potentially eligible sites are not individually certified, and the short expansion observation window has much less time for recent applications to obtain permits.

## Measurement notes

- Historical applications report `AFF_ADUS`, the minimum affordable ADUs required. The replacement feed reports `number_affordable_units_required`; prep maps both to `aff_adus` for the combined analysis.
- The current feed has no rows with the literal status `Issued`. Its status vocabulary includes `Pre-Certified` and `Pre-Certified: admin adjust`; these are kept as a separate group rather than recoded as historical `Issued` records.
- Historical submissions end on March 16, 2026, and current submissions begin March 31, 2026. The source exports contain no records dated March 17 to 30.
- The current feed's affordable-unit requirement is a requirement recorded at application time, not evidence that an ADU was completed, rented, or remained affordable.
- The new feed does not provide the historical community-area and ADU-zone fields. Those values are left blank for current records.
- The current feed also records `fee_affordable_units_required`, affordability-document indicators, and the applied-for ADU count. The combined headline uses required affordable units divided by proposed/applied-for units where reported, and reports recorded required-fee totals when available.
- The available fields do not directly establish rent limits, AMI limits, covenant duration, completion, or occupancy. The construction estimate therefore uses the explicit permit-based assumption described above.
