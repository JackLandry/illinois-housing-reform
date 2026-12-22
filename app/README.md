# The app

**Status.** All five reforms appear in the comparison and the CSV download.

**Saved settings and links.** The app remembers the market and reform settings in local browser storage when available. Reset on Compare to restore all defaults. Reset on Explore to restore just the selected reform. An Explore link includes the market and overrides saved settings for that reform. When opening the app from disk, the file path in a copied link is local to your computer.

**What the page counts.** Illinois added an estimated 51,071 homes from 2022 to 2025 (ACS one-year table B25001). Extending that three-year trend for five years gives **85,118 net homes**. The change in stock already reflects losses. Reform effects are additional homes completed by 2031 after incremental demolitions. Only finished homes have percentage comparisons. See [What we count](../docs/MODEL_AND_ASSUMPTIONS.md#what-we-count).

**Checking the estimates.** Compare all five reforms with the [benchmark results](../README.md#what-this-tool-does). Run `CHECK_MODEL_OUTPUTS=1 node --test app/tests/*.test.js` from the repository root to check the app against the included model tables.

**Building market.** For each market, add the change in projected gross completions relative to the current market to the ACS trend. Other sources of stock change stay fixed. Each preset scales single-family and multifamily building separately. [Market method](../prototypes/market_environment/README.md).

**Parking on Compare.** The main row ends the minimums that remain under current law. Its nested alternative imagines the 2026 state law had not already removed minimums near transit; it includes those effects and must not be added to the main result. Both use the same selected assumptions, and the download includes both starting points. This is the app's older state-law-only snapshot, not the newer model's version that also restores 2026 local changes.

**Comparison graphic.** The shared-scale bars show each modeled reform's estimated additional net homes finished by year five; the line on each bar shows the low-to-high range defined [below](#the-range-on-the-page). Percentages divide by the selected market's five-year no-reform net homes finished, not annual permits. The alternative parking baseline is excluded from the graphic. Open "All results in a table" to see the parking alternative and download the results as CSV.

- **Open it:** double-click `index.html`, or run `sh scripts/app.sh` from the repo root.
- **Test it:** `node --test app/tests/*.test.js` (Node 18+; nothing to install).
- **No libraries, server or network access** are used.

| File | What it holds |
|---|---|
| `results.js` | Generated transit, parking and fee results for every setting on the page |
| [`tax.js`](tax.js) | County property values, levy rates and construction inputs for the property-tax funding option, written by [`export_tax.R`](export_tax.R) |
| `fees.js` | Generated responses at dollar savings from $0 to $50,000, in $500 increments |
| `fee_scenarios.R` | Writes `fees.js` without refreshing the other reforms |
| `middle.js` | [Generated project counts and completion schedules](export_middle.R) for two, four and six homes |
| `adu.js` | Generated five-year ADU paths and observed permit rates by place |
| `outcomes.js` | Generated baseline in both outcome measures, the starting pipeline and Census build times by building type |
| `market.js` | Generated building-market presets: multipliers by type and each preset's baseline |
| `export_app_data.R` | Writes `results.js` |
| `data.js` | Choices and wording |
| `model.js` | Looks up results and does the remaining arithmetic |
| `app.js`, `style.css`, `index.html` | The page |
| `tests/` | Checks the page against the models' output tables |

## Refresh the numbers

From the repository root, after [rebuilding the models](../docs/REBUILD.md), refresh all app data and check it against the local outputs.

```sh
bash scripts/rebuild.sh --check app
bash scripts/rebuild.sh app
CHECK_MODEL_OUTPUTS=1 node --test app/tests/*.test.js
```

For a partial refresh, use the individual commands below.

To refresh missing middle alone, run `bash scripts/rebuild.sh middle` followed by `Rscript app/export_middle.R`. The export recalculates project choices at each whole percentage point from 0% to 30% extra construction cost, at three sale prices for the smaller homes (10% below, at and 10% above the estimate). It stores annual project counts at full adoption by project size and type, plus three timing schedules. The browser scales eligible sites, planned switches and additional activity independently. All sites follow the single-family market multiplier.

To refresh **only the adjustable fee scenarios**, with the same upstream fee inputs:

```bash
Rscript app/fee_scenarios.R
```

For transit, parking and fees together, run both commands below. The first writes `results.js` and `fees.js`. The second updates `tax.js` from the same fee run.

```bash
Rscript app/export_app_data.R
Rscript app/export_tax.R
```

```bash
Rscript prototypes/adu_uptake_benchmarks/statewide_scenarios.R --app
```

```bash
Rscript prototypes/outcomes_il/outcomes.R --app
```

```bash
Rscript prototypes/market_environment/apply_market.R --app
```

Before running `export_app_data.R`, rebuild the fee inputs with `prototypes/fees_il/build_apartment_sites.R` and `build_values.R` if permits, sales, rents or parking placement changed. Run `download_resales.R` first to populate the resale cache. The [valuation tests](../prototypes/fees_il/value_validation.md) explain the house blend and uniform apartment premium.

`export_app_data.R` reruns the transit, parking and fee models (about two and a half minutes once their caches exist) and needs their [upstream inputs](../prototypes/). `statewide_scenarios.R` needs the [prepared ADU panels](../prototypes/adu_uptake_benchmarks/README.md). `outcomes.R` needs the Illinois Census address-count files and the [completion rates](../prototypes/completion_timing/output/summary.md). `apply_market.R` needs the outputs of `outcomes.R` and the Illinois permit history from `il_permit_cycle.R`; run it last. Numbers quoted inside sentences in `data.js`, such as "about nine in ten", are typed by hand and need checking too.

## How each control gets its number

| Reform | Method |
|---|---|
| ADUs | The current app snapshot offers low (10th percentile), central (typical state) or high (California-like) adoption. Each scenario averages over municipal effects. A chart above the choices shows observed permits per 10,000 eligible single-family homes a year in nine places, plus the median and middle half of 296 California markets, with a line at the chosen Illinois rate (1.8, 4.2 or 10.2, before deducting ADUs already legal). Rates use mature years only. A toggle (off by default, chart only) replaces the observed rates with each place’s fitted state terms and city effect applied to Illinois tracts. The share of homes where ADUs are already legal (6.5% from the town list, slider 0–30%) scales the deduction in proportion. The share of new ADUs that add a home (100% as the central estimate, slider 75–100%, [assumed](../docs/MODEL_AND_ASSUMPTIONS.md#share-of-adus-that-add-a-home)) scales the result. The speed choices are slow (20% rising to 100% by year five), central (44.6%, 81.4%, then full) and quick (50%, then full). |
| Transit | Every combination of eligibility rules, density, teardown case, size of the Chicago effect (bottom of its 95% range, central, or twice the gain) and response outside Chicago (half, the same, or one and a half times) comes straight from the model, at the full pace from day one. A timing choice (slow, the Auckland–São Paulo average as the central estimate, fast by year five, an assumed faster path reaching full pace by year three, or immediate) then multiplies by the share of that pace reached over five years, and follows each year's permits to completion with the Census build time for 2+ unit buildings, as `project_blocks_il.R` does. The two eligibility choices (bus crossings, tract transit use) define which places the law covers, so they are left out of the range |
| Parking | R ran every combination of starting point, parking curve, old minimum, Chicago rule, worth of a space and elasticity. The page reads in a straight line between tested values of the last two, which is within 0.3 homes in the cases tested. The share of projects limited by parking scales one part exactly. R's runs are at the full pace before the price feedback; the page solves the statewide feedback as `parking_feedback` does and then applies the two ramps exported by `export_app_data.R` (cheaper building on the fee ramp, room on the lot on the transit ramp), as `ramp_parking` does. It is not a reader choice |
| Fees | Edit the starting fee ($0–$50,000) and percentage cut (0–100%) directly in the headline sentence; the remaining fee updates beside them. The inputs step by $1,000 and 1 percentage point. Default and reset: $50,000 with a 50% cut, leaving $25,000. Production depends on the dollar saving, so R runs a single savings grid from $0 to $50,000 in $500 increments for every response speed and teardown case. The page interpolates between those points when no replacement tax is selected. For county property-tax funding, it instead calculates the levy and solves for the price response using [the tax model](../docs/fee_tax_swap.md). The selectable responses are linear regional Census (central, 10,639 net permits at the benchmark), weak (6,094), strong (15,727) and quadratic (9,274). The weak and strong responses set the range at the selected fee and cut. The former land-price and uniform elasticity-2 models are no longer choices on the page |
| Small multifamily housing | [Illinois policy comparison](../prototypes/missing_middle/statewide/policy.md) |

**Finished homes.** The page takes each scenario's net permits to net homes finished with the same shares as its model: ADUs follow each year's permits through the four-city closeout schedule; transit follows its ramp year by year; parking and fees follow their ramps the same way, by building type, using Census Midwest build times and the Chicago shares ever built ([completion rates](../prototypes/completion_timing/output/summary.md)); at the central fee speed 81% of single-family and 65% of apartment permits are finished by year five. The year-by-year tables use the same ramps and add up to the five-year totals. Missing middle follows annual permits through separate house and multi-unit completion schedules. It deducts forgone houses at completion and incremental removals at permitting. The first two years can show a net loss.

**Custom fee example and limits.** With a $20,000 starting fee, the 50% cut saves $10,000 per home. At central settings the model gives 4,107 net permits and 2,920 net homes finished, rather than 40% of the benchmark's 10,639 and 7,558. Local governments collect an estimated $914 million less: $10,000 lost on each of 95,947 baseline permits, less $10,000 collected on each of about 4,502 additional gross permits. This is a conditional savings sensitivity, not a new estimate of current Illinois fees or baseline building: values, other costs and baseline production remain fixed. At a zero fee the gain and revenue loss are zero, and cost per extra home is undefined. Shared links, comparison results, CSV settings and reset include the fee; explanatory examples in expandable sections remain explicitly labeled as the challenge benchmark.

A 25% cut to the default $50,000 fee saves $12,500, leaving $37,500: the central result is 5,164 net permits and 3,671 finished homes. A 100% cut leaves no fee, giving 22,551 net permits and 16,000 finished homes; fee receipts fall by $4.797 billion because none are collected on either baseline or extra homes. Zero cut means zero gain and zero lost revenue. Different fee/cut combinations with the same dollar saving have the same production response, but different receipts because the fee remaining is different. The selected percentage is included in shared links and CSV settings.

<a id="the-range-on-the-page"></a>**The range on the page** follows the same rule as the model documents, so the numbers match at default settings (a test checks this). It moves the main assumption behind a reform to its tested ends, or two assumptions together for Missing Middle, transit and parking. Every other setting stays where the reader has it, including how fast builders respond. The ends are listed under `range` in `data.js`. Each range also has `low` and `high` phrases saying what would have to be true to land near that end. A reform’s page shows both, but skips an end the reader’s own settings already reach. They are judgments about what is plausible, not confidence intervals.

| Reform | What moves | Finished homes by year five |
|---|---|---:|
| Fees | Building responds weakly or strongly | 4,300–11,000 |
| Transit, 4–5 stories | Weak Chicago effect with half of it elsewhere, or twice the Chicago gain with one and a half times that elsewhere | 1,400–8,400 |
| ADUs | Limited adoption through California-like uptake | 1,800–10,500 |
| Parking | Sharper curve with a weak response, or gentler curve with a strong response | 8–100 |
| Missing middle, six homes | Price 10% lower with a 26% premium on 3–6 units, to price 10% higher with none | 906–15,051 |
| Missing middle, four homes | Same price and premium pairs | 378–12,234 |
| Missing middle, duplexes | Year-one builder uptake from 25% to 75% | 394–940 |

The assumption-impact chart on each reform's page is separate. It moves every assumption one at a time, including timing, so a bar there can extend past the range. The bars hold the other assumptions at their central values and change only with the policy or building market. The dark line is the result with all the reader’s settings, so it can fall outside a row’s bar once another assumption changes; past the chart’s edge it is held there with a note. For example, transit at full pace from day one gives about 9,000 finished homes, above the range’s 8,400.

The headline and arithmetic checks always run against the committed snapshot.
CI also compares the app with the aggregate model tables included in the repository.
Run `CHECK_MODEL_OUTPUTS=1 node --test app/tests/*.test.js` to repeat those checks
without downloading raw data. Local runs omit these comparisons by default because
a rebuild can update the tables before the app is refreshed. The full check fails
if a required table is missing or disagrees with the app.

The missing middle comparison tests check all three policy limits, annual net changes, project sizes and sources of new homes against the R outputs.

### Transit eligibility

[transit_scenarios.R](transit_scenarios.R) holds the fitted rates and simulation draws fixed. Excluding bus crossings uses the strict rail, ferry and frequent corridor geometry in `act_cover_geoms.rds`. In partially covered blocks we scale expected activity by the fraction of previously eligible land retained, assuming uniform activity within that land.

The optional tract filter uses 2020–2024 ACS B08301. Public transit riders (010) divided by workers aged 16+ (001) minus workers at home (021) must strictly exceed the selected percentage. Tracts without a usable share are excluded only when a threshold is selected. Both controls affect upzoning alone.
