# Building the statewide Illinois Missing Middle model

**Implementation update.** The [profit-maximizing planned-site model](../prototypes/missing_middle/statewide/README.md) is now the primary working calculation. The plan below documents the more detailed comparison.

**Decision for this phase. Pause data collection.** Build a complete five-year calculation from the existing project files. Use it to find out which assumptions actually change the statewide result. The [sales research plan](missing_middle_data_plan.md) is on hold, including the 14 Lincoln Valley transactions, additional counties and assessor lookups.

**Question.** How many additional homes would be standing in Illinois at the end of 2031 if lots restricted to one primary home could instead accommodate two through six homes in buildings up to three stories? Report changes in net permits alongside finished homes. Compare with the same 2027–31 economy and current-law baseline used for the other reforms.

The first deliverable is a working scenario with a transparent breakdown by region and source of additional homes. A statewide total will be conditional on assumptions about zoning and builder choices. Do not promote it into the app or rank it until those assumptions and their influence are visible.

## 1. What the model must distinguish

A builder may change the size of an already planned project. A different builder may develop a site that would otherwise have remained untouched. Estimate these separately. Both can produce a duplex, townhouse project, three-flat, four-flat, five-flat or six-flat, subject to the same six-home limit per original lot.

| Without reform | With reform | Change in permitted homes | Extra homes removed | Change in stock if finished |
|---|---|---:|---:|---:|
| Replace one house with one house | Replace it with six | +5 | 0 | +5 |
| Build one house on a vacant lot or subdivision lot | Build six | +5 | 0 | +5 |
| Keep the existing house | Replace it with six | +6 | 1 | +5 |
| Leave a neighborhood lot vacant | Build six | +6 | 0 | +6 |

The first row has a demolition in both cases. The third has one only under reform. If the old house is gone and the new project is unfinished in 2031, the third row contributes −1 to stock at that date. Preserve that possibility.

Follow the [Participant Handbook benchmark](../project%20rules/Participant%20Handbook.md). Treat setbacks and lot coverage as nonbinding. Keep fees and parking policy unchanged. Do not add a transit, fee, parking or ADU reform to this scenario. Existing two-or-more-unit permits stay in the baseline. Exclude conversions without comparable construction records and identify this omission in the report.

## 2. Freeze inputs and reconcile the baseline

Use R with the tidyverse. Read existing aggregate files directly. No download, API, private review queue or rerun of archived acquisition scripts should be required. Record file versions, units, coverage and the selected rows in an input manifest. Stop with the missing file or key if an expected input is absent.

| Existing input | What it contributes | Main limitation |
|---|---|---|
| [Statewide baseline](MODEL_AND_ASSUMPTIONS.md) and [place table](../prototypes/missing_middle/illinois/places.csv) | State total and local distribution of one-unit permits | A permit is a proxy for a site. Some one-unit homes are attached. |
| [County site revisions](../prototypes/missing_middle/illinois/collar_update.csv) | Estimated former residential, vacant infill, subdivision and unresolved shares | Prior use does not establish zoning or demolition. |
| [Chicago project size](../prototypes/missing_middle/anchor_sizes.csv), [activity](../prototypes/missing_middle/frequency_estimates.csv) and [size mix](../prototypes/missing_middle/frequency_mix.csv) | Differences between more and less permissive Chicago areas | Associations from selected tracts, with substantial uncertainty |
| [Regional building counts](../prototypes/missing_middle/local_validation.csv) and [similarity to Chicago](../prototypes/missing_middle/local_support.csv) | Local size patterns and limits on transferring Chicago activity | Existing zoning shapes the observed mix. |
| [Suburban opportunity counts](../prototypes/missing_middle/suburban_inputs.csv) and [choices by size](../prototypes/missing_middle/suburban_choices.csv) | Financial and lot-size tests by county, cost and price assumption | Only four markets have direct comparisons. |
| [ACS estimates](../prototypes/missing_middle/illinois/output/acs_attached_detached_gap.csv) and [pilot findings](missing_middle_pilot_results.md) | Check the plausibility of price scenarios | Reported values include townhouses. No verified duplex-side discount. |
| [Response schedule](../prototypes/tod_il/assumptions.yml) and [completion inputs](../prototypes/completion_timing/output/completion_rates.csv) | How soon builders respond and when permitted homes finish | Timing is shared with other reforms by assumption. |

### Build the opportunity table

