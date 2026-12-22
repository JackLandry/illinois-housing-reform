# Deprecated Illinois ADU projections

> Historical three-design model. All defaults and results below are superseded by the [five-city estimate](../../adu_uptake_benchmarks/output/challenge_multilevel.md).

Single-family homes in tracts (ACS 2020-24, detached + attached): 3,509,548. Legal places handled at place level: 451,795 homes (372,680 in Chicago). Tract covariates missing for 56 tracts (state median used). 40% of single-family homes are in tracts with median value below California's 1st percentile ($208,200); clipping is on. Chicago's April 2026 rules cover 18.9% of its single-family sites without owner-occupancy or block caps (baseline 0.0444%/yr) and 21.5% in restricted RS expansion zones (baseline 0.0021%/yr); the remaining 59.5% is treated as not yet legal. Among the 11 CMAP suburbs, Evanston (0.0439%/yr) and Oak Park (0.018%/yr) use local counts, while the other nine restricted suburbs use 0.0021%/yr.

## Mature annual permits: gross to net

| Scenario | All tracts, gross | Minus legal places, gross | Plus legal places, increment over baseline | Net mature permits/yr | Observed baseline in legal places/yr |
|---|---|---|---|---|---|
| restrictive | 702 | 90 | 69 | 680 | 42 |
| mid | 458 | 81 | 61 | 438 | 42 |
| full | 649 | 115 | 88 | 622 | 42 |

## Statewide uptake and neighborhood allocation

The default is the pooled Poisson model from the [held-out market tests](../../adu_uptake_benchmarks/output/market_validation.md). It had the smallest average multiplicative error across omitted cities in both windows. The 2022–25 fit averages predicted rates over the same four years on Illinois tracts. Lower divides this rate by the held-out error factor as a stress test. Mixed uses a typical city in the multilevel model. Local scales that estimate by observed over predicted permits in Chicago’s North and Northwest pilot areas. Chicago uses the raw pilot rate. Median and California retain the previous four-city median and 2025 California alternatives.

**The strict scenario has an independent fixed rate and faster adoption. It can exceed the other forecasts. This disagreement between assumptions is not evidence that restrictions increase construction.**

Treating benchmark rates as mature full-reform rates is a modeling choice. Rules, market maturity and screening of new houses differ. These scenarios are not confidence limits. Mid scales each rate by the California 2021/2025 year-effect ratio, which also reflects market changes. Strict rules use a flat rate. California tract scores are divided by their Illinois home-weighted mean before multiplying by the target. Legal places use that same denominator. Existing-law adjustments follow allocation.

| Design | Benchmark | Mature gross per 10,000 | Net permits in five years | Completed by year five |
|---|---|---:|---:|---:|
| restrictive | lower | 2.000 | 3,062 | 2,147 |
| restrictive | pooled | 2.000 | 3,062 | 2,147 |
| restrictive | mixed | 2.000 | 3,062 | 2,147 |
| restrictive | local | 2.000 | 3,062 | 2,147 |
| restrictive | chicago | 2.000 | 3,062 | 2,147 |
| restrictive | median | 2.000 | 3,062 | 2,147 |
| restrictive | california | 2.000 | 3,062 | 2,147 |
| mid | lower | 0.680 | 739 | 471 |
| mid | pooled | 1.306 | 1,431 | 912 |
| mid | mixed | 1.417 | 1,553 | 991 |
| mid | local | 1.798 | 1,975 | 1,260 |
| mid | chicago | 3.274 | 3,617 | 2,307 |
| mid | median | 4.230 | 4,713 | 3,005 |
| mid | california | 6.616 | 7,448 | 4,750 |
| full | lower | 0.962 | 747 | 478 |
| full | pooled | 1.848 | 1,445 | 924 |
| full | mixed | 2.005 | 1,568 | 1,003 |
| full | local | 2.544 | 1,992 | 1,274 |
| full | chicago | 4.633 | 3,681 | 2,354 |
| full | median | 5.985 | 4,783 | 3,059 |
| full | california | 9.362 | 7,536 | 4,820 |

## From permits to completions

Each city gets equal weight across 3,995 permits issued in 2018–2021 in Austin, Minneapolis, Portland and Seattle. The [calibration](../calibrate_completions.R) counts permit closeouts as a proxy for finished homes. Calendar years run from issuance through the fourth following year.

| Calendar year | Share finishing that year | Cumulative share |
|---|---:|---:|
| Issue year | 20.93% | 20.93% |
| +1 | 48.91% | 69.85% |
| +2 | 15.92% | 85.77% |
| +3 | 5.80% | 91.56% |
| +4 | 3.14% | 94.70% |

The remaining 5.30% had no qualifying final within this window. Some may finish later. The five-year totals exclude completions after model year 5. The sensitivity gives each permit equal weight instead of each city.

| Scenario | Permits, years 1–5 | Completions, years 1–5 | Completions with equal permit weights |
|---|---:|---:|---:|
| restrictive | 3,062 | 2,147 | 2,144 |
| mid | 1,431 | 912 | 906 |
| full | 1,445 | 924 | 917 |

## Net additional ADU permits per year (completions in brackets)

| Model year | restrictive | mid | full |
|---|---|---|---|
| 1 | 340 (71) | 22 (5) | 31 (7) |
| 2 | 680 (309) | 324 (78) | 325 (83) |
| 3 | 680 (529) | 324 (230) | 325 (232) |
| 4 | 680 (603) | 324 (279) | 325 (280) |
| 5 | 680 (634) | 438 (321) | 439 (322) |
| 6 | 680 (644) | 438 (386) | 553 (411) |
| 7 | 680 (644) | 438 (405) | 565 (488) |
| 8 | 680 (644) | 438 (411) | 577 (521) |
| 9 | 680 (644) | 438 (415) | 622 (548) |
| 10 | 680 (644) | 438 (415) | 622 (576) |
