# Parking data sources for the parking-minimum model

Checked 2026-11-13 against the codebooks. The ACS prep script is run; the OSM check is a one-city test.

See the [Chicago near-transit parking and zoning pilot](../../docs/chicago_transit_parking_pilot.md)
for the pilot and a 101-record permit screen; many zoning classifications remain unresolved.
The [2019–2026 rebuild](../../docs/chicago_transit_parking_rebuild.md) (code in `chicago_rail_permits/`) has the current project data and comparison.

## Survey sources

| Source | Parking item | Covers | Geography | Verdict |
|---|---|---|---|---|
| **Rental Housing Finance Survey (RHFS)**, 2018 codebook | `OFFSTPARK`: number of off-street spaces (properties with 2+ units). `OFFSTPARKAHS`: has off-street parking (1-unit rentals). `IPARKING`: parking included in rent. All on PUF and IUF. | Rental properties, including multifamily | `REGION` and `FIPST` are **IUF only** (restricted); PUF has neither | **Best direct source of spaces per multifamily property.** National only on the PUF, so it calibrates a spaces-per-unit rate by building size, not a local rate. |
| **American Housing Survey (AHS)** | `GARAGE` (garage/carport included with unit), `INCP` (off-street parking provided), `EPRKG*` (parking lots near the building), `PTCOSTPARK` (monthly parking spending, transportation supplement). | All occupied and vacant units | National and some metros | Yes/no only, no space counts. No on-street variable found. The 1997+ codebook I read lists these for survey years through 2013; **I did not confirm the post-2015 redesign keeps them.** |
| **Survey of Construction (SOC)** | `GAR`: 1, 2, or 3+ car garage, or other (carport, driveway, other off-street). | New **single-family** homes only | Census division and metro / non-metro | Useful for new-build single-family. Does not cover multifamily. The microdata documentation I read says annual files for 1999-2015; check for newer files. |
| **Survey of Market Absorption (SOMA)** | Only whether parking is included in rent: **73%** of unfurnished new rental apartments (2016 completions). | New buildings with 5+ units | Published tables | Tells you parking is bundled, not how many spaces. Not useful for the model. |

## OpenStreetMap (Chicago test, `amenity=parking`)

- 9,443 features. 4,501 have no `parking=*` subtype, 3,461 are surface lots, 844 are `lane` (on-street), 313 `street_side`, 261 multi-storey.
- Only **1.5%** (140) have a `capacity` tag. Tagged capacity sums to about 27,600 spaces, which is far below any plausible total for Chicago.
- Verdict: **do not use OSM for space counts.** It is usable for lot geometry (surface-lot area per tract), which is a rough proxy for land devoted to parking. Query used Overpass with `area["name"="Chicago"]`. One city only; other places may differ.

## ACS vehicles per household (Illinois tracts)

Script: `acs_vehicles_tract.R`. Output: `output/il_tract_vehicles_tenure_structure.csv` (3,265 tracts).

- **Structure type by vehicles is not published at tract level.** The ACS has `B25044` (tenure by vehicles) and `B25032` (tenure by units in structure) but no table that crosses them. A real tenure x structure x vehicles rate needs ACS PUMS at PUMA level plus a bridge to tracts. Not done.
- The output has vehicles per household, share with no vehicle, and share with 2+ vehicles, each by owner / renter / all, plus renter and owner household counts by structure group (1 unit, 2-4, 5-19, 20+).
- "5 or more vehicles" is coded as 5, so means run slightly low where that group is large.
- Illinois (household-weighted): **1.68** vehicles per household overall, **1.96** owners, **1.10** renters. 47 tracts are flagged low-count.
- Ecological check, not a household rate: renter vehicles per household fall from **1.35** in tracts with under 25% of renters in 5+ unit buildings to **0.83** where over 75% are.

## RTA "People Over Parking Act" map layers (downloaded 2026-11-13)

Source: the RTA/NITA Instant App (item `ba44a9b4220f43aeb2e42b8f63f7f5e3`), which reads a web map with the layers below. Saved as GeoJSON (WGS84) in `data/raw/rta_people_over_parking/` (gitignored, like the rest of `data/raw`).

| File | Source service | Features |
|---|---|---|
| `impact_area.geojson` | `services5.arcgis.com/NIHJ1cAxHq972sDH/.../People_Over_Parking_Impact_Area/FeatureServer/0` | 1 dissolved multipolygon, about 1,289 km2 |
| `municipalities.geojson` | `.../MUNICIPALITIES/FeatureServer/0` | 333 places; `RTA_SERVICE_AREA` = 1 for 274 |
| `cta_stations`, `cta_rail_lines`, `cta_bus_routes`, `metra_stations`, `metra_rail_lines`, `pace_bus_routes` | `gis.rtams.org/.../Transit_Services/MapServer/0-5` | 148 / 11 / 127 / 242 / 15 / 148 |

Notes:
- The impact area is **one dissolved polygon with no attributes**, so it can't be split by hub vs corridor or by municipality without an overlay.
- It covers only the RTA (northern Illinois) region. Champaign-Urbana, Bloomington, and other downstate places are not in it, so downstate coverage must be computed from GTFS.
- I did not download the parcel layer (`Parcels_2025`) the web map also lists.
- The layer carries no vintage or definition text, so I can't tell whether it reflects the pending HB2335 hub definition.

