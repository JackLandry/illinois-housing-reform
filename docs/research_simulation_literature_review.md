# Research on Ex-Ante Housing Policy Simulation

*Scoping review for the Housing Data and Technology Innovation Challenge*

*Prepared December 20, 2026*

## Purpose and scope

The Challenge asks what housing supply might result if Illinois changed policy, not only what happened after another city changed its rules. This review therefore prioritizes research and tools that simulate a proposed or hypothetical policy before implementation: site-capacity studies, development pro formas, calibrated parcel models, and market simulations. It uses evaluations of implemented reforms only where they help calibrate response, timing, or model plausibility.

This is a focused scoping review, not a systematic review or meta-analysis. The literature is heterogeneous: reports often call a capacity estimate a “production potential,” while academic evaluations may estimate local effects without simulating a statewide policy. The sources below are not equally strong. Some primary reports were read only in part or were accessible only through a search-result summary; that limitation is stated rather than treating those claims as verified findings.

The policy scope is the Challenge baseline and five benchmarks: ADUs, Missing Middle/Gentle Density, Transit-Oriented Density, Parking Requirement Reduction, and Development Fee Reduction. The Handbook and Official Rules govern the policy definitions; this review does not propose changing them.

## Executive synthesis

The most directly relevant precedent is the **Terner Housing Policy Simulator**. It combines a parcel-level building-envelope screen, a financial pro forma, selection of an economically preferred project, and a probability of development estimated from past multifamily development. It then compares expected units under alternative policies. Its published methodology explicitly distinguishes *what is legally and physically possible* from *what is financially feasible* and *what is likely to be built*. This is a strong model-design precedent, not a ready-made Illinois forecast: it is data-intensive, oriented mainly to market-rate multifamily, depends on local parcel/zoning/economic inputs, and its displayed results represent a calibrated historical development window rather than a universal five-year causal effect.

Other useful ex-ante work is more specialized:

- **ADU potential studies** screen which lots could accommodate a unit and compare that capacity with observed take-up. They show why eligible-lot counts cannot be reported as expected ADUs.
- **Missing-middle pro formas** compare plausible building types and financial returns on representative lots. They can identify code, land, cost, and price barriers, but small-site redevelopment rates are typically assumed or borrowed rather than causally identified.
- **Transit and zoning capacity assessments** test what could fit under alternative rules. Their capacity totals usually need separate evidence on market demand, site turnover, construction timing, and project substitution before they can become a five-year production estimate.
- **Parking simulations** can test the two distinct mechanisms—lower project cost and more developable site area—and make the voluntary-parking assumption explicit. The Denver/Terner simulation is especially close to the Challenge, but its estimated effect is scenario-conditional, not an observed causal impact.
- **Fee simulations** translate a prescribed fee cut into project-level feasibility changes. They depend on whether fees actually bind, whether savings accrue to landowners or developers, whether the lost revenue is replaced, and whether the assumed fee level matches the benchmark. A percentage change in housing production should not be inferred automatically from the dollar saving.

Across scenarios, the central lesson is to report a chain of quantities, not one opaque headline:

> **policy change → eligible sites and affected projects → changed capacity and/or cost → probability and timing of development → completed units → net statewide supply**

Capacity is not production; feasibility is not a forecast; permits are not completions; and additional units on treated sites are not necessarily net additions statewide if development moves from other sites. A credible five-year tool should expose each conversion, hold the baseline and horizon constant across scenarios, test interactions without adding isolated scenario estimates, and show uncertainty arising from both model parameters and transfer to Illinois.

## What “simulation” means in this literature

The literature includes at least five different exercises that can all be labeled a policy simulation. They answer different questions and should not be compared as if they were the same:

