# Validation plan for Illinois housing reform estimates

**Status: run.** Checks 1–4 have been run; check 5 was run in reduced descriptive form because approvals cannot be linked to sites; check 6 found no qualifying case. See [the results](reform_validation_results.md). The aim is to learn which estimates could change enough to affect the [five-year comparison](POLICY_SCENARIO_COMPARISON.md). Start with Oregon because it offers a statewide policy comparison beyond Portland. The other first-round checks use local files and test specific assumptions behind the Illinois results.

| Order | Question | Evidence available | Estimated effort |
|---|---|---|---|
| 1 | Did Oregon cities build more homes or mainly replace single-family projects with duplexes? | Local permit history and state city list. Local zoning histories need verification. | Low to medium |
| 2 | Does the parking model predict an unseen city's response? | Seven reform cities and fitting code on disk | Low |
| 3 | Does Chicago's transit density multiplier hold up across years and projects? | Linked permits and lots on disk | Low |
| 4 | Does ADU adoption level off by year three? | Seattle permit records on disk. Additional markets need screening. | Low for Seattle |
| 5 | How often did Austin builders choose two or three homes? | City report and permit extracts. Project linkage needs verification. | Low to medium |
| 6 | Can the fee model reproduce a documented fee cut? | Permit data available. No suitable fee change confirmed. | Short feasibility review first |

## How to judge the results

Before examining outcomes, record the [current model](MODEL_AND_ASSUMPTIONS.md) version, assumptions, predicted quantities, comparison groups and exclusions. Preserve those predictions when exploring alternatives. Distinguish observed counts from estimates of how much would have been built without reform.

For each check, report the prediction, observed comparison, discrepancy, sample size and main uncertainty. Where a discrepancy maps to a model input, vary that input alone and report the change in Illinois net permits and net homes finished in 2027–31. Show whether the ranking changes. Treat this as sensitivity analysis. Leave the central estimates unchanged pending review.

Use the same outcome and observation period on both sides. Approvals, issued permits and completions measure different stages. A citywide count of gross permits cannot establish net additions after demolitions. Where the available evidence only tests one step, identify the remaining untested steps.

## First round

### 1. Missing Middle in Oregon

