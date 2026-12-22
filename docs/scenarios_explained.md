# Every scenario, explained from scratch

*Updated 2026-12-21 for readers with no background in housing or modeling. The baseline uses the observed 2021–2025 building pace and the illustrative forecast window is 2027–2031. Technical details and current figures are in the linked model results.*

*Some sources were used only through summaries or copies: the state parking law (official summaries), local parking codes (search summaries), Chicago's zoning limits (a third-party copy, not the official text), and some of the studies behind the fee and parking numbers. See [parking sources](parking_sources.md) and the [fee evidence review](fee_cut_elasticity_and_implementation.md).*

**Contents:** [The basics](#the-basics) · [Results](#results-side-by-side) · [Baseline](#baseline-under-current-law) · [Homes near transit](#1-denser-homes-near-transit) · [Backyard homes](#2-backyard-homes-adus) · [Parking](#3-ending-parking-requirements) · [Fees](#4-cutting-development-fees) · [Missing middle](#5-duplexes-to-six-flats-missing-middle)

## The basics

The [Illinois Housing Challenge](../project%20rules/Participant%20Handbook.md) asks: if Illinois changed a housing law, how many more homes would it get over five years than with no change?

| Term | Meaning |
|---|---|
| **Zoning** | Local law on what can be built on each piece of land |
| **By right** | Allowed under the existing rules, with no special approval |
| **Permit** | Official permission to build. Some permitted homes are never finished |
| **Baseline** | What we expect with no reform |
| **Net homes** | New homes minus existing homes torn down for them |
| **Finished homes** | Net homes completed by the end of year five: what each reform adds to the housing stock. **This is the result we compare** |
| **Census tract** | A neighborhood-sized area, often about 4,000 people |

**Every model has the same problem.** The reform has not happened in Illinois, so nobody can observe its effect. Each model borrows evidence from somewhere else and assumes Illinois would respond in a similar way. That borrowing is usually the weakest part.

We mark inputs as **observed** (counted), **estimated** (calculated from data) or **assumed** (a judgment).

## Results side by side

Each reform is measured as **net homes finished by the end of year five**: homes completed because of the reform, minus existing homes torn down for them. That is what the reform adds to the places people can live. Homes permitted are shown too, because permits are the best-recorded step and show the eventual size of the effect; some permitted homes finish after year five, and a few never do. Both are compared with the baseline counted the same way. [What we count](MODEL_AND_ASSUMPTIONS.md#what-we-count) explains why; [from permits to finished homes](permits_completions_demolitions.md) shows how each model gets there; the [outcome summary](../prototypes/outcomes_il/output/summary.md) has the calculation.

| Reform | Net homes finished by year five | Range tested | Above baseline | Net homes permitted | Borrowed evidence |
|---|---:|---:|---:|---:|---|
| Halving fees | **7,600** | 4,300 to 11,000 | 8.9% | 10,639 | Census permits and regional estimates of how builders respond to prices; timing from 44 US metros |
| Duplexes to six-flats (Missing Middle) | **5,500** | 900 to 15,100 | 6.4% | 14,266 | Chicago activity rates scaled by local profitability; costs from other regions |
| Near transit, about 4-5 stories | **3,400** | 1,400 to 8,400 | 4.0% | 7,124 | Chicago lots under different zoning; timing from Auckland and São Paulo |
| Backyard homes (ADUs) | **4,300** | 1,800 to 10,500 | 5.1% | 6,269 | 305 markets across seven states |
| Ending parking requirements | **31** | 8 to 100 | 0.04% | 49 | Seven cities that cut requirements |

Cautions:

- **Adding these up is a rough guide, not an estimate.** Each reform was run alone, against the same no-reform baseline, and we did not model how they interact. See [the combined-reform section](#what-several-reforms-would-do-together) below.
- **Every reform starts slowly, at different speeds.** Fee cuts reach full pace in about a year and a half, because a cheaper project can go ahead on land the builder already has. Zoning changes near transit take about five years, because builders need new sites and designs. Backyard homes take about two. These speeds are borrowed from other places and are uncertain.
- **The ranges are not confidence intervals.** Each shows what happens when that reform's main assumption changes, or its main two for Missing Middle, transit and parking. Construction timing stays fixed, and slower timing would lower the results. None covers every uncertainty.
- **Do not rank reforms on the middle numbers alone.** The fee result rests on a fee set by the Challenge, not measured in Illinois.

**What if the market changes?** Every number above assumes Illinois keeps building at today's pace. If the next five years looked like the 2009–13 slump instead, Illinois would build about a third fewer homes, and roughly half as many apartments. The reforms that work through new apartments shrink the most: transit density would add about 1,800 finished homes instead of 3,400, and halving fees about 4,900 instead of 7,600. Backyard homes and Missing Middle would fall less (4,300 to 3,400 and 5,500 to 4,300), but only because we assume they move with single-family building, which swings less. Fees lead in all four markets. Transit finishes more homes than backyard homes only in the multifamily boom. The [market-environment summary](../prototypes/market_environment/output/summary.md) has all four markets.

### What several reforms would do together

**What we did.** Each model asks one question: compared with no reform, how many more homes would this one reform add? None of them was run with another reform already in place, and no model has a step for how reforms affect each other. So there is no combined estimate. This is a gap the Handbook would want named under "what the model cannot tell policymakers."

**Why the sum is a reasonable first guess.** The reforms mostly reach different homes:

- **Backyard homes** are small units added to existing single-family lots.
- **Transit density** is apartment buildings on blocks near stations that become taller.
- **Parking** applies away from stations. The 2026 People Over Parking Act already ended parking minimums near transit, so that is in the baseline, and the transit model already assumes no required parking near stations ([transit README](../prototypes/tod_il/README.md)). The two do not count the same parking savings. (An earlier version of the app's caution said an apartment near a station could count under transit, parking and fees at once. Under current law the parking part is wrong.)
- **Fees** apply to every new home, in every place. This is where nearly all of the overlap is.

Parking adds only 31 homes, so even if all of it overlapped, the sum would barely change. The question is really about fees with transit and fees with backyard homes.

**Why the sum could be too high.**

1. *The same building counted twice.* Picture a lot near a station where a three-story building almost pays for itself today. Halving fees might push it over the line; so might allowing five stories. The fee model counts it, and the transit model counts it too. Built under both reforms, it is still one building (larger, so not zero extra homes, but fewer than the two counts added).
2. *Shared builders, workers, land and buyers.* Each model assumes the rest of the market is unchanged. If all reforms passed, the simple sum of about 21,000 extra finished homes would be about 24% more than the baseline's 85,118, and that sum overlaps, so it overstates. That many more homes competing for the same contractors and lenders could raise costs and slow some projects.
3. *Prices.* More homes ease prices and rents, which makes the next project pay a little less. The fee model includes a small statewide price drop for its own extra homes (about 0.17%), but none of the models includes the drop caused by the others.

**Why the sum could be too low.**

1. *Reforms can unlock each other.* Whether a building gets built is a yes-or-no test: does its value cover its costs? Near a station, a lot rezoned for five stories may still fall a little short. Halving fees might close the gap. Neither reform alone gets it built; both together do. The transit pro forma uses Illinois-style fees of about $5,000 a home, not the Challenge's $50,000, so it does not show how much a fee cut would add near stations.
2. *The fee cut applies to the extra homes too.* The fee model scales up today's building. The extra transit apartments and backyard homes are not in today's building, so the fee cut's push on them is counted by no model.
3. *Missing middle may depend on parking relief.* Duplexes to six-flats on single-family lots often cannot fit required parking. Ending parking minimums away from stations could make more of them work than either reform shows alone.

**How much it might change the result.** We have not estimated it. Two rough markers: the fee double count near stations is bounded by the transit result itself (3,400 at the taller option), and the fee model's response is about 10% more homes for halving fees, so applying it to the transit and backyard homes would add at most a few hundred. Neither bound is a model result. Whether the overlap or the unlocking is larger depends on how many near-station lots are just short of paying, which we did not measure.

## Baseline under current law

Illinois added an estimated 51,071 homes from 2022 to 2025 (ACS one-year table B25001). Extending that three-year trend for five years gives **85,118 net homes**. The change in stock already reflects losses. We project 95,947 gross permits at the 2021–25 pace. For each market, add the change in projected gross completions relative to the current market to the ACS trend. Other sources of stock change stay fixed.

## 1. Denser homes near transit

**The question.** If Illinois allowed denser housing near transit, how many more homes would be permitted?

**The answer.** About **7,124** additional net permits and **3,400** homes finished within five years. The moderate comparison gives about 3,000 and 1,400 respectively.

If a quarter of the extra homes would otherwise have been built elsewhere in Illinois, the stronger reform adds about **5,340 permits and 2,570 finished homes statewide**. The [relocation scenarios](../prototypes/tod_il/output/block_projection_summary.md#how-much-construction-would-have-happened-elsewhere-in-illinois) also show 10% and 50% offsets.

The headline allows apartments by right near transit, with one home per 400 sq ft of land and total floor area up to twice the lot area (FAR 2.0). On a 25 × 125 ft lot that means up to seven homes and 6,250 sq ft of floor area. Four floors covering half the lot or five covering 40% both fit. The model estimates the effect of density. It does not separately estimate height or FAR effects. Missing Middle caps buildings at six homes and three stories on single-family lots. On a 5,000 sq ft lot, TOD allows up to 12 homes. The policies overlap, so their estimates cannot be added.

### Background
A common zoning rule sets how much land each home needs. On a typical 3,125 square foot Chicago lot:

| Rule | Homes allowed |
|---|---:|
| 1 home per 2,500 sq ft (Chicago's "RS-3" zone) | 1 |
| 1 home per 1,000 sq ft ("RT-4", about 3-4 stories) | 3 |
| 1 home per 400 sq ft (about 4-5 stories) | 7 |

Changing the rule builds nothing by itself. Owners must choose to rebuild, and in any five years very few do. The model's job is to estimate how many would.

### Step 1. Find the land near transit
Land counts if it is within half a mile of a rail station or a crossing of frequent bus routes with a qualifying stop on each within 150 meters, or an eighth of a mile of a street with a bus at least every 15 minutes at rush hour. About 23% of Illinois homes are in this area. *Estimated from transit schedules.*

### Step 2. Measure how much more gets built where the rules are looser

**The idea.** Chicago already has both kinds of rule, often a few blocks apart. Count what was built on each kind of land, and compare.

**One real tract.** Tract 17031231500, where the median home is worth about $307,000, has similar amounts of both. From 2021 to 2025, by-right projects added:

| Zoning | Land | Homes permitted | Homes per 100 acres |
|---|---:|---:|---:|
| RS-3: 1 home on a typical lot | 55 acres | 15 | 27 |
| RT-4: 3 homes on a typical lot | 65 acres | 45 | 69 |

69 / 27 = **2.5**. In the same neighborhood, with the same shops, trains and schools, looser land got about two and a half times as many homes per acre. (We picked this tract because it is close to the citywide result. Most are messier, and many had no building at all on one side.)

**Why "per acre"?** If one zone simply has more land, it will have more homes. Dividing by land makes the comparison fair.

**Why the same tract?** Suppose we ignored location and compared all of Chicago near transit:

| | Homes per 100 acres |
|---|---:|
| Land at about 2,500 sq ft per home | 6.3 |
| Land at about 1,000 sq ft per home | 24.5 |

That is **3.9 times** as much. But looser zoning is more common in popular areas, where more would be built anyway. Comparing only within tracts brings it down to about **2.4 to 2.6 times**. The rest of the 3.9 was location, not zoning.

**Where the extra homes come from.** Two things happen on looser land. More lots get a project (0.9% of lots, against 0.5%), and each project is bigger (3.4 homes on average, against 1.3). Either way, over 99% of lots saw nothing in five years.

**The result.** A statistical model makes this comparison across all tracts at once. With RS-3 type land set to 1:

| Land needed per home | Building rate |
|---|---:|
| 5,000+ sq ft (large house lots) | 0.45 |
| 2,500 sq ft (RS-3) | 1 |
| About 1,000 sq ft (3-4 stories) | 2.58 |
| About 400 sq ft (4-5 stories) | 4.27 |

*Estimated.* It compares places and does not watch a law change. Looser zoning may sit on the better streets within a tract, which would make the rates too high.

### Step 3. Estimate what would be built anyway
For each census block near transit, the model predicts by-right building under today's rules, from home values, density and zoning. Statewide, land eligible for the moderate reform would get about **2,400 homes** in five years. *Estimated.*

The model uses Census block boundaries to separate Chicago from its suburbs. Elsewhere it estimates land per home from existing density. Between 2,500 and 5,000 square feet it blends the two Chicago rates. A block at 4,800 gets 92% of the large-lot rate and 8% of the RS-3 rate. The table below includes each share in its corresponding row.

This avoids a sharp change at 5,000.

**Not all of that land qualifies.** Some blocks look low-density because they hold parks, industry or campuses. Zoning maps from 17 suburbs show what share of similar land is really zoned for low-density housing, and the model counts only that share outside Chicago. This lowers the moderate gain at full pace from about 6,700 to 5,500 homes.

**How well the inference works.** In the [Chicago cross-check](../prototypes/tod_il/output/block_projection_summary.md#boundary-and-density-checks), inferring both zoning and construction understates the mapped gross gain by 12% at 3–4 stories and 32% at 4–5 stories. In [six suburbs](../prototypes/tod_il/output/cook_zoning_comparison.md), the local maps give about 14% fewer net gains than inferred zoning on the same land.

### Step 4. Ask what happens if strict land behaves like looser land

**The idea.** Step 2 says how much faster looser land builds. Step 3 says how much strict land would build anyway. Multiply them.

**Back to the same tract.** The strict land got 15 homes. If it built at the citywide looser rate:

- 15 x 2.58 = about **39 homes** with the reform
- 15 would have come anyway
- 39 - 15 = **24 extra homes**

Only the 24 counts as the effect of the reform.

**A shortcut.** Going from 1 to 2.58 always adds 1.58 homes for each home expected anyway. That is the "multiplier minus one."

**Large house lots gain more, because they start lower.** Their rate today is 0.45. Moving to 2.58 is 2.58 / 0.45 = about **5.7 times** today's rate. So if a suburban area would get 10 homes anyway, it would get about 57 with the reform, or 47 extra.

**Places with no demand stay near zero.** Multiplying respects the local market. If a block would get 0.1 homes anyway, nearly six times that is still under 1.

### Step 5. Subtract homes torn down
Replacing a house with a three-flat adds two homes, not three. But teardowns happen today as well, often one house for another. So we subtract them on both sides. Per 100 homes permitted today on RS-3 type land:

| | Built | Torn down | Net |
|---|---:|---:|---:|
| Today | 100 | 50 | 50 |
| With 3-4 stories allowed | 258 | 58 | 200 |
| **Gain** | 158 | | **150** |

*Estimated from 2024-2025 Chicago permits.* At 4–5 stories the same rates would show fewer teardowns than today, so we hold them at today's level.

### Worked example for the moderate 3–4 story comparison

| Type of land | Homes expected anyway | Net gain for each | Net extra homes |
|---|---:|---:|---:|
| RS-3 type lots | 1,567 | x 1.49 | about 2,340 |
| Large house lots | 831 | x 3.82 | about 3,170 |
| **Total** | **2,398** | | **about 5,500** |

This is the five-year gain if builders responded in full from day one. They would not, so two more steps bring it down.

**Builders take time to respond.** The full pace is 5,516 ÷ 5 ≈ 1,103 net permits a year.

| Year | Share of full pace | Net permits |
|---:|---:|---:|
| 1 | 3% | 37 |
| 2 | 35% | 382 |
| 3 | 50% | 553 |
| 4 | 84% | 925 |
| 5 | 100% | 1,103 |
| **Total** | **54% overall** | **about 3,000** |

**Buildings take time to finish.** Census reports that Midwest apartment buildings take about 17 months from permit to completion. A permit must therefore be issued by about month 43 to finish by month 60.

- Years 1 to 3 finish in full: 37 + 382 + 553 = 972.
- About 57% of year 4 finishes (the first 6.8 of its 12 months): 0.57 x 925 ≈ 525.
- None of year 5 finishes in time.

That is about 1,497. In Chicago, about 97% of homes on apartment permits were eventually built, so 1,497 x 0.97 ≈ **1,450 finished homes**, or 48% of the permits. With full pace from day one, 69% would finish (3,800). *Estimated; see [completion rates](../prototypes/completion_timing/output/summary.md) and the [timing table](../prototypes/tod_il/output/block_projection_summary.md#timing).*

**The headline uses the same steps with a larger multiplier.** At 4–5 stories the full-pace gain is about 13,100 homes. The same timing leaves 7,124 net permits and 3,432 finished homes.

### How much to trust it
- **Most of the gain is on the weakest ground.** In the moderate comparison, about 58% comes from large house lots, mostly outside Chicago, using inferred zoning and a multiplier learned in the city.
- **It assumes suburbs respond like Chicago.** Local home values and density set how much each block would build anyway, but the boost from upzoning is the same everywhere. The [tested range](MODEL_AND_ASSUMPTIONS.md#transit-tested-range) tries half and one and a half times the Chicago effect outside the city. Even within Chicago, large local prediction errors cancel out in the [citywide total](../prototypes/tod_il/output/block_projection_summary.md#predicting-current-construction).
- **The comparison streets matter.** Using residential zoning alone lowers the full-pace estimate from 5,500 to 5,200 for 3–4 stories and from 13,100 to 5,800 for 4–5 stories. The low end of the tested range covers this result.
- **It ignores relocation.** Some of these homes would have been built elsewhere in Illinois.
- **Timing is borrowed.** The full yearly pace comes from long-settled differences between Chicago zoning groups. The headline follows the average of two permit series measured after large upzonings: Auckland's attached homes reached 7%, 28%, 43%, 68% and 100% of their year-five level, and São Paulo 0%, 41%, 57% and 100% by year four (year five assumed the same). The average, 3%, 35%, 50%, 84% and 100%, gives 54% of the full-pace permits. New York showed the same slow start at a later stage ([timing evidence](transit_response_timing.md)). A slow case (a quarter of the permits) and a fast case (three-quarters) give about 600 and 2,500 finished homes at 3–4 stories, or 1,500 and 6,000 at 4–5 stories. *Estimated from published charts; São Paulo's year five assumed.*
- **A rough profit check disagrees.** Comparing typical rents with assumed costs suggests new apartments would not pay off in tracts holding about 80% of the estimated gain. But tracts failing the same check got about half of Chicago's new homes near transit in 2021–25, so it is a weak guide, and we cannot say how much of the gain is profitable to build.

More: [model README](../prototypes/tod_il/README.md) · [results](../prototypes/tod_il/output/block_projection_summary.md)

## 2. Backyard homes (ADUs)

**The question.** An accessory dwelling unit (ADU) is a small second home on a house's lot: a backyard cottage, a basement apartment or a converted garage. If every Illinois city had to allow one per house, with no extra parking, how many would be permitted?

**The answer.** About **4,300 homes finished by year five**, from 6,269 additional permits.

We use permit records from 305 markets across seven states. We adjust for differences in housing, home values and residents. Some towns build far more ADUs than others, even within one state. The statewide estimate averages over those differences.

At full pace, we expect about 1,508 permits each year, including 36 that would happen anyway. We estimate that homeowners reach 45% of that additional pace in year one and 81% in year two. Closeout records from four cities help us estimate which permits will finish by year five.

**What if adoption differs?** Limited adoption yields about 1,800 finished homes. California-like uptake in Illinois neighborhoods yields about 10,500. These examples hold timing fixed. Only seven states inform how much adoption varies, and we have little evidence in lower-value neighborhoods. Some units could become offices or short-term rentals. The app lets you reduce the share that adds housing.

[How we estimate adoption](adu_pooled_model.md) · [Annual results](../prototypes/adu_uptake_benchmarks/output/statewide_scenarios.md)

## 3. Ending parking requirements

**The question.** Many cities make builders provide a set number of parking spaces per home. If Illinois ended those rules, how many more homes would be permitted?

**The answer.** About **49 net permits** over five years, of which about 31 would be finished by year five, beyond what current law already does. Since June 2026 state law has barred these rules near transit. Counting the minimums already removed (by that law, and by a few cities in 2026) as part of the reform, the total would be about 335. A [single switch](../prototypes/parking_il/README.md#the-switch-for-already-removed-minimums) chooses between the two.

### The idea
Parking costs money and takes up land. But ending a requirement does not ban parking. It matters only where builders would choose **less** than the rule demands.

### The steps
1. **Count homes permitted in 2021-2025**, by city and building size. *Observed.*
2. **Remove areas near transit**, where the law already changed. *Estimated.*
3. **Exclude local repeals** and estimate spaces per apartment as 1.25 times the tract average vehicles per renter household. *Estimated from ACS and CMAP.*
4. **Predict how much parking builders drop.** Seven cities that cut their rules, compared with areas that kept them where available, show a rough pattern: the fewer people drive to work, the more parking disappears. *Estimated.*
5. **Turn that into homes.** Apply the fee model’s regional responses to net savings as a share of apartment value. In denser places more homes may also fit on a lot. *Partly assumed.*
6. **Adjust for lower rents.** New supply lowers statewide rents by about 0.001%, trimming roughly one net permit.
7. **Allow time.** Cheaper buildings respond like the fee cut, reaching full pace after about six quarters (88% of the full five-year effect). Extra homes on a lot respond like a zoning change near transit, taking about five years (54%). *Borrowed from other places; see [permits to finished homes](permits_completions_demolitions.md).*

### A worked example
If renter households average 1.2 vehicles, builders start with an estimated 1.5 spaces per apartment. Where the curve predicts a 10% cut, that saves 15 spaces per 100 apartments.

### Why so small?
In most of Illinois nearly everyone drives, so builders would keep the parking anyway. Where people drive less, the law has mostly changed already.

### How much to trust it
Trust the size, not the exact number: every test gives about 180 or fewer, except the two that predict parking from car ownership instead of commuting (about 386). The biggest weakness is that about 91% of the homes in scope are in places more car-dependent than any city studied. If apartment builders there dropped just 10% of parking, the answer would be about 172. Single-family houses are assumed to keep all their parking.

More: [full explanation with every number traced](parking_model_explained.md) · [model README](../prototypes/parking_il/README.md)

## 4. Cutting development fees

**The question.** Cities charge builders for permits, reviews, roads and parks. The Challenge tells every team to assume these total $50,000 a home and to cut them in half. How many more homes would be permitted?

**The answer.** About **10,600** net homes permitted over 2027–2031, of which about **7,600** would be finished by 2031. Halving the assumed $50,000 fee generates 11,656 additional permits and an estimated 1,018 replacement demolitions. If builders responded in full from the first day, it would be 12,117 permitted and 9,000 finished. The quadratic specification gives **9,274** net permits. The former land-price model gives **6,743** at fixed prices with elasticity 2.

### How we get the number

1. Distribute the 95,947 baseline units by county and building type using the observed 2021–25 permits. For houses, blend the town’s median new-home price with a prediction from local resale prices and region. The median gets weight n/(n+10), where n counts new sales. For apartments, raise the average local rent in older buildings by 40.9% using the statewide premium estimated from Census microdata. Weight both by permit locations. See the [holdout tests](../prototypes/fees_il/value_validation.md).
2. Divide $25,000 by that value. For a $500,000 house the saving is equivalent to a 5% price increase before market adjustment. This assumes infrastructure and services continue.
3. Estimate how strongly building responds. A 1% price increase corresponds to about 0.97% more permits in Cook, 0.98% in the five collar counties and 2.39% elsewhere. These are [historical estimates converted using Census permits](../prototypes/supply_elasticity/README.md#independent-construction-counts). The responses are estimated from past increases in home prices, when lots tended to cost more too, so they already reflect higher land costs. The main model therefore uses the full $25,000 and does not subtract land costs again. It cannot say how the saving splits between builders, landowners, and buyers or renters. The tested range uses weaker and stronger responses, 4,300 to 11,000 finished homes ([details](MODEL_AND_ASSUMPTIONS.md#5-development-fee-reduction)).
4. Builders take time to respond. [Mayer and Somerville (2000)](fee_cut_elasticity_and_implementation.md#how-fast-builders-respond) found that permits in 44 US metros respond to a price rise over that quarter and the next five. We read that as the pace rising evenly to full over six quarters: 42% of the full yearly pace in year one, 96% in year two and the full pace after that, or 88% of the full five-year response. *Estimated in the source; the six-quarter reading is ours.*
5. Additional homes lower expected prices. We solve for a common price change that balances demand with homes finished by 2031. Each year's permits finish after Census build times (9.1 months for single-family homes, 17.2 for apartments), so 81% of net single-family permits and 65% of net apartment permits issued under the ramp become homes by then. The model gives 7,558 additional homes and a 0.169% price decline.
6. For the Cook house, the formula is `(0.99831 + 0.05)^0.970 − 1`, about 4.68% more permits at full pace, or 4.1% over five years after the ramp, before replacements. Across Illinois, apartments contribute 6,545 net permits and houses 4,094.

### Homes torn down
Some extra homes replace an existing one, which should not count twice. We estimate a rate for each part of the state and building type:

**rate = Chicago's teardown rate x (1 - share of new homes built on open land)**

- **Chicago's rate** comes from permits: demolished homes matched to a new building at the same address or parcel, up to 3 years before its permit. It is 26.1% for single-family and 2-4 unit buildings and 0.7% for larger ones. Older demolition permits do not say how many homes came down, so we use the recent average.
- **Open land** comes from comparing national land cover maps (2014 and 2024) with Census address counts (2020 and 2024). An added home counts if its block has newly developed land for it, about a quarter acre.
- **Apartment rates** mix the two building sizes using each area's permits.

| Area | Single-family homes on open land | Single-family teardown rate | Apartment teardown rate |
|---|---:|---:|---:|
| Cook, including Chicago | 2% | 25.7% | 3.7% |
| Collar counties | 28% | 18.9% | 2.5% |
| Rest of Illinois | 46% | 14.1% | 4.5% |

For example, in the collar counties a single-family home gets 26.1% x (1 - 28%) = 18.9%. Statewide, teardowns take off 8.7% of extra permits (1,018 homes).

**The weak point** is that we assume developed land outside Chicago is rebuilt at Chicago's rate. Nothing here tests that.

### What it costs

Governments give up $2.399 billion on baseline units and collect $291 million on extra gross permits. The resulting fee revenue loss is $2.107 billion, or $198,077 per net addition. Other taxes and infrastructure spending are outside the calculation.

### How much to trust it

The quadratic version changes how land development relates to responsiveness. The former model discounts the saving based on vacant lot prices and holds prices fixed, which probably counts land prices twice. These scenarios illustrate model choices. The 76 counties without local estimates borrow the response from other areas outside Cook and the collars. The survey-based alternative gives 9,704 net permits. Apartment values also matter because a lower assumed value makes the saving proportionally larger. The budget check misses much of existing apartment construction.

[Inputs, calculations and limitations](../prototypes/fees_il/README.md) · [Full sensitivity results](../prototypes/fees_il/output/summary.md) · [Research evidence](fee_cut_elasticity_and_implementation.md)

## 5. Duplexes to six-flats ("missing middle")

**The question.** If Illinois allowed two to six homes on lots now limited to one single-family home, how many more would be permitted?

**The estimate.** The selected [statewide model](../prototypes/missing_middle/statewide/implied.md) adds **14,266 net permits and 5,483 net finished homes** by 2031 (+6.4%), within 906 to 15,051. The low end has sale prices 10% lower and three-to-six-unit buildings costing 26% more per square foot; the high end has prices 10% higher and no extra cost. Planned-site switches contribute 3,816 net finished homes, with 700 from redevelopment and 968 from vacant lots. Planned-site builder uptake is assumed to rise from 50% in year one to 90% in year five, multiplied by the separate policy rollout. Chicago has by-right two-to-six-flat zoning, and its higher activity on those lots is scaled to other counties by how profitable building is there. That scaling is imposed, not measured. Land costs are held fixed, so this is not a model of higher bids for land as more builders compete.

**Evidence used:**

1. **Places in Illinois where this is already legal,** such as parts of Chicago: how often lots there see housing activity.
2. **A cost check.** Is a larger building worth more than it costs, including the house it replaces (costs from other regions, 5% premium assumed for three to six units)?
3. **Portland** and other reform cities are historical comparisons, not inputs to the selected model.

Counting net homes matters most here. A duplex that replaces a house adds **one** home. See [deferred work](DEFERRED.md).
