# Illinois Missing Middle detailed comparison

Under the **conditional 75% eligibility working case**, the model estimates **7,162 additional net permits** and **2,726 additional net homes finished by the end of 2031** relative to the current-law baseline. These are scenario calculations, not a forecast or confidence interval. They are conditional on unmeasured statewide zoning eligibility, developer response and the transfer of local associations.

## Working case and baseline

Against projected stock growth of 85,118 homes, this case adds 7,162 net permits and **2,726 net finished homes (3.2%)**.

The working case assumes 75% eligibility and 50% uptake of viable alternatives outside Chicago. It uses average coverage, separate lots, $104 per extra square foot and a 0% reduction in compact prices. Subdivision switching is set at 100% of other planned sites. The five- and six-home share outside Chicago is 13.13% before feasibility screening.
Chicago retains 100% of the active-site size association and 50% of the activity association. The suburban activity transfer is 50% at similarity percentile 50. Additional projects use the switching mix setting. Completion timing uses standard_multi and removals use permit_year.

Eligibility is a scenario choice. The data do not show how many planned houses were legally restricted to one dwelling. The effective share also allows for attached homes counted as single units and sites already permitting multiple homes.

## Geography and mechanism

The table separates larger planned projects from additional projects. Lake, McHenry and Kendall borrow size-specific Kane and Will rates weighted by permits. Chicago uses its observed size distribution. The suburban switching mix weights each size by its local feasibility, with two homes as the fallback if none pass.

| Market | Planned-site net permits | Additional-project net permits | Total net permits | Net homes finished |
| --- | --- | --- | --- | --- |
| Chicago | 1,220 | 455 | 1,675 | 626 |
| DuPage | 479 | 27 | 506 | 196 |
| Kane | 723 | 4 | 728 | 276 |
| Kendall | 467 | 3 | 470 | 184 |
| Lake | 494 | 4 | 498 | 195 |
| Madison and St. Clair | 272 | 0 | 272 | 99 |
| McHenry | 719 | 5 | 724 | 284 |
| Rest of Illinois | 958 | 0 | 958 | 357 |
| Suburban Cook | 378 | 86 | 464 | 189 |
| Will | 860 | 8 | 868 | 320 |

Market rows are rounded for display; their unrounded totals reconcile to the statewide summary.
Outside Chicago and the seven suburban markets the selected method is county_prices. Of 86 counties with one-unit activity, 21 have at least 20 filings. They represent 73.42% of these permits. Other counties use a permit-weighted average of qualifying county medians in their reporting region.

The county price scenario scales both proposed and displaced home values relative to Kane and Will. Fees and construction costs stay fixed. The model interpolates between $79, $104 and $154 per extra square foot. Outside this range it uses the nearest endpoint, which may overstate switching in cheaper areas. The exclude_above_grid test assigns zero feasibility above its upper cost. Donor prices remove the adjustment. The flat one percent and no response cases test alternatives. See prices.R and county_price_context.csv for each county, donor and size.

## Legacy reproduction and revised timing

The legacy check reproduces the older suburban calculation by converting its unphased planned-site gains with the old aggregate permit and completion factors. It uses full eligibility, 50% uptake, no extra projects and the full Chicago 5-6 size share. The new primary result instead applies the shared five-year response schedule once to annual full-pace flows and separately counts the new building's completions, forgone one-home completions and incremental removals.

| Coverage | Legacy net permits | Legacy finished |
| --- | --- | --- |
| matched | 3,308 | 1,594 |
| average | 5,494 | 2,647 |
| available | 7,679 | 3,700 |

Differences between the legacy reproduction and the new cohort result are expected: the old method applies one aggregate completion ratio to net additional units, while the cohort method distinguishes one-unit projects from small/multifamily replacements and records removals separately. No pre-2027 permit cohort contributes to the reform delta.

## Sensitivity

The values below change one assumption at a time around the working case, except for the explicitly labelled joint tests. They are not confidence limits. The full ranked table is in `sensitivity.csv`; the widest combined drivers include eligibility and response assumptions.

| Driver | Test setting | Net permits | Net homes finished | Finished change vs working case |
| --- | --- | --- | --- | --- |
| Price discount x uptake outside Chicago | 0.2 x 0.25 | 2,445 | 937 | -1,790 |
| Compact-price discount | 0.2 | 3,063 | 1,181 | -1,545 |
| Eligibility x activity transfer | 1 x 1 | 10,338 | 3,932 | 1,206 |
| Incremental construction cost ($/sq ft) | 154 | 4,331 | 1,634 | -1,092 |
| Uptake outside Chicago | 0.25 | 4,487 | 1,705 | -1,021 |
| Subdivision switching | 0 | 4,542 | 1,733 | -993 |
| Building form | stacked | 9,309 | 3,650 | 924 |
| Eligibility | 0.5 | 4,775 | 1,817 | -909 |
| Matched-site coverage | available | 9,298 | 3,541 | 815 |
| Completion timing | small_building | 7,162 | 3,351 | 625 |