The [Chicago and Portland analysis](../prototypes/missing_middle/profitability/revised/zoning.md) tested an earlier profitability model. The new question is whether the [current model's](../prototypes/missing_middle/statewide/implied.md) predicted mix of switches and additional sites is plausible across multiple cities.

**Available data.** Oregon's [HB 2001 city list](https://www.oregon.gov/lcd/UP/Documents/2019-11-20_CityList_HB2001_HB2003.pdf) identifies 20 medium cities subject to duplex requirements and a separate group with broader requirements. The local Census archive `data/raw/bps/master_data_set/BPS_Compiled_File_202608.zip` includes annual Oregon place files for 2008–25. It separates buildings from units, reported from estimated counts, and one-, two-, three-to-four- and five-plus-unit structures. Individual city coverage still needs checking. Oregon's [housing production reports](https://www.oregon.gov/lcd/Housing/Pages/Reporting.aspx) offer a possible cross-check. Historical export access is unconfirmed.

1. Verify each city's implementation date, prior permissions and reporting continuity. Separate Portland, which already figures in the earlier work. Keep counties separate from incorporated places to avoid overlap.
2. Compare medium cities with similar smaller cities and analyze the broader reform group separately. Match on pre-reform construction volume, mix and trends. Plot annual differences before and after implementation. Repeat using reported counts only.
3. Per 100 pre-reform annual one-unit permits, measure changes in one-unit buildings, duplexes, three-to-four-unit buildings and total units in those categories. Report five-plus separately because that category combines small and large projects.
4. Compare with the [two- and four-home scenarios](../prototypes/missing_middle/statewide/policy.md) over the same elapsed years. Use the four-home case as an approximation and document differences in allowed forms. Show both the typical city and results weighted by baseline building volume.

**Interpretation.** Ten additional duplexes alongside ten fewer one-unit buildings would yield ten extra homes with no change in building count. Ten additional duplexes with unchanged one-unit construction would yield twenty. City totals can distinguish these patterns but cannot identify individual site switches. If pre-reform trends diverge or prior zoning barely changed, report descriptive changes only.

### 2. Parking reductions in held-out cities

The [existing calibration](../prototypes/parking_il/calibrate_curve.R) varies curve shape and excludes Cincinnati in one sensitivity. Extend this to all seven included cities in the locally generated `prototypes/parking_il/output/reform_cities_commuters.csv`.

1. Leave out one city at a time. Refit the curve on the other six with the current slope assumption and predict the omitted city's parking reduction.
2. Compare absolute errors with the mean reduction among the six training cities. Show signed errors for every city, especially Grand Rapids and Champaign. Flag observations without a comparison area.
3. Apply each fitted curve to Illinois. Report the range of statewide results and which city has the most influence.

This tests whether commuting patterns help predict parking reductions. Most affected Illinois homes are in more car-dependent places than the calibration cities. Even strong performance leaves that extrapolation and the conversion of parking savings to housing uncertain.

### 3. Transit-oriented density in Chicago

The [TOD work](../prototypes/tod_il/README.md) already includes geographic checks and alternative specifications. Test whether the estimated 4.27× construction rate at the benchmark density depends on the period or a few large projects.

**Available data.** The [project builder](../prototypes/tod_il/build_chicago_projects.R) writes `prototypes/tod_il/output/chicago_projects_2021_2025.csv`, which includes year, units and approval pathway. Local files `data/cache/tod_il/project_lots.csv` and `data/cache/tod_il/chicago_lots.rds` link projects to the lot population.

1. Rebuild by-right unit counts for 2021–23 and 2024–25 separately, retaining lots with no permits. Check that later outcomes do not enter the earlier fit. Use the [existing specification](../prototypes/tod_il/fit_lot_model.R) and annualize rates for unequal windows.
2. Use the earlier multiplier to predict the later relative rate. Report uncertainty and the number of projects in each zoning band.
3. Refit after excluding the largest one, five and ten projects by units, then omit influential tracts individually. Separate the probability of construction from homes per active site.

Report how each multiplier changes Illinois results. Stability would strengthen confidence in the Chicago association. Selection into denser zoning and transfer to suburbs remain unresolved.

### 4. ADU adoption after legalization

The [pooled model](adu_pooled_model.md) already tests geographic transfer. Test the assumed annual adoption profile of 45%, 81%, 100%, 100% and 100% of mature pace using cities outside the Raleigh, Durham and Tacoma rollout calibration.

**Available data.** The local folder `data/raw/adu_benchmarks/seattle/` contains attached and detached ADU permits with application and issue dates, new-house permits and demolitions. The [rollout inventory](adu_rollout_inventory.md) identifies further candidates. California's local 2018–25 HCD records are a fallback if reporting and pre-reform activity can be reconciled.

1. Verify Seattle's effective date and five complete policy years. Separate attached and detached permits, screen out new-house pairings and flag multiple ADUs on one site.
2. Compare annual permits above the pre-reform pace with the mean increment in years three through five. Show those later years individually to test whether adoption actually flattens. If the mean increment is near zero or negative, report counts without normalizing.
3. Compare the share of five-year incremental permits issued in years one and two with the model's assumed share. Apply the observed timing to Illinois holding mature uptake fixed.

Seattle already allowed some ADUs and later allowed multiple units. Report raw counts alongside the assumed pre-reform trend. This comparison informs timing more directly than Illinois's mature adoption level.

## Follow-up if data permit

### 5. Missing Middle in Austin

Earlier work used Austin as a [comparison for Portland](../prototypes/missing_middle/counterfactual.md). Use Austin's own HOME Phase 1 reform to check early uptake. The [city's first annual report](https://services.austintexas.gov/edims/document.cfm?id=463573) reports 436 approved housing units. Those include projects that may have proceeded under earlier rules.

Start with the local Austin construction and demolition extracts in `data/raw/portland_rip/` and the [issued permit feed](https://data.austintexas.gov/d/3syk-w9eu). Verify whether HOME approvals can be linked to issued permits and original sites. Separate preserved homes, replacements and new sites. For comparable eligible projects, compare the share choosing two or three homes and units per project with a three-home model run over the same period.

If eligible sites cannot be identified, restrict the comparison to project mix among verified HOME approvals. Changing ADU classifications and simultaneous parking changes limit attribution.

### 6. Development fee reductions

The [fee evidence review](fee_cut_elasticity_and_implementation.md) identifies a gap between observed construction responses and the benchmark dollar cut. First look for one jurisdiction with published before-and-after schedules, a known effective date, comparable nearby places and several years of permit data on both sides.

Check exemptions, replacement charges, grandfathering and concurrent reforms. Confirm that the change can be expressed in dollars per home by structure type. If a case qualifies, use local prices and the actual fee change to predict permit gains before comparing with observed changes relative to neighboring jurisdictions. Check for developers shifting permit dates around implementation.

The national Census archive covers the permit side. If no comparable fee change can be documented, record the evidence gap and stop before estimating a response.
