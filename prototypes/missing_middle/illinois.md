# Illinois missing middle on replacement sites

The app models permission for two to six homes in up to three stories on previously single-family-only lots. Setbacks and coverage do not bind. Vacant land, additions and conversions are excluded. This is a statewide illustration. Illinois zoning coverage and the local response remain unmeasured.

Following the [comparison analysis](counterfactual.md), keep site activity fixed. After the [longitudinal build](longitudinal.md), reproduce the counts in app/data.js from the repository root.

```sh
awk -F, '$7=="SFR" && $5=="True" && $1>=2019 && $1<=2025 && $3>=1 && $3<=6 {print ($1<2021?"before":"after"), $3}' data/raw/portland_rip/site_year.csv | sort | uniq -c
```

| August start years | 1 | 2 | 3 | 4 | 5 | 6 | Homes per site-year |
|---|---:|---:|---:|---:|---:|---:|---:|
| 2019–20 |37|37|10|4|1|0|162 / 89|
| 2021–25 |36|42|25|82|4|10|603 / 199|

These are demolition-linked house lots. For smaller caps truncate each observation at the cap before taking both means. This measures a change in building mix. Other trends, preexisting permissions and site selection could explain the change. Few projects had five or six homes. The data do not isolate the effect of a three-story limit.

Use [Illinois baseline removals](../outcomes_il/output/summary.md) as a scale only. Net address declines miss replacements within a tract and include losses unrelated to rebuilding. One quarter is an illustrative minority share, and half transfer is the midpoint between zero and full transfer. Neither is fitted. At current market pace the calculation is

    11,975 × 0.25 × (603/199 − 162/89) × 0.50 = 1,811 net permits
    1,811.108 × 0.931736 × (60 − 13.3)/60 = 1,313 net completions

The timing approximation spreads incremental permits evenly and uses small-building timing throughout. It ignores differences in delivery time for the replacement home itself. Earlier markets scale site activity by single-family permit pace. Increasing site activity by 50% gives 1,970 net completions. Each newly activated site loses one house and builds one plus the transferred gain. Varying eligibility or transfer from zero to 100% separately gives a combined range of 0–5,254 homes, not a confidence interval.
