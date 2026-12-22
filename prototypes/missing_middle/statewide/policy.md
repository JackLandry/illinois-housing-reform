# Illinois missing middle policy comparison, 2027–31

Allowing up to four homes delivers 64% of the modeled net five-year gain from allowing six. The largest step comes between duplexes and four homes. The six-home benchmark adds 5,483 homes to Illinois's current-law baseline of 85,118 net finished homes.

| Maximum homes | Net additional permits | Net additional finished homes | Increase | Headline sensitivity |
|---|---:|---:|---:|---:|
| Two | 3,078 | 644 | 0.8% | 394–940 |
| Four | 9,746 | 3,504 | 4.1% | 378–12,234 |
| Six | 14,266 | 5,483 | 6.4% | 906–15,051 |

The [headline ranges](output/policy_range.csv) hold timing fixed. For four and six, move two assumptions together: sale price 10% lower with a 26% construction premium on three through six units (low), and price 10% higher with no premium (high), around the estimated price and a 5% premium. Duplexes cost the same per square foot as houses in every case. For duplex-only reform, vary the assumed year-one builder-switch share from 25% to 75% around 50%; each path rises proportionally and is capped at 100% (the central path is 50%, 60%, 70%, 80%, 90%). These are conditional scenarios, not confidence intervals, and do not encompass every uncertainty.

The builder-switch path represents gradual adoption of financially attractive planned-site alternatives. It is an assumption, not a measured Illinois transition curve. It is multiplied by the separate 3%, 35%, 50%, 84%, 100% policy-rollout schedule. Neither path models land bids or prices adjusting as more builders compete; land cost stays fixed in the project comparison.

## What changes when the limit changes?

The [policy calculation](policy.R) first restricts the available designs, then selects the highest surplus among legal options that fit. It recalculates additional projects and their sizes from each county's financial results. See the [financial model](implied.md) for prices and costs. The legal limit is a maximum. A site can keep its original house plan.

For all main runs, divide local surplus relative to house price by the same Chicago six-home benchmark (29.1% at 2,000 sq ft and zero fees). This treats the observed Chicago associations as calibration for the full reform, an assumption since the data compare different zoning districts. It lets Chicago respond less under narrower policies. Cost and eligibility sensitivities retain this reference rather than recalibrating the response when an assumption changes.

| Maximum | Planned switches | Net homes from switches | Net from redevelopment | Net from vacant sites |
|---|---:|---:|---:|---:|
| Two | 2,574 | 499 | -7 | 152 |
| Four | 2,574 | 2,560 | 341 | 602 |
| Six | 2,574 | 3,816 | 700 | 968 |

Totals use unrounded values. Four and six have the same number of planned switches but different building sizes.

## Physical feasibility

The [handbook](../../../project%20rules/Participant%20Handbook.md) permits assuming unconstrained setbacks and lot coverage while specifying up to three stories. Retain the existing compact-lot screen as a conservative design assumption. It requires about 1,631 square feet of land per unit based on suburban lots. No individual parcel is certified buildable.

As a check, assume three equal floors, 1,500 usable square feet per home, 85% usable floor space and 50% lot coverage. The last two inputs are illustrative. A six-flat needs about 3,529 square feet per floor on a 7,059-square-foot lot, below the default 9,787-square-foot threshold. The [alternative fit shares](height_fit.csv) come from the same 9,632 suburban sites and 1,366 Chicago one-home sites. About 71% and 5%, respectively, clear that six-home threshold. Width, parking, circulation, codes and actual designs remain unresolved. The tests change fit only and keep cost assumptions unchanged.

| Lot assumption | Two | Four | Six |
|---|---:|---:|---:|
| Default suburban distribution statewide | 644 | 3,504 | 5,483 |
| Default area rule with local Chicago sample | 575 | 2,807 | 4,211 |
| Three-story footprint, suburban distribution statewide | 665 | 3,706 | 6,886 |
| Three-story footprint with local Chicago sample | 688 | 3,203 | 5,492 |
| No lot screen | 783 | 4,546 | 8,953 |

## Larger uncertainties

The [scenario results](output/policy_summary.csv) vary one input at a time. With up to six homes, changing eligibility from 50% to 100% gives 3,656 to 7,311 additional homes. Changing sale prices by ±10% gives 3,225 to 9,256. Slow and fast schedules give 2,367 and 9,617.

## Reproduction

Run `Rscript prototypes/missing_middle/statewide/run_policy.R` from the repository root for this comparison, or `run.R` in the same folder for the full analytical workflow. Run the adjacent `tests.R` for checks. Only regenerating the aggregate footprint table with `prepare_height.R` requires cached lot records. [Annual net changes](output/policy_annual.csv), [channels](output/policy_channels.csv), [markets](output/policy_markets.csv) and [sizes](output/policy_sizes.csv) use the same scenario and maximum-unit keys.
