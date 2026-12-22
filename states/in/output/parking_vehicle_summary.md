# Indiana: household vehicles and larger parking cuts

**Exploration, not a revised headline.** The additional vehicle-based cut applies only to buildings with 5+ homes. Buildings with 2-4 homes retain the existing commute curve; single-family homes do not respond. All results are statewide net additional permits or finished homes over five years relative to the same baseline, with existing economics, demolition, response ramps and statewide price feedback unchanged.

## Observed inputs and assumed decisions

- **Observed survey estimates:** ACS 2020-2024 B25046 aggregate vehicles available / B25003 occupied households, separately for all households and renters. This avoids counting the B25044 open-ended 5+ category as exactly five. These are vehicles available, not necessarily owned cars, and not a census of actual parking demand.
- **Geography:** use the place estimate, or an explicitly labeled county fallback. BPS unincorporated rows use whole-county ACS estimates, including incorporated places. Household counts are population estimates, not the number of survey respondents.
- **Assumed target:** vehicles per household x (1 + cushion). Test 0%, 10%, 25% and 50% for visitors, vacancies, household mismatch and other reasons to supply more spaces than the mean. A percentage cushion is illustrative, not measured.
- **Assumed constrained share:** 34% and 77% are illustrative ends from the existing car-dependent plan, not suburban measurements. Apply the larger of the existing curve cut and the vehicle-gap cut to these builders, not their sum. Other builders keep the existing curve. Run separate cohorts before costs and shared price feedback, rather than putting their average parking into the nonlinear model.
- **Scope:** only buildings with 5+ homes in places with non-driver commute share <=10% (the commute threshold is assumed) can gain the additional vehicle-gap cut. Smaller buildings and more walkable places retain their existing treatment. Places already at zero minimum cannot gain a vehicle-gap cut. Houses remain outside the response. Smaller buildings can still be affected indirectly by shared statewide price feedback.
- **No additional value assumption:** dropped spaces still retain the central 50%-of-cost value treatment; do not also assume these spaces have no tenant value. Land costs and the density gate stay fixed, isolating the larger-cut question.

## Comparison

| Case | Net permits | Net finished |
|---|---:|---:|
| Central | 262 | 160 |
| Every place cuts parking 10% | 404 | 256 |
| all HH; cushion 0%; constrained 34% | 299 | 183 |
| all HH; cushion 0%; constrained 77% | 345 | 212 |
| all HH; cushion 10%; constrained 34% | 270 | 165 |
| all HH; cushion 10%; constrained 77% | 281 | 172 |
| all HH; cushion 25%; constrained 34% | 262 | 160 |
| all HH; cushion 25%; constrained 77% | 263 | 160 |
| all HH; cushion 50%; constrained 34% | 262 | 160 |
| all HH; cushion 50%; constrained 77% | 262 | 160 |
| renter HH; cushion 0%; constrained 34% | 481 | 299 |
| renter HH; cushion 0%; constrained 77% | 757 | 475 |
| renter HH; cushion 10%; constrained 34% | 419 | 260 |
| renter HH; cushion 10%; constrained 77% | 618 | 387 |
| renter HH; cushion 25%; constrained 34% | 338 | 208 |
| renter HH; cushion 25%; constrained 77% | 435 | 270 |
| renter HH; cushion 50%; constrained 34% | 271 | 165 |
| renter HH; cushion 50%; constrained 77% | 282 | 172 |

## Largest car-dependent places

| Place | Homes in 5+ buildings / 5 yr | Minimum | All vehicles / HH | Renter vehicles / HH | Existing cut % | Renter gap, 25% cushion |
|---|---:|---:|---:|---:|---:|---:|
| Indianapolis | 4189 | 1.00 | 1.65 | 1.26 | 2.1 | 0.00 |
| Lafayette | 2885 | 1.70 | 1.54 | 1.22 | 2.0 | 0.17 |
| Carmel | 2807 | 2.14 | 1.99 | 1.44 | 1.2 | 0.34 |
| Westfield | 2239 | 2.00 | 1.91 | 1.47 | 1.4 | 0.16 |
| Allen County | 2228 | 1.75 | 1.83 | 1.30 | 1.5 | 0.12 |
| Noblesville | 1812 | 1.58 | 1.99 | 1.54 | 1.0 | 0.00 |
| Fishers | 1724 | 1.40 | 1.96 | 1.44 | 1.1 | 0.00 |
| Jeffersonville | 1340 | 1.70 | 1.75 | 1.27 | 1.7 | 0.11 |
| Greenwood | 1168 | 1.75 | 1.88 | 1.48 | 1.4 | 0.00 |
| St. Joseph County Unincorporated Area | 698 | 1.75 | 1.76 | 1.24 | 2.7 | 0.20 |
| Greenfield | 592 | 1.50 | 1.86 | 1.46 | 1.4 | 0.00 |
| Elkhart | 493 | 2.00 | 1.60 | 1.23 | 1.6 | 0.46 |

## What this cannot establish

All-household means include detached-house owners and can overstate apartment demand; renter means include rented houses and older, senior and student housing and can understate new market-rate apartment demand. Neither is a true new-apartment rate. Means also hide household distributions, assigned-space constraints and peak visitor demand. No ACS margins of error or sampling uncertainty are propagated; the scenario grid is not a confidence interval. New homes and lower parking costs could themselves change vehicle ownership.

The next refinement is household microdata by building size, tenure, bedrooms and construction year, with sample-size diagnostics; PUMAs cannot be treated as municipalities. Even that would not identify which builders are constrained. Compare spaces required and actually provided in suburban project records, plus parking occupancy, before promoting any result to the headline.

## Reproduction and source read levels

Run `Rscript states/explore_parking_vehicles.R in` after the state's baseline and documented national downloads. Outputs: `parking_vehicle_places.csv` (includes coverage labels and estimated households), `parking_vehicle_sensitivity.csv`, `parking_vehicle_by_place.csv` and this note. No central outputs or app inputs are overwritten.

Source read: the complete B25046 estimate-field labels for total/owner/renter and the local B25003/B25046 place/county numeric extracts were inspected. Metadata: https://api.census.gov/data/2024/acs/acs5/groups/B25046.json and https://api.census.gov/data/2024/acs/acs5/groups/B25003.json. Public Census data are U.S. government works; no external code or new dependency was added. Municipal-code read levels remain those in `states/PARKING_ORDINANCE_REREAD.md`. Binding-share evidence was read only through the existing repository plan, not the original studies for this run.
