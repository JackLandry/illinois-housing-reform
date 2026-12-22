# Plan: a shared market-environment sensitivity for every scenario

*Written 2026-12-17. Steps 1–5 were implemented on 2026-12-17 in [`prototypes/market_environment/`](../prototypes/market_environment/README.md); results are in its [summary](../prototypes/market_environment/output/summary.md). At that stage, no scenario model changed. A later results refresh added Missing Middle and a shared results table ([`results_table.R`](../prototypes/market_environment/results_table.R)). Step 6 added the app's four-way building-market choice ([app README](../app/README.md)). A subsequent Missing Middle builder-uptake revision has now been propagated to the market outputs and is documented below; the app snapshot remains unchanged ([pending integration](APP_PLAN.md)).*

## 1. The question in plain words

Every result in this project is measured against one baseline: Illinois keeps building at its 2021–2025 pace of 95,947 permitted homes over five years, or 19,189 a year. The [Participant Handbook](../project%20rules/Participant%20Handbook.md) defines the baseline as production "under the current regulatory and economic environment," so a fixed baseline meets the rules.

But nobody knows what the next five years of the building market will look like. Mortgage rates, construction costs, credit and the wider economy can push building well above or below the recent pace. Illinois permits fell from 66,942 homes in 2005 to 11,809 in 2011, a drop of 82%. A policymaker reading "the fee cut adds 12,300 permits" should be able to ask: *and if the market turns down, how much of that survives, and does the ranking of reforms change?*

This plan adds one control, the **market environment**, that moves the baseline and every reform together. It uses a few named settings drawn from Illinois's own permit history, not a free-floating guess.

## 2. Why it is worth doing (and how it relates to scoring)

The [Official Rules](../project%20rules/Official%20Rules.md) score submissions on five weighted criteria. This work touches four of them:

| Criterion (weight) | Rubric line this addresses | How |
|---|---|---|
| Transparency & Explainability (30%) | "Sensitivity considerations: how changes in inputs affect outputs" | One clearly labeled input that changes every output, with a worked example |
| Methodological Soundness (15%) | "Reasonableness of sensitivity ranges"; "Alignment with economic and land-use logic"; "Internal consistency" | The range comes from observed Illinois cycles; every scenario reads the same setting |
| Policy Insight & Interpretation (10%) | "Drivers behind differences across scenarios"; "Which assumptions matter most"; "What the model cannot say" | Tests whether the ranking changes and how much each reform contributes across markets |
| Usability (20%) | "Ease of scenario comparison" | The app has the control since 2026-12-17 (see section 8) |

The Handbook's own list of what each scenario must show includes "How sensitive the results are to key inputs and assumptions." The baseline level is arguably the most important input of all. Most reforms scale with baseline construction. For ADUs, the link to construction is an explicit assumption. Today that uncertainty is only described in one direction: the definition of the baseline, where it runs from 16,400 to 37,400 net homes a year ([baseline methods](BASELINE_TREND_METHODS.md)). The market cycle is a second, separate source of uncertainty that we do not yet show.

**Risk to scoring if done badly.** A control that moves some scenarios through real mechanics and others through an arbitrary multiplier, without saying so, would cost points under the 30% transparency criterion and under "internal consistency." The design below avoids that by using *one* rule for every scenario, proportional scaling by building type, and by stating plainly where the rule is assumed.

## 3. The key observation: almost every model already scales with baseline building

Before designing anything new, we checked how each scenario model uses the baseline. Four of the five implemented models are, in effect, *a percentage response applied to baseline building*. That means a weaker market shrinks their absolute effect in proportion, with no new modeling needed.