| Model family | Main question answered | Common output | What it does not establish by itself |
|---|---|---|---|
| **Zoning or site capacity** | What could legally fit under current or proposed rules? | Theoretical or “realistic” units by parcel or area | How many sites will redevelop, how quickly, or whether demand exists |
| **Representative-project pro forma** | Would a specified project earn an assumed return under specified costs, prices, fees, and rules? | Feasible/infeasible projects, residual land value, yield, or financial gap | How many owners will choose to build, or how the representative site mix represents the state |
| **Parcel feasibility plus development probability** | How do policy changes affect the number and size of projects that are both feasible and historically likely to proceed? | Probability-weighted expected units | Causality, policy-induced behavioral changes absent from the calibration data, or full market equilibrium |
| **Reduced-form elasticity or response model** | How much does production change when a measured economic or policy variable changes? | Percent or unit response per change in a price, cost, or regulation | Whether the elasticity transfers to a different policy, geography, housing type, or period |
| **Dynamic or spatial equilibrium model** | How do developers, residents, prices, rents, location, and supply adjust together over time? | Paths for production, prices, households, or welfare under counterfactuals | Reliable local results without strong data, identification, and structural assumptions |

Two recurring terminology cautions follow. First, “capacity” can mean the zoning maximum, a physically screened maximum, a financially feasible maximum, or a probability-weighted expected amount. The report should name which one it uses. Second, an “expected unit count” can be an arithmetic expectation, not a confidence interval and not a promise that a fractional unit will be built on a particular lot.

## Cross-scenario precedents

### 1. Integrated parcel policy simulator: Terner Housing Policy Simulator

Terner Labs’ published methodology is the closest public analogue to an interactive, multi-policy simulator. For each parcel, it screens physical constraints and zoning rules; tests a set of hypothetical multifamily building sizes; calculates costs, revenue, and financial metrics through a pro forma; selects a financially preferred feasible project; and estimates the probability of development from historical relationships between project financials and observed development. Expected units are the selected project’s units multiplied by its estimated probability. Policy toggles can change the legal envelope, parking, or fees; scenario differences can therefore arise from either project size or development probability.

The methodological strength is its explicit separation of *capacity*, *project economics*, and *development likelihood*. It also makes the baseline and policy alternatives comparable using a common framework. For a state model, this is a useful architecture even if a simpler implementation is more transparent and reproducible.

Important cautions:

- A probability model trained on past development can predict where projects with similar economics tended to occur, but that relationship is not automatically a causal estimate of what a new law will do.
- A pro forma can mark many parcels feasible even when very few will redevelop; conversely, it can miss non-financial barriers such as fragmented ownership, financing, local process, or owner preferences.
- Expected units depend on calibrated construction costs, rents, land values, tax/operating assumptions, entitlement and construction timing, unit mix, and local zoning. Those inputs need provenance and sensitivity ranges.
- The displayed build-out is not automatically a five-year net-stock effect. The time window represented by the probability calibration, permit-to-completion lag, demolitions, and units that would have been built anyway must be reconciled to the Challenge outcome.
- A state-wide application would need a defensible sample or geospatial coverage across urban, suburban, and downstate markets. A large parcel dataset does not eliminate transfer uncertainty.
- If all scenarios are evaluated independently against fixed baseline prices, rents, labor, and construction capacity, adding the results can overstate the effect of a combined package. Greater supply can change prices, land bids, construction costs, and the next project’s profitability.

The LA policy-simulation work illustrates how the framework has been used: one report compares a baseline with six policy alternatives and combinations. Search-indexed text reports that some density/building-size changes individually increase expected units by more than 15%, that selected land-use changes combined raise expected units by about 43%, and that all six combined raise them by more than 70%. These figures are model outputs under that study’s assumptions, not measured effects or estimates transferable to Illinois.

### 2. Baseline and supply accounting

The baseline is not merely the first row in a scenario table. It defines what “additional” means. A useful baseline holds current policy constant while forecasting the same housing outcome, geography, and five-year period as the alternatives. Trend extrapolation, market-cycle scenarios, and parcel-level probability models are alternatives, not interchangeable validation sources.

For this Challenge, the output choice matters:

- **Permits** are timely and policy-sensitive but include projects that may not be completed, can reflect permit timing shifts, and generally do not net out demolitions.
- **Completions** better represent delivered homes but require a lag and permit-to-completion model; late five-year permits may not finish by the horizon.
- **Stock change** is closer to net supply but depends on consistent address/stock measurements and can include conversions, address-list updates, and other administrative changes.

