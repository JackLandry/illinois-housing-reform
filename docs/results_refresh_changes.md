# Results refresh: what changed

*Prepared during the results refresh. Source plan: [results_refresh_plan.md](results_refresh_plan.md). Net homes finished are by the end of 2031; net permits cover 2027–2031.*

**Historical snapshot.** For current figures see the [policy comparison](../prototypes/missing_middle/statewide/policy.md) and [market tables](../prototypes/market_environment/output/comparison_tables.md).

## Changed numbers (Current market)

| Item | Before | After | Cause |
|---|---|---|---|
| Baseline production | Former permit and removal calculation | 95,947 gross permits and 85,118 net homes | 2021–25 permit pace and 2022–25 ACS stock trend |
| Missing Middle | Replacement-only illustration, 1,811 net permits and 1,313 homes; later planned-sites model 9,913 and 4,228 | 15,383 net permits, 6,453 net homes (range 4,164 to 9,946) | Selected statewide model: planned switches 5,705, redevelopment 319, vacant infill 429 (estimated, with Chicago scaling imposed) |
| Transit, 4–5 stories | 8,584 permits, 4,136 homes (range 1,700 to 10,500) | 7,240 permits, 3,488 homes (range 1,500 to 8,500) | Refined eligibility proxy cut non-Chicago eligible land (about 16% fewer permits); documents lagged the model |
| Parking | 35 homes, 55 permits | 36 homes, 57 permits | Rounding: unrounded values are 36.07 and 56.77 |
| Market-preset table | Fees 7,700, transit 4,300, parking 35; no Missing Middle | Fees 7,600, transit 3,500, parking 36, Missing Middle 6,500 | Same causes as above; Missing Middle added and scaled by the single-family multiplier (assumed) |
| Market rankings | Fees first everywhere | Missing Middle leads the severe downturn; fees lead the other three markets; transit passes ADUs only in the boom | Missing Middle follows single-family building, which fell less (multiplier 0.79) than apartment building (0.53) |
| Missing Middle range quoted in the plan | 4,252–9,809 | 4,164–9,946 | The plan figure was stale; both ends come from the selected model (`policy_range.csv`) |

## Follow-up review

The app used the fee model’s building mix for each response case while the reports reused the central mix. The reports now use the case-specific shares. In the severe downturn, the fee range moved from 2,766–7,120 to 2,720–6,963 finished homes. Central estimates and rankings stayed the same.

## Verification and remaining limitations

- **App verification.** The local snapshot matches the shared table across four markets, seven policy settings and three response cases for both measures. Checked Compare, all five Explore views and How to read at 1,440, 390 and 320 CSS pixels in headless Chrome. Fixed the annual headings that pushed Explore 15 pixels beyond the narrowest screen. Verified two-, four- and six-home selections, reset, retention of the severe market on navigation and comparison CSV downloads at all three widths.
- **Annual reform series.** The [shared export](../prototypes/market_environment/output/results_table.csv) now includes 420 annual reform observations and 20 annual baselines alongside 88 totals. R checks reconcile all six count columns. JavaScript checks both annual reform measures against the app within 0.01 home or permit.
- **Missing Middle in other markets** scales all three channels by the single-family multiplier (assumed). Redevelopment and vacant-lot channels, about 750 of 6,453 homes, are sized from Chicago rates, so the scaling is untested. Two- and four-home settings use the same rule.
- **Transit sensitivity.** Updated both height comparisons and the worked example from the refined block projections.
- **Indiana and the state template** were audited: nothing in this refresh applies, since the Missing Middle model is Illinois-specific. `states/REQUIREMENTS.md` was corrected to say so. Uncommitted Indiana and template edits predate this work.

## Isolated rebuild, December 21, 2026

Used a fresh local clone of `d264f77` with the pending Illinois changes applied, existing installed dependencies and copies of local source downloads. The analytical caches were rebuilt in the clone. This checks the modeling stages from shared inputs through market comparisons. It does not test a new installation or a fresh download of every source.

- Rebuilt Chicago eligibility from October 18 property data and construction matches from October 28 permits. Using the October 18 permit file initially shortened follow-up by 11 days. Restoring the October 28 permit snapshot reproduced the Chicago panel and pooled statewide paths byte for byte.
- The live Chicago demolition query moved the fee result by about two homes. The [optional aggregate snapshot](REBUILD.md#reproducing-the-reviewed-fee-estimates) reproduced the published numbers. The default still queries the live records.
- Repeated the outcomes and market stages. Both 528-row CSV exports matched each other and the working copy byte for byte. The comparison tables matched as well. Running `bash scripts/rebuild.sh app` in the isolated copy reproduced all app JavaScript files byte for byte. All 30 JavaScript tests passed again with model comparisons enabled.
- The standard run passed 30 Python and 30 JavaScript tests, including output comparisons. The nine R test directories passed 266 checks and skipped six optional transit tests. After generating the [optional transit inputs](REBUILD.md#optional-transit-checks), all 313 checks passed with no skips or warnings. The separate Missing Middle checks passed.

Source gaps are flagged in the documents that cite them.
