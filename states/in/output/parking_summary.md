# Indiana: Parking Requirement Reduction (first pass)

- **Headline:** removing parking minimums statewide adds about **343** net homes permitted over five years (tested range 80 to 711; 80 to 770 with the extreme high case) and about 214 finished. That is **0.17%** of projected growth of 125,735 homes.
- Split: 291 from the **cost channel** (parking becomes cheaper, so more projects pay) and 52 from the **density channel** (parking was capping the number of homes on a lot). Only 2+ unit buildings respond; houses are assumed not to.
- Scope: 42,911 homes per five years in multi-unit buildings, in 148 places. Parking starts at 1.25 spaces per renter vehicle (ACS B25046 and B25003, with a county fallback). Local repeals and coverage shares come from `local_data/parking_minimums.csv` (STATE-INPUT).

**Status: first pass.** Every input is labeled observed, estimated, borrowed from Illinois or assumed.

## How it works

1. **Who responds (observed).** Multi-unit permits by place and size (Census Building Permits Survey). Houses are assumed not to respond.
2. **How much parking would be dropped (estimated, borrowed).** Where minimums go, builders keep voluntary parking = baseline x (1 - cut). The cut is an S-curve in the share of workers who do not drive to work (ACS B08301), fitted to seven reform cities in the US (borrowed from Illinois). Walkable places cut more.
3. **Cost channel.** Net savings as a share of apartment value from the fee model translate into extra permits with the state's estimated Baum-Snow and Han linear supply elasticity of 2.27 (quadratic alternative 2.02). Missing county values use the statewide permit-weighted apartment value. Parking costs remain Illinois non-Chicago averages (BORROWED-FROM-ILLINOIS).
4. **Density channel.** Where parking caps units on a lot, freed lot area allows more homes. Only dense places count (tracts of 2,000+ homes per square mile; share per place from the 2020 census blocks).
5. **Price feedback and timing.** Cheaper homes lower prices a little statewide, discouraging some building elsewhere; offsets are included. Costs ramp in like the fee model and density gains like upzonings; completions lag permits by 17 months. All borrowed.

## Does the portable version reproduce Illinois?

Run on Illinois with place-level inputs (not tract-level), the portable code returns 49 permits against the published 49 (ratio 0.99) and 30 vs 31 finished. Check: `states/_template/validation/parking_illinois_check.R`. See the validation table for individual sensitivity comparisons.

## Sensitivities (net permits and finished over five years)

| Case | Net permits | Net finished |
|---|---:|---:|
| Central | 343 | 214 |
| Fixed prices (no statewide price feedback) | 350 | 219 |
| Sharper curve (fits the seven cities best) | 215 | 133 |
| Gentler curve | 554 | 349 |
| Curve fitted without Cincinnati | 363 | 227 |
| Every place cuts parking 10% | 669 | 428 |
| Elasticity 0.5 | 116 | 67 |
| Elasticity 3 | 436 | 275 |
| Parking never limits unit count | 292 | 190 |
| Parking limits unit count in a third of projects | 326 | 206 |
| Parking always limits unit count | 394 | 239 |
| Dropped spaces worth a quarter of their cost | 491 | 310 |
| Dropped spaces worth three quarters of their cost | 196 | 119 |
| Cost per space 25% lower | 269 | 166 |
| Cost per space 25% higher | 417 | 262 |
| 1.0 spaces per renter vehicle | 276 | 172 |
| 1.5 spaces per renter vehicle | 410 | 256 |
| Flat 1.60 spaces per apartment | 347 | 216 |
| Range low: sharper curve, elasticity 0.5 | 80 | 45 |
| Range high: gentler curve, elasticity 3 | 711 | 452 |
| High: gentler curve, elasticity 3, always limits units | 770 | 480 |
| Quadratic Baum-Snow and Han supply elasticity | 311 | 193 |
| Indianapolis already has no minimums | 326 | 203 |

## Where it comes from (largest places)

| Place | Homes per 5 yr (2+ units) | Non-driver share % | Baseline spaces/unit | Net permits |
|---|---:|---:|---:|---:|
| West Lafayette | 3,585 | 37.9 | 1.55 | 232 |
| Indianapolis | 4,450 | 5.3 | 1.58 | 17 |
| Tippecanoe County Unincorporated Area | 1,259 | 10.4 | 1.68 | 10 |
| Lafayette | 2,920 | 5.2 | 1.53 | 9 |
| Allen County | 2,469 | 3.6 | 1.63 | 6 |
| Carmel | 2,823 | 2.6 | 1.80 | 5 |
| Westfield | 2,457 | 3.1 | 1.84 | 5 |
| Monroe County | 3,892 | 12.2 | 1.67 | 4 |

## What would change this

- **Indiana's actual minimums and state law (CHECK-LOCAL, potentially the largest input).** The model uses local rules in `local_data/parking_minimums.csv` where supplied to flag repeals and exemptions. Confirm ordinances, state preemption, exceptions and effective dates; list unresolved rules and evidence quality in `LOCAL_INPUTS.md`.
- **Place mix.** A small number of high-permit or highly walkable places can dominate the result. Check the largest-place table and confirm local rules in those places before quoting the statewide estimate.
- **Borrowed economics and behavior.** Project costs, rents, parking-space values and the parking response curve are Illinois or cross-city estimates. Local pro formas or observed responses could materially change the result.

## What this cannot tell policymakers

- It is not a forecast; it applies a reform-city pattern and Illinois project economics to Indiana permit counts.
- It cannot say which projects would change or whether lenders and tenants demand parking regardless.
- Place-level averaging hides within-city variation (tested on Illinois, where it changed the answer by about 3%).

State-specific legal-source reading coverage and unresolved rules are recorded in `LOCAL_INPUTS.md`. Cut-curve and Illinois project-economics parameters come from `prototypes/parking_il`.
