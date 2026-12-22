# Portland redevelopment counterfactual

**Decision.** For the Illinois scenario, carry forward the baseline number of single-family sites redeveloped as a central assumption. Show what changes if legalization affects that number. The comparison data do not justify a calibrated multiplier. Keep a separate vacant-land model. A causal claim about Portland would require stronger evidence.

## Test before using a comparison city

[The Portland parcel analysis](longitudinal.md) counts active single-family lots including projects without a demolition. Other cities lack the same historical parcel panel in this pilot. To test candidates on more comparable data, use citywide demolition permits for likely houses followed by nearby residential construction. This proxy excludes infill without demolition, can match neighbors and is broader geographically than Portland's treated districts.

For each city scale its series by Portland's mean divided by its own mean in the four August years starting 2015–18. Predict the two years from August 2019 through July 2021, entirely before phase one. Portland recorded 90 linked permits in each of those two years. Test whether a candidate tracks the change relative to the earlier period. This is a retrospective diagnostic, not a preregistered holdout.

![Pre-reform validation](comparison.png)

| Series | Predicted annual Portland count | Error | First three years after reform vs prior two, own series |
|---|---:|---:|---:|
| Portland | 90 observed | — | −3% |
| Seattle | 149 | +66% | +17% |
| Chicago | 152 | +68% | −8% |
| Cincinnati | 209 | +132% | −33% |
| Austin | 259 | +188% | −3% |

Austin looks close after reform but was growing before reform. All four overpredict the holdout even at 10 and 30 meters. The best 10-meter error was +51%. A nonnegative weighted average of these mean-scaled paths cannot remove the common overprediction at 20 meters. This does not rule out other donors or different designs. Cincinnati looked closest on demolition counts alone (+16% before applying Portland's house filter, +22% after) but performs poorly once linked. San Francisco had only 18.5 qualifying demolitions/year in the holdout and was screened out before spatial linkage.

## Cross-check within Portland

Using July 2021 zoning, house demolition permits in R2.5/R5/R7 averaged 58 annually in the two prior years and 59.8 over the next five. In RM districts the corresponding counts were 28 and 29.4. Applying the RM change predicts 60.9 in phase-one districts, near 59.8 observed. But the earlier holdout test predicted 72.9 instead of 58 (+26%). RM districts also experienced [Better Housing by Design](https://www.portland.gov/bps/planning/news/2019/12/19/city-council-votes-adopt-better-housing-design). This is a rough check, not identification. R10/R20 were treated in phase two. The zone comparison includes overlays and counts demolitions whether or not housing followed.

The citywide matched series went from 90 to 77.4 (−14%) while the narrower SFR parcel measure went from 103 to 101.2 active sites. These measure different things. On historical SFR lots with a likely home demolition linked by parcel, activity went from 44.5 to 46.0 sites annually. The initial broad demolition match included garages. Both early and recent years contain garage records, including recent descriptions prefixed SINGLE PDF. The revised match uses [first recognized structure](house_demo.py). Text is imperfect and this only changes demolition subsets of the longitudinal analysis.

## Implications for Illinois

With no growth in site frequency, the incremental homes per baseline site equal the difference between reform and current units per active lot. For example, using the Portland 1–6-only means of 1.50 and 2.47 for illustration, 100 baseline sites generate 97 extra homes if frequency is unchanged, 48 if frequency falls 20%, or 146 if it rises 20%. The stress tests are illustrative, not confidence limits. These conditional means omit sites that exceeded six and are not an Illinois effect estimate. Reweight the development mix for Illinois markets and existing permissions. Keep uncertainty about size as well as frequency.

## Reproduction and limitations

Run the [Portland pipeline](longitudinal.md), then from the repository root run:

```sh
.venv/bin/python prototypes/missing_middle/comparison.py
Rscript prototypes/missing_middle/plot_comparison.R
```

[Demolitions](comparison_demolition.csv) · [Spatial matches](comparison_linked.csv) · [Portland zones](comparison_internal.csv) · [Validation and post-period changes](comparison_scores.csv). Years start in August. Pre RMSPE is a percentage including the two holdout years. Raw municipal API responses are cached under data/raw/portland_rip. Use a fresh cache for a new extraction. The data are live.

Count each dated demolition once in the year of its earliest nearby new permit, allowing issuance from 90 days before to 730 days after demolition. Multiple demolitions can match one project. Date-based screens include subsequently expired permits. A joint main-house/ADU description can accompany a replacement, so this cross-city screen permits accessory matches where included in the feed. An accessory-only project may therefore produce a false match. No unit totals come from these comparisons.

- [Portland demolition](https://www.portlandmaps.com/od/rest/services/COP_OpenData_PlanningDevelopment/MapServer/126) and [residential construction](https://www.portlandmaps.com/od/rest/services/COP_OpenData_PlanningDevelopment/MapServer/89). Demolition descriptions screened for homes.
- [Seattle](https://data.seattle.gov/Built-Environment/Building-Permits/76t5-zqzr). Single-family/duplex demolition class with text screen for spatial matching. New single-family/duplex and multifamily buildings. [Middle housing reform effective June 30, 2025](https://buildingconnections.seattle.gov/2025/07/07/adus-and-middle-housing/) limits follow-up.
- [Austin](https://data.austintexas.gov/d/3syk-w9eu). One/two-family demolition classes and new residential construction. Missing coordinates for 1,089 of 8,505 demolitions and 9,504 of 45,575 new permits in the extraction. [HOME changes](https://services.austintexas.gov/edims/document.cfm?id=435381) also compromise post-period use.
- [Chicago](https://data.cityofchicago.org/d/ydr8-5enu). Residential keyword screening of wrecking and new permits. Imperfect and subject to [building-code changes](https://daniel-kay-hertz.ghost.io/the-2019-building-code-and-the-2020s-three-flat-boom/).
- [Cincinnati](https://data.cincinnati-oh.gov/d/uhjb-xac9). Residential wrecking and residential new building codes. Some demolitions never lead to redevelopment.
- [San Francisco](https://data.sfgov.org/d/i98e-djp9). Type 6 permits for one- and two-family dwellings.
