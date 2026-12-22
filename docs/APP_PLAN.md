# App Plan

## While the models are changing

**Sale price added to Missing Middle (2026-12-21).** A "Sale price of each smaller home" setting offers 10% lower, the central estimate, or 10% higher, matching the model's `prices90` and `prices110` cases: 3,225, 5,483 and 9,256 finished homes under the six-home limit. It was added so the price row in the slides can be tried in the app. It appears in the assumption chart, the limit comparison, shared links and downloads. The range at the top still varies only the construction premium and uses whichever price the reader picks. `app/export_middle.R` exports the three prices; no central result changed.

**Two, four and six homes side by side (2026-12-21).** The Missing Middle page now shows, under the headline, net homes finished by year five under each of the three limits and each as a share of the six-home gain: 644 (12%), 3,504 (64%) and 5,483 at central settings. The app computes all three from the reader's current assumptions and building market, so they change with every control. The extra-cost setting affects only the four and six limits, and its slider is hidden while duplexes are selected; the comparison keeps using its last value. No model result changed.

**Results reconciliation.** The app includes the refined transit model, parking estimates and statewide Missing Middle options. Run `CHECK_MODEL_OUTPUTS=1 node --test app/tests/model.test.js` to compare the app with the [shared table](../prototypes/market_environment/output/results_table.csv) across all markets, policy limits and range endpoints.

**Every reform now explains its central estimate (2026-12-21).** The section is titled "Why our central estimate is this size" and says it describes the default settings and today's building market. ADUs and transit had no explanation, which also hid their "Biggest weakness" text; both now show. Transit has one version for each building height, parking one with and one without the 2026 law, and Missing Middle one for duplexes and one for larger limits. The fee text now says about two-thirds of added homes are outside Cook and the collar counties (65% in the central case, previously "three in five"). Parking's "What this can't tell you" adds that cuts are not predicted from the gap between required spaces and cars owned. The figures in this text are typed by hand in `app/data.js`; recheck them whenever results are regenerated. No estimates changed.

**"Biggest weakness" rewritten for four reforms (2026-12-21).** ADUs, transit, parking and fees now name the main weakness of the underlying model: unexplained differences in ADU uptake between places; no observed upzoning, with possible bias in either direction; little evidence on parking behavior or the homes that result; and no observed fee cut. Removed from these boxes: the sparse ADU evidence in lower-value neighborhoods, the 17-suburb zoning adjustment and the lack of statewide parking rules. Missing Middle is unchanged pending a rewrite. An upward adjustment to the central transit response was considered and not made, because the evidence points both ways. No model result changed.

**"What this can't tell you" narrowed (2026-12-21).** The lists now hold only questions the models do not answer. Removed because they are uncertain inputs covered elsewhere on the page: response speed (transit, fees and the shared list), the response outside Chicago, parking in car-dependent places, the $50,000 starting fee and Missing Middle cost assumptions. Details that appeared only in those items moved to the fee timing explanation and the Missing Middle "Biggest weakness". Every reform now lists the effect on market-wide rents and affordability; transit, fees and Missing Middle, which subtract torn-down homes, also list displacement and whether homes would be owned or rented. Transit and parking list traffic, transit ridership and emissions. The shared list adds infrastructure capacity. The shared list and every reform except fees also say the Challenge does not specify how strongly the state would override local rules. There is no slider for this because we have no data on how law strength changes building. The quarter-relocated transit example is now only in [scenarios explained](scenarios_explained.md). No model result changed.

**Transit timing choices (2026-12-21).** The app no longer offers the straight-line timing option. It adds an assumed faster path that reaches full pace in year three (50%, 75%, then 100%); this is a sensitivity, not an observed response. The straight-line ramp remains in the analysis as a historical comparison. Old shared links selecting it fall back to the central upzonings case.

**ADU ramp updated and app refreshed (2026-12-21).** The pooled donor snapshot now includes Tacoma's five complete May-to-May policy years beginning May 1, 2019. Tacoma adds 40 phase-1, 62 phase-2 and 239 mature-phase screened events across 51 tracts. The re-estimated analytical ramp is 44.6%, 81.4%, then 100%; the central analytical result is 6,269 permits and 4,317 completions. The app was then refreshed on request (`statewide_scenarios.R --app`, `outcomes.R --app`, `apply_market.R --app`) and now shows the same 44.6%, 81.4% ramp and 6,269/4,317 result. The ADU place chart's axis was widened to 30 permits per 10,000 homes because Bend's adjusted rate is now 25.1.

**ADU response speed (2026-12-21).** The app page has a "How fast homeowners respond" assumption. It changes how quickly permits reach the full yearly pace (1,472 net permits a year in the central case), not the pace itself. The table below matches the refreshed app.

| App choice | Share of full pace, years 1–5 | Net permits | Finished by year five | Basis |
|---|---|---:|---:|---|
| Slowly | 20%, 40%, 60%, 80%, 100% | 4,415 | 2,705 | Assumed; California's permits kept rising for years |
| Central | 45%, 81%, 100%, 100%, 100% | 6,269 | 4,317 | Years one and two estimated from Raleigh and Durham, plus Tacoma in year two; full pace from year three assumed |
| Quickly | 50%, 100%, 100%, 100%, 100% | 6,622 | 4,643 | Assumed; near Seattle's first year (49%) and Raleigh's second (98%) in the [timing report](../prototypes/adu_uptake_benchmarks/output/adoption_timing.md) |
| From day one | 100% every year | 7,358 | 5,339 | Upper limit |

Worked example: in year one the slow case permits 1,472 × 20% = 294 ADUs, against 657 centrally (44.6%). Its default, headline and range are unchanged in the app; the range still varies adoption only and uses whichever speed the reader picks. `statewide_scenarios.R` defines the cases and writes them to `adu.js` only when run with `--app`.