## People Over Parking Act coverage rebuilt from GTFS (2026-11-13)

Script: `pop_act_coverage.R`. Outputs in `output/`: `il_bg_act_coverage.csv` (share of each 2020 block group inside the Act area, plus households), `act_coverage_summary.csv`, `act_coverage_validation_vs_rta.csv`, and statewide polygons `act_coverage_{strict,loose}.geojson`.

Run from the repository root after downloading the GTFS and other source data:

```bash
python scripts/download_data.py gtfs_il
Rscript prototypes/transit_frequency_il/build_frequency.R
Rscript prototypes/parking_demand/pop_act_coverage.R
Rscript -e 'testthat::test_file("prototypes/parking_demand/tests/test-transit-hubs.R")'
```

Method (an approximation of the NITA mapping): all-day rail stations, including Amtrak, get a 1/2 mile buffer. The all-day rail inventory has 33 Amtrak stops within 1/2 mile of Illinois, including border stations; 21 stop points were outside the previous strict footprint.

**Ferry terminals are excluded**, although the statute includes qualifying terminals. In the previous snapshot, the three included ferry records added no area: their half-mile buffers were entirely within existing rail buffers. That check does not establish that all qualifying ferries were identified. This exclusion can understate coverage elsewhere; the map is not a complete legal map.

A bus stop qualifies if one route reaches 4 trips (a 15-minute interval) in any single peak clock hour, AM 6-9 or PM 3-6. Routes may also qualify by combining, but only where the stops that qualify solely through combining run at least 1 mile (NITA combines overlapping routes only over 1+ mile). Corridors are route shapes kept near qualifying stops, buffered 1/8 mile; bus-bus hubs are crossings of two selected route shapes at 30 degrees or more, buffered 1/2 mile. Neither route must separately reach four trips, but each must serve a qualifying stop within 150 meters of the crossing. This checks proximity only. Every distinct route pair and every point of a multipoint intersection is tested. "Strict" counts one direction; "loose" adds both directions. Four trips in a clock hour approximates frequency; it does not check the actual intervals. Earlier versions summed all routes at a stop on 4-7 pm window averages (47% of households) and then on any hour with no overlap rule (49-50%, overshooting the RTA map).


**Validation:** `act_coverage_validation_vs_rta.csv` compares the rebuilt coverage with the saved regional map in the six RTA counties, not the whole state. The map and GTFS have different dates and definitions; matching it is a useful check, not proof of legal coverage. After the crossing repair and 150-meter stop check, intersection over union rose from 0.794 to **0.806**. The strict footprint covers 87.3% of the regional map (previously 89.5%), and 91.3% of the modeled area is inside that map (previously 87.5%). The improvement in overall overlap comes with more missed area.

**Downstate.** The strict footprint covers an estimated 93,374 households (5.2%), down from 100,833 before the crossing update. These estimates spread block-group households uniformly over each block group's area. See `act_coverage_summary.csv` for the loose estimate.

Gaps: ferry terminals are excluded; Shawnee has no shapes; some feeds are stale or lack service on the reference date (see `transit_frequency_il/output/feeds_used.csv`); household shares assume uniform density within block groups. The [statutory definitions](https://www.ilga.gov/legislation/ILCS/details?ActID=4651) were read directly for sections 5-5 and 5-10, not the full legislation. NITA's [methodology](https://nita.illinois.gov/uploads/files/general/About-NITA/PeopleOverParkingAct_PolicyApproach_WithAppendices_10.14.2026-3.pdf) was read through page 4 and the beginning of appendix A, not the remaining appendices.

## Transit commute share (ACS B08301)

The results in this section and the following population section predate the intercity-rail update; regenerate their scripts before comparing them to the new footprint.

`transit_commute_share.py` joins ACS 2024 5-year workers by means of transportation (public transit excluding taxi) to the footprint by block-group area share. Outputs: `output/il_bg_transit_commute.csv`, `output/transit_commute_summary.csv`.

| Area (strict) | Transit share inside | Transit share outside | Share of transit commuters inside |
|---|---|---|---|
| Illinois | 14.1% | 1.9% | 78% |
| RTA six counties | 14.6% | 3.0% | 80% |
| Downstate | 4.0% | 0.6% | 26% (loose 34%) |

Per-county rows are in the summary CSV. Shares are area-allocated, so small footprints are approximate.

## Population inside the footprint (2020 blocks)

`block_population_in_footprint.py` uses the 2020 PL 94-171 file (all 369,978 Illinois blocks; population sums to the state's 12,812,508). It places each block in the footprint by its Census internal point, so it needs no area-share assumption. Output: `output/block_population_in_footprint.csv`. Download the input with `python scripts/download_data.py decennial_pl`.

| Area | Population in footprint (strict / loose) | Share of population (strict / loose) |
|---|---|---|
| Illinois | 4.08M / 4.32M | 31.8% / 33.7% |
| RTA six counties | 3.86M / 3.95M | 45.6% / 46.8% |
| Downstate | 0.22M / 0.37M | 5.1% / 8.4% |

These agree with the household shares from block-group area allocation (downstate 4.9% / 8.3%), so the uniform-density assumption does little harm at this scale.