| Scenario | What the model multiplies | Where in the code | What follows |
|---|---|---|---|
| Development fees | Baseline permits by county and building type × a percentage response, `(price ratio + 25,000 / value)^elasticity − 1` | [`prototypes/fees_il/README.md`](../prototypes/fees_il/README.md), method step 5 | Extra permits scale one for one with baseline permits of each type |
| Parking reduction | The 63,600 homes permitted in 2021–25 outside the existing state law's area, used as a stand-in for the next five years | [`prototypes/parking_il/README.md`](../prototypes/parking_il/README.md), method step 1 | Same; all 68 extra permits come from apartment buildings (`output/by_type.csv`) |
| Transit-oriented density | Homes built per acre on Chicago by-right blocks in **2021–2025**, raised by the new density limit | [`prototypes/tod_il/README.md`](../prototypes/tod_il/README.md), method steps 2–3 | Extra homes scale with the building rate the model was fitted on. That rate comes from the same years as the baseline mix, so the multiplier is consistent with it |
| Missing Middle | Planned one-house sites switching to larger buildings, plus Chicago-anchored redevelopment and vacant-lot activity ([model](../prototypes/missing_middle/statewide/implied.md)) | [`prototypes/missing_middle/statewide/`](../prototypes/missing_middle/statewide/) | Scaled by `m_sf` (assumed). About 3,816 of 5,483 homes come from planned switches and about 1,668 from the other two channels, whose Chicago-based sizing makes this scaling untested. Planned switches also use an assumed 50%-to-90% builder-uptake ramp. |
| ADUs | Permit rates per 1,000 eligible existing single-family homes | [Six-place model](../prototypes/adu_uptake_benchmarks/output/challenge_multilevel.md) | Multiply the uptake rate by `m_sf` and hold eligible homes fixed. This is an assumption about homeowner demand, independent of the fitted uptake model |

**Worked example of "scales with the baseline."** The [county results](../prototypes/fees_il/output/by_county.csv) give 10,639 net extra permits. Under the weak preset, that falls to about **7,956**, about 25% fewer. Calculations use unrounded values throughout ([results](../prototypes/market_environment/output/summary.md)). The fee cut still moves the same *share* of projects; there are simply fewer projects in the pipeline for it to act on.

This is the logic you proposed: lower baseline production, applied directly, flows through to the reforms. It is the most transparent option, and it matches how each model is built.

### What proportional scaling leaves out (stated, not modeled)

In a weak market more projects sit just short of breaking even. A $25,000 saving could then tip *proportionally more* of them over the line, and the reverse in a hot market. The fee pro forma in [`prototypes/fee_proforma/`](../prototypes/fee_proforma/) could in principle show this by varying the required yield and financing cost. But:

- the headline fee model is a price-elasticity model, not that pro forma;
- the elasticities ([Baum-Snow and Han calibration](../prototypes/supply_elasticity/README.md)) were estimated on 2001–2010, which already spans a boom and a bust, so they average over market conditions;
- deriving yields from rates would need new, untested assumptions.