The project’s existing baseline-methods review finds a material Illinois measurement issue: recent Address Count Listing (ACL) net changes exceed BPS permitted units, while ACS growth is closer to permit totals. This is not a reason to select whichever baseline makes a scenario look larger. It means baseline levels and “net” definitions should be displayed as a range or accounting bridge, and reform increments should be reported on a consistent basis. (See [Baseline Trend Methods](BASELINE_TREND_METHODS.md) and [Policy Scenario Comparison](POLICY_SCENARIO_COMPARISON.md).)

California’s Housing Element rules for “realistic development capacity” provide a relevant administrative standard: adjust nominal site capacity for local development trends, affordability, cumulative zoning constraints, infrastructure, and the realistic potential of nonvacant sites. This is more disciplined than counting every theoretically eligible parcel, but it is a compliance framework, not itself a causal five-year production model.

For a stronger baseline, the Challenge model should keep the components visible:

1. observed recent permits, completions, or stock changes;
2. any forecast or market-cycle adjustment;
3. conversion from permits to completions, if applicable;
4. demolitions and replacement construction, if estimating net units; and
5. measurement and coverage uncertainty.

### 3. Accessory Dwelling Units

ADU simulations generally combine an **eligibility/capacity screen** with an assumed or empirically benchmarked **take-up rate**. The first asks which lots could physically and legally host an ADU; the second asks how many owners will finance and complete one. The two should never be collapsed.

The Terner Center’s *Reaching California’s ADU Potential* is useful because it discusses market-feasible potential alongside observed permits, completions, construction cost, and homeowner financing. The available search extract reports a jump in California ADU permits from 5,911 in 2018 to 15,571 in 2019, and completions from 1,984 to 6,668. Those realized counts show that adoption can change quickly after multiple reforms, but they do not isolate the effect of one law or supply a direct Illinois take-up rate. These counts and method points are from its indexed summary and should be checked in the source before formal citation.

The 2026 MapCraft analysis *Upzoning for Opportunity* is another prospective capacity/feasibility example. The search-indexed report estimates market-feasible potential under existing ADU/SB 9 rules and a proposed low-rise multifamily policy, with sensitivity cases. It emphasizes that a large eligible capacity can be realized on a small share of all single-family parcels. That is a useful reminder to express capacity and likely redevelopment sites separately; the statewide totals are not observed production. The PDF was not accessible for a full read, so its reported quantities are not used here as calibrated benchmarks.

For the Challenge, the central ADU research lesson is to distinguish:

- legal eligibility under the benchmark (one detached or semi-detached ADU, at least 600 sq. ft., no additional parking);
- physical/financial feasibility after lot, existing-building, utility, and construction-cost constraints;
- owner take-up and financing;
- additionality (new home versus an existing informal unit becoming legal, or a project that would have happened anyway);
- permit-to-completion timing; and
- whether the completed unit becomes a long-term home rather than an office, short-term rental, or other use.

Existing ADU legalization evaluations are most useful for calibrating adoption curves, implementation design, and the distinction between permits and completions. The repository’s [ADU literature review](adu_lit_review.md) is explicit that much of its evidence was gathered from search summaries and secondary sources rather than full paper reads. That review should be treated as a leads list until each headline estimate is verified against the primary source.

### 4. Missing Middle / Gentle Density

The most directly relevant local modeling precedent found is Arlington County’s consultant analysis for its Missing Middle Housing Study. It compares representative housing forms and lot configurations, models costs and returns, and translates feasible alternatives into an annual production illustration. Search-indexed excerpts report a range of unviable project types as well as a projected 19–21 redeveloped lots and 94–108 units per year under one assumed mix. This is more informative than multiplying every formerly single-family lot by six: feasibility, unit mix, lot sizes, and turnover are made explicit.

But the annual production illustration still depends on assumptions about the share and type of lots redeveloped. Arlington’s local prices, land costs, unit sizes, code, target return, and approval process do not directly transfer to Illinois. Numerical details above are from its indexed summary, not a fresh verification.

Portland’s Residential Infill Project and Buildable Lands Inventory offer two complementary but distinct forms of evidence:

