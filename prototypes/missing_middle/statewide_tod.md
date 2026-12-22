# Standard TOD expanded statewide

The transit boundary matters, but removing it also exposes an acreage problem. The model treats most land in a sparsely settled block as potential residential lots. In Illinois outside Cook and the five collar counties, it predicts twice as much baseline one-unit construction on screened land as the Census reports across all land. **Use this as a model diagnostic.**

## Five-year additional net homes

| Geography and assumptions | Permitted | Finished |
|---|---:|---:|
| Published standard TOD | 3,794 | 1,828 |
| Same transit area, six-home calibration | 2,632 | 1,268 |
| Statewide, only the transit boundary removed | 108,931 | 52,482 |
| Statewide, six-home calibration | 73,157 | 35,246 |
| Also include previously empty blocks with address growth | 73,579 | 35,449 |
| Same, limit additional land to ¼ acre per home | 8,331 | 4,014 |
| Same, ½ acre | 11,261 | 5,425 |
| Same, 1 acre | 13,974 | 6,732 |
| Same, 2 acres | 16,776 | 8,083 |

Each acreage test starts from the same six-home run including previously empty blocks. These limits have no fitted probabilities. They illustrate sensitivity to attributed land, not an uncertainty interval. All scenarios cover 100% of screened opportunities. No 50% zoning discount applies. Actual single-family-only zoning is unobserved statewide.

## What changes

1. Reproduce [standard TOD](../tod_il/project_blocks_il.R). Keep the same Chicago tract comparisons, baseline coefficients, demolition shares on both sides, response ramp and multifamily completion timing. The script checks the original permit and completion totals within 0.01 home for each region and Illinois.
2. Extend the eligible land to whole populated blocks. In Chicago assign by-right projects to the original transit pieces first, then match remaining projects to citywide zoning pieces within 30 meters. Elsewhere use the same 75% land share and at least 2,500 square feet per existing home. Vacant lots within these blocks already enter the acreage and Chicago construction rates. There is no requirement for a prior detached house.
3. To approximate a six-home ceiling, cap the **calibration outcome** at six permitted homes per matched Chicago lot over five years, allocating proportionally across projects. Unmatched projects use a per-project cap. Refit both sides of the same comparison while holding baseline volume fixed. The target multiple falls from 2.58 to 2.07 against the 2,500 band and from 5.72 to 4.11 against the large-lot band. This cannot enforce a parcel limit outside Chicago, distinguish assemblies, or isolate three stories. The standard TOD target remains the density analogue.
4. For blocks with zero homes in 2020, use positive 2020–26 address growth as a retrospective density proxy. Only blocks passing the same land screen enter. No overlap with populated blocks is possible. This misses vacant sites without observed growth and uses later outcomes to select sites. It is a coverage test, not a forecast of future subdivisions. Do not add the [Illinois infill and greenfield estimates](illinois/README.md) to these results.
5. For acreage tests leave TOD intact and scale the added block area by the smaller of one and the acreage limit divided by gross acres per home. Hold density and the zoning proxy fixed. Chicago's observed project counts remain unchanged. The separate density test excludes additional populated blocks below one home per acre and omits the empty-block extension.

## Baseline check

| Area | Modeled one-unit homes on screened land, populated blocks | All 2021–25 one-unit permits |
|---|---:|---:|
| Chicago | 1,363 | 1,812 |
| Suburban Cook | 2,857 | 3,928 |
| Five collar counties | 8,421 | 25,547 |
| Rest of Illinois | 40,175 | 20,117 |
| Illinois | 52,816 | 51,404 |

The statewide totals conceal opposing regional errors. Apply Chicago's one-unit shares by zoning band to the modeled baseline for this check. Census place totals include qualifying attached townhouses and all approval pathways. Match the TOD regions by assigning Kendall to the rest of Illinois. Before using the result as a forecast, anchor baseline volumes to local permit counts and estimate how many of those sites would switch to multiple homes.

## Rebuild

Run `Rscript prototypes/missing_middle/statewide_tod.R` from the repository root after the TOD lot and block builds, completion timing and [Illinois site analysis](illinois/README.md). The first run caches the Chicago spatial matches.

[Scenario totals](statewide_tod.csv) report baseline homes (now), estimated one-unit homes (single), immediate five-year gains before and after demolitions (gross and net), then gradual net permits and completions (permits and finished). [Detail](statewide_detail.csv) separates near-transit, additional populated and initially empty areas before acreage limits. [Regional checks](statewide_check.csv) include the modeled site categories from the Illinois analysis.