So proportional scaling is the central assumption. The possible extra sensitivity in weak markets goes into "what the model cannot tell you" (section 7). It is also kept in the [deferred list](DEFERRED.md#macro-environment-overlay-for-all-scenarios).

## 4. Setting the range: Illinois's own permit history

**Data.** Census Building Permits Survey, annual state files, 1980–2025 (`data/raw/bps/state/st*a.txt`; read; observed, with Census imputation for places that did not report). Script: [`prototypes/market_environment/il_permit_cycle.R`](../prototypes/market_environment/il_permit_cycle.R). Outputs: `prototypes/market_environment/output/il_permits_by_year.csv`, `il_five_year_windows.csv`, `il_five_year_windows_by_type.csv`.

**Method.** Sum permits over every run of five consecutive years, the same length as the Challenge horizon. Compare each five-year total with the most recent one, 2021–2025. Do this separately for single-family homes and for homes in 2+ unit buildings, because the two move very differently (below).

**The most recent window is the baseline.** 2021–2025 totals 95,947 permits, the same observed five-year total used as the projected 2027–2031 pace. The current preset is therefore exactly 1.00 by building type.

### Five-year totals, relative to 2021–2025

| Five years | Single-family | Ratio | 2+ unit buildings | Ratio | All homes, ratio to baseline |
|---|---:|---:|---:|---:|---:|
| 2004–2008 (end of boom) | 168,153 | 3.27 | 82,892 | 1.86 | 2.62* |
| 2007–2011 | 58,640 | 1.14 | 41,894 | 0.94 | 1.05 |
| 2009–2013 (trough) | 40,735 | 0.79 | 23,593 | 0.53 | 0.67 |
| 2010–2014 | 43,444 | 0.85 | 30,603 | 0.69 | 0.77 |
| 2012–2016 | 49,249 | 0.96 | 42,845 | 0.96 | 0.96 |
| 2015–2019 (apartment peak) | 49,230 | 0.96 | 59,970 | 1.35 | 1.14 |
| 2018–2022 | 48,725 | 0.95 | 51,574 | 1.16 | 1.05 |
| 2021–2025 (current) | 51,403 | 1.00 | 44,544 | 1.00 | 1.00 |

\*The highest five-year total on record is 3.22 times the baseline. These pre-2008 levels came from a credit boom and an outer-suburban land market that no longer exist at that scale, so they are not used as a preset.

**What the history says.**

1. **Since the 2008 crash, Illinois building has been remarkably flat.** Every five-year window ending 2014–2025 lies between 0.76 and 1.12 times the baseline. The rate rise of 2022–23 barely shows up in five-year totals: 2023 dipped to 16,863 permits, and 2024 recovered to 20,326.
2. **Single-family building has been almost constant since 2012**, at 0.94–1.00 of the current pace in every window. Even at the trough it fell only to 0.79, because it was already so low.
3. **Apartment building does the swinging.** It ran from 0.53 of today's pace (2009–13) to 1.35 (2015–19). That matters here because transit-oriented density, parking and most of the fee effect act on apartments.

**Weakness: these are permits, not completions, and they are not causal.** The windows describe what happened to Illinois building, not why: rates, recession, local job growth and Chicago's own politics are all mixed in. The plan uses them only to set *plausible ranges*, not to predict which one will happen.

## 5. The proposed design

### 5.1 One shared input, a few named presets

A single file, `prototypes/market_environment/assumptions.yml`, holds the presets. Each preset is a pair of multipliers: one for single-family building (`m_sf`) and one for 2+ unit building (`m_mf`). Both are read from the Illinois history (section 4), so each preset says "a market like Illinois in years X–Y."

| Preset | Modeled on | m_sf | m_mf | All-homes multiplier |
|---|---|---:|---:|---:|
| Severe downturn | 2009–2013 | 0.79 | 0.53 | 0.67 |
| Weak | 2010–2014 | 0.85 | 0.69 | 0.77 |
| **Current (default)** | 2021–2025 | 1.00 | 1.00 | 1.00 |
| Multifamily boom | 2015–2019 | 0.96 | 1.35 | 1.14 |

Use the exact ratios from `il_five_year_windows_by_type.csv`. The displayed multipliers are rounded. The multifamily boom pairs a 35% increase in apartment construction with a 4% decrease in single-family construction.

**Why two multipliers, not one.** Section 4 showed that apartments swing far more than single-family homes (0.53 to 1.35 against 0.79 to 1.00 since 2008). A single number would understate the downturn's effect on transit-oriented density (almost all apartments) and overstate it on single-family fees. The models already split permits by building type, so this adds no complexity to the code.

**Why presets, not a free slider.** Each preset is an observed Illinois episode a policymaker can picture ("a market like 2010–14"). A free slider invites settings with no historical meaning. A custom setting can still be added to the YAML file for users who want one.

**Why no rate-driven preset ("8% mortgage rates").** We have no tested link from rates to Illinois building. Labeling a preset by rates would claim a mechanism the model does not contain.

### 5.2 How each scenario uses it

| Quantity | Rule | Basis |
|---|---|---|
| Baseline permits | 52,101 × m_sf + 45,149 × m_mf | Estimated split using the 2021–25 mix |
| Stock growth | ACS trend plus the change in completions | Other changes held fixed |
| Fee cut | Single-family extras × m_sf + apartment extras × m_mf | The model is a percentage applied to baseline permits by type (section 3) |
| Parking reduction | Extras × m_mf (all extras are in apartment buildings) | Same |
| Transit-oriented density | Extras × m_mf | Block rates are fitted on 2021–25 Chicago building, which is mostly apartments |
| Missing Middle | Scale all three channels by `m_sf` | Planned projects displace single-family construction. Applying the same response to redevelopment and vacant sites is an untested assumption. |
| ADUs | Uptake per 1,000 eligible homes × `m_sf` | Assumed. Keep the eligible stock, rollout and completion timing fixed |
| Share finished by year five | Unchanged | See limitations; slower building in downturns would lower it |

**ADU assumption.** Household financing conditions and construction costs can affect both ADU projects and new single-family homes. We assume the same percentage change in activity for both. Building on an existing lot may respond differently. The Illinois permit history sets the size of the single-family change and cannot establish the ADU response.

**Implementation.** Apply the multipliers to existing outputs by type. For ADUs, multiplying incremental permits and finished homes once by `m_sf` implements the uptake change while preserving timing. Apply the same rule to both ends of the uptake range. For fees, this approach scales statewide price feedback proportionally. Check the approximation against a model rerun before claiming a particular level of accuracy.

**Timing.** Each preset starts in 2027. Scale the 2027–2031 permits by building type, then use the [cohort baseline](MODEL_AND_ASSUMPTIONS.md) for completions. Homes finished from 2025 (observed) and 2026 (assumed) permits are the same in every market. An earlier version scaled those permits too, which widened the baseline range to 54,700–97,700. A market that turned before 2027 would also change them, so its baseline would move further than shown.

### 5.3 Worked example: what the presets do to the results

The [generated comparison tables](../prototypes/market_environment/output/comparison_tables.md) give the current results for all five reforms. The [market report](../prototypes/market_environment/output/summary.md) explains how building mix and the ACS trend affect the results.

**Weak market example.** Illinois permitted 43,444 single-family homes in 2010–2014 and 51,403 in 2021–2025. Applying that ratio to the updated pooled ADU estimates of 6,269 permits and 4,317 finished homes gives about 5,299 permits and 3,648 homes using unrounded inputs. The latter is 5.3% of the Weak baseline of 68,915 net homes finished.

**Rankings.** Fees lead in all four markets and Missing Middle is second. Single-family activity holds up better than apartment building in downturns. Transit passes ADUs only in the multifamily boom by net homes finished.

## 6. How the results are shown

- **Outcome summary.** Compare each reform against current law in its own market for both net permits and net homes finished.
- **Ranges.** Keep policy uncertainty separate from the choice of market. For the fee cut, use the estimated single-family shares for each response case. Single-family homes account for 34.5%, 38.5% and 33.3% of additional permits in the low, central and high cases. Completion shares differ because houses and apartments take different lengths of time to build.
- **One figure.** Each reform's net extra homes across the four presets, one line per reform. Label the ADU series with its assumed link to single-family activity.
- **Model & Assumptions.** A short section in [`MODEL_AND_ASSUMPTIONS.md`](MODEL_AND_ASSUMPTIONS.md#sensitivity-and-limitations) with the worked example above, labeled observed / estimated / assumed.
- **Each scenario's "what the model cannot tell you".** One added line per scenario (section 7).

## 7. What this cannot tell policymakers

| Limitation | Why it matters | Direction and size |
|---|---|---|
| **It does not forecast the market.** Presets are past Illinois episodes, not predictions | Users should read them as "if", not "will" | Not applicable |
| **It ignores why the market moves.** A rate shock, a recession and a construction-cost spike would affect reforms differently | A fee cut probably matters more when costs, not demand, are the problem | Unknown; likely understates fee and parking effects in a cost-driven downturn |
| **Proportional scaling assumes each reform tips the same share of projects in every market** (section 3) | In weak markets more projects sit near break-even | Could understate fee effects in weak markets and overstate them in strong ones. Not quantified |
| **ADU uptake tracks single-family permits by assumption** | Existing homeowners already own the lot and may face different financing constraints | The response could be larger or smaller. The benchmark-city range measures uptake uncertainty only |
| **Completion timing is held fixed** | Downturns slow construction and strand some permitted projects (2008–10) | Would lower finished homes more than permits in the weak presets. Not quantified |
| **Other components of net growth stay fixed** | Redevelopment may vary with the cycle | Test alternative stock trends |
| **No policy and market interaction beyond the multiplier** | For example, a state reform passed in a downturn might shift where building happens rather than how much | Not modeled |
| **Tracts and towns move together** | The multipliers are statewide; Chicago apartments and downstate single-family homes swing differently | Statewide totals are what the Handbook asks for; local shifts are not shown |

## 8. Implementation steps

| Step | Files | Notes |
|---|---|---|
| 1. Presets file | `prototypes/market_environment/assumptions.yml` | Four presets with m_sf, m_mf and source windows; each value tagged observed / estimated / assumed |
| 2. Apply script | `prototypes/market_environment/apply_market.R` | Reads each scenario's outputs by building type; writes `output/market_presets.csv`, `output/summary.md` and one figure |
| 3. Focused tests | `prototypes/market_environment/tests/test-market.R` | (a) the current preset reproduces today's outcomes exactly; (b) a multiplier of 0.5 halves fee, parking and transit extras; (c) vary only `m_mf` and verify ADUs stay fixed, then halve only `m_sf` and verify ADU permits, completions and range endpoints halve while transit and parking stay fixed |
| 4. Outcome summary | `prototypes/outcomes_il/outcomes.R` | Adds the preset table, or links to the market summary |
| 5. Documentation | This plan becomes the method note; `MODEL_AND_ASSUMPTIONS.md`, `scenarios_explained.md`, each scenario README's limitations; `DATA_PROVENANCE.md` for Illinois permit history | Document the assumed ADU response |
| 6. App (only on request) | `app/` | Per project rules, the app stays at its current snapshot; recorded as pending in [`APP_PLAN.md`](APP_PLAN.md). A four-button preset selector would serve the "ease of scenario comparison" usability line |

Steps 1–5 are a small amount of R: no new data downloads, no change to any scenario model. They fit before the December 21 deadline. Step 6 waits for an explicit decision.

## 9. Alternatives considered

| Alternative | Why not now |
|---|---|
| **Full macro overlay** with interest rates, cost inflation and cap rates feeding each pro forma (the [deferred entry](DEFERRED.md#macro-environment-overlay-for-all-scenarios)) | Only the fee pro forma has a place for rates. The headline models are elasticity- and rate-based, so the overlay would move some scenarios through mechanics and others not at all. That is the inconsistency the rubric penalizes. It also needs a rate-to-building link we have not estimated |
| **A single all-homes multiplier** | Simpler, but hides that apartments swing far more than single-family homes, which is exactly what separates transit density from ADUs |
| **Time-series regression of Illinois permits on mortgage rates**, then rate-labeled presets | 46 annual observations, dominated by the 2006–11 collapse; the 2022–23 rate rise barely moved Illinois totals. A fitted rate effect would look precise without being reliable |
| **Widening each scenario's existing range to include market risk** | Mixes "unsure about the policy" with "unsure about the economy," which the Handbook's interpretability goal argues against keeping together |

## 10. Sources and how fully they were read

| Source | Use | How read |
|---|---|---|
| Census Building Permits Survey, annual state files 1980–2025 (`data/raw/bps/state/`) | Illinois history and presets | Full files, Illinois rows; observed |
| Project scenario outputs (`prototypes/*/output/`) | Worked examples | Full; estimated |
