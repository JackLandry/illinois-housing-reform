# Illinois cost-gap prototype: summary

Tracts: 3,265. Price source: FHFA 2,170, ACS all 811, ACS new 225, none 59

## Regimes (share of detached single-family homes)

| Regime | Tracts | Detached SF homes | Share of SF homes |
|---|---|---|---|
| below cost | 1,046 | 1,102,354 | 34.7% |
| near cost | 737 | 806,781 | 25.4% |
| constrained | 1,423 | 1,257,421 | 39.6% |
| no data | 59 | 11,815 | 0.4% |

## Validation: observed construction by price-to-cost ratio

Single-family shares are from ACS 2020-24 B25127 (1-unit detached or attached, owner + renter), aggregated across tracts in each bin. Address Count growth is total units, Jun-2022 snapshot (2020 vintage) to Jul-2026; it also picks up address-list updates, so read it as a rough check.

| R bin | Tracts | SF homes | SF built 2020+ | SF built 2000-19 | All units: Address Count growth 2020-26 |
|---|---|---|---|---|---|
| (0.0, 0.6] | 360 | 288,107 | 0.24% | 6.3% | 1.72% |
| (0.6, 0.75] | 337 | 349,540 | 0.44% | 11.4% | 1.91% |
| (0.75, 0.9] | 349 | 400,775 | 0.39% | 16.1% | 1.77% |
| (0.9, 1.1] | 441 | 511,041 | 0.87% | 22.0% | 2.59% |
| (1.1, 1.25] | 296 | 340,763 | 0.84% | 24.1% | 2.87% |
| (1.25, 1.6] | 602 | 701,428 | 0.64% | 16.9% | 2.62% |
| (1.6, 2.0] | 442 | 453,200 | 0.40% | 9.1% | 2.71% |
| (2.0, inf] | 379 | 245,357 | 0.75% | 17.2% | 4.31% |

## Fallback check: do the ACS-only tiers agree with the FHFA tier?

ACS-all scale factor (new-home value / all-homes median, median over tracts with both): 1.62.

| Tier | Tracts with FHFA too | Correlation of log R | Same regime |
|---|---|---|---|
| ACS new (median value, built 2010+) | 760 | 0.74 | 65% |
| ACS all (median value, scaled) | 2,170 | 0.83 | 70% |

## County check: permits vs. price-to-cost

Counties: 98. Spearman rank correlation, county R vs. permits per 1,000 units per year (BPS 2020-24): 0.63.

## Illustrative fee cut ($25,000 per unit, same everywhere)

| From \ To | below cost | near cost | constrained |
|---|---|---|---|
| below cost | 844,123 | 258,231 | 0 |
| near cost | 0 | 538,673 | 268,108 |
| constrained | 0 | 0 | 1,257,421 |

Cells are detached single-family homes in tracts that start in the row regime and end in the column regime. Off-diagonal cells are where a $25k cost cut changes what the market can build.