**"How we estimate this" added to ten more settings (2026-12-21).** ADU legal share; transit use; parking curve, required spaces and value of a dropped space; and all five Missing Middle settings. Policy choices and plain judgments have none. The "how much it matters" figures are calculated from the app's model when the page is drawn, so they follow a refresh. Descriptions and worked examples are typed in `app/data.js`.

**"More sites brought into development" rewritten (2026-12-21).** The text now says what the 50% is a share of (the Chicago building difference credited to zoning, not the share of sites built on), gives the interval for both Chicago comparisons, and adds an example and project counts. It also corrects one description: a county's average gain is measured against the price of the new single-family home the builder would otherwise build, not the old home on the lot. No model result changed. A test checks the typed project counts.

**Missing Middle update integrated (2026-12-21).** The app now matches the current [statewide model](../prototypes/missing_middle/statewide/policy.md): 644, 3,504 or 5,483 net homes by year five under limits of two, four or six homes, with a six-home range of 906–15,051 (sale price and added cost moved together; earlier that day it varied only the added cost). Before this the app showed 399, 4,943 and 6,453. The project counts did not change. The difference is that the share of builders who switch now rises from 50% to 90% over five years instead of staying at 50%. `app/export_middle.R` exports that path and the completion timing for each permit year.

The same check found an error in the yearly rows of the [shared results table](../prototypes/market_environment/output/results_table.csv). Missing Middle permits were divided among years using the policy rollout alone. They now follow the model's own yearly permits, which `run_policy.R` saves in `policy_annual.csv`. Five-year totals and all finished-home figures were unaffected.

The app includes annual results, development channels, building sizes, market presets, shared links, reset and downloads. Desktop and mobile checks covered the default, policy changes, sharing by URL, reset, market switching and CSV status. Remaining submission work includes final cross-document review and clean-checkout verification.

**Earlier ADU comparison.** The [screened expansion](adu_screened_results.md) is a historical sensitivity.

**Previous ADU pooled model in the app snapshot (2026-12-20).** The [current pooled specification](adu_pooled_model.md) includes California 2020–22, Wake and Boise with six traits and now uses the corrected Tacoma anniversary-period donor. The app now matches it (6,269 / 4,317); the earlier app fit was 5,998 / 4,085. The [scenario report](../prototypes/adu_uptake_benchmarks/output/statewide_scenarios.md) is the refreshed analytical output, and the app's adoption selector uses the same scenarios.

**Observed ADU rates shown by place (2026-12-21).** "How common ADUs become" now charts the observed permit rate in the places the model learns from: Minneapolis 1.0, outer Wake County 1.4, Raleigh 2.5, Chicago pilot areas 4.6, Portland 6.7, Durham 8.1, Boise 8.2, Tacoma 12.2 and Bend 16.4 permits a year per 10,000 eligible single-family homes. California is one row because it has 296 markets: median 12.2, middle half 4.8 to 23.7, each market counted equally (Los Angeles city alone is 58.5). A line marks the chosen Illinois rate. These rates are context and do not change any estimate. `statewide_scenarios.R --app` writes them to `adu.js`.

**Toggle to adjust the place rates to Illinois (2026-12-21).** Off by default, it changes the chart only. Each adjusted rate is estimated: the pooled model applies the place's state intercept, state home-value slope and city effect to Illinois tracts, so thin records are partly pulled toward typical. The existing-law deduction is not taken out. The slope matters a great deal. The second column below instead uses the slope shared by all states and does not pull thin records in.

| Place | Observed | Adjusted (in the app) | Adjusted, shared slope |
|---|---:|---:|---:|
| Minneapolis | 1.0 | 0.4 | 0.4 |
| Chicago pilot areas | 4.6 | 1.1 | 1.5 |
| Outer Wake County | 1.4 | 1.3 | 1.6 |
| Raleigh | 2.5 | 1.8 | 2.1 |
| Tacoma | 12.2 | 4.1 | 4.4 |
| Boise | 8.2 | 4.6 | 4.9 |
| Portland | 6.7 | 4.7 | 2.1 |
| Durham | 8.1 | 5.6 | 6.4 |
| California median | 12.2 | 7.9 | 3.0 |
| Bend | 16.4 | 24.8 | 8.6 |

Bend rises because Illinois homes are older (median year built about 1971 against 1996, which multiplies the rate by about 1.7) while Oregon's fitted value slope is only 0.15, against 1.05 shared, so homes worth about a third as much lower it by just 15%. No Oregon tract in the data is below $275,000, yet tracts below $200,000 supply 43% of the Illinois total under Oregon's pattern. The app keeps state slopes because the High scenario uses California's, and the chart warns about Bend.

**Indiana ADU model updated (2026-12-21).** The Indiana analytical estimate now uses the 305-market model: 3,167 permits and 2,181 finished homes (range 816–6,352 finished), up from 1,706 and 1,180. The app does not show Indiana, so nothing is pending unless an Indiana view is requested.

**Indiana-specific inputs localized (2026-12-20).** `states/in/local_parameters.yml`
now supplies Indiana ACS-based new-construction value ratios, a 5.6% Indianapolis
cap-rate forecast proxy, and the 2% residential property-tax ceiling as an
upper-bound modeling assumption. Indiana's Baum-Snow and Han linear elasticity
now drives the fee and parking central cases; the quadratic estimate is tested
as an alternative. The Indiana analytical outputs and input inventory were
updated, but the app and its generated inputs were deliberately left at their
current snapshot. Any app integration remains pending an explicit refresh
request and review of the still-borrowed values in `states/in/LOCAL_INPUTS.md`.