1. Keep place codes as text and preserve the source reporting-area convention for places spanning counties. Separate Chicago (place 14000) before grouping Cook. Reconcile **1,812 Chicago + 32,337 seven suburban markets + 17,255 elsewhere = 51,404** one-unit permits in the place file.
2. Scale each count by 51,403 / 51,404 to match the state series. Retain unscaled counts for reproducing prototype results. Divide by five for annual opportunities under the current flat baseline. If the shared baseline changes, distribute its annual one-unit totals using the same geographic shares.
3. Retain Chicago, suburban Cook, DuPage, Kane, Will, Lake, McHenry and Kendall separately. Split the remaining counties into Madison and St. Clair together and the rest, following the building-count file. Maintain an explicit mapping between these groups and the source labels.
4. Aggregate the four site categories within each market. For Will, Kane and DuPage replace the original shares with the county `reference` case, excluding the Illinois total. Normalize for rounding. Preserve the original, strict and broad alternatives for sensitivity tests. Keep unknown sites visible.
5. Use the shared projection of 85,118 net homes over 2027–31. Report extra net permits as counts.

### Treat zoning eligibility explicitly

A house being built does not prove that only one home was legal. The current inputs cannot measure statewide single-family-only eligibility. Define an effective eligible share of one-unit opportunities, excluding projects already allowed to build multiple homes and permits that overcount original lots. Apply it once to each mechanism. Keep it separate from the fraction of builders who switch.

Start with 100% eligibility to reproduce prior scenarios. Use 75% for the central case and compare 50% and 100%. Keep the old 50% case as a regression test. These are assumptions, not measured bounds. Include a zero test. If no defensible statewide share emerges from existing evidence, publish conditional scenarios and identify that limitation before selecting any headline.

## 3. Estimate what changes on already planned sites

For each market, site type and year, start with eligible planned one-home projects. Estimate a probability for each alternative size from two to six. The residual probability stays at one home. Multiply each switched project by its size minus one to obtain the additional permits. Keep the full building size for completion timing.

### Chicago

Use the [fixed-site comparison](../prototypes/missing_middle/permit_anchor.md). On active sites the estimated differences are 1.75 extra homes after a detached house and 1.99 on vacant land. These are average gains across active sites, so applying an additional 50% builder uptake would reduce the response twice.

Use the Chicago two-to-six weights to translate the gain into project counts. Divide the estimated gain by the weighted mean of size minus one. Multiply that switch fraction by each size weight. Check that the fraction is between zero and one and that the implied gain matches the source. If incompatible, flag the specification instead of silently truncating it. Use the vacant estimate for infill. Leave unresolved and subdivision sites unchanged in the first Chicago run and test the vacant response separately. Test half the estimated Chicago gain because more permissive locations may differ in unobserved ways.

### Seven suburban markets

1. **Choose project sizes locally.** Use the counts of two-, three- and four-home buildings in each reporting region. The [held-out comparison](../prototypes/missing_middle/local_evidence.md) found regional patterns missed the later mix by 11.3% outside Chicago, versus 51.3% using Chicago's mix. This tests the size mix only. Use pooled non-Chicago shares as a check for small samples.
2. **Keep five and six available.** Reserve the combined Chicago share of 39 out of 297 projects for these sizes as a working assumption, split 8 to 31. Allocate the remaining weight to the regional two-to-four mix. Test half and zero weight for five and six. These are sensitivities to demand and feasibility, with six still the legal limit.
3. **Recover the financial test by size.** For suburban Cook, DuPage, Kane and Will use rows with mode `Chicago mix`, cap 6 and the 5 km comparison inputs. The stored counts already include Chicago size weights. Divide each n2–n6 count by its original weight and the county matched count to recover the fraction of matched sites passing for that size. Verify fractions are in [0,1]. Reweight with the local mix once. Do not multiply the stored counts by a second size distribution.
4. **Account for missing matches.** For each size, multiply the matched pass fraction by matched / mapped for the conservative case, or available / mapped if unmatched standard lots behave like matched lots. Use the average of those two coverage factors for an explicitly assumed working case. Report the effect of each endpoint.
5. **Model builder choice.** Multiply size weight × pass fraction × coverage × uptake. Start at 50% uptake of viable options, testing 25% and 75%. The interpretation is that each builder considers one alternative. Count at most one choice per site. The highest-margin option across all sizes is a stress test because constant per-home prices can favor six-flats.
6. **Fill the remaining markets visibly.** For Lake, McHenry and Kendall use the one-unit-permit-weighted Kane and Will feasible fractions by size, then apply the receiving area's size mix. Show these contributions separately. Use the same fractions across planned site types within a county where the source cannot separate them. Test excluding planned subdivision switches.