- The **Buildable Lands Inventory** estimates capacity under plans, zoning, site conditions, and market feasibility. It identifies likely redevelopment sites and can compare land-use scenarios. That is planning simulation, not a five-year causal estimate.
- The **Residential Infill Project** was evaluated after adoption. City material reports that 271 middle-housing units were permitted on 81 lots in the first year in affected zones, while 102 new detached houses were permitted. That is helpful for observed typology, units-per-site, and plausible uptake checks, but it bundles reform effects with market conditions and concurrent rule changes.

Accordingly, a Missing Middle scenario should separately state (a) the number/share of eligible sites, (b) the counterfactual rate at which they redevelop anyway, (c) the expected size of new projects versus the homes they replace, and (d) how much of any response is moved from other sites. Do not count maximum six-unit capacity as six additional homes per eligible lot.

### 5. Transit-Oriented Density

Transit-oriented simulations typically overlay a chosen transit-access rule on a zoning-capacity or parcel-feasibility model. Terner’s simulator defines one transit-upzoning scenario using parcels within a quarter mile of transit and combines higher density with changes to setbacks and parking. This demonstrates why a policy scenario must specify what “near transit” means and exactly which development standards change. Its distance and zoning assumptions are examples, not standards that Illinois should adopt automatically.

Auckland’s capacity assessments distinguish plan-enabled capacity from infrastructure-ready, financially feasible, and likely-to-be-realized capacity. Their scenario ranges are useful because they show that nominally enabled units can be abundant while infrastructure and market delivery remain binding. The assessments are regional planning exercises, not causal estimates of a five-year law’s effect.

Post-reform studies can inform timing and response but should not be presented as ex-ante simulations. The repo’s transit evidence review discusses Auckland and São Paulo permit responses that rose over several years, and New York evidence in which built floor area responded slowly and unevenly by neighborhood. These are calibration clues for a ramp and market heterogeneity—not a direct Illinois response function. That local review also records that the Auckland paper was read only for a figure, the São Paulo study was not read, and only the introduction and early section of the New York paper were read. The numbers should retain those caveats.

For the statewide scenario, transit eligibility should be tied to a transparent stop/corridor definition and tested at narrower and broader thresholds. Capacity effects should be isolated from transit accessibility effects, parking changes, and other policy levers. Outside the geography with direct evidence, use explicit transfer scenarios instead of implying a state-wide causal estimate.

### 6. Parking Requirement Reduction

The most directly analogous ex-ante parking study found is the 2025 Denver analysis by University of Denver researchers using the Terner Housing Policy Simulator. It varies economic conditions and assumptions about how much parking developers still provide when mandates are removed. A Terner Labs summary reports up to approximately 460 additional homes per year, or 13% above the study baseline, under a particular economic/parking case. This is not the observed effect of the Denver rule change; it is a conditional simulation result. And the repository’s parking-source tracker likewise does not record a full read.

The model-design contribution is important: zero legal minimum does **not** mean zero actual parking. The simulated effect depends on voluntary parking provision and whether required spaces currently:

1. consume land or building area that could hold housing; and/or
2. impose costs that make a project less feasible.

These are separate mechanisms. A robust scenario should model them separately, specify whether builders continue to provide parking (and how that varies by transit access or car dependence), and avoid assuming every removed space becomes a home. Evidence that a project supplies the legal minimum is suggestive but does not prove that parking constrained the project’s unit count.

The repo’s [parking research notes](parking_sources.md) provide a more detailed source-by-source assessment for the current Illinois prototype. They identify several weakly observed parameters—especially the share of projects where parking actually binds and the value of spaces that developers would forgo—so those should remain visible sensitivities.

### 7. Development Fee Reduction

Fee simulations commonly feed lower impact or development fees into project-level costs, then count projects that become feasible or gain financial margin. The Terner methodology includes fee categories and timing in a pro forma; its scenario library includes halving planning, building, environmental, and impact fees. This is a close mechanical match to the Challenge’s $50,000-per-unit starting value and 50% reduction, but the model’s local fee schedules and financial assumptions differ from the benchmark.

RAND’s 2026 report *Understanding How Impact Fees Shape Housing Development Feasibility and Local Fiscal Revenue* is a second relevant prospective analysis. Its public abstract/search summary says that a 25% fee reduction can make additional projects feasible in several California cities, with effects concentrated in higher-cost markets; it also models a fiscal-revenue offset over time. RAND’s page returned a 403 error during this review, so no methods, appendices, or detailed estimates were checked. Treat it as a lead and a qualitative confirmation that fee effects are heterogeneous—not as a coefficient or Illinois benchmark.