### Eligibility, subdivisions, geographic transfer and project size

The subdivision setting multiplies switching on greenfield sites alone. A zero similarity cutoff removes suburban additional projects. The two-home test applies to all additional projects, including Chicago.

| Driver | Setting | Permits | Finished |
| --- | --- | --- | --- |
| Eligibility | 0.5 | 4,775 | 1,817 |
| Eligibility | 0.75 | 7,162 | 2,726 |
| Eligibility | 1 | 9,549 | 3,635 |
| New-project size | regional mix | 7,151 | 2,721 |
| New-project size | switching mix | 7,162 | 2,726 |
| New-project size | two homes | 6,887 | 2,594 |
| Rest-of-state economics | county_prices | 7,162 | 2,726 |
| Rest-of-state economics | donor_prices | 7,868 | 2,989 |
| Rest-of-state economics | exclude_above_grid | 6,799 | 2,592 |
| Rest-of-state economics | flat_one_percent | 6,065 | 2,319 |
| Rest-of-state economics | no_response | 5,932 | 2,270 |
| Chicago similarity cutoff | 0 | 7,026 | 2,668 |
| Chicago similarity cutoff | 50 | 7,162 | 2,726 |
| Chicago similarity cutoff | 90 | 7,555 | 2,885 |
| Chicago similarity cutoff | 95 | 7,718 | 2,953 |
| Subdivision switching | 0 | 4,542 | 1,733 |
| Subdivision switching | 0.5 | 5,852 | 2,229 |
| Subdivision switching | 1 | 7,162 | 2,726 |

## Worked accounting example

If 100 planned one-home projects become triplexes, gross permits rise by 300 and 100 baseline permits are displaced, for a net increase of 200. If 10 additional triplex projects replace existing homes, they add 30 gross permits and remove 10 homes, for 20 net permits. Together, 330 gross permits added less 100 baseline permits displaced gives a gross change of 230. Ten removals leave 220 net permits. If 70% of the 330 new homes finish by 2031 and 80% of the 100 displaced homes would have finished, net completed homes are 231 - 80 - 10 = 141. The implementation applies cohort-specific rates rather than these illustrative probabilities.

## What the model cannot tell policymakers

- A high assumed eligibility share can overstate production where existing zoning already permits several homes.
- Chicago frequency and size differences are associations, not causal effects of a zoning reform; suburb and downstate transfers may fail.
- Suburban economics use a selected matched-site sample; for the other three suburban markets they borrow Kane/Will fractions. Unmatched sites and physical buildability remain uncertain.
- County prices mix different types and sizes. Their relative levels are a proxy for revenue differences, with uncertain transfer of lot sizes, costs and buyer demand. They do not identify a duplex discount.
- BPS one-unit permits are opportunities, not a count of lots or detached-only sites. Counts include qualifying attached townhouses, estimated reports and jurisdictions with reporting-area conventions that can span counties.
- Site history is an allocation, not proof of zoning, demolition or a distinct original lot. Existing two-or-more-unit production remains in baseline.
- Separate-lot and stacked screens are imperfect size/feasibility proxies. The model omits conversions without comparable construction records, absorption, financing, land assembly and displacement of construction elsewhere.
- Permit-to-completion timing, the 2027-31 baseline pace and removal timing are shared assumptions. A permitted project can remain unfinished at the reporting date; under permit-year removal timing, a demolished existing home can make the interim stock change negative.

## Reproducibility and source scope

From the repository root, run `Rscript prototypes/missing_middle/statewide/detailed.R`; the focused checks run with `Rscript prototypes/missing_middle/statewide/tests.R`. The workflow reads committed aggregate inputs only and makes no network requests. `input_manifest.csv` records each selected file's MD5 fingerprint, bytes, row count, units, coverage and selection rule.

This implementation read the local plan, selected project notes, input table headers and aggregate rows, the shared completion helper and baseline documentation. It did **not** re-verify the underlying public source records or read every linked source document in full. Follow each source's scope notes in `docs/DATA_PROVENANCE.md`; the current public inputs and their reuse terms still require human review.

No app files or generated app inputs are changed. This exploratory calculation must be reviewed before it is promoted or ranked with the other reforms.
