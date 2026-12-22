# Does Chicago predict construction in suburban Cook County?

**The construction benchmarks disagree on the size of the gap.** Keep them separate from the zoning checks. See the [six municipal comparisons](cook_zoning_comparison.md) for estimates on matching land.

## Can eligible land alone account for more homes than the entire municipality?

In 32 of 105 reporting areas with predicted activity and Census data, the model exceeds the whole area's 2021–2025 permit count. Together these areas have 73 predicted by-right homes near transit against 23 homes permitted across all sites and approval routes. They account for 11.8% of the county's suburban 3–4 story gain.
This flags places to investigate. Expected construction can exceed a realized five-year count, particularly in small markets. Census estimates, boundaries and reporting gaps also matter.

As a stress test, cap each area's baseline at its entire Census count and reduce both gains proportionately there. This moves suburban Cook's moderate gain from 1844 to 1697 and the stronger gain from 3887 to 3574. Capping only overpredictions biases this check downward, so it is excluded from the forecast.

## Where are single-family homes built?

Municipality-wide Census Building Permits Survey totals lack site coordinates. We allocate each area's one-unit permits using the share of assessor single-family sites built in 2021–2025 on eligible land. To compare like building sizes, we multiply modeled activity by Chicago's share of by-right homes in one-unit projects in each density band. Suburban approval pathways remain unknown.

For example, Evanston recorded 37 one-unit permits. Of 88 assessor sites, 82 fall on eligible land. Applying that share gives 34.5 permits versus 56.9 predicted. The gap between sources is itself a warning about this allocation.

| Location evidence | Areas | Predicted | Benchmark | Benchmark / predicted | Mean absolute error per area |
|---|---:|---:|---:|---:|---:|
| Assessor sites, unscaled | 88 | 523 | 1051 | 2.01 | 7.7 |
| Census totals allocated by assessor sites | 88 | 523 | 695 | 1.33 | 5.5 |
| Census totals allocated by permit-linked sites | 71 | 495 | 703 | 1.42 | 6.6 |
| Closer agreement between sources | 15 | 105 | 221 | 2.12 | 9.5 |

The first row counts assessor sites directly. The third uses only sites sharing a parcel number with a new-building permit issued during the period. The last restricts the second to areas with at least ten one-unit permits and assessor counts within 25% of Census. These illustrative screens change the sample. Missing denominators are excluded.

### Ten reporting areas with the most predicted single-family activity in the comparison

| Area | All permits, whole area | Predicted all, eligible | Predicted single, eligible | Allocated single, eligible |
|---|---:|---:|---:|---:|
| Evanston | 289 | 61.2 | 56.9 | 34.5 |
| Winnetka village | 86 | 52.7 | 50.6 | 60.7 |
| Wilmette village | 107 | 37.9 | 36.3 | 58.8 |
| Oak Park village | 90 | 34.5 | 31.6 | 1.6 |
| Glencoe village | 83 | 31.0 | 30.0 | 24.9 |
| Park Ridge | 73 | 25.7 | 24.6 | 44.6 |
| Kenilworth village | 9 | 17.7 | 17.3 | 8.4 |
| Glenview village | 288 | 17.7 | 16.6 | 53.4 |
| Skokie village | 364 | 17.3 | 16.5 | 13.7 |
| Cicero town | 4 | 16.6 | 14.4 | 1.0 |

## Evanston zoning check

Both rows use the same mapped land in populated blocks and hold Chicago coefficients fixed. R1 and R2 use the 5,000+ rate. R3 uses the interpolated rate at 3,500 square feet per home.

| Eligibility | Acres | Baseline homes | 3–4 stories, extra net permits | 4–5 stories, extra net permits |
|---|---:|---:|---:|---:|
| Inferred | 3484 | 71.8 | 215 | 454 |
| Mapped | 2525 | 58.0 | 169 | 358 |

Of the inferred acres, 1021 lie outside R1–R3. The inference misses 62 acres inside those districts. Using mapped districts reduces the moderate gain by 21.3%. The map is contemporary and includes rights of way. Other districts may also contain eligible sites.

## Construction already possible through other approvals

Chicago projects near transit on land zoned RS in January 2016 provide context for approval routes. The available suburban records do not identify these routes.

| Chicago pathway | Projects | Homes |
|---|---:|---:|
| By right | 1412 | 1532 |
| Rezoned | 77 | 277 |
| Planned development | 8 | 362 |
| City rezoning | 1 | 1 |

Other routes account for 29.5% of these homes. This historical share cannot identify how many future projects would switch routes under the reform. No deduction was applied.

See [methods, limitations and replication](../README.md#suburban-cook-validation).
