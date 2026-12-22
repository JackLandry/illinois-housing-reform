# Illinois: larger parking cuts based on household vehicles

**Exploration only; the central model and app are unchanged.** Results are statewide additional net permits and finished homes over the same five-year current-law baseline as the native Illinois parking model.

## Scope and mechanics

Only buildings with 5+ homes in tracts with <=10% non-driver commute share receive the additional vehicle-gap cut. Buildings with 2-4 homes keep the existing curve; single-family homes keep their parking and have no response. Smaller apartment construction can change indirectly through shared statewide price feedback.
Parking before reform is the native model's 1.25 x renter vehicles per household, so a renter-based target with a cushion of 25% or more equals or exceeds it and adds nothing. Keep the native model's local repeals, state-law exemption shares, tract economics, land prices, density gate, demolition shares and timing. Do not restore already-removed minimums. Reconstruct the central result from prepared inputs and require agreement with saved outputs before writing any sensitivities.
Observed survey estimates: ACS 2020-2024 B25046 aggregate vehicles / B25003 occupied households, for all households and renters by tract. Use a labeled county fallback only where the tract mean is unavailable. This avoids treating the B25044 5+ category as exactly five, but neither mean isolates new apartments.
Assumed target spaces = vehicles per household x (1 + cushion). Test cushions of 0%, 10%, 25% and 50%, and constrained-builder shares of 34% and 77%. These shares are illustrative ends from the existing car-dependent plan, not measurements for Illinois suburbs. Apply the larger of the vehicle-gap cut and existing curve cut to constrained builders; do not add them. Other builders keep the curve. Expand builder cohorts before nonlinear economics and clear statewide prices once. Dropped spaces retain the central 50%-of-cost value treatment.

## Statewide results

| Case | Net permits | Net finished |
|---|---:|---:|
| Central | 49 | 31 |
| all HH; cushion 0%; constrained 34% | 63 | 40 |
| all HH; cushion 0%; constrained 77% | 81 | 52 |
| all HH; cushion 10%; constrained 34% | 55 | 35 |
| all HH; cushion 10%; constrained 77% | 62 | 40 |
| all HH; cushion 25%; constrained 34% | 51 | 33 |
| all HH; cushion 25%; constrained 77% | 53 | 34 |
| all HH; cushion 50%; constrained 34% | 50 | 32 |
| all HH; cushion 50%; constrained 77% | 51 | 32 |
| renter HH; cushion 0%; constrained 34% | 121 | 77 |
| renter HH; cushion 0%; constrained 77% | 211 | 135 |
| renter HH; cushion 10%; constrained 34% | 89 | 57 |
| renter HH; cushion 10%; constrained 77% | 139 | 89 |
| renter HH; cushion 25%; constrained 34% | 49 | 31 |
| renter HH; cushion 25%; constrained 77% | 49 | 31 |
| renter HH; cushion 50%; constrained 34% | 49 | 31 |
| renter HH; cushion 50%; constrained 77% | 49 | 31 |

## Vehicle comparison for eligible 5+ homes

Means are weighted by projected homes outside the state-law footprint, with a remaining minimum (not a repeal) and <=10% non-driver share. These are not all households statewide.

| Area | Homes in scope / 5 yr | Spaces before | All vehicles / HH | Renter vehicles / HH | Renter gap with 25% cushion |
|---|---:|---:|---:|---:|---:|
| Downstate | 3672 | 1.72 | 1.88 | 1.37 | 0.00 |
| Cook (incl. Chicago) | 897 | 1.57 | 1.55 | 1.26 | 0.00 |
| Collar Counties | 6097 | 1.86 | 1.88 | 1.49 | 0.00 |

## Largest place contributions, renter 25% cushion / 77% constrained

| Place | Net permits |
|---|---:|
| Oswego village | 3 |
| Skokie village | 3 |
| St. Charles | 2 |
| Arthur village | 2 |
| Naperville | 2 |
| East Peoria | 1 |
| Chicago | 1 |
| Jerseyville | 1 |

## Limits and source read levels

All-household means include detached owners; renter means include rented houses, older buildings, senior and student housing. Neither measures cars in new 5+ market-rate buildings. Means hide assigned-space constraints and peak visitor demand. No ACS margins of error are propagated; these scenarios are not confidence intervals. The list of places that have ended minimums may be incomplete, and mapped state-law exemptions do not establish legal eligibility.
The ACS numeric tract/county extracts and existing repository model/assumption descriptions were inspected. The broader ACS methodology, questionnaire instructions and original studies supporting constrained-builder shares are not covered by this run. Municipal source read levels remain in states/PARKING_ORDINANCE_REREAD.md and docs/parking_sources.md. Census data are U.S. government works; no new dependency or external code is added.
Next evidence needed: household microdata by building size, tenure, bedrooms and construction year, plus actual suburban project spaces required/provided and parking occupancy. Until then, keep this as unmeasured upside, not the headline.

## Reproduce

Run `Rscript prototypes/parking_il/explore_vehicle_gap.R` after the documented current-law parking rebuild. It reads `il_tract_parking.csv` and underlying national ACS files, and writes only `vehicle_gap_*` outputs. No headline or app inputs are overwritten.
