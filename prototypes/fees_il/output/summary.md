# Illinois development fee reduction, 2027–2031

Cutting the benchmark fee from $50,000 to $25,000 gives **10,639 net additional homes permitted**: 11,656 extra permits minus 1,018 homes demolished to make room.

The [linear Census permit model](../../supply_elasticity/README.md#independent-construction-counts) counts the full saving. Local elasticities reflect land constraints. The quadratic specification gives **9,274** net units. The former [land-price model](passthrough.md) gives **6,743** with fixed prices and elasticity 2.

The baseline distributes 95,947 units using 95,947 authorizations in 98 Illinois counties in 2021–2025. Replacements remove 8.7% of extra permits. Estimated additions to the stock by 2031 are 7,558.

| Structure | Baseline | Share of saving that counts | Extra permits | Demolished | Net added |
|---|---:|---:|---:|---:|---:|
| 2+ units | 44,544 | 100% | 6,814 | 269 | 6,545 |
| 1 unit | 51,403 | 100% | 4,843 | 749 | 4,094 |

Permit-weighted unit values average $484,289 for single-family homes and $232,435 for apartments. House prices blend local new sales with predictions from resale prices and region. Apartment rents apply a statewide new-build premium to local older rents. See [validation](../value_validation.md).

## Tested range

The range varies one thing: how strongly building responds to a better margin. Timing stays at its central setting. It is not a confidence interval.

| Case | Cook | Collar counties | Other Illinois | Net permits | Finished by 2031 |
|---|---:|---:|---:|---:|---:|
| **Low:** weak response | 0.90 | 0.45 | 1.28 | 6,094 | 4,291 |
| **Central** | 0.97 | 0.98 | 2.39 | 10,639 | 7,558 |
| **High:** strong response | 2.19 | 2.19 | 2.39 | 15,727 | 11,044 |

The area columns show the percentage rise in building for a 1% rise in value.

- **Low.** The flexible (quadratic) version of Baum-Snow and Han, using only tracts in the authors' own estimation sample. Outside the Chicago area that leaves 93 tracts in three counties, so the Other Illinois number is fragile ([calculation](../../supply_elasticity/output/census_check.md)).
- **High.** Paciorek (2013) reports 2.19 for metropolitan Chicago. It is applied to Cook and the collar counties. Other Illinois keeps its central value.
- **Landowners.** Landowners could take some of the saving by charging more for lots, and the model cannot say how much. The responses are estimated from past increases in home prices, when lots tended to cost more too, so they already reflect higher land costs. The model therefore uses the full $25,000 and takes no separate landowner discount. The former land-price model below does take one, which probably counts the same effect twice. It is kept only for comparison.

## Fee compared with value and building cost

Permit-weighted averages. The estimate divides the saving by **value**. Building cost is the price needed to build a single-family home, or an apartment's total development cost at the challenge fee. Both are estimates.

| Structure | Value | Building cost | Fee as share of value | Fee as share of cost | Counted saving as share of value |
|---|---:|---:|---:|---:|---:|
| 2+ units | $232,435 | $316,190 | 23.3% | 15.9% | 11.7% |
| 1 unit | $484,289 | $327,768 | 12.1% | 15.3% | 6.0% |

## By area

| Area | Structure | Baseline | Linear elasticity | Replaced | Net added | Quadratic | Former land model |
|---|---|---:|---:|---:|---:|---:|---:|
| Collar counties | 2+ units | 10,033 | 0.982 | 2.5% | 995 | 388 | 878 |
| Cook | 2+ units | 25,704 | 0.970 | 3.7% | 1,897 | 1,833 | 1,212 |
| Other Illinois | 2+ units | 8,807 | 2.393 | 4.5% | 3,653 | 3,545 | 1,791 |
| Collar counties | 1 unit | 25,547 | 0.982 | 18.9% | 838 | 334 | 896 |
| Cook | 1 unit | 5,740 | 0.970 | 25.7% | 104 | 101 | 69 |
| Other Illinois | 1 unit | 20,116 | 2.393 | 14.1% | 3,151 | 3,073 | 1,898 |

## Fee receipts

At permit issuance, baseline receipts are $4,797,350,000. The cut costs $2,398,675,000 on baseline units. New permits bring in $291,412,474 at the reduced rate. Policy receipts total $2,690,087,474, a **$2,107,262,526 decrease** or **$198,077 per net additional home permitted**.

The loss per additional gross permit is $180,780. Fees apply to replacement units as well.

These benchmark amounts exclude taxes, spending, collection delays and infrastructure funding. They cannot establish fiscal payback.

## Alternative assumptions

The full-saving benchmark holds prices fixed and uses elasticity 2. Rows marked Land model vary the former fixed-price scenario. Resampling its lot sales gives 6,356 to 7,175 net units in 95% of draws. This interval applies only to sampling in the old model.

| Scenario | Extra permits | Net added | Fee loss ($ millions) | Loss per net home |
|---|---:|---:|---:|---:|
| Main estimate | 11,656 | 10,639 | 2,107 | $198,077 |
| Weak response (low end of range) | 6,647 | 6,094 | 2,233 | $366,326 |
| Strong response (high end of range) | 17,163 | 15,727 | 1,970 | $125,238 |
| Quadratic Census permits | 10,138 | 9,274 | 2,145 | $231,314 |
| Former land-price model (fixed prices) | 7,440 | 6,743 | 2,213 | $328,140 |
| Linear Census permits, fixed prices | 11,872 | 10,831 | 2,102 | $194,067 |
| Quadratic Census permits, fixed prices | 10,293 | 9,413 | 2,141 | $227,478 |
| Linear Census permits, unit demand elasticity | 11,699 | 10,676 | 2,106 | $197,276 |
| Full saving everywhere (benchmark) | 15,312 | 14,020 | 2,016 | $143,780 |
| Land model, Normal lot costs $0 | 6,210 | 5,634 | 2,243 | $398,206 |
| Land model, Normal lot costs $15,000 | 8,418 | 7,628 | 2,188 | $286,878 |
| Land model, Normal lot costs $25,000 | 9,383 | 8,502 | 2,164 | $254,543 |
| Land model, Apartments keep the full saving | 13,092 | 12,193 | 2,071 | $169,887 |
| Land model, At least 25% counts everywhere | 9,366 | 8,522 | 2,165 | $253,984 |
| Land model, Three steps (100%, 50%, 0%) instead of a line | 7,245 | 6,568 | 2,218 | $337,636 |
| Land model, Straight-line yard value | 7,384 | 6,703 | 2,214 | $330,317 |
| Land model, Shrink gaps 15-30 miles out to the published level | 7,582 | 6,872 | 2,209 | $321,476 |
| Land model, Keep lots priced like houses | 7,182 | 6,508 | 2,219 | $340,998 |
| Land model, Regional averages, no permit weights | 9,102 | 8,355 | 2,171 | $259,861 |
| Saving as a share of building cost, not value | 9,541 | 8,497 | 2,160 | $254,224 |
| Earlier values, apartments weighted by where renters live | 12,897 | 11,754 | 2,076 | $176,635 |
| Previous town sales and regional survey rents | 10,538 | 9,649 | 2,135 | $221,290 |
| Previous house prices only | 10,830 | 9,929 | 2,128 | $214,321 |
| Previous apartment values only | 11,364 | 10,359 | 2,115 | $204,128 |
| Single-family values from neighborhood estimates (earlier) | 12,034 | 10,920 | 2,098 | $192,100 |
| Apartment values from neighborhood rents (earlier) | 10,371 | 9,490 | 2,139 | $225,425 |
| Both earlier value sources | 11,867 | 10,762 | 2,102 | $195,314 |
| Starting fee of $10,000 halved | 2,225 | 2,029 | 469 | $230,934 |
| Starting fee of $20,000 halved | 4,502 | 4,107 | 914 | $222,652 |
| Starting fee of $30,000 halved | 6,833 | 6,234 | 1,337 | $214,416 |
| Land model, Same share everywhere, 0% | 0 | 0 | 2,399 | Undefined |
| Land model, Same share everywhere, 25% | 3,680 | 3,367 | 2,307 | $685,007 |
| Land model, Same share everywhere, 50% | 7,459 | 6,827 | 2,212 | $324,057 |
| Land model, Same share everywhere, 75% | 11,337 | 10,378 | 2,115 | $203,830 |
| Land model, Elasticity 0.5 | 1,760 | 1,593 | 2,355 | $1,477,908 |
| Land model, Elasticity 1.2 | 4,332 | 3,924 | 2,290 | $583,630 |
| Land model, Elasticity 1.5 | 5,476 | 4,961 | 2,262 | $455,882 |
| Land model, Elasticity 3 | 11,601 | 10,521 | 2,109 | $200,415 |
| Land model, Elasticity 3.8, matching the benchmark total | 15,312 | 13,897 | 2,016 | $145,063 |
| Cap rate 0.05 | 10,977 | 9,985 | 2,124 | $212,740 |
| Cap rate 0.07 | 12,808 | 11,746 | 2,078 | $176,955 |
| Timing: Caldera and Johansson, rescaled to the decade-average elasticity | 9,646 | 8,803 | 2,158 | $245,099 |
| Timing: Caldera and Johansson, model's pace taken as the mature pace | 6,722 | 6,134 | 2,231 | $363,670 |
| Timing: full pace from day one | 13,275 | 12,117 | 2,067 | $170,576 |
| 25% cut | 5,661 | 5,164 | 987 | $191,125 |
| 75% cut | 17,996 | 16,431 | 3,373 | $205,280 |
| No demolitions | 11,635 | 11,635 | 2,108 | $181,165 |
| Chicago teardown rate everywhere (no open-land discount) | 11,671 | 10,002 | 2,107 | $210,651 |
| Twice the estimated teardown rates | 11,678 | 9,638 | 2,107 | $218,589 |
| Count demolitions 1 year before the new permit | 11,655 | 10,692 | 2,107 | $197,083 |
| Count demolitions 5 years before the new permit | 11,657 | 10,612 | 2,107 | $198,566 |
| Count demolitions as far back as 30 years before the new permit | 11,663 | 10,347 | 2,107 | $203,648 |
| Open land needs 500 m2 of new development per home | 11,656 | 10,676 | 2,107 | $197,382 |
| Open land needs 2000 m2 of new development per home | 11,658 | 10,568 | 2,107 | $199,398 |

Builders do not respond in full at once. The central timing follows Mayer and Somerville (2000), who find that permits respond over the current and next five quarters: the pace rises evenly to full over six quarters, so the 2027–2031 forecast years reach 42%, 96%, 100%, 100%, 100% of the full yearly pace. That gives 88% of the full-pace permits. Each year's permits finish after Census Midwest build times (9.1 months for single-family homes, 17.2 for apartments) times the share ever built, so 81% of single-family and 65% of apartment permits issued by 2031 are finished. With 5,571,818 baseline addresses and demand elasticity −0.8, prices fall 0.169% statewide.

## Response timing

Each case is the share of the model's full yearly pace in years one to five. Price feedback is solved again for each. The cases are assumptions drawn from the literature, not statistical bounds ([evidence](../../../docs/fee_cut_elasticity_and_implementation.md#how-fast-builders-respond)).

| Timing | Yearly pace, 2027–2031 | Net added (permits) | Finished by 2031 |
|---|---|---:|---:|
| **Central: Mayer and Somerville, full pace after six quarters** | 42%, 96%, 100%, 100%, 100% | 10,639 | 7,558 |
| Caldera and Johansson, rescaled to the decade-average elasticity | 24%, 55%, 78%, 95%, 108% | 8,803 | 5,628 |
| Caldera and Johansson, model's pace taken as the mature pace | 17%, 38%, 54%, 66%, 75% | 6,134 | 3,922 |
| full pace from day one | 100%, 100%, 100%, 100%, 100% | 12,117 | 9,000 |

## Feasibility check

The screen compares budgets after the part of the saving that counts. It still uses the neighborhood estimates of prices and rents, separate from the blended prices and adjusted rents in the main model. These are allocations of the same permits to tract budgets using existing single-family stock for single-family homes and recent apartment permits for 2+ units. A tract represents a typical project. Actual construction sites can differ. The screen never adds units or filters the estimate.

| Structure | Budget at benchmark cut | Tracts | Baseline permits | Extra permits |
|---|---|---:|---:|---:|
| 2+ units | Already feasible | 17 | 4,781 | 377 |
| 2+ units | Newly feasible | 11 | 2,317 | 191 |
| 2+ units | Still below threshold | 1,089 | 37,447 | 6,247 |
| 1 unit | Already feasible | 1,921 | 34,947 | 2,068 |
| 1 unit | Newly feasible | 227 | 4,386 | 590 |
| 1 unit | Still below threshold | 1,040 | 12,070 | 2,184 |

**Apartment budgets also miss much of the baseline.** A strict feasibility filter would discard many permits in places where construction is already expected. Higher rents at actual building sites would improve feasibility and shrink the percentage incentive from the fee cut.

| Assumed rents vs local estimates | Net added, both types | Baseline apartments below threshold after cut | Extra apartments below threshold after cut |
|---|---:|---:|---:|
| 100% | 10,639 | 84.1% | 91.7% |
| 125% | 9,263 | 66.8% | 79.1% |
| 150% | 8,366 | 49.4% | 64.7% |

Rows round independently. See the [method and limitations](../README.md).