Fee reductions require more than multiplying the $25,000 saving by an assumed production elasticity. The conversion depends on:

- the fee actually applying to the marginal project and being paid per unit;
- the portion of the fee cut retained by developers versus capitalized into land prices;
- how close projects are to their feasibility threshold;
- whether the reform changes the number of projects, the size of projects, or both;
- whether lost revenue is replaced or infrastructure/service capacity changes; and
- whether the elasticity is estimated for development costs, land prices, home prices, or fees themselves.

An elasticity from observed home-price or construction-cost variation is not automatically the causal elasticity to a fee reduction. The repo’s [fee methods](fee_cut_elasticity_and_implementation.md) and [pass-through review](fee_varying_passthrough_plan.md) already make the transfer and pass-through assumptions explicit; the literature supports keeping those as separate sensitivities rather than disguising them in a single “fee elasticity.”

## What implementation studies can—and cannot—do for a simulator

Research on implemented reforms is often necessary because there are few clean ex-ante validations. It can provide:

- **Behavioral calibration:** observed take-up per eligible parcel or per existing home;
- **Timing:** how long permits, starts, and completions take to respond;
- **Project mix:** what building types and unit counts are actually delivered;
- **Design sensitivity:** whether parking, fees, discretionary approvals, or opt-outs appear to limit take-up; and
- **Backtesting:** whether a model built before the reform would have predicted the observed direction and rough magnitude.

It does not automatically supply a transferable policy effect. A before/after increase can also reflect market demand, interest rates, construction cycles, other simultaneous law changes, pandemic-era shifts, or better permit reporting. A comparison group can be contaminated by spillovers or concurrent reforms. A local increase can represent relocation from other sites rather than net statewide additions.

Use the evidence in layers:

1. **Direct ex-ante scenario analyses** to identify mechanisms and map policy choices into costs/capacity.
2. **Credible post-reform causal or quasi-experimental studies** to calibrate behavioral response where they identify a close analogue.
3. **Descriptive implementation data** to check uptake, mix, and lags.
4. **Expert or analyst assumptions** only for gaps, with clearly labeled low/central/high cases.

Do not treat layer 3 as if it were layer 2, or a capacity study in layer 1 as if it forecast completed units.

## Implications for the Illinois Challenge model

### Recommended modeling chain

For every scenario, maintain one baseline and pass the same statewide five-year outcome through this chain:

1. **Write a policy specification.** State exactly which rules change, where they apply, the effective date, and any exemptions or opt-outs. Keep benchmark definitions intact.
2. **Measure exposure.** Estimate eligible sites or projects and the share actually affected by the rule. Use statewide or market-stratified totals, not a false appearance of parcel-level precision.
3. **Estimate the direct mechanism.** Change allowable capacity, project cost, or both. Preserve interactions: parking changes can affect both cost and envelope; fee reductions can change feasibility without increasing legal capacity; zoning can change project size but not necessarily redevelopment probability.
4. **Convert feasibility to behavior.** Use observed rates, a probability model, or a clearly labeled assumed response. Document the source population and how it differs from Illinois.
5. **Add time.** Track annual permits/starts/completions through the five-year horizon. Apply any ramp and construction lag to individual years rather than applying a five-year average to all permits.
6. **Net out counterfactual and replacement activity.** Count only the difference from the baseline; account for homes that would have been built anyway and for demolitions/replacement at the same sites. Where relocation is unknown, show a separate statewide displacement sensitivity.
7. **Show uncertainty and limits.** Vary the assumptions that dominate each scenario, report ranges as scenario bounds rather than confidence intervals unless statistically estimated, and state what the model cannot tell a policymaker.

### Shared quality checks