**Illinois household-vehicle gap, 5+ buildings only (2026-12-20).**
`prototypes/parking_il/explore_vehicle_gap.R` applies the same vehicle-gap idea
to native Illinois tract inputs, retaining current-law transit exemptions,
local repeals, economics and timing. Rerun on 2026-12-21 against the current
model (49 permits): because parking before reform is already 1.25 spaces per
renter vehicle, a renter-based target with a 25% cushion or more adds nothing.
With no cushion it gives 121–211 permits, and with 10% 89–139 (34–77%
constrained builders). It writes only `vehicle_gap_*` analytical outputs; the
headline and app remain unchanged. Neither renter nor all-household
means measure new-apartment demand. Integration remains pending evidence on
large-building households and developer behavior and an explicit app refresh
request.

**Indiana household-vehicle parking exploration (2026-12-19).** `states/explore_parking_vehicles.R`
compares all-household and renter ACS vehicle means with parking minimums,
testing larger cuts only for buildings with 5+ homes in places with <=10%
non-driver commute share. Buildings with 2-4 homes retain the existing curve;
single-family homes remain excluded. The visitor
cushion and constrained-builder share remain unmeasured assumptions. It writes
separate analytical outputs only; neither the Indiana central result nor the
Illinois model or app inputs change. Do not integrate these sensitivities into
the app headline without evidence on new-apartment demand and builder behavior,
and an explicit app refresh request.

**Current baseline.** The app projects 85,118 net additions over 2027–31 using the 2022–25 ACS one-year housing trend. Gross construction uses 95,947 permits at the 2021–25 pace. Changes in modeled completions adjust the baseline in other markets.

**Market baselines, in the app (2026-12-21).** Homes finished from pre-2027 permits no longer change with the building market. Net baselines are 61,839 (severe), 68,915 (weak), 85,118 (current) and 93,945 (boom). Reform effects and the current market are unchanged.

**Inline fee policy controls (2026-12-19).** The starting-fee and percentage-cut inputs now live directly in the headline sentence. Compact underlined controls fit the displayed text, keeping `50%` together; the fee shows thousands separators (`$50,000`) and accepts formatted or unformatted amounts. The fee remaining after the cut is displayed beside them and updates immediately with the estimated homes. The duplicate "Change the policy" section and the explanatory benchmark/instruction paragraph below the headline have been removed; only response and timing assumptions remain below. Both controls have labels and bounds, and reset restores the challenge benchmark. The conditional-baseline limitation remains documented in the app README.

**Reform-page layout ideas, not built (2026-12-19).** In response to the criticism that settings come before the explanation, [APP_LAYOUT_MOCKUP.md](APP_LAYOUT_MOCKUP.md) sketches an order (answer, why the result looks like this with the biggest weakness, what matters most, then settings with minor ones collapsed) and a ten-minute outside-user test. The app is unchanged and no user test has been run.

**Adjustable development fee and percentage cut (2026-12-19).** The fee page lets the reader choose an assumed starting fee from $0 to $50,000 in $1,000 steps and a cut from 0% to 100% in 1-point steps. Default and reset remain $50,000 to $25,000 (50%). `app/fee_scenarios.R` exports R responses at dollar savings from $0 to $50,000 in $500 increments to `app/fees.js`; the full app exporter also writes it. Production depends on the dollar saving, so one savings grid covers both controls without proportional scaling. Fee receipts also use the fee left after the cut. At $20,000 to $10,000 the central result is 4,162 net permits and 2,959 finished, with $927 million less in receipts. At a 25% cut to $50,000 it is 5,233 net permits and 3,720 finished. The former land-price and uniform elasticity-2 models have been removed from the selectable responses and explanatory examples; old links selecting them fall back to the central model. The headline, range, year tables, receipts, comparison, share links and CSV use both settings. Baseline production and other costs stay fixed, so custom policies are conditional sensitivities, not newly calibrated current-law baselines. Other reforms and their generated inputs were not refreshed.

**Missing Middle set apart, and phone fixes (2026-12-19).** Compare now lists Missing Middle under "Illustration, not ranked with the others", after the four modeled reforms, as the Comparison document does. The results table and CSV mark it illustrative. The banner no longer says "Draft". The fees page no longer scrolls sideways on a phone (a long file name in an expandable section was too wide), and its headline sentence was reworded. No estimates changed.

**One range rule in the app (2026-12-18, refreshed).** The app's ranges now follow the same rule as the documents and match them at default settings. Each range moves the main assumption behind a reform, or two together for transit and parking, and holds timing fixed. The ends are listed under `range` in `app/data.js`. Finished homes by year five:

| Reform | Range before | Range now |
|---|---:|---:|
| Fees | 3,975–9,982 | 4,349–11,190 |
| Transit, 4–5 stories | 1,858–11,281 | 1,768–10,919 |
| ADUs | 465–5,515 | unchanged |
| Parking | 11–73 | 5–107 |
| Missing Middle (illustrative) | 0–5,254 | unchanged |

- **Fees:** new weak and strong responses (`fee_range.csv`), run at every response speed and teardown rate. The former land-price model stays as a comparison and no longer sets the low end. The text says landowner gains are already in the measured response.
- **Transit:** the high setting is now twice the Chicago gain instead of the top of the 95% range, and a new "Response outside Chicago" setting tests half and one and a half times the effect. Both ends match `block_projection_range.csv`.
- **Parking:** the range moves the parking curve and the building response together.
- **"What matters most"** still moves every assumption one at a time, including timing, and says some of them are outside the range.
- **Also corrected:** the transit explanation listed full-pace permits as five-year permits, and the parking response examples were from before the response ramp.
- **Tests:** `CHECK_MODEL_OUTPUTS=1 node --test app/tests/` 22 pass, including one that compares every range with `outcomes_il/output/outcomes.csv`.

