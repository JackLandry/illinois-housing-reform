# Parking minimums: when do they bind? (design note, 2026-11-13)

Status: design only. Nothing here is implemented. Complements `illinois_parking_minimums_review.md` (what the law says) and `prototypes/parking_demand/` (vehicle ownership and spaces per property).

## Core idea: two separate questions

Removing a parking minimum affects two different things. Keep them apart in the model.

1. **Does the minimum constrain the developer?** Depends on lot size, allowed units, and required spaces. It can bind even where nobody owns a car. This drives **how much more gets built**.
2. **What do residents do once it is removed?** Depends on car ownership and on whether overnight street parking is legal. This drives **spillover cost**, not feasibility.

Best case for removal: Q1 high (small lots, minimum binds) and Q2 low (low car ownership, or street parking restricted). Large lots with ample room: minimum never binds, so removal changes little.

## Q1: does the minimum bind?

Binds when `lot area - building footprint - setbacks < required spaces x ~300 sq ft` (incl. aisle), for the unit count zoning allows. Plugs into the existing feasibility test (Missing Middle approach).

Illinois predictions must be parcel-free, so lot size needs proxies:

- Housing units per acre (block group), from the SLD data already in the repo.
- Building-footprint coverage per block (Microsoft / Overture footprints).
- California parcels (allowed for training/validation) to learn a density-to-lot-size mapping, then apply it in Illinois. Check `prototypes/adu_uptake_ca/compare_parcel_lots.R` and `parcel_lot_features.R` first; not yet read for this note.

### ACS lot size (`ACR`): checked, too coarse

- Exists **only in PUMS**; the ACS publishes no acreage table.
- Three bins: under 1 acre, 1 to under 10, 10+. Single-family houses and mobile homes only.
- Under 1 acre covers nearly all urban and suburban lots, so it cannot separate a 3,000 sq ft lot from a 20,000 sq ft one.
- Geography is PUMA, not tract. Excludes multifamily.
- The 2024 ACS changed how acreage is derived (administrative records). Do not pool 2024 with earlier years without reading the Census user note (2025-05).
- Use at most as a large-lot flag (share of single-family homes on 1+ acres per PUMA).

## Q2: spillover

- Overnight on-street legality is set by municipal code. There is no statewide dataset. Options: code ordinances for in-scope municipalities (no restriction / snow-only / overnight ban with permits / ban); Chicago permit-zone and winter-ban layers; OSM `parking:condition` as a patchy cross-check.
- Existing garages or driveways say nothing about whether street parking is a legal fallback, so imagery and garage counts are supply proxies only, not legality.
- Curb capacity (curb length / ~20 ft, minus driveway cuts) against ACS vehicles gives physical pressure, not legality.
- Imagery (NAIP, CMAP land-use inventory, OSM `amenity=parking`) shows supply at one daytime snapshot; it cannot show overnight occupancy or space-to-unit assignment. Not verified: CMAP inventory vintage and whether it includes residential driveways; which Cook County planimetric layers exist.

## Open items

- Verify Chicago dataset names/vintages and suburban ordinance claims (made from memory).
- Decide whether the Python needed for NAIP segmentation is worth an exception to the R-first rule; probably not for a first pass.
