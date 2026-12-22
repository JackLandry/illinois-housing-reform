# Abandoned improvement ideas

Ideas that were tried and dropped. Check here before starting on an improvement, so the same ground is not covered twice.

This differs from [deferred work](DEFERRED.md), which is work still meant to be done later.

## Fees: borrow the ADU ramp for the fee cut's timing

**Considered:** December 17, 2026. **Do not revisit.**

- **Idea.** Give the fee cut the ADU model's ramp (42.5% and 89.5% of full pace in years one and two, from Raleigh and Durham ADU permits).
- **Why dropped.** It comes from a different policy and a different kind of builder (homeowners adding a unit). The fee ramp should come from the housing supply literature behind the fee elasticities. The chosen ramp, from Mayer and Somerville (2000), happens to be almost the same (42%, 96%), but for a reason that fits the policy ([fee timing](fee_cut_elasticity_and_implementation.md#how-fast-builders-respond)).

## Fees and transit: one shared ramp for every reform

**Considered:** December 17, 2026. **Do not revisit** unless evidence shows cost cuts and upzonings respond at the same speed.

- **Idea.** Put transit, parking and fees on the same ramp (for example transit's straight line from zero), as the [outcome plan](outcome_definitions_plan.md) first proposed, so the comparison is "fair".
- **Why dropped.** The reforms work differently. A cost cut can be used by a project already near feasibility; an upzoning needs new sites and designs. The evidence matches: metro permits respond to price changes within about six quarters (Mayer and Somerville), while permits after upzonings in Auckland and São Paulo barely move in year one. One shared ramp would understate fees or overstate transit. Each model shows full pace from day one and slower cases instead.

## Parking: use census characteristics to place new homes inside a town

**Tried:** December 16, 2026. **Do not revisit.**

- **Idea.** Address growth may be vacant homes returning to the list in lower-income areas and new units in higher-income areas. American Community Survey characteristics (income, vacancy and others) might then place a town's new homes better than address growth alone.
- **What we found.** Address growth does track permits better in high-income areas. But no version placed apartments better. In Chicago, the current method put 58% of 5+ unit homes in the right tract, against 40-56% for the alternatives.
- **Why dropped.** It did not help for the homes that drive the parking result, and better placement has little room to move that result.
- **Details.** [Parking model explanation](parking_model_explained.md#could-census-characteristics-do-better-tested-2026-12-16); code in [`test_placement_acs.R`](../prototypes/parking_il/test_placement_acs.R).

## App: other designs for the ADU "how often" control

**Considered:** December 16, 2026. **Do not revisit** unless testing with readers shows the slider fails.

- **Choice of model fits** (central, one common rate, without Bend, without Minneapolis). Dropped: a reader cannot judge a statistical choice or what removing a city does to an average. The fits remain in the [model report](../prototypes/adu_uptake_benchmarks/output/challenge_multilevel.md).
- **Pick one comparison city.** Passed over for a slider, which also allows rates between cities.
- **No control, only the evidence.** Passed over because readers could not test the largest uncertainty.

## ADU model: Evanston as a seventh place

**Tested:** December 16, 2026 (a temporary fit, not saved in the repository). **Revisit only** if Evanston records with issue dates and work descriptions arrive.

- **Idea.** Add Evanston's 28 single-family ADUs (2021-25) to the multilevel fit as a second Illinois place.
- **What we found.** Five-year permits rose from 2,771 to 2,834 (about 2%), and finished ADUs from 1,916 to 1,960. The test used citywide neighborhood traits and treated every year as the later pace.
- **Why dropped.** Small change, and the portal records do not separate application from issue dates or describe the work. Evanston still informs the deduction for ADUs expected under current law.

## Completions: national completions-to-permits ratio as the share ever built

**Replaced:** December 17, 2026. **Do not revisit** as the main estimate; it remains a low sensitivity.

- **Idea.** Take the share of permitted homes that get built from FRED: national completions divided by permits, 2010-24 (98.6% single-family, 83.9% for apartments, lagged two years).
- **Why dropped.** It divides two totals instead of following permits, drifts with the building cycle, and counts homes built where no permit is needed. Chicago's permit records follow each project to its status: 97.7% of single-family, 93.2% of 2-4 unit and 96.6% of 5+ unit homes permitted in 2016-2020 were built ([Chicago estimate](../prototypes/completion_timing/output/chicago_ever_built.md)).
- **Also tried earlier:** following California permits to their certificates of occupancy in the state's annual reports. Only 22-52% of homes could be matched, so it was not usable ([validation](permit_to_completion_validation.md)).

## Market environment: an ADU elasticity from California

**Tried:** December 17, 2026. **Revisit only** with a source where ADU rules stayed fixed through a building cycle.

- **Idea.** Measure how much ADU permits move when other building moves, and use that to scale ADUs under each market preset, instead of assuming they track single-family building.
- **What we found.** In California's Annual Progress Reports (Table A2, 2018–2025, read), ADU permits rose 23% from 2022 to 2024 while other permits fell 18%. Across 151 cities and counties, ADUs moved about 0.12% for each 1% change in other building (0.03 to 0.21 across year pairs and size cut-offs).
- **Why dropped.** California loosened ADU rules repeatedly over the same years, so the statewide series mixes policy with the market. The cross-jurisdiction slope is attenuated by lumpy apartment permits and differing local ADU programs, and it rests on one state and mostly one episode. The presets instead state the ADU link as an assumption (ADUs scale with single-family building).
- **Details.** Code and outputs kept in [`ca_adu_cycle_check.R`](../prototypes/market_environment/ca_adu_cycle_check.R) and `prototypes/market_environment/output/ca_adu_*.csv`; not used by any result.