**Missing-middle suburban evidence (2026-12-17).** The [Evanston lot comparison](../prototypes/missing_middle/evanston_comparison.md) finds very few events and substantial disagreement between permit and assessor records. It is not a calibrated reform effect. Keep it out of the app and statewide estimates unless historical zoning and more complete project-level outcomes support a revised analysis.

**Response ramps in the app (2026-12-17, refreshed).** The app now uses the same response ramps as the analysis ([permits to finished homes](permits_completions_demolitions.md)). At central settings it shows transit 3,794 net permits and 1,828 finished, parking 55 and 35, fees 10,781 and 7,658 (ADUs unchanged).

- **Fees:** a new "How fast builders respond" choice: full pace after six quarters (central, Mayer and Somerville), the two Caldera and Johansson cases, or full pace from day one. `export_app_data.R` reruns every fee model for each speed, because the price feedback depends on how many homes are finished; `results.js` holds `fees.runs[speed][model][demo]` and the ramp shares by type. The choice enters "What matters most" and the range, which now runs from about 4,000 (slowest speed) to 10,000 finished homes.
- **Transit:** the timing choice now offers slow, a straight line (the former central `gradual`, renamed `linear`), the Auckland–São Paulo average (central, `upzonings`), fast and immediate. Auckland alone and São Paulo alone stay in the model report only. Old shared links with `pace=gradual` fall back to the central speed.
- **Parking:** no reader choice. `model.js` solves the price feedback with each channel's finished share, then applies the fee ramp to cheaper building and the transit ramp to room on the lot, as `parking_feedback` and `ramp_parking` do.
- **Year by year:** fees and parking now follow their ramps instead of spreading permits evenly from day one.
- **Wording:** the limit on timing, the transit and fee "what this can't tell you" items, the Cook County fee example and the step table (a context row with the share of full pace) changed.
- **Precision:** `results.js` is written with 10 significant digits (was 4 decimals), so the ramp shares reproduce R to within 0.01 home.
- **Tests:** `node --test app/tests/` 15 pass (4 skipped); `CHECK_MODEL_OUTPUTS=1` 19 pass, including every parking and fee sensitivity row and every market preset. `outcomes.js` and `market.js` were regenerated too.

**Parking density proxy explored (2026-12-17).** The [density analysis](parking_density_proxy.md) compares the current step with illustrative gradual assumptions and checks CMAP sample coverage. These are uncalibrated sensitivities, not a model or app change. If site-level validation later supports a new assumption, update the analytical model first; app export, explanation and controls remain pending until an app refresh is requested.

**Parking car-ownership curve tested (2026-12-17).** The inverse cars-per-household curve is almost flat, fits the seven reform cities worse than commute share, and gives 465 permits rather than 68. It remains an analytical sensitivity, not a new central estimate; it is **not integrated into the app**. If better evidence later supports adopting it, update the app inputs, explanation and sensitivity controls only after requesting an app refresh.

**App refreshed with the building market (2026-12-17, later the same day).** The app now matches the current analytical outputs at central settings, and adds one building-market choice used on every page. Regenerated: `results.js` (`Rscript app/export_app_data.R`), `outcomes.js` (`outcomes.R --app`) and the new `market.js` (`apply_market.R --app`); `adu.js` was already current. What changed:

