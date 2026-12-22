# Deferred Work

Items we have decided to postpone. Each says why it matters and what it would build on, so it can be picked up later. All modeled and deferred scenarios are scoped against the saved [Participant Handbook](../project%20rules/Participant%20Handbook.md) (5-year statewide Illinois horizon relative to baseline, transparent assumptions, sensitivity ranges, and explicit limits).

## Reassess the central fee permit-response ramp

*Deferred 2026-12-21.*

The fee model already reports two slower timing sensitivities derived from Caldera and Johansson (2011). Revisit whether those or other literature should replace Mayer and Somerville (2000) as the central permit-response ramp, once evidence more directly comparable to fee changes and permit issuance is available. The existing studies measure price responses or residential investment, not the causal timing of permits after a fee cut; the Caldera-based conversions also require assumptions. Until this review, keep the current six-quarter central ramp and retain the alternative cases as sensitivities. See [the fee timing discussion](fee_cut_elasticity_and_implementation.md#how-fast-builders-respond).

## Estimate missing middle using the TOD parcel and block models

Reuse the Cook County assessor joins, redevelopment measures, geographic holdouts and statewide block projection in `prototypes/tod_il/`. Include single-family-only sites beyond transit areas. Estimate redevelopment and unit counts separately for comparable sites allowing two to six homes. Check how well those estimates predict construction in held-out neighborhoods. Report permits and net additions separately, subtracting demolished homes from replacement units for the latter. A duplex replacing one house adds one home.

## Refine apartment and small-building values for the fee model

**December 15, 2026.** The [Illinois fee model](../prototypes/fees_il/README.md) now includes 2+ unit buildings and projects units. Separate 2–4 unit budgets, condominium sales, local fee schedules and validation against actual new rental projects remain open. The original scoping notes follow.

*Added 2026-11-11.*

**What.** The Illinois cost-gap prototype (`prototypes/cost_gap_il/`) prices only a detached 2,000 sq ft single-family house and weights results by detached homes. Extend it to other housing types: 2–4 unit buildings, small apartments, and 5+ unit multifamily.

**Why it matters.**
- Per-unit fees are a larger share of cost for small units, and apartments have different cost structures (elevators, structured parking, financing). The single-family price-to-cost ratio cannot say whether a fee cut unlocks apartment buildings.
- The same multifamily feasibility test would serve the Missing Middle and Transit-Oriented Density scenarios.
- The baseline for total housing production needs multifamily, since Illinois permits are weighted toward 5+ unit buildings in the Chicago area.

**Starting points already in the repo.**
- ACS B25024 (units in structure) is loaded in `cost_gap.R`, but only the 1-unit detached column is used.
- BPS permit files split permits by 1, 2, 3–4 and 5+ units, and could calibrate an observed baseline by structure type.
- Cook County Assessor multi-family characteristics (`x54s-btds`) is a download candidate in `docs/DATA_PROVENANCE.md`.

**Open design questions.**
- Cost per sq ft, rents or values, and fee share for each housing type.
- How to price multifamily in a tract (a pro forma, rather than the single-family price-to-cost ratio).
- Whether to model fees by category and by municipality.

**Related fixes to the single-family fee model (not deferred, do these first).**
- The `cost_cut` in `mppc` is subtracted before the margin gross-up, so a $25k cut lowers cost by about $32k.
- The fee model now estimates counts from baseline permits. It uses changes in feasibility as a separate check.

## Macro-environment overlay for all scenarios

*Added 2026-11-13.*

**Update 2026-12-17.** A simpler version is planned in [market_environment_plan.md](market_environment_plan.md): presets from Illinois's own five-year permit history, applied proportionally by building type, with ADUs assumed to track single-family building. Implemented in [`prototypes/market_environment/`](../prototypes/market_environment/README.md). The rate-driven overlay below stays deferred; that plan (section 9) says why.

**What.** A single set of macro inputs (interest rates first, then construction cost inflation, home price or rent growth, cap rates, and perhaps a recession or credit-tightness switch) that shifts the baseline and every policy scenario together. Users could ask "does the fee cut still matter at 8% mortgage rates?"

**Why it matters.**
- Policy effects depend on the environment. A fee cut that moves many projects across the feasibility line when margins are thin does little when projects clear easily or when nothing can pencil.
- Scenario comparisons should hold the environment fixed, and a user should be able to vary it to see how robust the ranking is.
- It also gives the five-year horizon a reasonable way to handle uncertainty, such as a path of rates rather than one number.

**Starting points already in the repo.**
- `prototypes/fee_proforma/assumptions.yml` has financing carry folded into a soft-cost share and a required yield on cost. Both should be derived from the rate instead.
- `prototypes/cost_gap_il/assumptions.yml` has financing as a fixed 1.5% of price, plus the price and cost levels that the overlay would scale.
- The ADU and tract models are calibrated on California's 2016–2025 experience, which spans very different rate environments. The year effects absorb that, so an overlay needs a way to separate the macro part from the policy part.

**Open design questions.**
- Which channels: borrowing cost on construction loans, mortgage rates (demand and prices), required returns on rentals, input costs, or all of them.
- One shared "environment" object that every scenario reads, rather than per-scenario copies of the same assumption.
- How to calibrate the sensitivity to rates (from permit history against rates, or from pro forma mechanics alone).
- Whether to present it as named presets (low, current, high rates) or a free slider in the interactive tool.

## Supply feedback: new housing lowers prices and rents, so fewer projects pencil

The fee and parking models now include statewide price feedback. Local markets and interactions across policies remain open.

*Added 2026-11-13.*

**What.** Model the market feedback from the new housing itself. The other central estimates hold prices and rents fixed, but if a reform produces many new homes, local prices and rents fall (or grow more slowly). That shrinks the gap between price and cost, so fewer of the marginal projects pencil, and the realized response is smaller than a fixed-price model predicts. Add an iteration (or equilibrium) step: new supply, then lower price or rent, then a new feasibility test, until the response settles.

**Why it matters.**
- Fixed prices overstate the long-run effect of fee cuts, upzoning and ADU or Missing Middle reforms, especially over the five-year horizon and in places where many reforms land at once (statewide policies hit every tract together).
- It is the same mechanism that makes housing more affordable, so it is a result as well as a correction: the price drop is part of what the policy is for.
- It makes scenarios interact. Stacking two reforms adds less than the sum of the two run separately, since the second faces lower prices.

**Starting points already in the repo.**
- The price-to-cost ratio in `prototypes/cost_gap_il/` and the required yield on cost in `prototypes/fee_proforma/assumptions.yml` are the feasibility tests that prices would feed back into.
- Tract-level baseline units and the ADU and tract uptake models give the supply response to feed in.
- The macro overlay (above) would hold the environment fixed while this feedback moves prices within it.

**Open design questions.**
- The price elasticity of housing prices and rents to new supply, and at what geography (tract, municipality, metro area). Literature estimates vary; spillover across tracts and to nearby municipalities matters.
- Filtering and migration: new units may draw households from elsewhere, which dampens the local price effect and adds demand.
- Whether to iterate to a fixed point or apply one round of adjustment per year of the horizon.
- Calibration: the California ADU and tract models already embed some of this feedback in their estimates (reforms were adopted at roughly the same time as price changes), so the feedback has to be separated from the policy effect to avoid double counting.

## Remaining transit-frequency refinements

*Added 2026-11-11. The GTFS build itself is done: [`prototypes/transit_frequency_il`](../prototypes/transit_frequency_il/README.md) replaces SLD D4C with stop- and block-group-level peak frequency from current schedules.*

**Still open.**
- **Stale feeds:** Quad Cities MetroLINK (June 2026; the agency site is behind Cloudflare, so fetch by hand), Macomb (ends Aug 2026), and Rockford and Madison County Transit, whose current feeds have no service on the reference date. Ask the agencies for current files. South Central IL was refreshed 2026-12-14 and is current.
- **Feeds added 2026-12-14:** Quincy, Danville and Kankakee (River Valley Metro) now have feeds; no fixed-route system is known to lack a public feed. Amtrak is excluded from the Act footprint by choice.
- **The "major transit stop" rule:** for the People Over Parking Act footprint it now follows the RTA/NITA mapping (see `prototypes/parking_demand/README.md`): a 15-minute interval in any single peak hour (AM 6-9, PM 3-6) on one route, or combined across routes only over 1+ mile of overlap; rail stations always qualify. Still open for the TOD scenario:
  - Whether TOD should use the Act's definition or a stricter one.
  - Whether the two directions are combined (the Act footprint reports both readings, strict and loose).
- **Robustness:** a second weekday or a full service week; delivered rather than scheduled service (NTD).

## Parking minimums: binding test and spillover flags

Design in `docs/parking_minimum_binding_design.md`. Two separate questions: does the minimum constrain the developer (lot size vs. required spaces), and what happens to street parking once it is removed (car ownership plus legality of overnight on-street parking). Needs a parcel-free lot-size proxy for Illinois (SLD density, footprints, CA-parcel calibration; ACS `ACR` is too coarse) and a municipal-code flag for overnight street parking.

## Model new single-family homes built with an ADU

*Added 2026-11-13. Updated 2026-12-15: paired new-house ADU rates now cover Portland (`17.5%`), Raleigh (`1.0%`), Seattle (`61.2%`), Minneapolis (`1.9%`), Durham (`0.9%`), Bend (`2.0%`), and California (`3.6%`) in [the summary](../prototypes/adu_uptake_benchmarks/output/new_home_adu_summary.md). Not yet in the Illinois estimates.*

**What.** Model "new single-family house plus ADU on the same lot" as its own pathway. The current ADU uptake models treat ADUs as additions to existing homes (ADUs as a share of existing single-family stock). Some ADUs are instead built together with a new house, and their response to reforms may differ: the lot is already being developed, so fees, parking and setback rules enter the decision of one project rather than a retrofit.

**What the California data show.** Checked 2026-11-13 using HCD Annual Progress Reports Table A2 (`data/raw/hcd_apr/tablea2.csv`), matching ADU and single-family detached (SFD) permits on jurisdiction and APN, permit years 2018–2025, within one year of each other.

| Permit year | New SFD parcels with an ADU, same year | Share of new SFD | ADUs on a parcel with a new SFD | Share of ADUs |
|---|---|---|---|---|
| 2018 | 322 | 0.9% | 342 | 3.8% |
| 2020 | 554 | 1.6% | 602 | 4.8% |
| 2022 | 1,199 | 3.5% | 1,351 | 5.6% |
| 2024 | 1,608 | 5.4% | 1,767 | 6.6% |
| 2025 | 2,228 | 7.8% | 2,322 | 8.3% |

- So it is a real but small pathway: roughly 4–8% of ADUs, and a growing share of new houses (under 1% in 2018 to about 8% in 2025).
- These are probably lower bounds, but the coverage gap is smaller than first stated. APR SFD rows with a permit date and APN equal 63–84% of BPS single-family permits per year (falling to 63% in 2024–25). Distinct parcels are only 49–60% of BPS because many rows share an APN (subdivision lots, 87,699 extra rows in 25,822 parcel-years) or carry a placeholder APN (about 3% of SFD rows: "N/A", "Pending", "0", "TBD"). Missing APNs are not the problem (0.2% of rows blank), and normalizing APN punctuation adds only about 1% more matches.
- APR rows do carry unit counts (the sum of the `BP_*` income columns). 99.2% of SFD rows are 1 unit; 2,833 rows are multi-unit batches (up to 343, e.g. Manteca 262 units on one APN). Summing units instead of rows gives 64–90% of BPS (84% in 2018, 64% in 2025), so batch rows explain little of the gap. A batch row also cannot be matched to an ADU by APN.
- Checked and not a big factor: placeholder APNs produced only 64 of the 9,393 matches. Not checked: ADUs recorded inside the house permit, and whether the declining 2024–25 coverage is late reporting.
- Some large builders' jurisdictions show almost no ADUs in the APR (Irvine 15 against 7,350 SFD rows, Roseville 143 against 9,184), consistent with ADU records being sparse where subdivisions share APNs.

**California vs Illinois new single-family construction** (BPS state annual files, 1-unit permits, `data/raw/bps/state/st{year}a.txt`):

| Year | California | Illinois | CA / IL |
|---|---|---|---|
| 2018 | 58,831 | 10,041 | 5.9 |
| 2019 | 58,575 | 8,745 | 6.7 |
| 2020 | 59,043 | 9,237 | 6.4 |
| 2021 | 65,890 | 10,937 | 6.0 |
| 2022 | 63,628 | 9,765 | 6.5 |
| 2023 | 58,534 | 9,554 | 6.1 |
| 2024 | 61,143 | 10,326 | 5.9 |
| 2025 | 57,739 | 10,821 | 5.3 |

- California issues about 6 times as many single-family permits as Illinois. California has about 3 times the population (roughly 39M vs 12.5M, approximate), so per person it permits about twice as many new houses. Illinois single-family permitting has been flat at about 9–11k a year.
- The ratio is the reason this matters for Illinois: a pathway that is 5–8% of California ADUs is attached to a pool of new houses twice as large per person. With about 10k new Illinois houses a year, even a California-sized attach rate (up to about 8%) would be a few hundred ADUs a year, small next to the retrofit pathway, unless Illinois reforms (for example allowing ADUs by right) raise the attach rate.
- In absolute terms California's 5+ unit permits were 36–53k a year against 6–10k in Illinois (about the same ratio as single-family, roughly 5.5 times).

**New permits by structure type, 2018–2025 total units (BPS state annual).**

| | 1-unit | 2-unit | 3–4 unit | 5+ unit | Total | % 1-unit | % 2–4 | % 5+ |
|---|---|---|---|---|---|---|---|---|
| California | 483,383 | 21,402 | 12,496 | 369,870 | 887,151 | 54.5% | 3.8% | 41.7% |
| Illinois | 79,426 | 3,900 | 6,185 | 66,528 | 156,039 | 50.9% | 6.5% | 42.6% |

- The mix is similar: about half of permitted units are single-family and about 42% are in 5+ unit buildings in both states. Illinois has a larger 2–4 unit share (6.5% vs 3.8%), which is mostly the Chicago area.
- Illinois's multifamily share is volatile: 5+ unit permits fell from 10.5k (2019) to 6.0k (2023), so its single-family share swung between 43% and 58%. California's range is narrower (52–60%).
- 2–4 unit buildings are 4–8% of units in both states, which is why they matter for the Missing Middle scenario even though they are a small pool.

**Starting points already in the repo.**
- `data/raw/hcd_apr/tablea2.csv` (APN, `UNIT_CAT`, permit dates) and the ADU panel in `prototypes/adu_uptake_ca/`.
- BPS state, county and place files for the single-family baseline in each tract's municipality.

**Open design questions.**
- Whether the attach rate is a function of the same drivers as retrofit ADUs (fees, parking, lot size), or mostly a function of builder and market conditions.
- How to avoid double counting with the existing ADU uptake model, which calibrates on all ADUs including these.
- Better matching: normalize APN formats, link by address, and use CA parcel data (training only; Illinois predictions must stay parcel-free).
- Illinois has no ADU permit record to calibrate an attach rate, so it would borrow California's rate.

## Fee cut: who gains and loses among existing owners

*Added 2026-12-15.*

**What.** Add an incidence table to the [Illinois fee model](../prototypes/fees_il/README.md) showing what a fee cut does to people who already own homes or building sites. None of this is in the model's published output yet.

**Why it matters.** The [Participant Handbook](../project%20rules/Participant%20Handbook.md) asks each scenario to show what drives the change and what the model cannot tell policymakers. A fee cut that adds supply lowers the value of existing homes, a cost that the housing count does not show.

**Three channels, kept separate.**
1. **Existing homes.** Change in value = (price ratio − 1) × value of existing homes. The current price test gives about −0.25% statewide with demand elasticity 1 (assumed). Rough values from ACS tract median value × unit counts (estimated, and tracts with no median are omitted): about −$2.3 billion on $919 billion of single-family homes (rented houses included), −$4.0 billion on $1.6 trillion of all housing, about $600 on a $245,000 home. Test demand elasticity 0.5 and 2; at 0.5 the loss roughly doubles (not run). This is a transfer to later buyers and renters, so it is not subtracted from the $25,000 per new home.
2. **Replacement taxes.** The benchmark loses $1.9 billion in fee receipts. If property taxes replace it, existing owners pay some or all of it.
3. **Building-site owners.** *Partly done December 15, 2026:* the fee model now estimates the share by area and reports about $1.3 billion of the baseline saving as not reaching builders. The uniform version follows. Give landowners an assumed share θ of the $25,000, leaving 1 − θ as the building incentive. At θ = 50%, landowners gain about $1.2 billion on baseline units and net additions fall from 19,387 to 9,424 (the existing 50% effective-share run). A stress test only: the supply elasticity may already include some land price adjustment.

**A much larger comparison.** [Ihlanfeldt and Shaughnessy](https://cosspp.fsu.edu/dmi/wp-content/uploads/sites/8/2020/09/07.2002-An-Empirical-Investigation-of-the-Effects-of-Impact-Fees-on-Housing-and-Land-Markets1.pdf) (Dade County; theory, results sections and published abstract read, not the whole paper) associate $1 of fees with about $1.60 higher prices for new and existing homes. Applied to $25,000 across 3.3 million single-family homes, that is roughly $130 billion. It is a local estimate where buyers can move between towns and expected property taxes change, so do not use it as the statewide central case.

**Open design questions.**
- Split owner-occupied from rented homes using ACS tenure.
- Whether local price effects near new construction can be estimated at all.