- **Separate observed, estimated, and assumed inputs.** Preserve data provenance and source-read status beside the assumption, not only in a bibliography.
- **Use common output definitions.** Compare like with like: permits to permits, completions to completions, or net stock to net stock. Avoid ranking scenarios whose five-year windows or outcome stages differ.
- **Reconcile the baseline first.** Show gross permits, completion conversion, removals, and stock-based checks separately where data allow. The current Illinois ACL/BPS/ACS discrepancy is large enough that baseline uncertainty can dominate small scenario effects.
- **Check for double counting.** ADU, parking, transit, missing-middle, and fee reforms can affect the same site and project. Isolated scenario results are not additive. A combined package requires a joint run with overlaps and interacting constraints handled explicitly.
- **Distinguish uncertainty types.** Statistical error, parameter uncertainty, policy-design uncertainty, transferability to Illinois, and baseline measurement error are not one interval. Label which one each sensitivity addresses.
- **Test the scale of the response.** Compare predicted annual completions with observed statewide production, construction capacity, and the size of the eligible market. If the scenario implies a large statewide rise, include labor, materials, infrastructure, land, and price feedback as limitations or explicit model components.
- **Keep the model reproducible.** Favor public inputs, documented transformations, and a small set of inspectable equations over a black-box parcel engine. If a proprietary input is used, state the access and replication limits.

### Priority research gaps

1. **Common statewide baseline and net-supply accounting.** Resolve the gap between ACL stock change, ACS estimates, and BPS permits before interpreting small scenario deltas.
2. **Illinois-calibrated delivery timing.** Estimate or bound the conversion from additional permits to five-year completions by housing type, especially for reforms whose permit response is delayed.
3. **Market heterogeneity.** Separate Chicago, collar/suburban, and downstate conditions where support permits. A single statewide average can conceal both market-feasible and nonresponsive areas.
4. **Additionality and displacement.** Measure how much construction would occur in the absence of reform and whether treated-site growth replaces construction elsewhere.
5. **Model validation.** Where data permit, withhold a known period or jurisdiction, predict it using only earlier information, and compare the scenario model’s baseline and response to observed results. A successful backtest is supporting evidence, not proof of causal policy effect.
6. **Interacting reforms.** Test combined scenarios only after estimating isolated mechanisms; otherwise the same saved cost, parking area, or redevelopment site may be credited more than once.

## Selected sources and verification status

“Search summary only” means the primary report was not verified beyond an indexed snippet. These are research leads and evidence statements, not endorsements.

