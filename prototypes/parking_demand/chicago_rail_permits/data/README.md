# Data for the Chicago near-rail parking analysis

Everything scripts `01`–`05` need is here, except the hand-checked 2024–2026 table in `docs/chicago_transit_parking_screen.md`. These are small extracts (about 5 MB in total), not the full sources. `00_get_data.R` refreshes all but the station points.

| File | Contents | Source (accessed 2026-12-14 unless noted) |
|---|---|---|
| `permits_near_rail.csv` | New-construction permits within 0.5 mi of rail whose text names 10+ units, plus the 2024–2026 screen | City of Chicago, `ydr8-5enu` |
| `zoning_current_sites.geojson` | Current zoning districts containing those permits | City of Chicago, `dj47-wfun` |
| `zoning_2016_sites.geojson` | January 2016 zoning districts at the same sites | City of Chicago, `xfyf-x4kx` |
| `clerk_rezonings_passed.csv` | City Council zoning reclassifications that passed, introduced 2010 onward | Chicago City Clerk eLMS API |
| `assessor_addresses.csv` | Property numbers at the permit addresses, 2025; no owner fields | Cook County Assessor, `3723-97qp` |
| `assessor_condo_units.csv` | Condo homes and deeded parking spaces at those numbers, 2025 | Cook County Assessor, `3r7i-mrz4` |
| `cta_stations.geojson`, `metra_stations.geojson` | Station points | RTA People Over Parking map, copied from the Nov 13 download |
| `projects_2019_2023_text.csv` | Output of `01_build_projects.R` | Derived |
| `projects_2019_2026.csv` | Output of `03_compare.R`, one row per project | Derived |

Hand-checked parking counts and their source links are in `../manual_checks.R`.

The assessor files are for checking these past projects only. They must not feed Illinois predictions, which are parcel-free.