**Working specification.** Start with separate lots, $104 per incremental sq ft, the unadjusted compact price and the full five-and-six share. A separate-lot test can miss stacked homes, so publish the stacked comparison alongside it.

**Price and construction assumptions.** Reproduce the [original economics](../prototypes/missing_middle/options.md) first. The reference compares a 2,000 sq ft house with 1,500 sq ft per alternative home, $104 per incremental sq ft, $50,000 per extra unit and the prototype's 0.782 revenue factor. Confirm the fee and cost units against the source. Test the existing $79 and $154 cost rows. Compare separate-lot and stacked screens as alternatives. Neither verifies physical buildability. Do not sum them or assume all attached homes require separate lots.

The compact-lot price proxy may already include attached properties. Use its unadjusted price for the initial reproduction. Treat the stored 10% and 20% reductions as stresses on that proxy. A 10% reduction from an already mixed price does not estimate a 10% discount from a same-sized detached home. The ACS result of 11.6% lower reported values for newer attached homes in the outer counties motivates testing downside risk. It cannot calibrate a statewide discount. Do not infer a separate rental return from individual home sale prices.

### Rest of Illinois

For the 17,255 historical opportunities outside the eight markets, use [county sale prices](../prototypes/new_construction_values_il/output/by_county.csv) to adjust Kane and Will feasibility rates by size. Use the [documented price transfer](../prototypes/missing_middle/statewide/README.md#how-county-prices-affect-switching) and preserve local building-size weights. Apply builder uptake once. Compare with no response, the prior flat 1% switch share, unchanged donor economics and no switching for costs above the tested range. Keep the absence of direct local project comparisons explicit.

## 4. Estimate additional projects separately

Use the number of eligible planned sites as a scale for the increase in activity. The extra sites represent projects absent under current law. They are additional to switched projects. Never apply a combined Chicago density multiplier on top of these two mechanisms.

- **Chicago.** Use the by-right activity ratios minus one, about 60% on prior detached sites and 48% on vacant infill. Test zero, half and full associations. Use half for a provisional run. The vacant estimate is compatible with no increase.
- **Suburbs.** Apply the increase only to residential and infill exposure in places resembling Chicago. For the seven suburban markets, read the regional new replacement and infill counts from [local scenarios](../prototypes/missing_middle/local_scenarios.csv) at the chosen cutoff. Check that the counts are invariant across price and size rows, then take one row per region. These five-year counts already include the Chicago activity increase, site-specific weighting and the old permit schedule. First divide by the original permit factor (permits / net for Illinois, All sites in [anchor summary](../prototypes/missing_middle/anchor_summary.csv)), then divide by five for annual full-pace counts. Scale for the state baseline, eligibility and the chosen fraction of that increase only. Allocate within a region by the corresponding site exposure. Do not apply the activity ratio again. Use the [original calculation](../prototypes/missing_middle/local_evidence.py) as a reference. Test no increase, median, 90th and 95th percentile similarity cutoffs. Use the median cutoff and half of the Chicago association in the exploratory run. A cutoff describes similarity, not the probability of development.
- **Elsewhere.** Start with no additional activity because there is no measured local response. Test the same similarity rule wherever the existing inputs provide coverage. Do not infer extra subdivisions or activity on unresolved land.
- **Project sizes.** Use the local distribution conditional on switching for new projects. If no supported mix exists, use a clearly identified two-home case and test the regional mix. Do not apply uptake twice. Subtract one displaced home per extra replacement, zero on infill. Test a lower removal share because prior residential use does not guarantee a teardown.

Report planned switches and additional projects separately. Include a run with only planned switches so readers can see how much depends on the weaker activity evidence.

## 5. Convert projects to annual permits and finished homes

Use the shared transit response schedule once on each full-pace flow. The current annual fractions are 0.0333, 0.3467, 0.5017, 0.8389 and 1. Read them from the named configuration. Never apply these to already phased prototype totals.

For each permit cohort spread permits evenly across months. Use the shared completion delay and eventual completion probability for one-unit and multi-unit construction. Follow the current baseline's two-or-more-unit convention for multifamily projects. Test the separate small-building series for two to four homes and one-unit timing for separately permitted townhouses. Show results by completion year and leave later completions outside the window.

| Flow | Gross permit change | Completion change by the reporting date |
|---|---|---|
| Switch from one home to n | n − 1 | n × probability the new type finishes − probability the displaced one-unit project finishes |
| Additional project of n homes | n | n × probability the new type finishes |

Subtract incremental demolitions from each gross measure once. Assign removals to the permit year for the first run and show the effect of later removal timing. Reconcile any difference from older prototypes that applied one completion factor to net units.

**Worked example.** Suppose 100 already planned homes switch to triplexes and 10 additional triplexes replace occupied houses. Gross permits increase by 200 + 30 = 230. Ten additional removals leave 220 net permits. If 70% of the 330 new units and 80% of the 100 forgone houses would finish within the window, the stock gain is 231 − 80 − 10 = 141. Those probabilities illustrate the accounting. The model uses cohort-specific rates.

## 6. Build in passes and let the results set research priorities

| Pass | Deliverable | Check before proceeding |
|---|---|---|
| 1. Reproduce | Unscaled historic counts, original coverage endpoints and old timing | With local mix, unchanged prices, 50% uptake, full eligibility and no new sites, reproduce roughly 3,308–7,679 net permits and 1,594–3,700 finished in the seven suburban markets. Explain differences before changing assumptions. |
| 2. Assemble | Statewide planned-site calculation | Show Chicago, four directly studied suburban markets, three borrowing economics and remaining Illinois separately. Reconcile back to annual state totals. |
| 3. Add activity and timing | Annual permits, removals, completions and net stock changes | Show the change from each addition, including revised timing. Compare against the app's 1,313-home illustration without targeting it. |
| 4. Test uncertainty | Ranked table of changes in finished homes and net permits | Change one assumption at a time around the working case. Report absolute changes and which markets drive them. |
| 5. Decide what to report | Short methods note, conditional results and limitations | Identify the largest unsupported assumptions and whether the conclusions survive alternatives. Keep the result illustrative if an assumed share determines the answer. |

For pass 4 include eligibility, uptake, price, cost, matched coverage, building form, five-to-six share, Chicago transfer, new activity, rest-of-state switching, demolitions and timing. Also test price × uptake and eligibility × activity together. For a potential headline range follow the [project range rule](MODEL_AND_ASSUMPTIONS.md) by varying the one or two most consequential uncertain drivers with timing and other inputs held fixed. Keep wider stress tests separate. These scenarios are not confidence intervals.

**Stopping rule.** Finish all five passes before reopening data collection. Revisit a source only if a plausible change materially alters statewide production or the comparison with other reforms and the proposed evidence can resolve that uncertainty. If the entire price sensitivity is small, leave the Lincoln Valley review paused.

## 7. Implementation and acceptance checks

Create a dedicated R workflow under `prototypes/missing_middle/statewide/`. Leave archived experiments and the published app snapshot untouched.

| Proposed file | Responsibility |
|---|---|
| `assumptions.yml` | Working choices, alternatives, source, units and whether each input is observed, estimated or assumed |
| `inputs.R` | Read local aggregates, reconcile market keys, normalize shares and write input coverage |
| `projects.R` | Calculate planned switches and extra projects by market, site type and size |
| `timing.R` | Apply response schedule, completion cohorts and removals |
| `run.R` | Run the reference, reproduction and sensitivity cases from the repository root |
| `tests.R` | Run focused checks on accounting, geographic coverage and reproduction |
| `output/` | Write input manifest, coverage, project counts, annual flows, regional totals, statewide summary, sensitivity table and a plain-language report |

Keep fractional expectations until presentation. Key project rows by scenario, permit year, market, site type, mechanism and project size. Preserve gross permits added, displaced baseline permits, removals, completed new homes and forgone completions as separate columns.

- [ ] All joins preserve expected totals. Distinguish missing data from zero. Exclude aggregate rows when adding local records.
- [ ] Size probabilities are nonnegative and sum to one including the unchanged option. No project exceeds six homes. Switching never exceeds eligible opportunities.
- [ ] Zero eligibility or all responses switched off returns the exact current-law baseline. Zero uptake alone need not remove independent additional activity.
- [ ] Test all four six-home examples and the 141-home completion example. Verify that annual totals sum to five-year totals and no pre-reform cohort contributes to the difference.
- [ ] Reconcile statewide results across markets, mechanisms and sizes. Show the percentage change using the matching net denominator. Flag any implausible result and investigate before presenting it.
- [ ] Explain how assumptions drive results, where data are borrowed and where displaced construction elsewhere could reduce gains. Keep each reform separate.

After review, document the selected specification and provenance, decide whether it warrants inclusion with the other modeled reforms, and schedule rebuild and app integration separately. No additional data collection or app refresh is part of this plan.

**Source scope.** This plan draws on the benchmark passage, selected sections of the linked project notes and scripts, and local table headers and sample rows. It does not independently validate the underlying public records or reproduce the numerical scenarios. Pass 1 is the reproducibility check.