| Source | Why it is relevant | What was checked for this review |
|---|---|---|
| [Terner Labs, Terner Housing Policy Simulator: Full Methodology](https://www.ternerlabs.org/terner-housing-policy-simulator-full-methodology), methodology stated current October 2026 | Integrated zoning, project economics, development probability, and policy toggles | Page overview and the beginning of the building-envelope section fetched; later modules and the probability method were supplemented with indexed excerpts. **Not a full-page read.** |
| [Terner Center and Terner Labs, *Modeling New Housing Supply in Los Angeles* (October 2022)](https://ternercenter.berkeley.edu/wp-content/uploads/2022/10/Dashboard-Brief-Final.pdf) | Baseline, six policy scenarios, and combined-policy simulations | Search-indexed report excerpts only. |
| [Terner Labs, *Examining Relationships Between Eliminating Parking Minimums and New Housing Construction Using a Terner Housing Simulator Tool* (August 2025)](https://www.law.du.edu/sites/default/files/2025-07/Examining%20Relationships%20between%20Eliminating%20Parking%20Minimums%20and%20New%20Housing%20Construction%20Using%20a%20Terner%20Housing%20Simulator%20Tool%20-%20August%202025%20r2.pdf) and [Terner summary](https://www.ternerlabs.org/blog/simulator-insights-help-denver-change-its-parking-rules-for-more-housing) | Ex-ante parking policy simulation with alternative economic and voluntary-parking assumptions | Terner blog page read; whitepaper headline and assumptions from indexed extracts. |
| [Terner Center, *Reaching California’s ADU Potential: Progress to Date and the Need for ADU Finance* (2020)](https://ternercenter.berkeley.edu/wp-content/uploads/pdfs/Reaching_Californias_ADU_Potential_2020.pdf) | Feasibility, observed uptake, cost, and finance for ADUs | Indexed excerpts and repository review notes only. |
| [MapCraft, *Upzoning for Opportunity: Evaluating Feasibility of Low-Rise Multifamily in California’s High-Resource Single-Family Neighborhoods*](https://escholarship.org/content/qt2sg9b1sj/qt2sg9b1sj.pdf) | Prospective market-feasible capacity under alternative zoning | Search-indexed summary only; PDF fetch failed. **Report not read.** |
| [Arlington County consultant analysis, *Consultant Analysis of Missing Middle Housing Alternatives*](https://www.arlingtonva.us/files/sharedassets/public/v/1/housing/documents/missing-middle/mmhs_consultantanalysis_2022-04-28.pdf) | Representative-project Missing Middle feasibility and annual production illustration | Indexed excerpts only. |
| [Portland, Buildable Lands Inventory overview](https://www.portland.gov/bps/planning/bli/about) | Capacity, site feasibility, development constraints, and alternative growth scenarios | Search-indexed city-page summary. **Full report not read.** |
| [Portland, Residential Infill Project first-year results](https://www.portland.gov/bps/planning/rip/news/2023/7/5/new-study-shows-promising-housing-production-results-residential) | Post-adoption implementation check for middle housing types and site yields | Official city page search extract; used only as observed implementation evidence, not as a causal estimate. |
| [RAND, *Understanding How Impact Fees Shape Housing Development Feasibility and Local Fiscal Revenue* (2026)](https://www.rand.org/pubs/research_reports/RRA4698-1.html) | Prospective fee-reduction scenarios and fiscal consequences | RAND page returned HTTP 403; only search-indexed abstract summary was available. **Report and methods not read.** |
| [California HCD, Realistic Development Capacity](https://www.hcd.ca.gov/housing-element/building-blocks/sites-zoning/development-capacity) | Standard for adjusting theoretical zoning capacity for development trends and constraints | Search-indexed official page summary. **Full guidance not read in this review.** |
| [Auckland Council, Housing and Business Development Capacity Assessment](https://knowledgeauckland.org.nz/publications/housing-and-business-development-capacity-assessment-for-the-auckland-region-national-policy-statement-on-urban-development-2020/) | Capacity versus infrastructure-ready, feasible, and likely-realized supply | Search-indexed summary only. **Full assessment not read.** |
| [Song, *Unpacking Housing Supply Constraints: Zoning Regulations and Hidden Barriers*](https://jaeheesong.com/assets/papers/zoning_mapc.pdf) | Structural counterfactuals for development costs and minimum lot sizes | PDF endpoint returned raw binary rather than readable text; findings were taken from indexed excerpts. **Paper not read.** |
| [Greenaway-McGrevy and Phillips, Auckland upzoning study](https://cowles.yale.edu/sites/default/files/2024-02/p1863.pdf) | Post-reform permit timing and response to Auckland’s upzoning | Project’s [transit timing review](transit_response_timing.md) notes figure-based reading; |
| [Anagol, Ferreira, and Rexer, São Paulo zoning reform study, NBER Working Paper 29440](https://www.nber.org/papers/w29440) | Post-reform permit timing and urban-market response | Project review notes the paper itself was not read; reported results came from a secondary chart/thread. **Do not use as a verified calibration without checking the paper.** |
| [Rollet, New York City rezoning study (2025)](https://vrollet.github.io/files/city_structure.pdf) | Slow, heterogeneous built-floor-area response after rezoning | Project review records reading the introduction and early section only; **model sections not read.** |

## Repository material to consult alongside this review

- [Participant Handbook](../project%20rules/Participant%20Handbook.md) and [Challenge Specification](CHALLENGE_SPEC.md): controlling scenario definitions and five-year requirements.
- [Model & Assumptions Overview](MODEL_AND_ASSUMPTIONS.md): current model mechanics and evidence classifications.
- [Policy Scenario Comparison](POLICY_SCENARIO_COMPARISON.md): current statewide results and limitations.
- [Baseline Trend Methods](BASELINE_TREND_METHODS.md): baseline measurement and gross/net accounting.
- [ADU literature review](adu_lit_review.md), [Missing Middle feasibility](missing_middle_feasibility.md), [Transit policy and evidence](transit_policy_and_evidence.md), [Transit response timing](transit_response_timing.md), [Parking sources](parking_sources.md), and [Fee elasticity and implementation](fee_cut_elasticity_and_implementation.md): deeper scenario-specific research notes.
