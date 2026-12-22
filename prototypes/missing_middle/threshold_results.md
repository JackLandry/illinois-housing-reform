# Portland lot thresholds — feasibility result, 17 December 2026

**Do not use the 11-month discontinuity as the central estimator.** The first-phase eligibility contrast produced no observed qualifying application sites inside ±250 sq ft. Modest effects are entirely compatible with these data.

## Reproduction

After [site preparation](README.md), run from the repository root.

```sh
.venv/bin/python prototypes/missing_middle/portland_permits.py
.venv/bin/python prototypes/missing_middle/thresholds.py
Rscript prototypes/missing_middle/threshold_power.R
```

The [city feed](https://www.portlandmaps.com/od/rest/services/COP_OpenData_PlanningDevelopment/MapServer/89) is live. Start with an empty data/cache/portland_permits for a new download. The script checks record count and unique object IDs. The full point-to-lot join is in data/raw/portland_rip/permit_links.csv. The [counts](threshold_counts.csv) report distinct original lots in each period. IN uses application date among observed permits, IS uses issuance. Pre is September 2020 through July 2021, rip1 August 2021 through June 2022, rip2 July 2022 through May 2023, later July 2022 through July 2026 inclusive. The latter includes rip2. Boundaries use the dates as encoded in the feed.

## Linkage and screens

13,259 rows with YEAR_ from 2015 onward, latest issuance November 25, 2026. 13,139 points fall within one valid historical tax lot, none within several. Of 8,722 permit property IDs directly resolvable to unique historical IDs after normalizing spaces and hyphens, 8,452 agree with the point assignment. Splits and address geocoding can cause disagreement. ID-only matching also finds zero qualifying applications in the narrow sample. The four unmatched qualifying application rows in phase 1 all describe single houses.

Require positive NEW_UNITS, WORKDESC New Construction, IS_ADU False and status Final, Under Inspection or Issued. Exclude descriptions beginning Final(s) Only, including a 2026 inspection-only record in the narrow window. Exclude expired rows, conversions and additions. Two non-ADU alteration/addition filings on SFR lots in the narrow window are outside this definition. This is a selected feed of housing permits, not a census of attempted applications. Group repeated permit IDs within TLID and count once per lot per period, including projects with separate permits for each unit. Site counts can still misclassify assemblies and pre-reform land changes. Raw unit sums are diagnostics, not estimates of net production.

Use [historical site screen](README.md) and the old cutoffs of 4,500, 5,000 and 3,200 sq ft in R5, R7 and R2.5 respectively. Stable base zoning and no z overlay in either reform snapshot define the main feasibility sample. Tax lot area may differ from legal lot area. July SFR uses only July 2021 base zoning and includes constrained sites. All bands include their lower edge and exclude their upper edge.

## Results

| Sample | Below sites | Above sites | Phase 1 filing sites below / above | Phase 1 issuance sites below / above |
|---|---:|---:|---:|---:|
| ±250 | 3,122 | 3,666 | 0 / 0 | 0 / 1 |
| ±250 excluding ±10 | 2,220 | 3,084 | 0 / 0 | 0 / 1 |
| ±250 adding vacant | 3,204 | 3,749 | 0 / 1 | 2 / 1 |
| ±250 July SFR | 3,492 | 3,989 | 1 / 0 | 0 / 1 |
| ±500 | 5,609 | 20,282 | 0 / 5 | 1 / 6 |
| ±1,000 | 10,065 | 39,381 | 1 / 10 | 2 / 14 |

The only narrow issuance was a duplex filed March 11, 2021 and issued August 16. The five above-cutoff sites at ±500 were all R5, 494.97–499.98 sq ft above the threshold, with 1, 3, 3, 4 and 4 reported units. A small measurement difference puts standard 5,000 sq ft lots in or out. Neither the pooled contrast nor a wider bandwidth cleanly isolates policy. After July 2022 both sides gained access, so the longer follow-up cannot restore an untreated comparison.

## Power

Illustrative independent Poisson site counts with equal baseline rates across sides. Condition on total events under the null and use a two-sided 5% equal-tail binomial test, averaging rejection probabilities over Poisson totals under the alternative. This avoids normal approximations at tiny counts. The three observed application sites across both groups in the prior 11 months imply 0.442 per 1,000. This is a noisy planning assumption, not a known counterfactual.

| Assumed baseline per 1,000 | Power for doubling | Ratio needed for 80% power |
|---:|---:|---:|
| 0.20 | 0.23% | 14.2 |
| 0.442 | 3.06% | 7.87 |
| 1.00 | 11.29% | 4.71 |

This simple comparison ignores differences between zones, clustering, slopes and estimation of pre-period trends. It is a benchmark, not a fitted discontinuity. Zero of 3,666 implies a one-sided 95% binomial upper limit of 0.817 observed filing sites per 1,000 above the cutoff assuming independent equal probabilities. It does not bound a statewide policy effect.

Across all lot sizes, 51 SFR sites in the stable sample had qualifying filings in phase 1 and 408 had qualifying issuances in August 2021–July 2026. Use the broader panel to study production and substitution alongside matched external markets. It cannot isolate legalization from the rest of the package on its own.
