# The parking model, explained from scratch

*Updated 2026-12-21. Written for readers with no background in housing or modeling. The [model README](../prototypes/parking_il/README.md) is the short technical version. See the [source list](parking_sources.md).*

**The one thing to know first.** The model does **not** use towns' parking rules to decide how much parking gets built today. It estimates that from how many vehicles renters own. A town's rule matters only in one way: a town that already ended its minimum is left out, because there is nothing left to end. (An earlier version set today's parking from a survey of local rules.)

## 1. The question

Many cities require builders to include a set number of parking spaces with each new home. This is called a **parking minimum**. A rule of 1.5 spaces per home means a 20-apartment building must have 30 spaces, whether or not tenants want them.

Parking minimums can hold back housing in two ways:

- **Cost.** A space costs about $9,000 to $35,000 to build in this model, plus land for surface parking. If rents cannot cover it, the building may not happen.
- **Room.** A space and its share of the driving aisle take about 330 square feet. On a tight lot, that could have been another home.

Ending a minimum does not ban parking. Builders can still include as much as they like. The reform matters only where they would choose to build **less** than the rule demands.

**The model asks:** if Illinois ended parking minimums for all new homes, how many more homes would get building permits over five years?

## 2. The answer

Illinois already ended minimums in some places. Since June 1, 2026, state law has barred cities from requiring parking near rail stations and frequent bus routes. Some cities, such as Champaign, have also ended theirs. So there are two versions of the question:

| Starting point | Extra homes permitted, 2027-2031 | Range tested | Homes finished by 2031 |
|---|---:|---:|---:|
| **A. Current law** (the scenario). End every minimum still in force | **49** | 13 to 162 | 31 |
| **B. Removed minimums counted too.** As if the state law and local repeals had not happened yet | **335** | 252 to 564 | 198 |

The range moves two assumptions together: how much parking builders drop and how strongly building responds. It is not a statistical confidence interval.

For scale, Illinois permitted about 95,900 homes in 2021-2025. Option A adds about 0.05% and option B about 0.35%.

**Why so small?** In most of Illinois nearly everyone drives. Builders there would keep nearly all the parking even without a rule. Where people drive less, state law has mostly ended minimums already.

**Why is B larger?** Mostly because it includes the areas near transit, where many apartments are built. B is a different starting point. It is not a higher estimate of what a new law would do today. The difference, 286 homes, is 216 from the state law and 70 from Champaign's repeal. The [README](../prototypes/parking_il/README.md#the-switch-for-already-removed-minimums) explains how to set the switch.

By building size:

| | Homes permitted 2021-2025 | Outside the state-law area (estimated) | Extra homes, A | Extra homes, B |
|---|---:|---:|---:|---:|
| Single-family homes | 51,404 | 47,317 | 0 | 0 |
| 2-4 unit buildings | 6,488 | 3,481 | 11 | 94 |
| 5+ unit buildings | 38,056 | 13,097 | 38 | 241 |
| **Total** | **95,948** | **63,894** | **49** | **335** |

## 3. How the model works, step by step

### Step 1. Count what gets built now

The model starts with every home permitted in Illinois in 2021-2025, from the Census Bureau's permit survey. Those five years stand in for the next five.

*Status: observed, though the Census Bureau estimates figures for cities that do not report.*

### Step 2. Work out where those homes are

The survey gives a count for each **municipality** and no addresses. The model needs finer detail, because car use and transit vary within a city. It uses **block groups**, areas of roughly 1,000 to 2,000 people.

Each city's permits are spread over its own block groups using two kinds of evidence:

1. **Where addresses were added.** The Census Bureau counts homes on every block. We compare June 2020 with July 2026 and add up the blocks that grew. For 5+ unit buildings, only blocks that gained 5 or more homes count.
2. **What kind of homes were built there.** The address counts do not say whether a new home is a single-family home or an apartment. The American Community Survey shows how many homes built since 2000 in each tract are single-family homes, 2-4 unit buildings or larger ones. That share scales the address growth.

**We tested six methods against real permits.** Chicago publishes every project's location. Outside Chicago we checked whether each method could split a county's total among its cities. The score is the share of homes put in the right place:

| Method | Chicago apartments, right tract | Chicago single-family homes | Elsewhere: apartments, right city | Elsewhere: single-family homes |
|---|---:|---:|---:|---:|
| Existing homes (the earlier method) | 34% | 35% | 46% | 65% |
| ACS homes built since 2020 | 38% | 18% | 49% | 66% |
| ACS homes built since 2000 | 45% | 46% | 48% | 71% |
| Address growth alone | 54% | 25% | 47% | 76% |
| **Address growth scaled by building size (used)** | **58%** | **37%** | **53%** | **78%** |
| Average of the last one and ACS since 2000 | 53% | 43% | 51% | 75% |

For 2-4 unit buildings the methods are close: 42% for the one used against 34% for existing homes in Chicago, and 44% against 45% elsewhere.

**What it changes.** The old method put too many homes away from transit. Using it would raise A from 49 to 62. As a last check, putting Chicago's homes at their true locations leaves A at 49 and moves B from 335 to 316.

*Status: city totals are observed. The location inside each city is estimated, and often wrong for single neighborhoods. Files: `build_new_homes.R` and `test_placement.R`.*

#### Could census characteristics do better? (tested 2026-12-16)

**The idea.** In lower-income areas, a new address may be a vacant home coming back onto the list rather than a new unit. In higher-income areas it is more likely to be new construction. If so, adding neighborhood characteristics from the American Community Survey (ACS: income, home value, rent, vacancy, renters, building age and type, education) might place homes better.

**The pattern is there.** It compares homes permitted in 2021-2025 with addresses added in 2020-2026, grouping areas into fifths by median household income:

| Income fifth | Chicago tracts: permits per added address | Correlation | Other municipalities: permits per added address | Rank correlation |
|---|---:|---:|---:|---:|
| 1 (lowest) | 0.46 | 0.69 | 0.35 | 0.62 |
| 3 | 0.31 | 0.54 | 0.38 | 0.70 |
| 5 (highest) | 0.52 | 0.86 | 0.74 | 0.90 |

Address growth tracks permits much better in high-income places. This does not prove the gap is vacancy churn: completions of older permits, corrections to the address list and unpermitted conversions would look the same.

**But it did not place homes better for apartments.** In Chicago, each model was fitted on part of the city and scored on areas held out, 20 times. The score is the share of homes put in the right tract.

| Method, Chicago | 5+ units | 2-4 units | Single-family |
|---|---:|---:|---:|
| **Current method** | **58%** | 42% | 37% |
| Current method x one correction per income fifth | 56% | 41% | 37% |
| Half current, half addresses and ACS | 54% | 43% | 46% |
| Addresses, income and vacancy | 51% | 39% | 44% |
| Addresses and ACS | 49% | 43% | 50% |
| ACS only | 40% | 42% | 50% |

Single-family homes gain a lot from ACS, but the model adds none, so this cannot change the result. The gain for 2-4 unit buildings is under 2 points.

**Outside Chicago the Chicago models did worse.** Splitting each county's permits among its municipalities, the current method scores 53% (5+ units), 44% (2-4) and 78% (single-family). Chicago-fitted ACS models score 44-47%, 39-41% and 67-68%. Corrections learned from the suburbs themselves, scored on held-out counties, move the current method by 1.5 points at most.

**Decision: the placement method is unchanged.** Limits of the test:

- The suburban score splits a county among towns. The model splits a town among its block groups, and no data outside Chicago can check that.
- The ACS years (2020-2024) overlap the permit years, so the ACS can partly "see" the new buildings. That favors the ACS models, which still lost for apartments.
- Only simple Poisson regressions were tried, not machine-learning methods.

Better placement also has little room to move the current-law result: using Chicago projects' real locations leaves it at 49. Code: `test_placement_acs.R`. Outputs: `output/placement_acs_*.csv`.

### Step 3. Remove the areas where state law already applies

The law covers land within a half mile of a rail station or a crossing of frequent bus routes, and within an eighth of a mile of a frequent bus route. We mapped these areas from transit schedules. If 30% of a block group's land or households fall outside them, 30% of its new homes count as outside.

Towns that have ended their minimums are left out too. Champaign is the one in the current inputs.

*Status: the map is estimated. Sections 5-5 and 5-10 of the [statute](https://www.ilga.gov/legislation/ILCS/details?ActID=4651) were read, not the full legislation.*

### Step 4. Estimate how much parking is built today

| Building | Spaces per home before the reform |
|---|---|
| Single-family home | 2 |
| Building with 2 or more homes | 1.25 x the vehicles the average renter household in that census tract owns |

*Example.* If renters in a tract own 1.2 vehicles per household, a new apartment there is assumed to come with 1.5 spaces.

**Where 1.25 comes from.** The Chicago region's [development database](https://cmap.illinois.gov/data/land-use/development-database/) records parking for some projects. Fifteen suburban rental projects outside the state-law area (20+ homes, started 2015-25, excluding senior housing) report 4,404 spaces for 2,752 homes. Multiplying each project's homes by its tract's renter vehicles per household gives 3,513. The ratio is 4,404 / 3,513 = 1.25.

**Why not use the towns' rules?** A rule is the least a builder may build, not what gets built, and no statewide list of rules exists. Vehicle counts come from the Census for every tract.

**What this leaves weak.** The 1.25 rests on 15 projects. Only nine of the records were completed projects, and their ratio is 1.16. Across the 15, the correlation with local vehicle ownership is -0.04, so the figure sets the overall level but does not show that places with more cars build more parking. Renters also include people in older buildings and rented single-family homes.

**What it changes.**

| Parking before reform | Extra homes, A |
|---|---:|
| 1.0 per renter vehicle | 40 |
| **1.25 per renter vehicle (used)** | **49** |
| 1.5 per renter vehicle | 59 |
| 1.60 per apartment everywhere | 53 |

*Status: vehicle ownership is a survey estimate (ACS 2020-2024). The 1.25 is estimated from a small sample. The 2 spaces for single-family homes affects nothing, because their parking does not change.*

### Step 5. Predict how much parking builders drop

**Single-family homes are set aside first.** The model assumes builders of single-family homes keep the same parking with or without a rule, because buyers expect a garage and driveway. So ending minimums adds no single-family homes. Letting them cut parking like apartments gives 84 for A and 378 for B.

**A Census check supports this (added 2026-12-16).** The Survey of Construction records the garage on new single-family homes. Among [homes sold in 2025](https://www.census.gov/construction/chars/xls/soldparking_cust.xls):

| Homes sold, 2025 | 3+ car garage | 2 car | 1 car | Carport or no garage |
|---|---:|---:|---:|---:|
| Midwest, all (about 82,000) | 34% | 63% | 2% | 1% |
| Midwest, attached (about 12,000) | 2% | 94% | 3% | 1% |
| U.S., under $300,000 (about 119,000) | 1% | 66% | 23% | 9% |

In the Midwest about 97% of new single-family homes have a garage for two or more cars, and a third have three or more, so builders there mostly go to or beyond a two-space rule. Smaller garages are common only among cheaper homes, and that figure is national: the table does not split price by region.

*What it cannot show:* whether a town rule caused any garage to be built; driveway spaces; Illinois alone; or homes built by a contractor or owner on their own land, which the sold table leaves out.

The rest of this step applies to buildings with 2 or more homes.

This is the heart of the model. It relies on one idea: **the fewer people who drive, the more parking builders will drop.**

The evidence is a [study of cities that cut their minimums](https://doi.org/10.1177/0739456X251343047). Its Table 3 gives parking as a percentage of the old minimum, before and after each reform, both where the minimum ended and in a comparison ("control") area that kept it. For seven cities we take the change where the minimum ended, subtract the change in the comparison area, and divide by the starting level. This is a **difference-in-differences**: it aims to remove changes that would have happened anyway.

*Example, Champaign.* Where the minimum ended, parking went from 117.1% to 44.7% of the old requirement, down 72.4 points. In the comparison area it went from 140.5% to 124.9%, down 15.6 points. The difference is 56.8 points, or **49%** of the starting 117.1.

| City | Commuters who do not drive | Drop, ignoring the comparison area | Drop used | The model's curve |
|---|---:|---:|---:|---:|
| Grand Rapids | 12% | 3% | -8% (a rise) | 7% |
| Buffalo | 17% | 14% | 14% (no comparison area) | 15% |
| Honolulu | 20% | 15% | 47% | 19% |
| Hartford | 22% | 6% | 6% (no comparison area) | 22% |
| Cincinnati | 28% | 70% | 23% | 30% |
| Champaign, IL | 46% | 62% | 49% | 35% |
| Somerville, MA | 48% | 68% | 25% | 35% |

The commuting shares are read by eye from the study's Figure 4; no table gives them. The model draws a smooth S-shaped curve through the "drop used" points and reads a value for every Illinois tract from census commuting data. People who work from home are left out, because many of them own cars.

| Commuters who do not drive | Predicted drop in parking |
|---:|---:|
| 5% | 2% |
| 10% | 5% |
| 15% | 11% |
| 20% | 19% |
| 25% | 27% |
| 30% | 31% |
| 40% or more | 34-35% |

**Choices not taken.** Ignoring the comparison areas (the earlier method) gives 40 for A and 415 for B. Also counting the two citywide reforms as no effect, because the study's Table 4 finds none once the existing downward trend is included, gives 29 and 308. The study's regressions (Tables 5 and 6) report spaces per building, not percentages, and do not give the city averages needed to convert them.

**Alternative tested: cars per household.** I also tested an inverse S-curve in ACS 2024 vehicles per household: fewer cars would mean a larger parking cut. ACS B25044 gives vehicle counts by tenure, so I calculated both all-household and renter-household averages for the same seven reform cities. Six are city-place geographies; Honolulu uses Honolulu County because the city and county are consolidated. The open-ended "5 or more" category is counted as five, so these averages are lower bounds. ACS margins of error are not included.

This curve does **not** find a useful relationship. For all households, the fitted midpoint is 6.8 cars per household, far above the cities' observed range of 1.07–1.80; its fitted maximum cut is 22.3% at all observed car-ownership levels. Its in-sample error (sum of squared errors 0.256) is worse than the commute-share curve's 0.161, and it explains essentially none of the variation around the seven-city mean. Using renter cars instead gives the same result. The expected pattern—fewer cars, larger parking reductions—is not evident in these cities.

Applying this flat, poorly fitting response to Illinois would produce about **386** additional permits (249 finished), versus **49** (31) under the commute-based central estimate. This is a stress test, not a forecast: it spreads the seven cities' average reduction across Illinois and does not show that their results transfer to places with different car ownership. The commute-share model remains central. Inputs and fits are in `output/reform_cities_cars.csv` and `output/cars_per_household_curves.csv`; statewide results are in `output/sensitivity.csv`.

**Chicago near transit is handled differently.** For buildings with 2 or more homes there, the model uses what Chicago builders near rail actually did: about 0.86 spaces for each vehicle owned by renters in the area. This affects only option B.

*Status: estimated from seven cities. How steep the curve is in the middle is a judgment.*

### Step 6. Turn less parking into more homes

There are two routes.

**Route one: cheaper buildings.** Dropping a space saves what it costs to build. But residents valued it too, so part of the saving is lost.

| Input | Value | Where it comes from |
|---|---|---|
| Surface space | $8,000, plus 18% for design and fees, plus land | Yearly costs from the [Victoria Transport Policy Institute](https://vtpi.org/tca/tca0504.pdf) (2022) work out to about $5,000 in suburbs and $10,000 in cities, without land |
| Garage space | $35,000, plus 18% | [WGI 2024](https://publications.wginc.com/hubfs/WGIs%20Parking%20Structure%20Cost%20Outlook%20for%202024.pdf): $35,043 in Chicago, without land or design |
| Size of a space | 330 sq ft with its share of the aisle | The same two sources: 250-350, and about 334 |
| What a dropped space was worth | Half of what it cost | Reasoning, explained below |
| Value of an apartment | About 109 times the monthly rent | Rent after vacancy (5%) and operating costs (24%), divided by a 5.75% investment yield plus 2.2% property tax, as in the fee model |
| Response to better finances | For each 1% gain: 0.97% more homes in Cook, 0.98% in the collar counties, 2.39% elsewhere | [Estimates built from U.S. tract data](fee_cut_elasticity_and_implementation.md), the same as in the fee model |
| Homes torn down | 24 per 100 new in small buildings, under 1 in large ones | Chicago permits |

The model uses a surface space or a garage, whichever is cheaper, so nearly every suburban space is surface. With land, an apartment space costs about $17,900 on average.

*Why half?* A builder free to choose drops a space only if it is worth less to residents than it costs. Some dropped spaces were worth almost as much as they cost, and some almost nothing. If they are spread evenly in between, the average is half. This is a standard shortcut in economics called the rule of half. It works out to about $82 a month for the average apartment space.

**Route two: more homes on the same lot.** Each dropped space frees 330 square feet. This allows more homes only where parking was what limited the building. The model assumes that is **half** of buildings with 2 or more homes, and only in tracts with at least **2,000 households per square mile** of land. It never applies to single-family homes.

*Why a density cutoff?* In thinly settled places land is plentiful, so a builder who wants more homes is more likely to be stopped by zoning or demand than by the space parking takes. Dropped spaces still make building cheaper there. The 2,000 figure is a judgment, not a measurement: with no cutoff A would be 79, with 1,000 it would be 58, and with 4,000 it would be 44.

The evidence is how many projects build only the parking the rule demands, a sign that the rule is holding them:

| Where | Projects at the minimum |
|---|---:|
| Chicago near rail, before July 2022 | 10 of 29 (34%) |
| [Seattle](https://transfersmagazine.org/magazine-article/issue-6/how-developers-respond-to-parking-reform/), all 868 projects | 34% |
| Seattle, where 1 space per home was required | Over two-thirds |
| [New York City](https://wagner.nyu.edu/files/faculty/publications/furman_parking_requirements_policy_brief_3_21_12_final_1.pdf), outside Manhattan, 317 projects (within 25%) | 77% |
| [New York City](https://doi.org/10.1080/10511482.2011.534386), Queens and Brooklyn, 96 market-rate projects of 20+ units: exactly the minimum | 40% |

Half sits between a third and two-thirds. It may be high, because zoning can cap the number of homes even where the parking rule is holding.

| | Homes added, A |
|---|---:|
| Cheaper to build, at fixed prices | 43.1 |
| More room on the lot | 6.6 |
| Lower rents reduce construction | -0.3 |
| **Total** | **49.4** |

These figures include the timing in Step 8. **Lower rents** means that the added homes push rents down very slightly (about 0.001%), which discourages some construction statewide. The model solves for the price at which extra demand equals net homes finished, using the Illinois address count and a demand elasticity of -0.8.

### A worked example

Take one block group in Skokie (170318069003). The model adds about **2.3 homes** there under option A.

**1. How many apartments are built there: about 160 outside the state-law area**

| Number | How we get it | Source |
|---|---|---|
| 325 | Homes permitted in 5+ unit buildings in Skokie, 2021-2025 | Census permit survey (observed) |
| 183 | The block group's share of them | Step 2 (estimated) |
| 87% | Share of the block group the state law does not reach | Our transit map (estimated) |
| **160** | 183 x 87% | Calculated |

**2. Parking before: 1.30 spaces per apartment**

Renters in this tract own 1.04 vehicles per household (ACS). 1.25 x 1.04 = 1.30.

**3. Parking dropped: 13%, or 0.17 of a space**

- **Commuters who do not drive, 16.5%.** The ACS counts 2,490 workers in the tract. Leaving out 410 who work from home gives 2,080. Of those, 1,736 drive or carpool, so 344 do not. 344 / 2,080 = 16.5%.
- **The curve turns 16.5% into 13%.** Its formula is: cut = 34.8% / (1 + e^(-0.2 x (16.5 - 19.15))). 34.8% is the most parking ever drops and 19.15% is where half of that has happened; both are fitted to the seven cities. 0.2 is how steep the curve is, a judgment.
- 13% of 1.30 is **0.17 of a space**.

**4. What a space costs: about $18,600**

| Part | Amount | How we get it |
|---|---:|---|
| Building it | $8,000 | Between about $5,000 (suburban) and $10,000 (urban) |
| Design and fees | $1,440 | 18% of $8,000, an assumption |
| Land | $9,188 | 330 square feet at $27.84 each |
| **Total** | **$18,628** | |

A garage space would be $41,300, so the model picks the surface space. The $27.84 comes from pricing a quarter-acre lot (10,890 sq ft) at $303,200: 75% of the tract's median home value ($357,600, ACS) plus $35,000 to demolish. The 75% and $35,000 are assumptions.

**5. Homes added because building is cheaper: about 0.9**

- Dropping 0.17 of a space saves 0.17 x $18,628 = **$3,129**. Half is lost because residents valued it, leaving **$1,565**.
- The apartment is worth about $224,000 ($2,054 estimated monthly rent x 109). The net saving is **0.70%** of that.
- In Cook each 1% brings 0.97% more homes, so 0.70% brings **0.68%**.
- 0.68% of 160 is 1.08 homes. After the slow start in Step 8, **0.94**.

**6. Homes added because more fit on the lot: about 1.4**

This tract has about 2,220 households per square mile, just above the 2,000 cutoff.

- Each apartment uses 1,361 square feet of lot (10,890 / 8) plus 428 for parking (1.30 x 330). That is **1,789**.
- Dropping 0.17 of a space frees **55** square feet, leaving 1,734.
- 1,789 / 1,734 means **3.2%** more apartments fit.
- Parking is assumed to be the limit in half of buildings, so the gain is 1.6%. On 160 apartments that is 2.56 homes. After the slow start in Step 8, **1.39**.

**7. Total: 0.94 + 1.39 = 2.3 homes permitted**, of which about 1.3 are finished by 2031.

Where only 5% of commuters do not drive, the predicted cut is about 2%, and the gain is a small fraction of this. The 49 is thousands of small gains added up.

### Step 7. From permits to finished homes

Not every permit becomes a home within five years. Each permit is finished a fixed time after it is issued: about 9 months for single-family homes, 13 for 2-4 unit buildings and 17 for 5+ unit buildings (Census Midwest averages). In Chicago, about 97% of homes on apartment permits issued 2016-2020 were built. *Status: estimated.* See [completion rates](../prototypes/completion_timing/output/summary.md) for the sources and limits. Permits are still the better number to quote.

### Step 8. Builders take time

Builders do not use a new rule on the first day. The two gains are treated differently:

- **Cheaper buildings** work like the fee cut: a project that was nearly worth building can drop spaces and go ahead on land it already has. Its pace rises evenly to full over six quarters: 42% of the full yearly pace in year one, 96% in year two, full after that, so 88% of the five-year total. This follows [Mayer and Somerville (2000)](fee_cut_elasticity_and_implementation.md#how-fast-builders-respond), who found that permits in 44 US metros respond to price changes over about a year and a half. *Estimated in the source; the six-quarter reading is ours.*
- **More homes on a lot** work like a zoning change: a builder needs a new design, and often a new site. Its pace follows permit series measured after upzonings in Auckland and Sao Paulo: 3%, 35%, 50%, 84% and 100%, so 54% of the five-year total ([transit timing](transit_response_timing.md)). *Estimated from charts.*

## 4. How much to trust it

**Trust the size, not the exact number.** The tests below change one thing at a time:

| What changes | A | B |
|---|---:|---:|
| **Central estimate** | **49** | **335** |
| Cars-per-household curve (stress test; not adopted) | 386 | 697 |
| Dropped spaces were worth $142 a month | 14 | 165 |
| Steeper curve | 18 | 290 |
| Dropped spaces were worth three quarters of their cost | 28 | 245 |
| Curve counts citywide reforms as no effect | 29 | 308 |
| Weak regional building response | 31 | 280 |
| Curve ignores the comparison areas (earlier) | 40 | 415 |
| Parking never limits how many homes fit | 43 | 181 |
| Parking is the limit in a third of buildings | 47 | 284 |
| Parking is the limit in two-thirds of buildings | 52 | 387 |
| Dropped spaces were worth a quarter of their cost | 71 | 426 |
| Strong regional building response | 75 | 454 |
| Room on the lot counts at any density (earlier) | 79 | 383 |
| Single-family homes cut parking like apartments (earlier) | 84 | 378 |
| Gentler curve | 109 | 412 |
| Every apartment space is a $35,000 garage | 114 | 614 |
| Every apartment space is a $52,000 garage | 166 | 843 |

Leaving out one reform city at a time and refitting the curve gives 16 (without Honolulu) to 80 (without Grand Rapids) for A.

### Weakness 1. Most of the state is outside the evidence

This is the biggest problem. About 91% of the homes in scope are in places where fewer people go without driving than in Grand Rapids, the most car-dependent city studied, and 68% of the homes added are there. The model assumes little changes there (a 5% cut or less for most). If builders of apartments dropped 10% everywhere, A would be 172 homes.

Land there may also be cheaper than the model assumes. [A plan for car-dependent places](parking_car_dependent_plan.md) is written but not built.

### Weakness 2. The seven cities disagree

The curve fits the difference-in-differences figures worse than it fit the simple before-and-after ones (sum of squared errors 0.16 against 0.10). Honolulu (47%) sits far above the curve and Somerville (25%) below it. Each figure has a specific problem:

- **Cincinnati** had only 2 buildings in the reform area before the reform.
- **Honolulu's** 47% comes mostly from parking rising in the comparison area (78% to 106%), not from falling where the minimum ended (89% to 75%).
- **Somerville's** comparison area was hit by the same citywide zoning changes, so its figure is probably too low.
- **Buffalo and Hartford** have no comparison area, so theirs are still simple before-and-after changes.

### Weakness 3. Not driving to work is not the same as not owning a car

In suburbs such as Glencoe and Lake Forest, many people take the train to work but still own about one car per adult. The model predicts sizeable cuts there, which is doubtful. Assuming no cut in places like these lowers A from 49 to 47. Arthur, home to a large Amish community, gets one of the larger predicted cuts for similar reasons.

Using cars per household instead did not fix this. Across the seven reform cities, lower ownership did not consistently go with larger parking reductions, and neither measure tells us whether a project would have built more homes if it could provide fewer spaces.

### Weakness 4. Chicago's own rules blur option B

Chicago began cutting apartment minimums near transit in 2015 and ended most minimums near CTA rail in July 2025. The model uses 0.5 spaces per apartment there as a middle value.

- If Chicago had nothing left to end near transit, B would be **163**.
- If it had never cut its apartment rule (1.0), B would be **1,102**. With every other high assumption too, it would be 2,347.

Option A is not affected.

### Weakness 5. Parking before reform rests on a small sample

The 1.25 spaces per renter vehicle comes from 15 suburban projects and says nothing reliable about differences between places (Step 4). Which towns still have a minimum is also only partly known: a repeal the model does not know about would be counted as still in force.

### Weakness 6. Step 6 still needs judgments

"Half of their cost" and "half of buildings" are reasoned middles, not measurements. Moving the first between a quarter and three quarters moves A from 71 to 28. Moving the second between a third and two-thirds moves it from 47 to 52. The 2,000-household density cutoff is a third judgment.

### Weakness 7. Smaller buildings rest on thinner evidence

- **Single-family homes are set to zero by assumption.** If some builders would drop a garage or driveway space, the estimate is too low. Treating them like apartments adds 34 homes.
- **2-4 unit buildings have no separate evidence** on how much parking builders drop. Lot sizes (1,000 square feet per home in Chicago, 2,000 elsewhere) are assumptions.
- **Replacement rates come from Chicago.** New suburban buildings often go on empty land, so 24% is too high for new small buildings there. That pushes the estimate down slightly.

### What is left out

- Conversions of existing buildings, shops and offices.
- Homes that become legal only if zoning also changes, such as fourplexes on single-family lots.
- More cars parked on the street.
- Building that moves from one part of Illinois to another.
- Cities that get parking through case-by-case approvals instead of a written rule.

## 5. What would improve it most

1. **Find evidence from car-dependent suburbs** that ended minimums. Nothing else matters as much.
2. **Get parking counts for many more projects,** to test the 1.25 and see how it differs between places.
3. **Use car ownership as well as commuting** to predict how much parking is dropped.
4. **Settle Chicago's rules near transit** by mapping where its 2025 repeal applies.
5. **Test whether parking or zoning limits building size** on typical suburban lots.
