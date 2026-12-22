# Illinois Housing Challenge ADU estimate

With one policy and no separate regulatory adjustment, the multilevel fit projects **3041 additional permits and 2103 completions** in five years. This replaces the five-city fit and is what the app shows. All other fits below are sensitivity checks. The [former Illinois projections](../../adu_uptake_il/output/summary.md) are deprecated.

## Which examples fit the challenge?

The [handbook](../../../project%20rules/Participant%20Handbook.md) allows one ADU on parcels with existing single-family buildings. Detached and semi-detached options must allow at least 600 square feet and require no extra parking. The size provision defines what must be allowed. Counting all projects smaller than 600 square feet as ineligible would misread that provision.

I use a regulatory multiplier of **1.0** as a neutral modeling choice. The benchmarks contain both narrower and broader permissions, and the net direction is unclear. This does not establish that local rules have zero effect. The tests below change which examples enter the simulation, without assigning invented premiums or discounts to their individual provisions.

- Raleigh supplies timing and levels. Its [ADU guidance](https://raleighnc.gov/permits/services/building-accessory-dwelling-unit-adu/adu-faqs) and [size standards](https://udo.raleighnc.gov/sec-362-accessory-dwelling) make it a useful comparison. Permissions can vary by location. Current guidance cannot establish identical coverage throughout the sample.
- Durham supplies timing and levels. It [expanded existing rights](https://www.durhamnc.gov/DocumentCenter/View/53660/Expanding-Housing-Choices-Final-Report-PDF). Some projects could already proceed. That can overstate early activity due to reform. [Parking rules changed](https://www.durhamnc.gov/DocumentCenter/View/55200/TC2400001-Omnibus-19-PDF) during the period.
- Minneapolis supplies a Midwestern level check. [Attached and detached occupancy provisions](https://lims.minneapolismn.gov/Download/FileV2/23290/Owner-Occupancy-Accessory-Dwelling-Units-Ordinance.pdf) and [parking reform](https://www.minneapolismn.gov/media/-www-content-assets/documents/2021-Zoning-Board-of-Adjustment-Annual-Report.pdf) make it relevant. Stricter internal conversion rules and low volumes complicate comparison.
- Portland supplies a level check. [Its rules](https://www.portland.gov/ppd/zoning-land-use/zoning-code-overview/adu-zoning) allow a second ADU in some cases and link size limits to the primary house. Both differences matter. Seattle stays outside estimation because of multiple units and substantial paired construction.

- Chicago's North and Northwest pilot areas supply the one Illinois level: 28 permits at existing single-family sites, 2022-25. Those areas had no owner-occupancy rule or block cap. The other pilot areas had tighter rules and stay out. The row that omits Chicago below is the local check: it predicts Chicago without using its permits.
- Thurston County, WA (2021-25) supplies a mixed urban-suburban-rural countywide check (Olympia, Lacey, Tumwater, Yelm, Tenino and unincorporated areas; 124 first-per-parcel existing-home permits across 61 tracts and 89,144 SF homes). Ordinance 15952 (adopted Dec 15, 2020) legalized rural ADUs with no parking mandate and no family-only restriction; the county's HB 1337 update (Ordinance 16575) passed Dec 16, 2025, after the estimation window.

## Permit screening

Raleigh and Durham use full years after July 22, 2020 and October 1, 2019 respectively. Established comparison years are 2022–25 for Minneapolis, 2020–25 for Portland and 2020–24 for Bend. The model reads the [cleaned benchmark classifications](non_ca_adu_summary.md) and checks both categories against the updated tract exposures and permit counts. The first observed ADU per city and site is retained across the full available history. New-house pairs are tracked separately and excluded from every fit. Internal conversions and possible legalizations remain. A permit does not guarantee a physical addition.

For the months before the calendar panels start, the model uses Raleigh’s 2020 permits and Durham’s expanded history beginning in 2007. The pre-December Raleigh search found an ambiguous basement in-law suite (BLDR-042980-2020), excluded for lack of evidence of an independent dwelling. Durham permit 19104303 describes only deck and porch work and is excluded. Counts below follow the estimation periods in chronological order.

| city | existing | paired_excluded | counts |
| --- | --- | --- | --- |
| Bend | 236 | 45 | 41, 57, 53, 52, 33 |
| Chicago |  28 |  0 | 14, 5, 4, 5 |
| Durham | 205 | 42 | 13, 32, 37, 51, 38, 34 |
| Minneapolis |  35 |  5 | 10, 7, 10, 8 |
| Portland | 571 | 83 | 105, 112, 105, 100, 75, 74 |
| Raleigh | 119 | 35 | 15, 27, 24, 25, 28 |
| Thurston | 124 | 55 | 18, 27, 31, 14, 34 |

The seven-place fit uses 1318 existing-home permits. Bend, Chicago, Portland and Thurston inform the annual rate. Only Raleigh and Durham identify early adoption.

## Choosing the Oregon years

The [ordinance history](../ordinance_timelines.md) places Bend’s one-ADU, no-extra-parking period in 2020–24. Earlier records lack consistent descriptions. The state change took effect in January 2020, local updates followed in October, and Bend allowed two ADUs in July 2025. The 2021 start sensitivity drops the transition year.

Portland changed its development-charge waiver on August 1, 2018. The new short-term rental covenant depended on intake date. In the classified sample, record creation is a proxy for intake. Many permits issued in 2019 still predate the change by that measure. By 2020 few do, and the statewide parking restriction also applies. Start in 2020 to include more of the one-ADU period before Portland expanded permissions in August 2021. Later projects still face the one-per-site and single-family screens.

Classified counts precede the historical site check. Prior rules counts records created before the waiver change, without verifying waiver receipt. Retained counts exclude sites with an earlier observed ADU, using records back to 1995. All Portland start-year comparisons include Bend and use identical site screening.

| year | classified | prior_rules | retained |
| --- | --- | --- | --- |
| 2018 | 253 | 239 | 252 |
| 2019 | 135 | 31 | 135 |
| 2020 | 105 | 3 | 105 |
| 2021 | 113 | 1 | 112 |
| 2022 | 108 | 0 | 105 |
| 2023 | 101 | 0 | 100 |
| 2024 | 77 | 0 | 75 |
| 2025 | 76 | 0 | 74 |

## Model and timing

The Poisson model includes log eligible homes as an offset, six ACS tract characteristics, a Gaussian random city intercept and indicators for the first and second years. Raleigh and Durham identify timing. Year three onward is the reference period by assumption. The main fit omits calendar effects. The trend check adds a common linear log-rate trend using the year containing the period midpoint and evaluates it at 2024. Calendar shocks and reform timing are hard to separate with two rollouts.

The estimated city log-rate SD is 0.903, a factor of 2.47 per SD. Illinois uses the median market effect, zero on the log scale. Tract and place characteristics are clipped to donor 1st and 99th percentiles. The same model scores both. No California coefficients or timing enter.

Gross and net are annual permits at the later pace. Rate is gross per 10,000 single-family homes. The existing-law deduction uses the prior 12-place list, Chicago's split unrestricted and restricted expansion tiers, and suburban baselines (Evanston/Oak Park local counts; restricted baseline elsewhere) capped at predicted production. Both first-year and second-year shares apply to the net increment. Completions use the existing [four-city closeout data](../../adu_uptake_il/completion_cohorts.json). Pilot is predicted Chicago permits over four years against 28 observed in 2022-25. Chicago is now in the fit, so this is no longer an outside check; see the leave-one-out table.

| label | rate | Y1 | Y2 | gross | deduction | net | permits | finished | pilot |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Multilevel | 2.110 | 0.424 | 0.894 | 740.458 | 36.231 | 704.228 | 3041.348 | 2103.027 | 31.619 |
| Pooled | 1.341 | 0.471 | 0.991 | 470.465 | 15.809 | 454.656 | 2028.639 | 1418.015 | 14.356 |
| Portland from 2018 | 2.318 | 0.424 | 0.894 | 813.670 | 36.916 | 776.754 | 3353.967 | 2319.055 | 31.862 |
| Portland from 2019 | 2.216 | 0.424 | 0.894 | 777.785 | 37.173 | 740.613 | 3198.274 | 2211.489 | 31.645 |
| Portland from 2021 | 1.978 | 0.425 | 0.895 | 694.250 | 35.364 | 658.886 | 2845.772 | 1967.846 | 31.876 |
| Portland from 2022 | 1.834 | 0.425 | 0.895 | 643.501 | 35.189 | 608.313 | 2627.383 | 1816.840 | 33.815 |
| Bend from 2021 | 2.118 | 0.424 | 0.894 | 743.240 | 34.895 | 708.344 | 3059.079 | 2115.275 | 30.595 |
| Linear calendar trend | 2.001 | 0.350 | 0.783 | 702.261 | 34.655 | 667.605 | 2759.276 | 1878.650 | 28.301 |

### Multilevel annual path

| year | share | permits | finished |
| --- | --- | --- | --- |
| 1 | 0.424 | 298.881 | 62.569 |
| 2 | 0.894 | 629.785 | 278.039 |
| 3 | 1.000 | 704.228 | 503.060 |
| 4 | 1.000 | 704.228 | 609.474 |
| 5 | 1.000 | 704.228 | 649.883 |

## Leave one city out

Each row omits the named city entirely, refits the model and projects Illinois again. Ratio divides the omitted city’s predicted total by its actual count. Error is the geometric mean absolute error factor across the six places. Removing a city changes its market, measurement and regulatory mix together. These are sensitivity tests, with no probability assigned to the endpoints.

| label | model | rate | Y1 | Y2 | permits | finished | ratio |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Bend | Mixed | 1.822 | 0.426 | 0.898 | 2633.557 | 1821.782 | 0.217 |
| Bend | Pooled | 1.605 | 0.536 | 1.130 | 2534.692 | 1796.864 | 0.393 |
| Chicago | Mixed | 2.279 | 0.424 | 0.894 | 3284.395 | 2270.909 | 1.480 |
| Chicago | Pooled | 1.315 | 0.478 | 1.008 | 2007.564 | 1405.729 | 0.513 |
| Durham | Mixed | 2.048 | 0.583 | 1.049 | 3177.314 | 2248.694 | 0.537 |
| Durham | Pooled | 1.067 | 0.441 | 0.794 | 1526.437 | 1048.921 | 0.435 |
| Minneapolis | Mixed | 2.824 | 0.423 | 0.891 | 4096.616 | 2831.791 | 6.875 |
| Minneapolis | Pooled | 1.827 | 0.416 | 0.876 | 2661.501 | 1836.463 | 3.986 |
| Portland | Mixed | 1.699 | 0.424 | 0.894 | 2400.487 | 1659.810 | 1.201 |
| Portland | Pooled | 1.092 | 0.446 | 0.939 | 1611.096 | 1119.688 | 1.473 |
| Raleigh | Mixed | 2.555 | 0.326 | 0.803 | 3543.520 | 2411.165 | 1.186 |
| Raleigh | Pooled | 1.425 | 0.550 | 1.354 | 2376.750 | 1709.015 | 1.808 |
| Thurston | Mixed | 1.920 | 0.425 | 0.895 | 2770.852 | 1916.084 | 1.055 |
| Thurston | Pooled | 1.406 | 0.459 | 0.968 | 2114.922 | 1474.511 | 1.503 |

| model | error |
| --- | --- |
| Mixed | 2.008 |
| Pooled | 2.103 |

Rebuild from the repository root with `Rscript prototypes/adu_uptake_benchmarks/model_non_ca_adus.R`, `Rscript prototypes/adu_uptake_benchmarks/challenge_multilevel.R` and then `Rscript prototypes/adu_uptake_benchmarks/fit_challenge.R`. The first script uses local permit snapshots, the existing benchmark cache and the project Python environment for ACS places.

## Share of ADUs that add a home

Some permitted ADUs become offices, guest rooms or short-term rentals, or make an existing unit legal. The estimate counts every permit (100%) because there is no Illinois evidence on this share. The lower rows are assumptions to test, informed by [owner surveys elsewhere](../../../docs/MODEL_AND_ASSUMPTIONS.md#share-of-adus-that-add-a-home).

| Share that adds a home | New homes permitted, years 1-5 | New homes finished by year five |
| --- | --- | --- |
| 100% | 3041 | 2103 |
| 80% | 2433 | 1682 |
| 65% | 1977 | 1367 |
| 55% | 1673 | 1157 |
| 50% | 1521 | 1052 |

## What the neighborhood adjustment does

Home-weighted tract averages (value is a geometric mean). The factors show how much each trait alone multiplies that city's rate when its average is moved to Illinois's, holding the model's other terms fixed. A factor below one lowers the rate. Illinois values are first clipped to the range seen in the six places. These are associations in the six places' data, not proven causes.

| Place | Home value ($) | Owner share | Home value factor | Ownership factor |
| --- | --- | --- | --- | --- |
| Bend | 721282 | 0.642 | 0.505 | 0.683 |
| Chicago | 545982 | 0.461 | 0.612 | 0.365 |
| Durham | 377366 | 0.567 | 0.791 | 0.527 |
| Minneapolis | 367763 | 0.672 | 0.805 | 0.758 |
| Portland | 596964 | 0.646 | 0.576 | 0.695 |
| Raleigh | 438472 | 0.588 | 0.713 | 0.567 |
| Thurston | 493836 | 0.731 | 0.656 | 0.931 |
| Illinois | 233217 | 0.752 | 1.000 | 1.000 |


## If Illinois behaved like one city

Each row keeps the central model and applies one city's estimated random effect to Illinois, in place of the median market's zero. The effect is what is left of a city's permit rate after the six tract characteristics, and it is partly pooled toward the other cities. The observed rate is the city's own existing-home ADU permits per 10,000 eligible single-family homes a year, from year three of its rules on (all years for Bend, Chicago, Portland, Minneapolis and Thurston). These rows are candidate landmarks for the app's scale. They are not probabilities.

| City | Observed permits | Years | Observed rate | Rate in Illinois | Illinois permits, 5 years | Finished |
| --- | --- | --- | --- | --- | --- | --- |
| Minneapolis |  35 | 4 | 0.960 | 0.428 | 603.773 | 417.496 |
| Chicago |  28 | 4 | 4.633 | 1.569 | 2256.369 | 1560.231 |
| Raleigh |  77 | 3 | 2.514 | 1.841 | 2651.293 | 1833.312 |
| Portland | 571 | 6 | 6.709 | 2.016 | 2904.481 | 2008.386 |
| Thurston | 124 | 5 | 2.782 | 2.357 | 3402.556 | 2352.794 |
| Durham | 160 | 4 | 8.057 | 4.270 | 6291.935 | 4350.737 |
| Bend | 236 | 5 | 16.445 | 7.418 | 11062.572 | 7649.530 |

