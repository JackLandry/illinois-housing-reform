# Transit upzoning options under review

No primary policy selected. Both options allow apartments by right, retain current parking rules and preserve more permissive zoning. The challenge leaves the scale and transit geography open. Missing middle and transit policy can differ in homes per lot even when buildings have the same height.

## How ambitious is FAR 2?

Floor area ratio (FAR) divides total counted floor area by lot area. At 50% lot coverage, four floors use FAR 2 and five use 2.5. At 40% coverage, five floors use FAR 2. A fifth floor may help fit a building around setbacks even without more floor area.

| Comparison | What the policy measures |
|---|---|
| [Washington](https://app.leg.wa.gov/RCW/default.aspx?cite=36.70A.840) | Average allowed FAR of 3.5 in covered rail station areas and 2.5 for bus, increasing to 3 under the bus exemption option. Averages permit variation across lots. |
| [California SB 79](https://www.hcd.ca.gov/planning-and-research/sb79-tod) | For qualifying Tier 1 and 2 sites respectively, 3.5 and 3 FAR within a quarter mile outside the immediate adjacency zone, with 75 and 65 feet and 120 and 100 homes/acre. In cities of at least 35,000, the outer quarter to half mile uses 3 and 2.5 FAR, 65 and 55 feet and 100 and 80 homes/acre. See [ABAG Table 1](https://abag.ca.gov/sites/default/files/documents/2026-04/SB79-Summary-040826.pdf?cb=d9c3a9f8#page=7) for applicability and exceptions. |
| [Colorado](https://leg.colorado.gov/bills/hb24-1313) | Community capacity target based on 40 homes per applicable transit acre. |
| [Massachusetts](https://www.mass.gov/info-details/mass-general-laws-c40a-ss-3a) | At least one qualifying by-right district averaging at least 15 homes per gross acre, near transit where applicable. |
| [Connecticut 2023 committee proposal, p. 14](https://www.cga.ct.gov/2023/FC/PDF/2023HB-06890-R000594-FC.PDF#page=14) | Proposed rapid transit district densities of 30 homes/acre above 60,000 residents and 20 in smaller municipalities. Historical proposal only. |

FAR 2 is below the two direct FAR benchmarks. The Illinois footprint also reaches modeled bus crossings and frequent corridors. Applying a large rail entitlement everywhere would extend it to sites with very different service. Gross district acres and net lot acres cannot be compared directly.

### Capacity before parking, setbacks, retail or rounding

Take the smaller of lot area divided by minimum land per home and FAR times lot area divided by gross area per home. The middle assumption uses 850 interior square feet at an illustrative 85% efficiency. Figures are homes per net lot acre.

| FAR and land per home | 800 gross sf | 1,000 | 1,200 |
|---|---:|---:|---:|
| 1.2 and 1,000 sf | 43.6 | 43.6 | 43.6 |
| 2 and 400 sf | 108.9 | 87.1 | 72.6 |
| 2.5 and 400 sf | 108.9 | 108.9 | 90.8 |
| 3 and 400 sf | 108.9 | 108.9 | 108.9 |

On 3,125 square feet, the middle assumption allows 3, 6, 7 and 7 whole homes respectively. FAR 2.5 is worth testing for five floors at half coverage. The existing model gives identical predictions for all three 400 sf variants because it estimates historical lot-area bands. Applying a 25% boost to predicted permits would lack empirical support.

## What Chicago actually permitted

[City permit records](https://data.cityofchicago.org/d/ydr8-5enu), 2021–25, within the strict transit footprint. Of 1,525 deduplicated projects with at least two homes, 1,354 had an identifiable story count in the work description. Includes rezonings. The by-right proxy uses zoning history and may include administrative relief. All medians weight projects equally.

| Stories | Projects | By-right proxy | Median homes | Multiple disclosed tax parcels | Median matched land sf | Sites ≤4,000 sf | Median reported cost/home |
|---|---:|---:|---:|---:|---:|---:|---:|
| 3 | 670 | 569 | 3 | 46/670 | 3,704 | 359/654 | $201,365 |
| 4 | 270 | 189 | 6 | 46/269 | 4,235 | 119/258 | $279,903 |
| 5 | 90 | 32 | 32 | 29/90 | 9,995 | 14/82 | $201,316 |

Multiple parcel IDs suggest possible assembly. A previously combined lot may have one ID, and a permit may omit land. Areas sum 2020 lots only when all disclosed IDs match. Removing sites that could not provide even 600 gross sf per home at full coverage leaves 252 four-story and 74 five-story sites. Median areas rise or fall to 4,196 and 11,725 sf. At 1,000 gross sf per home, FAR 2 and 400 sf land per home could fit the recorded unit count on 203/252 and 24/74 respectively. FAR 2.5 raises those counts to 224 and 41. This simplified test gives all space to housing. Smaller units can fit more homes.

Across 439,203 transit-area Chicago RS/RT tax lots with known use, positive allowance and at least 500 sf, median area is 3,750 sf. At FAR 2, 36% clear the land threshold for eight homes and 17% for ten. At 2.5, 67% clear it for eight. These shares include occupied sites with no immediate redevelopment prospects.

Costs are nominal applicant estimates for permitted work, excluding flagged partial permits and nonpositive amounts. Restricting to $50,000–$1 million per home yields medians of $202,170, $285,825 and $200,000 across 661, 260 and 83 projects. Unit sizes, mixed uses, permit scope and scale differ. The lower five-story figure cannot establish a cost saving. Final bills, acquisition costs and achievable rents remain unverified.

## Which comparisons transfer?

Refit the tract fixed-effect Poisson model with residential observations weighted one and business/commercial observations weighted as shown. Downtown districts are excluded throughout this grid. Weights affect estimation, so a half weight does not imply half the homes. Business districts alone lack the lowest-density reference needed for statewide extrapolation.

Additional Illinois homes permitted over five years net of demolitions, assuming immediate adjustment. Rail, modeled crossings outside rail and remaining corridors partition the stronger estimate using block shares. These columns apply common coefficients across transit types.

| Commercial weight | Moderate | Stronger rail | Crossings | Corridors | Stronger total |
|---:|---:|---:|---:|---:|---:|
| 0 | 6,667 | 4,629 | 2,957 | 395 | 7,981 |
| 0.25 | 6,788 | 6,933 | 4,286 | 542 | 11,761 |
| 0.50 | 6,879 | 8,294 | 5,101 | 631 | 14,027 |
| 0.75 | 6,941 | 9,290 | 5,703 | 696 | 15,689 |
| 1 | 6,993 | 10,074 | 6,181 | 746 | 17,002 |

Including downtown restores the existing 6,972 and 16,373. The separate lot models controlling for use, size and rail distance give 10,445 residential and 16,862 pooled for the stronger policy. Under the [gradual sensitivity](transit_response_timing.md), halve immediate totals. The stronger grid then spans about 3,991–8,501. This is specification sensitivity, not a confidence interval.

### Held-out test

Split sorted Chicago tract IDs into ten groups. Train on nine and predict the tenth. Within each tract and rail distance group, allocate the known total by-right homes between RS and 400–700 sf zoning using area times fitted rates. Compare residential and business target zones separately, reusing RS land. Keep groups with both land types and positive total homes. Near means a block zoning piece's area-weighted rail distance is at most half a mile.

| Target | Tract groups | Observed target homes | Predicted, weight 0 → 1 | Mean absolute error per group, 0 → 1 |
|---|---:|---:|---:|---:|
| Residential near rail | 90 | 285 | 300 → 330 | 0.83 → 1.05 |
| Residential farther away | 62 | 23 | 31 → 48 | 0.51 → 0.69 |
| Business near rail | 97 | 240 | 158 → 211 | 1.66 → 1.60 |
| Business farther away | 73 | 92 | 45 → 72 | 1.42 → 1.55 |

Residential-only fits minimize both absolute error and binomial log loss on residential targets across the grid. Full business weight improves aggregate business predictions and log loss in both groups, though away from rail the typical absolute error increases. The 23-home residential comparison away from rail is particularly thin.

Keep the residential comparison visible for RS/RT land even next to rail. Show pooled estimates as a sensitivity for sites resembling commercial corridors. Assigning a numerical blend would require evidence on which eligible sites share those characteristics. Rail proximity alone does not justify switching comparisons. This test checks historical allocation conditional on totals. It cannot establish causal change, predict the number of projects initiated, or distinguish CTA from Metra responses.

## Reproduction

With the existing Chicago lot, project, block and transit scope builds in place, run from the repository root.

```sh
Rscript prototypes/tod_il/get_project_costs.R
Rscript prototypes/tod_il/project_feasibility.R
Rscript prototypes/tod_il/comparison_weights.R
```

The last script runs the existing block projection to reuse its inputs. Diagnostics in prototypes/tod_il/output are height_check.csv, comparison_weights.csv and comparison_validation.csv.