- **Baseline:** the cohort baseline, 81,996 net homes finished (was 77,273), with the shared-pipeline explanation on How to read. Its table now adds the 19,671 homes finished from 2024–25 permits and subtracts the permits of years 1–5 that finish later or never.
- **Share ever built:** the Chicago shares (98% single-family, 97% apartments) replace the national ones, through `outcomes.js`.
- **Transit:** the block footprint rebuilt with intercity rail (6,972 net permits at full pace) and the timing ramp. A new "How fast builders respond" choice offers slow, gradual (central), fast and immediate; the central case gives 3,486 net permits and 1,583 finished. The year-by-year table follows each year's permits to completion. The two eligibility choices now stay out of the range (the known issue below).
- **Parking:** 68 net permits (was 69).
- **Fees:** the linear regional Census model with price feedback, 12,277 net permits and 9,132 finished. The model now blends new sales with resale-based house estimates and applies a statewide premium to local older apartment rents. The share-of-saving and elasticity controls are replaced by one "How strongly building responds" choice: the former land-price model (7,811), the quadratic version (10,709), the central linear model and the full-saving benchmark (16,241). The demolition choice is unchanged.
- **Building market:** severe downturn (2009–13), weak (2010–14), today's pace (2021–25) and apartment boom (2015–19). The page multiplies the baseline and every reform by building type, so the choice combines with every other setting. It is kept in the link (`?market=weak`) and in the CSV. At central settings every preset reproduces `prototypes/market_environment/output/market_presets.csv`.
- **Wording:** the limits on timing and on the market, and the fee and transit "what this can't tell you" items, changed together with [POLICY_SCENARIO_COMPARISON.md](POLICY_SCENARIO_COMPARISON.md#what-the-tool-cannot-say).

Tests: `node --test app/tests/` (14 pass), and `CHECK_MODEL_OUTPUTS=1 node --test app/tests/` (18 pass, including every market preset). Still pending: the parking switch that also restores 2026 local changes, the Missing Middle placeholder, and the links to the zoning and validation notes listed below.

**Explicit baseline cohorts, in the app since the later refresh (2026-12-17).** The analytical baseline now follows observed 2024–25 permits and assumed future permits to completion in an illustrative 2026–30 window. It estimates 81,996 net homes finished instead of the prior steady-pipeline 82,548; scenario increments are unchanged ([method](MODEL_AND_ASSUMPTIONS.md#what-we-count)). The app remains at its older snapshot. At refresh, export the revised baseline, update its percentages and replace the statement that every baseline permit counts with the shared-pipeline explanation; distinguish the ADU closeout schedule from the other scenarios' timing.

**Transit timing ramp added, in the app since the later refresh (2026-12-17).** The transit headline now assumes the extra permits rise from zero in year one to the model's full pace in year five, and follows each year's permits to completion ([timing](transit_response_timing.md), [results](../prototypes/tod_il/output/block_projection_summary.md#timing)). At 3-4 stories this gives 3,486 net permits and 1,583 finished (was 6,972 and 4,811); at 4-5 stories 8,187 and 3,716. The app still applies the full pace from day one. At the next refresh: export `ramp_cases` from `prototypes/tod_il/assumptions.yml`, scale the transit permits by the ramp in `app/model.js`, replace the transit branch of `yearly()` with the year-by-year ramp (permits by year, then build time), consider a timing selector (slow, central, fast, immediate) on the transit page, and update the app tests.

**Market-environment presets built, in the app since the later refresh (2026-12-17).** [`prototypes/market_environment/`](../prototypes/market_environment/README.md) applies four presets (severe downturn, weak, current, multifamily boom) from Illinois permit history to the baseline and every reform by building type, with ADUs assumed to track single-family building ([results](../prototypes/market_environment/output/summary.md)). The app is unchanged. If it is refreshed later, a four-button preset selector on Compare could read `output/market_presets.csv`.

**Parking comparison added (2026-12-17).** Compare now shows the app snapshot's state-law-only counterfactual below the current-law parking row, using the same assumptions. The alternative is not an additional new-law gain. This is a display change, not the pending parking-model refresh that also restores local 2026 changes.

**"How to read" page removed (2026-12-21).** Compare now holds the no-reform arithmetic (collapsible), a warning against adding reforms together, and one line on infrastructure and conversions. The app no longer lists data sources; [DATA_PROVENANCE.md](DATA_PROVENANCE.md) holds them, starting with a table by reform. The other general limits were dropped; most were repeated on the reform pages. No estimates changed. This replaces the page described in the next entry.

**Methods page reworked (2026-12-17).** The nav link is now "How to read" and the page keeps only what no other page has: the no-reform arithmetic, why the baseline counts every built permit while reforms lose late permits, the other Census counts shown as a check (not as a low/high range), six limits worded as what the estimates can't tell you, and each reform's data sources. The duplicate "What we count" box and per-reform explanations were removed (they live on Compare and Explore). The full results table moved to a collapsible section at the end of Compare. The table and the CSV now leave out placeholder reforms and always list both parking versions, and the baseline row no longer shows the Census counts as its low and high. At the next refresh, update the "national Census ratios" note in the baseline table to the Chicago built shares.

**Share ever built changed, in the app since the later refresh (2026-12-17).** Completion shares now use the share of Chicago permits that were built ([estimate](../prototypes/completion_timing/output/chicago_ever_built.md)): 83% single-family, 73% 2-4 units and 69% 5+, against 84%, 65% and 60% before. At this step the baseline was 82,548 net homes finished (was 77,273); the subsequent cohort change above supersedes it. Transit was 4,811 before the ramp, parking 48 and fees 8,228 (fee net permits 11,136). The app still uses the old shares and baseline. At the next refresh, run `Rscript prototypes/outcomes_il/outcomes.R --app` and `Rscript app/export_app_data.R` (after the fee exporter is adapted), and update the hand-typed shares in `app/data.js` and the app tests (77,273).

**App refreshed for the outcome (2026-12-17).** The page now leads with net homes finished by year five, compares each measure with the baseline in the same units (77,273 finished; 85,275 net permits), has a "What we count" box on Compare and Methods, ends every calculation in finished homes and shows a year-by-year table for every scenario. The results table and CSV carry both measures. ADUs use the six-place fit. Inputs: `prototypes/outcomes_il/outcomes.R --app` (baseline and build times) and `fit_challenge.R --app`. **Still at the December 16 snapshot:** transit (7,087 net permits; model 6,972), parking (69; model 68) and fees (7,164; model 11,153). Fees need the exporter and controls adapted first (below). **Known issue (fixed in the later refresh):** the transit page counted the transit-use filter as an uncertain assumption, so its range starts at about 80 finished homes (the filter set to above 40%). The filter is a choice about eligibility and should probably leave the range.

**Transit scenarios (2026-12-17).** The [six-scenario analysis](../prototypes/tod_il/output/transit_scopes.md) uses rail, rail plus crossing buffers, and full coverage. The current app toggle retains corridors when removing crossings. Keep those choices distinct. A gradual response is an illustrative permits sensitivity. Do not reuse the same completion fraction for a later schedule. The app snapshot remains unchanged.

**Mapped zoning (2026-12-16).** At the next refresh, link the [six-suburb comparison](../prototypes/tod_il/output/cook_zoning_comparison.md). Explain the corrected block boundary and interpolation between 2,500 and 5,000 square feet. No change to app estimates.

**Suburban Cook validation (2026-12-16).** Link the [municipal and Evanston checks](../prototypes/tod_il/output/cook_validation.md) with the transit limitations at the next refresh. Keep the alternative benchmarks and one-sided cap out of the central estimate.

**Transit upzoning (2026-12-16).** At the next refresh, link the [comparison of zoning samples and validation](../prototypes/tod_il/output/block_projection_summary.md#how-the-comparison-sites-affect-the-result). Flag the stronger scenario’s sensitivity to including business streets separately from the density confidence range. The app snapshot is unchanged.

**Fee integration (2026-12-16; done in the later 2026-12-17 refresh).** The [analytical default](../prototypes/fees_il/output/summary.md) is now 11,153 net permits with linear Census elasticities and price feedback. The app still shows 7,164. Before regenerating app inputs, adapt the fee exporter and controls to select the regional linear model, quadratic sensitivity (9,578) or former land-price model (7,164). The existing slider grid assumes uniform elasticity and fixed prices. The [municipality comparison](../prototypes/fees_il/output/municipal_comparison.md) applies only to the old model.

**Transit footprint integration (2026-12-16; done in the later 2026-12-17 refresh).** The analytical transit and parking footprints include intercity rail but exclude ferry terminals. The rebuilt TOD block headline is 6,972 net additional permits over five years, rounding to 7,000 as in the app snapshot. The stronger density case is 16,400 versus 16,600. The parking model's current-law estimate is 68 versus the app's 69. The app and generated inputs remain at their prior snapshot until an app refresh is explicitly requested. Review the [footprint's ferry and legal-interpretation limits](../prototypes/parking_demand/README.md#people-over-parking-act-coverage-rebuilt-from-gtfs-2026-11-13) before integrating.

**Pending: TOD ACS building-type screen (2026-12-19).** `prototypes/tod_il/test_acs_zoning_screen.R` tests dropping non-Chicago blocks in tracts with many 5+ unit homes (holdout AUC 0.68 to 0.79 against Chicago zoning). It is not yet in the projection or app.

**ADU Chicago refit done (2026-12-17).** The app uses the six-place fit: 2,771 permits and 1,916 finished. The slider has a Chicago mark.

**ADU extrapolation support pending decision (2026-12-20).** The [support and nonlinearity diagnostic](adu_support_nonlinearity.md) finds 34% of Illinois homes below the donor home-value 1st percentile and a 2,100 to 2,800 permit sensitivity range against the live 2,771. It changes neither the estimate nor the app; adding a range or spline row is pending an explicit refresh. A follow-up on land availability, density and value dispersion (same document) suggests a land-aware row of about 0.92 to 0.96 of the main estimate; also pending.

**Footprint research pending review.** The [ADU footprint experiment](../prototypes/adu_uptake_benchmarks/output/footprint_challenge.md) tests neighborhood predictors in the current five-city challenge model without statewide parcel data. It is not integrated into the Illinois projection or the app; do not refresh either from it without further validation.

**ADU model.** The app and [five-city estimate](../prototypes/adu_uptake_benchmarks/output/challenge_multilevel.md) now share one export. Previous three-design estimates are deprecated.

**Refreshed December 16, 2026.** The app now shows the current ADU, transit, parking and fee models. [How each control gets its number](../app/README.md#how-each-control-gets-its-number) lists the methods. Changes from the demo:

- **Transit** uses the block model, with the density allowed as the main choice.
- **Parking** covers every building size and offers both starting points, with the existing state law on its own line.
- **Fees** use the county model, with the full-saving benchmark beside the estimate and the revenue lost below it.
- **Fee demolitions differ by area and building type** ([method](../prototypes/fees_il/README.md)), replacing one 6.4% slider with four choices.
- **The 75% relocation discount is gone** from transit, parking and fees. Demolitions are still subtracted.
- **Finished homes** use the [estimated completion rates](../prototypes/completion_timing/output/summary.md).
- **ADUs** use a permit-rate slider with the five cities as marks, a short explanation of the method and a table of each city's rate. It replaced four fit choices a reader could not judge (one common rate, without Bend, without Minneapolis). The range is now Illinois behaving like Minneapolis (677) to like Bend (8,337), wider than the earlier 2,100–4,400. A slider sets the share of single-family homes where ADUs are already legal without a state law, and the steps show one ramp-up line for years 1 and 2.

**The ADU legal-share slider.** The default, 6.5%, is 229,864 of 3,509,548 single-family homes: a partial May 2023 CMAP list of suburbs plus Chicago's expansion tiers. It is an estimate. The R model deducts 35 permits a year for these homes; the app multiplies that by the chosen share divided by 6.5. This assumes any extra legal homes would add ADUs at the same low average rate as the listed ones. The 0–30% range is assumed. Over five years, 0% gives about 3,100 permits and 30% about 2,400, against 2,977 at the default.

**The ADU adds-a-home slider** (added December 16, 2026). The central estimate is 100%: all permitted ADUs are counted as adding a home. Readers can test 75–100% to account for offices, guest rooms, short-term rentals or existing units legalized later; the [share is assumed](MODEL_AND_ASSUMPTIONS.md#share-of-adus-that-add-a-home). At the central estimate, the headline is about 2,771 net permits and 1,916 finished homes over five years.

Missing Middle now shows an illustrative Illinois rebuild calculation.

After this refresh, keep the app as a snapshot again: update scripts, outputs and documentation as assumptions change, and refresh the app only on request.

*Written 2026-12-14. Submission deadline: **Monday, December 21, 2026, 11:59 pm ET** (extended; the repo's copy of the Official Rules still says December 16).*

## Why an app is needed

The rules require an **interactive tool**: "web app, computational notebook, or equivalent", working and not a mockup. Submissions missing a required component are not scored. The app also carries most of the Usability score (20%), and the required demo video has to show it in use.

## What we are building

A single web page that lets a policymaker compare reforms with the baseline, change the main assumptions, and see what the numbers do and do not mean.

- **R does all the modeling.** A new R script collects the model results into one small data file.
- **The page only displays and scales those results.** It is plain HTML, CSS and JavaScript with no outside libraries.
- **No server.** It opens by double-clicking `app/index.html` and can be hosted free on GitHub Pages.

### Why not Shiny

| | Static page (chosen) | Shiny |
|---|---|---|
| Licenses | No dependencies | Shiny is now MIT, but it needs `htmltools` and `httpuv`, which CRAN lists as GPL. The rules say copyleft dependencies must be "flagged and resolved" |
| Reviewer setup | Open a file | Install R and packages, or rely on a hosted server |
| Stability in judging (to January 30) | Nothing to crash or sleep | Depends on the host |
| Cost | A small amount of JavaScript in an R project | All R |

The JavaScript is the one exception to the repo's R-first rule. It holds no model logic beyond multiplying by a slider value.

## Scenarios in version 1

The minimum is the baseline plus three benchmark scenarios. Four now have model estimates. The table records the December 16 figures used to plan the app; current estimates and ranges are in [the app README](../app/README.md#the-range-on-the-page).

| | Extra homes permitted, 5 years | Tested range | Controls in the app |
|---|---:|---|---|
| **Baseline** | 97,250 in total | see below | none |
| **ADUs** | 2,977 | 2,113 to 4,431 | which cities and model the rate comes from |
| **Transit-oriented density, about 3-4 stories** | 7,035 | 4,723 to 10,591 | density allowed, strength of the zoning effect, demolition assumption |
| **Transit-oriented density, about 4-5 stories** | 16,571 | 9,464 to 26,890 | same |
| **Parking reduction** (houses keep their parking) | 69 | 5 to 220 | parking curve, old minimum, construction elasticity, worth of a dropped space, share of projects limited by parking |
| **Parking reduction, as if the state law never passed** | 451 | 41 to 934 | same, plus Chicago's old apartment minimum near transit (none gives 135; 1.0 gives 1,935) |
| **Development fees** | 7,164 | 5,978 to 15,174 across pass-through methods | statutory cut, share of the saving that reaches builders, elasticity, replacements |

The transit endpoints are the 95% range of the density effect. The parking endpoints combine assumptions. The fee endpoints change how much of the saving reaches builders; the top is the full-saving benchmark.

Sources include [the five-city ADU report](../prototypes/adu_uptake_benchmarks/output/challenge_multilevel.md), `block_projection_il.csv` and `block_projection_demolition_sensitivity.csv` (transit), `parking_il/output/sensitivity.csv` and [the fee results](../prototypes/fees_il/output/summary.md).

- **App refreshed (December 16, 2026).** It shows 7,164, using single-family values from new-home sale prices and apartment values from new-building rents, weighted by where apartments get permitted.
- The app snapshot uses fixed prices. Price feedback is part of the new analytical default.
- **Missing Middle** uses Portland replacement yields and assumed Illinois exposure.

**ADU calibration.** See [current methods and historical estimates](MODEL_AND_ASSUMPTIONS.md#accessory-dwelling-units).


### Modeling choices the app has to settle

1. **Compare net homes finished by year five across reforms** (changed 2026-12-17; was permits). Show net permits beside it and divide each by the baseline in the same units (77,273 net homes finished; 85,275 net permits). See [What we count](MODEL_AND_ASSUMPTIONS.md#what-we-count). ADU timing still differs from the other scenarios; say so on the page.
2. **Baseline level.** Use 19,450 permits a year, as the transit and parking models do. Show next to it that other measures of growth run from about 16,400 (ACS) to 37,400 (address counts) homes a year.
3. **No combined total.** Reforms were run one at a time with no interactions. Show them side by side and explain that the sum is a rough guide: it double-counts some homes (mostly fees with transit) and misses reforms unlocking each other. Transit and parking barely overlap, since the 2026 state law already covers station areas. See [scenarios explained](scenarios_explained.md#what-several-reforms-would-do-together).
4. **Transit headline.** Changed 2026-12-15. Use the block model: 7,035 net homes at about 3-4 stories, with 16,571 at about 4-5 stories as the stronger version. Make the density allowed the main control. Do not show 6+ stories. The old tract figure (8,670, now 9,239 after correcting its demolitions) is a cross-check only. Done.
5. **Existing parking law.** Show the near-transit law already in force (about 382 homes) as its own line. Offer a switch for the starting point: current law (69) or as if the state law never passed (451). Done. **Pending (2026-12-16):** the model's switch `include_removed_minimums` also restores the 2026 local removals and cuts, giving 526 (range 47 to 1,088; see `parking_il/output/removed_minimums_sensitivity.csv`). The app still shows the state-law-only figure and its wording. Never add the existing-law line to the current-law result.

## What the page contains

1. **Compare.** One chart: each scenario's extra homes with its range, and the percent above baseline. A plain-language sentence states the result.
2. **Explore one scenario.** Its controls, the updated result, the change from the central case, and a ranked chart of which assumptions matter most. A reset button returns to central values.
3. **How it works.** For each scenario: what the law changes, how the estimate is made, where the data come from, and the biggest assumption.
4. **What this cannot tell you.** A short list on each modeled reform, limited to questions the model does not answer (revised December 21, 2026). Uncertain inputs belong with the setting that tests them or under "Biggest weakness", not here. The [Policy Scenario Comparison](POLICY_SCENARIO_COMPARISON.md#what-the-tool-cannot-say) carries a condensed version to stay within its 4-page limit; keep the two consistent.

Also: a CSV download of the current results, keyboard-usable controls, and a layout that works on a phone.

**Leave for last: a county map.** Tract detail would suggest precision the models lack. The ADU adjustment for already-legal places is also not computed by tract, so an ADU map could show only the unadjusted figures.

## Files

| File | Purpose |
|---|---|
| `app/export_app_data.R` | Reruns the transit, parking and fee models over the app's settings and writes the results file |
| `app/results.js`, `app/adu.js` | Small generated results files, committed so the app works without the raw data |
| `app/data.js` | Choices, wording and sources |
| `app/index.html`, `app/style.css`, `app/app.js` | The page |
| `app/model.js` | Lookups and remaining arithmetic, kept apart so they can be tested |
| `app/tests/` | JavaScript tests against the model outputs |
| `scripts/app.sh` | Opens the app |

**How controls get their numbers**
See [the app README](../app/README.md#how-each-control-gets-its-number).

## Order of work

Each step leaves something usable.

1. **Sync the repo.** Local `main` is 1 commit ahead of and 7 behind GitHub, with many uncommitted files. The 7 commits change the transit footprint, which feeds the transit and parking results. Commit, merge, then re-run those two models and confirm the numbers above.
2. **Export the data,** with a test that its totals equal the model outputs.
3. **Build Compare and Explore.** This is the minimum app that can be submitted.
4. **Add How it works, limitations and download.** Check in a browser at desktop and phone widths.
5. **Fix the pass/fail requirements** (next section).
6. Reconcile the model documentation, disclosures and app snapshot at integration.
7. Integrate the revised fee model when the app refresh is requested.
8. **Slides, video, submission.** Record the video after the app stops changing.

**Cutoff:** stop adding features by the end of Saturday, December 19. That leaves two days for slides, video and a clean-checkout test.

## Pass/fail requirements not yet met

- [ ] **Rebuild the models from a clean checkout.** The README now distinguishes
  the runnable app snapshot from the incomplete data/model rebuild. Python and
  app tests run under `scripts/test.sh`; `scripts/test-r.R` runs the R tests
  separately with preinstalled packages. The R environment is not pinned or
  installed by setup, and its copyleft dependencies still need resolution.
- [ ] **Make the repository public.** Jack will do this before submitting. Leave time afterward for the security checks below, which depend on it.
- [ ] **CodeQL is failing** on GitHub. The log shows a permissions problem, probably because the repo is private. Re-check once public, and add JavaScript to its language list.
- [ ] **Secret scanning and Dependabot alerts** need to be confirmed on once public.
- [ ] **Include R model tests in the reproducible setup and CI** once the R
  dependencies and their licenses have been resolved. `run.sh` starts the app;
  it does not rebuild the analytical models.
- [ ] **SBOM** exported from GitHub.
- [ ] **R package licenses disclosed.** Some packages used for analysis are GPL (for example `units`, which `sf` needs). None ship with the app, but the rules require exceptions to be listed.

## Done means

- From a fresh clone, the README commands set up, test and open the app with no extra steps.
- At central settings, every number in the app equals the model output and the written documents.
- Moving each control changes the result in the expected direction, matching the R sensitivity tables.
- Someone who has not seen the project can say which reform adds the most homes, how uncertain that is, and one thing the tool cannot tell them.

## Not checked

- How long a full rebuild from raw data takes, or whether it works from a fresh clone.
- Sections of the Official Rules read: submission, licensing, technical and judging sections, plus a keyword search of the rest. The Participant Handbook was read.
- Package licenses come from CRAN's listings, not the license files.

## Transit map preview

Run `Rscript prototypes/tod_il/transit_map.R` after the parking coverage build. Open `prototypes/tod_il/output/transit_map.html` locally. Before integrating, align the app snapshot and station description with the current strict footprint, including Amtrak and excluding ferry terminals. The preview embeds Census county boundaries, major roads and place labels. The first build downloads 2024 Census county boundaries and TIGER/Line PLACE and PRISECROADS files for Illinois and nearby states. Viewing requires no tile service.

## Transit policy options under review

Keep the [comparison diagnostics](transit_policy_options.md) separate from the app pending policy selection. The current model cannot distinguish FAR changes at a fixed lot-area limit.

## ADU donor cities (pending)

Tacoma, Montgomery County and Cary are screened but not in the training panel or the app. See [adu_donor_city_comparison.md](adu_donor_city_comparison.md) and [adu_policy_documentation.md](adu_policy_documentation.md).

**Pending integration: verified suburban zoning (2026-12-20).** `prototypes/tod_il/compare_suburban_zoning.R` shows that replacing the density-proxy band with mapped district bands on the 17 reviewed places lowers statewide TOD net permits by roughly 3%. The app snapshot is unchanged. When refreshing, adopt the "V" treatment on reviewed land only, keep the proxy elsewhere, and carry the reading caveats in `docs/tod_zoning_notes/`.

**Pending integration: refined suburban proxy (2026-12-20).** `prototypes/tod_il/refine_proxy.R` predicts which proxy-eligible land the zoning maps would exclude (leave-one-town-out bias -3% versus +19% for the current proxy). It is now applied to all non-Chicago blocks in `project_blocks_il.R`, lowering the statewide headline about 16-17% (e.g. 3,640 to 3,001 net permits at the 1,000-1,350 target). The app still shows the old numbers: refresh its inputs from `output/block_projection_il.csv`. Untested outside the 17 reviewed towns (Will, Kane, McHenry, downstate).

**Fee financing sensitivity integrated.** The [property tax swap](fee_tax_swap.md) is optional under Lower development fees. Run `Rscript app/export_tax.R` after rebuilding the fee inputs. The app rescales county permits and replacement levies to its own baseline before solving for prices.

**Eligibility integrated.** We assume 75% of planned single-family sites gain a new option and test 50% to 100%. Standard lot and zoning rules suggest 67% in [Chicago](../prototypes/missing_middle/chicago_eligibility.R) (1,197 of 1,787 classified projects) and 59% in [Naperville](../prototypes/missing_middle/suburban_eligibility.md) (152 of 258 matched parcels). Chicago block exceptions can lower its share. Naperville’s planned developments may restrict more lots than base zoning suggests, which is why we test a higher statewide share. Neither sample represents Illinois. Some Census one-unit permits cover townhouses.
