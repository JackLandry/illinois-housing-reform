# Illinois fee simulation results

[Interpretation, data and assumptions](../README.md). The cut is $25,000 per new unit. All quantities are additional units. Demand is shown in absolute value. Covered means the 26 counties with at least one tract in the file. These columns report the part of the statewide scenario occurring there.

## Historical construction elasticity

Linear and quadratic refer to the shape of the relationship with developed land in 2001. Each row pools the authors’ historical counts within the indicated sample.

| Area | Sample | Tracts | Initial units | Built | Linear | Quadratic |
|---|---|---:|---:|---:|---:|---:|
| Other | Screened | 335 | 543,742 | 71,294 | 2.396 | 2.469 |
| Cook | Screened | 962 | 1,755,190 | 110,945 | 0.883 | 0.980 |
| Collar | Screened | 381 | 689,060 | 105,922 | 1.132 | 0.474 |
| Other | Positive flow | 411 | 626,509 | 71,465 | 2.522 | 2.504 |
| Cook | Positive flow | 1,234 | 2,148,508 | 132,697 | 0.833 | 0.990 |
| Collar | Positive flow | 435 | 764,733 | 108,717 | 1.212 | 0.513 |
| Cook | Estimation sample, screened | 744 | 1,574,257 | 94,811 | 1.027 | 1.010 |
| Collar | Estimation sample, screened | 333 | 631,062 | 98,603 | 1.142 | 0.504 |
| Other | Estimation sample, screened | 69 | 108,736 | 22,543 | 1.237 | 1.157 |

## A. Construction flow

Net permits subtract projected replacements. Stock applies completion timing to those net permits. The statewide price change clears demand against five-year stock additions.

| Scenario | Pricing | Price change | Gross permits | Net permits | Five-year stock | Stock in covered counties |
|---|---|---:|---:|---:|---:|---:|
| Uniform 2 | Fixed | 0.000% | 17,737 | 16,241 | 11,967 | 10,320 |
| Uniform 2 | Statewide | -0.260% | 17,190 | 15,753 | 11,597 | 9,984 |
| Uniform 2, unit demand | Fixed | 0.000% | 17,737 | 16,241 | 11,967 | 10,320 |
| Uniform 2, unit demand | Statewide | -0.209% | 17,296 | 15,848 | 11,669 | 10,050 |
| Screened linear | Fixed | 0.000% | 13,926 | 12,689 | 9,457 | 7,420 |
| Screened linear | Statewide | -0.207% | 13,614 | 12,412 | 9,245 | 7,241 |
| Screened linear normalized | Fixed | 0.000% | 20,456 | 18,654 | 13,887 | 10,805 |
| Screened linear normalized | Statewide | -0.300% | 19,777 | 18,051 | 13,424 | 10,420 |
| Screened linear half pooled | Fixed | 0.000% | 18,934 | 17,296 | 12,817 | 10,491 |
| Screened linear half pooled | Statewide | -0.278% | 18,334 | 16,763 | 12,411 | 10,137 |
| Screened quadratic | Fixed | 0.000% | 12,823 | 11,724 | 8,715 | 6,604 |
| Screened quadratic | Statewide | -0.191% | 12,570 | 11,497 | 8,542 | 6,464 |
| Screened quadratic normalized | Fixed | 0.000% | 22,509 | 20,606 | 15,289 | 11,421 |
| Screened quadratic normalized | Statewide | -0.330% | 21,714 | 19,893 | 14,746 | 10,989 |
| Screened quadratic half pooled | Fixed | 0.000% | 19,758 | 18,084 | 13,381 | 10,712 |
| Screened quadratic half pooled | Statewide | -0.290% | 19,119 | 17,514 | 12,948 | 10,343 |
| Positive flow linear | Fixed | 0.000% | 14,551 | 13,249 | 9,886 | 7,719 |
| Positive flow linear | Statewide | -0.216% | 14,210 | 12,947 | 9,653 | 7,525 |
| Positive flow quadratic | Fixed | 0.000% | 13,101 | 11,976 | 8,904 | 6,756 |
| Positive flow quadratic | Statewide | -0.195% | 12,836 | 11,739 | 8,722 | 6,609 |
| Estimation sample, screened linear | Fixed | 0.000% | 9,717 | 8,877 | 6,565 | 5,605 |
| Estimation sample, screened linear | Statewide | -0.145% | 9,556 | 8,733 | 6,456 | 5,507 |
| Estimation sample, screened quadratic | Fixed | 0.000% | 7,750 | 7,114 | 5,238 | 4,346 |
| Estimation sample, screened quadratic | Statewide | -0.116% | 7,652 | 7,026 | 5,172 | 4,287 |

## B. Total housing stock

The decade is the native horizon. The fractions below are assumed shares of that response realized by year five. This model has no permit output.

| Scenario | Pricing | Decade | 25% | 50% | 75% | Covered counties at 50% |
|---|---|---:|---:|---:|---:|---:|
| 2011 linear | Fixed | 143,294 | 35,823 | 71,647 | 107,470 | 49,027 |
| 2011 linear | Local | 95,991 | 23,998 | 47,996 | 71,993 | 33,979 |
| 2001 quadratic | Fixed | 169,015 | 42,254 | 84,507 | 126,761 | 56,601 |
| 2001 quadratic | Local | 104,595 | 26,149 | 52,297 | 78,446 | 36,895 |
| 2011 linear, unit demand | Fixed | 143,294 | 35,823 | 71,647 | 107,470 | 49,027 |
| 2011 linear, unit demand | Local | 102,441 | 25,610 | 51,220 | 76,830 | 36,085 |

## Why the estimates differ

Fixed-price diagnostic using the same screened 2001 linear tracts and a first-order approximation. The last two columns are gross construction responses before demolitions and completion timing. Current rates double five-year permits for comparison to historical decade construction.

| Area | Historical rate | Current rate | Total stock response | New construction only | New at current rate |
|---|---:|---:|---:|---:|---:|
| Other | 13.11% | 2.90% | 52,758 | 36,244 | 8,022 |
| Cook | 6.32% | 2.75% | 13,607 | 5,021 | 2,182 |
| Collar | 15.37% | 5.86% | 10,758 | 6,839 | 2,607 |
| Illinois | | | 77,124 | 48,104 | 12,811 |
