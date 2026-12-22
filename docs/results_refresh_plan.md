# Refresh housing estimates and documentation across historical markets

**Review status.** This is the original work plan; its Missing Middle figures predate the planned-site builder-uptake ramp and are historical. See the [change log](results_refresh_changes.md) for that completed work and remaining limitations, and the [current policy comparison](../prototypes/missing_middle/statewide/policy.md) and [generated market tables](../prototypes/market_environment/output/comparison_tables.md) for current results. The former six-home range was 4,164–9,946.

## Goal

Show how many additional homes each reform would produce in Illinois during 2027–2031 under each of four historical building markets. Compare each reform with current law **in the same market**. Keep Current as the default for headlines and label it wherever a single estimate appears.

## 1. Reconcile the four current-law baselines

Start with the [market settings](../prototypes/market_environment/assumptions.yml) and [generated market report](../prototypes/market_environment/output/summary.md). These are the existing five-year projections to check against the rebuild. Investigate differences before updating published figures.

| Market | Historical permit window | Gross permits | Completions | Net growth |
|---|---|---:|---:|---:|
| Severe downturn | 2009–2013 | 64,328 | 62,334 | 54,689 |
| Weak | 2010–2014 | 74,047 | 71,675 | 64,030 |
| Current | 2021–2025 | 95,947 | 92,763 | 85,118 |
| Multifamily boom | 2015–2019 | 109,200 | 105,368 | 97,723 |

The current projection extends ACS B25001 growth over 2022–25. Add the change in completions for each alternative market. Percentages apply only to additional finished homes.

- [x] Rebuild historical windows with `il_permit_cycle.R`. Check full-precision ratios against 2021–2025 separately for single-family and multi-unit permits.
- [x] Verify that `apply_market.R` scales the 2025 and 2026 starting cohorts and future permits consistently. Explain that each market is assumed to be in place before 2027.
- [x] Check annual totals, construction lags, completion shares and changes in completions. Confirm that Current reproduces the standalone Illinois baseline.

## 2. Rebuild all five reforms in every market

Record the selected specification, source file, central setting and range assumptions for each reform. Resolve conflicts between model code, generated results and narrative summaries before copying any figures.

| Reform | What to verify |
|---|---|
| Development fees | Check the $50,000 to $25,000 benchmark, supply response, price feedback and building-type weights against the fee rerun. |
| Missing Middle | Replace the replacement-only illustration with the [selected statewide model](../prototypes/missing_middle/statewide/implied.md). Reconcile planned construction, redevelopment and vacant infill. Count incremental demolitions once and preserve early negative annual changes. |
| ADUs | Use the pooled model with the two-year ramp, municipal variation and selected adoption cases. Check how single-family activity affects uptake. |
| Transit density | Check the four-to-five-story setting, Chicago response, geographic transfer and multifamily construction timing. |
| Parking | Reconcile the conflicting Current estimates of 35 versus 36 homes and 55 versus 57 permits in the policy and market reports. Trace inputs and rounding before choosing a value. |

- [x] Add Missing Middle to the four-reform market report. Document which baseline activity drives each channel and how changes in building type affect permits, removals and completions. Verify the Current result against 15,383 net permits and 6,453 net homes. Check the proposed 4,252–9,809 range before publication.
- [x] Calculate central, low and high results within each market. Keep uncertainty about reform uptake or response separate from changes in market conditions. Avoid applying one statewide multiplier to every reform.
- [x] Rank reforms separately in each market using unrounded additional net homes. Explain any changes in ranking. Do not add independent reform effects together.

## 3. Create a shared results table

Add an R export to the rebuild with one row per market, reform, setting, sensitivity case and year, plus clearly identified five-year totals. Include the historical window, matching baseline, additional net permits and homes, totals with reform, percentage changes and source specification. Keep full precision until display.

Generate the baseline table and two comparison tables from this export, one for net permits and one for net homes. Show all four markets side by side. Provide within-market ranges and identify the assumptions that change. Use the export to check numerical claims in prose and app defaults.

## 4. Refresh documents and figures

- [ ] Update the [README](../README.md), [policy comparison](POLICY_SCENARIO_COMPARISON.md) and [scenario guide](scenarios_explained.md). Explain the historical windows, distinguish current law from the Current market, and revise conclusions and worked examples.
- [ ] Align [model assumptions](MODEL_AND_ASSUMPTIONS.md), [market methods](market_environment_plan.md), [construction timing](permits_completions_demolitions.md), individual model notes and prototype READMEs. Label observed inputs, estimates and assumptions.
- [ ] Regenerate reports and charts from their source scripts. Check captions, axis labels, legends, geographic totals and downloadable tables.
- [ ] Update [provenance](DATA_PROVENANCE.md), [rebuild instructions](REBUILD.md), [disclosures](DISCLOSURES.md), [app status](APP_PLAN.md) and the submission checklist.
- [ ] Search for old values, rounded variants, obsolete rankings and replacement-only descriptions. Preserve historical analyses with dated labels and links to the selected models.
- [ ] Audit Indiana and the portable template for shared method changes. Recalculate affected results using state-specific inputs and historical windows. Keep Illinois figures out of other states' estimates.

## 5. Integrate the app in a separate refresh

The isolated app rebuild reproduced the working snapshot. See the [verification record](results_refresh_changes.md#isolated-rebuild-december-21-2026).

- [x] Regenerate app inputs and update controls, comparison rankings, charts, explanations, downloads, reset behavior and shared links.
- [ ] Check all four markets against R at defaults, range endpoints and zero reform. Include two-, four- and six-home Missing Middle settings. Verify desktop and mobile displays.

## 6. Sign-off

- [ ] Verify four baselines and 20 central reform comparisons, each with both outcome measures and matching denominators. Check that zero reform returns current law in every market.
- [x] Reconcile annual sums with five-year totals and confirm that current law plus the incremental effect equals the reform total. Calculate percentages before rounding.
- [x] Run the documented rebuild and focused consistency checks. Save a before-and-after list of changed numbers, their causes and any unresolved differences.
- [ ] Confirm every current-facing figure agrees with the shared results table at its displayed precision. Record the app snapshot date separately if integration remains pending.
