# Can Chicago's TOD comparison travel statewide?

**Only as a sensitivity test so far.** All 138 active Chicago comparison lots with RT zoning lie inside the transit screen. Beyond one mile from rail, just one RT lot had a qualifying permit. The citywide fit largely reproduces the near-transit comparison because it uses the same construction events.

## Chicago evidence

Start with detached houses in the [TOD lot build](../tod_il/build_chicago_lots.R), including those without permits. Compare RS lots with calculated capacity of one primary home to RT lots with capacity for at least two. Capacity uses January 2016 zoning and 2020 lot area. It approximates legal eligibility. RT is an analogue for small multifamily construction and does not isolate a three-story height limit or permission for all six homes.

Fit separate Poisson models for 2021–25 by-right homes and the indicator for any such construction, with tract fixed effects, log lot area and tract-clustered errors. Count at most six homes per original lot over five years. Permit matching can misallocate assembled sites. Of 14,456 RT lots, 69 active lots contribute to within-tract comparisons. Only two of those are in the lower home-value half and three in the lower block-density half when refitting each split. See [subgroup estimates and 95% intervals](chicago_checks.csv).

The adjusted rates are 4.73 times as many homes and 1.60 times as many active lots. Dividing the two multipliers and applying the result to 1.08 observed homes per active RS lot gives **3.21 implied homes per active lot**. This is an aggregate scenario calculation. Location selection and other zoning differences could explain part of both associations.

## Statewide replacement scenarios

Count 519 active Chicago RS lots directly. Elsewhere, allocate tract ACS detached homes across blocks in proportion to 2020 housing counts before excluding Chicago. Retain blocks with at least 2,500 square feet per home after assigning 75% of land to lots. This screen can miss detached houses in mixed blocks. Apply illustrative eligibility shares of 25%, 50% and 100% to the screened stock outside Chicago. None measures local zoning.

Fit five-year active lots per detached house on Chicago RS lots using log tract home value and log block housing density. Bound both predictors outside Chicago at Chicago's 5th and 95th percentiles, filling missing values with the statewide tract median. The narrower geographic test transfers the response only where both predictors exceed the Chicago sample medians, while keeping Chicago itself. This tests sensitivity to extrapolation without proving comparability.

### Five-year results with 50% eligibility outside Chicago

| Response | Net permits at immediate pace | Net permits with TOD timing | Finished with TOD timing |
|---|---:|---:|---:|
| Both Chicago multipliers statewide | 5,625 | 3,061 | 1,708 |
| Both, limited to Chicago and higher-value, denser areas | 2,079 | 1,131 | 632 |
| Chicago size change only statewide | 3,471 | 1,889 | 1,054 |
| Portland size change only statewide | 1,978 | 1,076 | 601 |

In [all scenarios](chicago_scenarios.csv), n counts baseline active sites exposed to the response. Subtract one lost home per additional active site from gross permit gains. Exclude vacant sites, subdivisions and conversions. The immediate case spreads permits evenly. The gradual case borrows TOD's Auckland and São Paulo schedule. Both use small-building completion timing for net gains. The stronger Chicago response yields 2,016–5,149 gradual net permits across eligibility assumptions alone. These are scenarios, not confidence bounds.

The [Portland check](illinois.md) adds 1.21 homes per active replacement site versus Chicago's 2.12. It uses a before/after difference among sites with one to six homes and holds activity fixed. Its observed five-year average already includes any startup delays, so imposing the same ramp again is only a mechanical comparison. The app illustration uses a different baseline and transfer assumption.

Before adopting a headline, measure single-family-only coverage and replacement rates in suburban and downstate municipalities. The Chicago fit alone cannot establish how much activity would increase in these markets.

Rebuild from the repository root after the TOD lot, block geography, tract screen, completion timing and Portland longitudinal builds.

```sh
Rscript prototypes/missing_middle/chicago.R
```
