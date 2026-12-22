# Portland residential infill, August 2016–July 2026

**Permitted homes per active lot almost doubled while the annual number of active single-family lots was roughly flat.** The clearest change was in four-home sites. In the two years immediately before August 2021 there were four such site-years, compared with 122 over the next five years. This is descriptive. Without a comparison market we cannot tell whether the reform also prevented a decline in site activity.

![Annual sites, homes per site and permitted homes](portland_annual.png)

## What changed

Annual averages compare August 2019–July 2021 with August 2021–July 2026. Means use units divided by active lot-years across each whole period. A lot with several permits in one year counts once. A lot with permits spanning two years can appear twice. The main sample has 201 unique active lots before and 497 after, representing 206 and 506 active lot-years.

| Primary homes per active single-family lot | Sites/year before | Sites/year after | Change in homes/year |
|---|---:|---:|---:|
| 1 | 63.5 | 31.6 | −31.9 |
| 2 | 30.0 | 20.4 | −19.2 |
| 3 | 6.5 | 12.0 | +16.5 |
| 4 | 2.0 | 24.4 | +89.6 |
| 5–6 | 0.5 | 4.0 | +19.7 |
| 7+ | 0.5 | 8.8 | +69.7 |
| Total | 103.0 | 101.2 | +144.4 |

Size groups count permits on one historical parcel, including townhouses with individual permits and sites with multiple buildings. They do not identify architectural types or legal permissions. Gross new primary homes exclude accessory units and do not subtract demolished homes.

## Accounting for the change

Let N be annual active lots and M primary homes per active lot. Split the change in N × M symmetrically, assigning the interaction equally. The activity component is the change in N times average M across the two periods. The size component is the change in M times average N. These sum exactly to the observed change. For example, on single-family lots the change from 160 to 304.4 homes/year is −4.1 from activity plus 148.5 from size. Using initial size and final activity yields −2.8 and +147.2.

| Sample | Active sites/year | Homes/site | Change in homes/year | Activity | Size |
|---|---:|---:|---:|---:|---:|
| Single-family | 103 → 101.2 | 1.55 → 3.01 | +144.4 | −4.1 | +148.5 |
| Single-family with linked demolition | 44.5 → 46.0 | 1.82 → 3.80 | +93.6 | +4.2 | +89.4 |
| Single-family, 4,000–6,000 sq ft | 40.5 → 40.2 | 1.51 → 2.77 | +50.2 | −0.6 | +50.8 |
| Single-family, remove 7+ | 102.5 → 92.4 | 1.50 → 2.47 | +74.7 | −20.0 | +94.7 |
| Single-family, cap at six | 103 → 101.2 | 1.52 → 2.78 | +124.5 | −3.9 | +128.4 |
| Single-family, remove 7+ and cottage mentions | 102.5 → 83.4 | 1.50 → 2.33 | +40.5 | −36.5 | +77.0 |
| Vacant | 80 → 32.2 | 1.32 → 2.26 | −32.7 | −85.6 | +52.9 |
| Single-family and vacant | 183 → 133.4 | 1.45 → 2.83 | +111.7 | −106.1 | +217.8 |

The filters based on realized project sizes change which sites enter the calculation. They show sensitivity to project mix, not counterfactual production under a six-unit limit. A mechanical cap preserves active sites. Neither accounts for what developers would have chosen instead. The pooled decomposition also incorporates changes in the mix of vacant versus occupied sites. Components calculated separately need not sum to their pooled equivalents.

## Interpretation and measurement

- Use the [historical lot screen](README.md) with July 2021 R2.5, R5 and R7 zoning, excluding the phase-one z overlay. SFR and VAC are circa-2020 assessor classifications. Some properties already had development rights. Requiring unchanged zoning across the four snapshots and no z overlay in either phase gives 91 → 88.2 SFR sites/year and 1.54 → 3.09 homes/site.
- The first five pre-reform years are available in the [annual table](portland_annual.csv). The circa-2020 map can split earlier projects across later lots and label earlier vacant developments as single-family. The oldest year alone has 392 SFR sites and just 13 vacant ones. For this reason the main comparison uses the two years closest to the snapshot before legalization. It includes pandemic disruption and may include anticipation. Using all five pre-years gives 204.4 → 101.2 SFR sites/year, 1.17 → 3.01 homes/site and +65.6 homes/year. The size finding persists. The precise activity change is baseline-sensitive.
- Permits issued during year one may have been filed under earlier rules. Dropping that year gives exactly 103 active SFR lots/year in both periods and 3.29 homes per lot after. The July 2022 expansion, parking changes, land divisions and housing cycle all complicate attribution. See [policy and data review](../../docs/missing_middle_feasibility.md).
- Use [Portland permits](https://www.portlandmaps.com/od/rest/services/COP_OpenData_PlanningDevelopment/MapServer/89) assigned by point to historical TLID. Exclude expired and inspections-only records as in the [threshold screen](threshold_results.md). Remove 12 duplicate folder rows. Retain 206 mixed permits across the full ten-year combined series where coding indicates a primary home with an ADU. Count one primary home for individual townhouse, single-home and numbered component permits, retaining duplex or larger building totals where appropriate. Nine separate rows for one nine-home site each claimed nine units. Audit flags and description rules remain imperfect. Dropping mixed records gives 93 → 94.8 SFR sites/year and 1.56 → 3.11 homes/site. The earlier 408-site threshold count used stricter zoning, no mixed permits and distinct lots across all five years.
- Match [residential demolition permits](https://www.portlandmaps.com/od/rest/services/COP_OpenData_PlanningDevelopment/MapServer/126) by point on the same lot issued 730 days before through 90 days after any qualifying permit. This is evidence of replacement, not proof of demolition or a requirement for infill. The layer also includes accessory structures. The revised screen requires the first recognized structure in the description to be a likely home (see house_demo.py). Missing links and assemblies remain possible.
- For Illinois, separate occupied redevelopment and vacant land. Explore fixed local redevelopment frequency with a shift in project sizes as one scenario. Compare against matched external markets before estimating a causal change in frequency. Do not transfer the Portland growth rate directly.

## Reproduce

After the [site](README.md) and [permit linkage](threshold_results.md) pipelines, run from the repository root with the project environment and R with ggplot2.

```sh
.venv/bin/python prototypes/missing_middle/portland_demos.py
.venv/bin/python prototypes/missing_middle/longitudinal.py
Rscript prototypes/missing_middle/plot_portland.R
```

[Annual data](portland_annual.csv) label each August–July interval by starting year. [Components](portland_components.csv) use before through July 2021 and after through July 2026. Local files data/raw/portland_rip/primary_audit.csv and site_year.csv contain permit and lot detail. Public feeds change. Use empty page caches in data/cache/portland_demos and data/cache/portland_permits for a new extraction.
