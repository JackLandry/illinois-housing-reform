# Model & Assumptions Overview

This document explains how the Illinois Housing Reform Simulation works, what it assumes and what it cannot tell you. The first four sections need no technical background. The sections on each reform give the equations, a worked example, the assumptions and the tests.

Every input carries one of three labels. **Observed** means counted in data. **Estimated** means calculated from data with a model. **Assumed** means a judgment, or a value set by the Challenge.

# Purpose and Scope

## 1. The question

If Illinois changed one housing rule statewide, how many more homes would be finished over the next five years than under current law? The tool answers this for all five of the Challenge's benchmark reforms, one at a time.

| Reform | What we model |
|---|---|
| **Development fees** | The Challenge's assumed $50,000 fee per new home falls by half, to $25,000. |
| **Missing Middle** | Two to six homes, up to three stories, become legal on lots now limited to one single-family home. |
| **Accessory dwelling units (ADUs)** | Every municipality allows one ADU of at least 600 sq ft on a lot with an existing single-family home, with no added parking. |
| **Transit-oriented density** | Apartments of about 4–5 stories become legal near rail and frequent buses (one home per 400 sq ft of land, floor-area ratio 2.0). A 3–4 story version is reported beside it. |
| **Parking reform** | Every minimum parking requirement still in force for new homes ends. |

**In scope:** net homes permitted and finished statewide in 2027–2031, what drives each result, how far it moves when assumptions change, and how it changes in other building markets.

**Out of scope:** rents and affordability, who gains or loses, the combined effect of several reforms, conversions of existing buildings, informal units, and results for any one town or lot.

# Intended Users and Appropriate Use Cases

## 2. Who should use it, and for what

The tool is for Illinois legislators and their staff, state housing and planning agencies, and the advocates and researchers who brief them. The app needs no modeling background. This document is for readers who want more methodological detail on the estimates.

| Good uses | Poor uses |
|---|---|
| Comparing the statewide scale of reforms: thousands of homes, or tens | Predicting what a town, station area or block would get |
| Seeing why one reform adds more than another | Setting a fee. The $50,000 is a Challenge assumption, not a measured Illinois fee |
| Finding which assumptions deserve better evidence before a vote | Adding reforms together to score a package |
| Testing how a slump or boom would change the comparison | Estimating rents, affordability or displacement |

# Results

## 3. Results at a glance

Extra net homes by the end of 2031, compared with current law.

| Reform | Net homes finished | Range | Above baseline (85,118) | Net permits | Permit range | What the range changes |
|---|---:|---:|---:|---:|---:|---|
| Development fees | **7,558** | 4,291–11,044 | 8.9% | 10,639 | 6,094–15,727 | How strongly building responds to a better margin |
| Missing Middle | **5,483** | 906–15,051 | 6.4% | 14,266 | 3,018–42,667 | Sale price 10% lower or higher, with an extra building cost of 26% or none |
| ADUs | **4,317** | 1,819–10,464 | 5.1% | 6,269 | 2,642–15,197 | Limited adoption to California-like adoption |
| Transit density | **3,432** | 1,414–8,412 | 4.0% | 7,124 | 2,936–17,460 | Effect of zoning in Chicago, and how much of it carries over elsewhere |
| Parking reform | **31** | 8–105 | 0.04% | 49 | 13–162 | Spaces builders drop, and how strongly they respond to the savings |

**How to read the ranges.** Each one moves the main assumption behind that reform, or two for Missing Middle, transit and parking, and holds everything else at its middle value. The ends are our judgments of what is reasonable, informed by published estimates where they exist. They are not statistical confidence intervals, and results outside them are possible. Timing is tested separately (see section 11, Which assumptions move the results most).

**How sure is the order?** The top four ranges overlap, so the order is not certain. Fees lead by 2,075 homes. Missing Middle would pass them if its new homes sold for 10% more than we assume (9,256 homes), and would fall to fourth, behind ADUs and transit, if they sold for 10% less (3,225).

# Methodological Approach

<a id="what-we-count"></a>

## 4. How the model works

### Four steps, the same for every reform

| Step | Question | Where the answer comes from |
|---|---|---|
| 1. Base | What would be built anyway where the reform applies? | Census permits and local conditions |
| 2. Response | How much more would be built once builders and owners fully adjust? | Evidence specific to each reform: prices, zoning differences or adoption elsewhere |
| 3. Pace | How quickly do they adjust? | Permit histories after similar changes |
| 4. Completion | How many are finished by the end of 2031, after subtracting homes torn down? | Census build times and demolition records |

As an equation:

`extra homes finished = Σ over years ( base × response × pace in that year × share finished by 2031 ) − homes torn down or no longer built`

The five reforms differ mostly in steps 1 and 2. For example, a fee cut has a small response on a base of every new home in the state. Transit density has a large response on a base of about 2,400 homes.

### What we count: net homes finished

The headline is the number of homes **completed by the end of 2031** because of the reform, **minus existing homes demolished** for them. This is the Handbook's "housing stock growth" outcome. **Net permits** are reported beside it.

We lead with finished homes because a permit is not yet a place to live, and permits overstate some reforms more than others. At a steady pace, about 83% of single-family homes permitted over five years are finished by the end of year five, against 69% of homes in buildings with five or more. We keep permits because they are the best-recorded step and show a reform's eventual size. We do not use housing starts because Illinois has no statewide count of them.

### The baseline: 85,118 net homes

| Measure | Homes | Label |
|---|---:|---|
| Permits at the 2021–25 pace of 19,189 a year (51,403 single-family, 44,544 in larger buildings) | 95,947 | Observed for 2021–25, assumed to continue |
| Homes completed, including 19,459 permitted before 2027 | 92,763 | Estimated |
| Housing stock growth, 2022–25 | 51,071 over three years | Observed in Census ACS B25001 |
| **Net housing growth** | **85,118** | Assume the same annual gain for five years |

- **Completions.** Permits are spread evenly through each year and finished after average Midwest build times: 9.1 months for single-family homes and 17.2 months for larger buildings (Census Survey of Construction, 2021–25). Some permits are never used. Chicago's records show 97.7% of single-family homes and 96.6% of apartments permitted were eventually built, and we apply those shares statewide.
- **Net housing growth.** Census estimates rose from 5,452,461 homes in 2022 to 5,503,532 in 2025. Multiplying the difference by five thirds gives the baseline. The [Census housing estimates](https://www2.census.gov/programs-surveys/popest/technical-documentation/methodology/2020-2025/2025-hu-meth.pdf) used to weight the ACS account for demolitions using American Housing Survey loss rates and disaster losses using FEMA records. Subtracting losses again would count them twice. The permit and completion estimates describe the construction pipeline separately.
- **Homes permitted before 2027** are in both the baseline and every reform, so they cancel out of the comparison.

**How reliable is the permit projection?** We tested the five-year permit rule on historical data. This test covers gross permits only.

| Starting years tested | Typical miss, total permits | Middle 80% of outcomes, as a share of the projection |
|---|---:|---:|
| 1984–2020 (37 tests) | 15% | 44% to 146% |
| 2003–2020 only (18 tests) | 32% | 31% to 146% |

The stock trend also depends on the period chosen. Using 2023–25 alone gives 82,013 homes over five years. (See section 10, If the building market changes.)

### Pace: how quickly each reform takes hold

| Reform | Share of full yearly pace, years 1–5 | Source |
|---|---|---|
| Fees, and parking's cost savings | 42%, 96%, 100%, 100%, 100% | Permits in 44 U.S. metros respond to a price change over six quarters (Mayer and Somerville 2000). The even rise is our reading. |
| Transit density, Missing Middle, and parking's extra room on a lot | 3%, 35%, 50%, 84%, 100% | Average of permits after large upzonings in Auckland (Greenaway-McGrevy and Phillips 2023, figure 6) and São Paulo (Anagol, Ferreira and Rexer, figure 4), read from the charts. |
| ADUs | 45%, 81%, 100%, 100%, 100% | Permits in Raleigh, Durham and Tacoma after they legalized ADUs. |

The paces differ because the reforms work differently. A fee cut helps projects that are already close to paying for themselves. New zoning needs new sites, designs and financing. ADUs depend on homeowners learning the rules and hiring a builder.

### Completion and demolition

ADUs finish on the schedule observed in Austin, Minneapolis, Portland and Seattle. The other reforms use the baseline's build times. An apartment permit issued after about mid-2030 is not finished by the end of 2031, which is why only 38% of Missing Middle's permits and 48% of transit's are finished in time.

New buildings often replace old ones. We subtract those homes using Chicago demolition permits matched to the new building on the same site.

### Price feedback

More homes lower prices slightly, which discourages some building. The fee and parking models solve for the statewide price at which demand absorbs the added homes, assuming demand rises 0.8% for each 1% fall in price. The effect is small. Prices fall 0.17% under the fee cut, which removes about 200 permits. The other models leave this out.

# Core Assumptions and Their Rationale

The assumptions that matter differ by reform, because each rests on its own evidence and local conditions. Each table gives the value and why we use it: [development fees](#development-fees), [Missing Middle](#missing-middle), [ADUs](#accessory-dwelling-units), [transit density](#transit-oriented-density) and [parking](#parking-requirement-reduction). Every estimate also assumes the state law works as written, with local rules neither blocking it nor going further.

# Data Sources and Cleaning Steps

All data are public. The [data provenance file](DATA_PROVENANCE.md) lists every dataset with its version, access date, license, processing and limits.

| Data | Years | Used for | Main cleaning steps |
|---|---|---|---|
| Census Building Permits Survey | 1980–2025 | Baseline; base for fees, parking and Missing Middle | Group by building size. Spread each town's permits over neighborhoods by address growth |
| American Community Survey (ACS) tables and microdata | 2020–24; 2022–24 | Home values, rents, commuting, vehicles, housing stock | Match to census tracts. Fill suppressed values |
| Census address counts | 2020–26 | Where new homes go | Geographic allocation |
| [Census Survey of Construction](https://www.census.gov/construction/nrc/data/time.html): months from permit to start and from start to completion | 2021–25 | Completion | Midwest averages by building size |
| Illinois property transfers (MyDec) | 2019–26 | Sale prices of new homes | Screen out non-market sales and match to counties: 28,036 new-home sales, 713,814 resales |
| Chicago building and demolition permits | 2021–25 | Transit response, demolitions, share built | One row per project. For 2021–23, take unit counts from permit text; totals are 3% above the Census count |
| Chicago zoning maps | 2016, current | Transit and Missing Middle response | Assign each lot the zoning it had before the permits |
| Cook County parcels (maps of individual lots) | 2020 | Used in Chicago only, to check the block-based transit results lot by lot | 520,970 lots near transit. No statewide prediction reads a parcel file |
| Transit schedules (GTFS) | 2026 | Area near transit | Find rail stations and routes with a bus at least every 15 minutes at rush hour |
| ADU permits from city and county records: California, Bend, Boise, Chicago’s pilot areas, Durham, Minneapolis, Portland, Raleigh, Tacoma and Wake County | Mostly 2020–25 | ADU adoption | Keep ADUs at existing homes: 35,446 permits in 305 markets |
| Baum-Snow and Han housing supply estimates | 2000–10 | Response to costs | Convert to permits using Census counts |

**What data Illinois lacks, and what we did instead**

| Gap | Workaround | Consequence |
|---|---|---|
| No statewide zoning map | Infer limits from existing density outside Chicago. In six suburbs with maps, real zoning gives about 14% fewer transit homes | Transit and Missing Middle results are less certain outside Chicago |
| No survey of development fees | Use the Challenge's $50,000 | $50,000 is likely too high for Illinois (a few local schedules suggest $2,000–$8,000), so the fee result is likely too high |
| No statewide list of parking minimums | Assume a town still has one unless we found it was ended. We checked 60 places, mostly from search summaries | A repeal we missed would make the result slightly too high |
| No statewide completion records | Midwest build times | Regional averages stand in for Illinois |

# The Five Reforms

Each section has the same parts: the result, how it works, a worked example, the key assumptions, what happens when they change, and what to be careful about. They run from the largest estimate to the smallest.

<a id="5-development-fee-reduction"></a>
<a id="development-fees"></a>

## 5. Development fee reduction

**Result: 7,558 net homes finished** (range 4,291–11,044), from 10,639 net permits. Governments would collect about **$2.1 billion less** over five years.

### How it works

The model treats a $25,000 saving like a $25,000 rise in what a home sells for. Economists have measured how building responds to prices, so that response can be applied to the fee cut.

1. **Start with the baseline** of 95,947 permits by county and building type.
2. **Value a new home in each county.** Single-family values blend local new-home sales with a prediction from resales. Apartment values come from local rents, raised 40.9% for a new building and capitalized at 5.75%.
3. **Apply the response:**

   `extra permits at full pace = baseline × ( (p + $25,000 ÷ value)^e − 1 )`

   where *e* is the percentage rise in building for a 1% rise in value, and *p* is the statewide price after feedback (0.998, a fall of 0.17%).
4. **Subtract demolitions.** Take Chicago's teardown rate and lower it where more new homes go on open land.
5. **Apply the pace and build times.**

### Worked example

**Two ways to forecast the response.** Suppose a town has 10,000 homes both then and now. In the decade Baum-Snow and Han studied, builders normally added 500 homes, and a 1% price rise led them to add 10 more. Today, builders expect to add only 200 homes over the next decade.

Both methods agree about the past. They disagree about what stays constant when building slows:

| Method | What stays constant | Historical ratio | Forecast (10 years) | Forecast (5 years) |
|---|---|---|---:|---:|
| **Scale to existing homes** | Share of total homes (10,000) | 10 ÷ 10,000 = 0.1% | 10 extra homes | 5 extra homes |
| **Scale to planned building** | Share of new construction | 10 ÷ 500 = 2% | 4 extra homes | **2 extra homes** |

The first method assumes builders can add just as many extra homes as before, even though they now build less than half as many. The second assumes a 1% price rise still expands their output by the same 2%.

**Why we use the second approach.** Two reasons:

- **Illinois built faster in the study period.** Applying the old response directly to today’s existing homes risks overstating new permits.
- **Total homes mix different outcomes.** A change in the total number of homes can include fewer demolitions or homes split into apartments—not just new construction permits.

**The Cook County conversion.** For a 1% price rise, the study’s new construction estimates imply extra homes equal to about 0.059% of Cook’s 2,096,143 homes in 2000, or 1,237 homes. Divide by the 127,565 units authorized over the same decade, 2001–2010. That gives **0.97% more construction**, so we use *e* = 0.97 with today’s permit forecast.

**Why we combine neighborhoods.** Suppose two neighborhoods would each add one home if prices rose 1%. Where builders usually build 100 homes, that’s a 1% increase. Where they build just two, it’s 50%. In the second neighborhood, even a one-home estimation error changes the answer by 50 percentage points. With no permits, we can’t calculate a percentage at all.

In our [tract-level test](../prototypes/fees_il/elasticity_geography/output/comparison.md), 109 of 2,421 tracts had elasticities above 20. The formula raises the price change factor to that power, so a few neighborhoods can dominate the state forecast. We average tract estimates within counties by occupied homes, then combine converted county elasticities within regions by historical permits. This sacrifices local detail to reduce the influence of small counts.

**Applying the fee cut.** On a $500,000 Cook County house, the fee falls 50%, but the saving is only 5% of home value. Building rises by (0.998 + 0.05)^0.970 − 1 = 4.7% at full pace, or about 4.1% over five years because the first year is slow. About a quarter of those homes replace an existing one, so the net gain is about 3.1%.

An average new apartment is worth $232,435, so $25,000 is 10.8% of its value and the response is larger. That is why apartments supply 62% of the added permits.

### Key assumptions

| Assumption | Value | Label | Rationale |
|---|---|---|---|
| Starting fee | $50,000 a home | Set by the Challenge | Not measured in Illinois. |
| Response to a 1% gain in value | Cook 0.97, collar counties 0.98, rest of Illinois 2.39 | Estimated | Baum-Snow and Han's neighborhood estimates, converted to permits. |
| Landowners' share of the saving | No separate deduction | Assumed | The response was measured when prices, and usually lots, were rising, so it already reflects dearer land. Deducting it again would count it twice. |
| Services continue | Someone else pays for them | Assumed | Otherwise the cut would slow building. |
| Homes torn down, per 100 new single-family homes | Cook 26, collar counties 19, rest of Illinois 14 | Estimated | Chicago records, scaled for open land. For apartments, 2.5 to 4.5. |

### Sensitivity

| Change | Net permits | Finished |
|---|---:|---:|
| **Central** | **10,639** | **7,558** |
| Weak response: 0.90, 0.45, 1.28 (low end) | 6,094 | 4,291 |
| Strong response: 2.19, 2.19, 2.39 (high end) | 15,727 | 11,044 |
| Slower published pace / slowest reading of it | 8,803 / 6,134 | 5,628 / 3,922 |
| Full pace from day one | 12,117 | 9,000 |
| Starting fee of $20,000, halved | 4,107 | 2,920 |
| Starting fee of $10,000, halved | 2,029 | 1,443 |
| Saving measured against building cost, not value | 8,497 | — |
| Earlier model with a separate landowner deduction | 6,743 | about 4,800 |

The low end uses a more flexible version of the same estimates. Outside the Chicago area it rests on 93 neighborhoods in three counties. The high end uses the 2.19 that Paciorek (2013, working paper) reports for metropolitan Chicago.

**What it costs.** Baseline homes would pay $2.40 billion less. Added homes would bring in $0.29 billion at the lower rate. The net loss is **$2.11 billion**, or about $198,000 per net added permit. This leaves out other taxes and the cost of infrastructure.

### What to be careful about

- **The result is nearly proportional to a fee nobody has measured for Illinois.** A few municipal fee schedules we looked at suggest $2,000–$8,000 a home. If that is typical, halving fees would do far less.
- **Towns could respond** with other charges or slower approvals. Either would shrink the gain.
- **76 counties borrow the "rest of Illinois" response** because they have no estimate of their own.
- **The model cannot say who keeps the saving:** builders, landowners, or buyers and renters.

Details: [fee model](../prototypes/fees_il/README.md), [evidence](fee_cut_elasticity_and_implementation.md), [value tests](../prototypes/fees_il/value_validation.md).

<a id="missing-middle"></a>

## 6. Missing Middle

**Result: 5,483 net homes finished** (range 906–15,051), from 14,266 net permits.

| Homes allowed per lot | Net permits | Net homes finished | Range |
|---|---:|---:|---:|
| Two | 3,078 | 644 | 394–940 |
| Four | 9,746 | 3,504 | 378–12,234 |
| **Six (benchmark)** | **14,266** | **5,483** | 906–15,051 |

A limit of four homes delivers 64% of the gain from six.

### How it works

We assume 75% of 51,403 planned single-family sites gain a new option (about 38,552 sites) and test 50% to 100%. Standard lot and zoning rules suggest 67% in [Chicago](../prototypes/missing_middle/chicago_eligibility.R) (1,197 of 1,787 classified projects) and 59% in [Naperville](../prototypes/missing_middle/suburban_eligibility.md) (152 of 258 matched parcels). Chicago block exceptions can lower its share. Naperville’s planned developments may restrict more lots than base zoning suggests, which is why we test a higher statewide share. Neither sample represents Illinois. Some Census one-unit permits cover townhouses.

Most of the gain comes from sites where a builder already plans one single-family home. The model asks whether several smaller homes would pay better on the same land.

1. **Value the planned home.** Take 20 representative new-home sale prices in each county, with Chicago separate, from Illinois property transfer records (MyDec, 2021–25). Subtract land, using the county's typical land share from Federal Housing Finance Agency data. Then subtract soft costs (10.8% of the price) and profit (11%), both from the National Association of Home Builders' 2024 cost survey. What remains is the implied construction budget.
2. **Compare the alternatives.** For each size from two to six that fits on the lot:

   `gain = 78.2% × added sale revenue − added construction cost`

   The 78.2% is what is left after 10.8% for soft costs and 11% for profit. The builder picks the size with the largest gain, or keeps the single-family home if nothing gains.
3. **Count the switches.** Multiply by the sites affected, the share of builders who switch, and the pace. About 2,574 of the 51,403 planned homes are replaced over five years.
4. **Add extra sites.** In Chicago, lots zoned for two or more homes were more likely to see building than one-home lots in the same tract: 59.7% more if they held a single-family home, 47.7% if vacant. We credit half of each gap to zoning, and scale it in each county by how well small buildings pay there relative to a fixed Chicago benchmark (2,000 sq ft, zero fees).
5. **Net out and finish.** Subtract the single-family homes no longer built and the homes torn down. Then apply build times.

| Source of the gain | Net homes finished |
|---|---:|
| Planned single-family homes that become two to six homes | 3,816 |
| Extra building on vacant lots | 968 |
| Extra redevelopment of existing homes | 700 |

### Worked example

A builder in suburban Cook County plans a single-family home that would sell for $562,500.

| | Single-family home | Four homes |
|---|---:|---:|
| Sale revenue | $562,500 | $1,237,800 (four at 55% of the price) |
| Left after soft costs and profit (78.2%) | $439,900 | $968,000 |
| Land, the same either way | $160,300 | $160,300 |
| Construction | $279,600 (3,286 sq ft at $85) | $536,000 (6,000 sq ft at $89) |
| **Gain over the single-family home** | | **$271,700** |

The fourplex wins on a lot that fits four homes. If each of the four homes sold for 10% less, with the single-family price unchanged, the gain would fall to about $174,900.

### Key assumptions

| Assumption | Value | Label | Rationale |
|---|---|---|---|
| Planned homes affected | 75% of 51,403 | Assumed | At 50% and 100%, the estimates are 3,656 and 7,311 finished homes. |
| Price of each smaller home, relative to a single-family home | Two: 62%. Three or four: 55%. Five or six: 50%. Chicago: 75%, 68%, 66% | Estimated | Values Census respondents report for their own homes, 2022–24, adjusted for rooms, age and area. Not sale prices. |
| Construction cost per sq ft | Same for two homes, 5% more for three to six | Assumed | A Washington State guide puts fourplexes and sixplexes 5–6% above duplexes. A California study found 10–26% more. |
| Detached floor area | Chicago 2,507 sq ft, suburban Cook 3,286, elsewhere 2,158 | Estimated | Cook assessor medians for 2020–24 builds and the median of 2022–24 Census Midwest annual medians for houses built for sale. Each alternative home uses 1,500 sq ft. No separate fee is charged. |
| Builders who switch when it pays | 50% in year one, rising to 90% in year five | Assumed | No Illinois evidence. |
| Soft costs and required profit | 10.8% and 11% of revenue | Assumed | National survey of single-family builders. |
| Land needed per home | About 1,631 sq ft | Estimated | 9,632 suburban lots, applied statewide. |

### Sensitivity

| Change | Net homes finished |
|---|---:|
| **Central** | **5,483** |
| Each smaller home sells for 10% less / 10% more | 3,225 / 9,256 |
| Land takes a 25% smaller / larger share of the price | 3,483 / 7,275 |
| Construction premium of 26% / none | 3,289 / 6,551 |
| Price and premium together (the range) | 906 / 15,051 |
| Slow / fast pace | 2,367 / 9,617 |
| No extra sites, planned switches only | 3,816 |
| No limit on what fits on a lot | 8,953 |

### What to be careful about

- **Construction costs are inferred.** Dividing the same budget by more square feet makes the alternatives look cheaper. With a 2,000 sq ft detached house statewide, the model adds 1,043 homes. Using local sizes also changes how many extra sites the model predicts. Recalibrating the Chicago activity benchmark to the larger house reduces the total to 4,596.
- **Land prices stay fixed.** If builders bid up lots that can hold more homes, fewer projects would pay.
- **The Chicago gap may not be caused by zoning.** Builders may prefer the streets already zoned for more homes. The vacant-lot estimate cannot rule out no effect.
- **It does not show what fits on any one lot.**

Details: [central model](../prototypes/missing_middle/statewide/implied.md), [two, four and six homes compared](../prototypes/missing_middle/statewide/policy.md).

<a id="accessory-dwelling-units"></a>

## 7. Accessory dwelling units

**Result: 4,317 net homes finished** (range 1,819–10,464), from 6,269 permits.

### How it works

The model learns how often homeowners add ADUs where they are broadly legal, then applies that to Illinois neighborhoods.

1. **Learn from other places.** Fit a statistical model (negative binomial) to 35,446 permits in 305 markets: Bend, Boise, Chicago's pilot areas, Durham, Minneapolis, Portland, Raleigh, Tacoma, Wake County and 296 in California. It relates permits per home to home values, ownership, housing type, education, age of housing and car access, and lets cities and states differ. California supplies most of the permits, so it is held to half the total weight by tract-year.
2. **Predict for Illinois.** Apply it to 3,509,548 single-family homes, treating Illinois as a typical state.
3. **Average over towns.** Some towns would adopt far more than others. Because high-adoption towns add more than low-adoption towns subtract, averaging raises the total by 37%.
4. **Subtract ADUs expected anyway.** About 6.5% of homes are already in places that allow them, for about 36 permits a year.
5. **Apply the pace and completion schedule.**

`added permits a year at full pace = Σ over tracts ( homes × predicted rate ) × 1.37 − permits expected anyway`

That gives 1,472 a year at full pace.

### Worked example

Take 10,000 single-family homes worth $300,000 each, otherwise average for Illinois. A typical town would see 3.45 ADU permits a year. Averaging over towns raises that to 4.71. The slow start leaves 4.26 full years out of five, so about 20 permits. About 14 are finished by the end of year five. If the homes were worth $600,000, the rate would be 9.61 a year instead of 4.71.

As a check, the statewide average is 4.3 a year per 10,000 homes. Observed rates outside California run from about 1.0 in Minneapolis to 16.4 in Bend.

### Key assumptions

| Assumption | Value | Label | Rationale |
|---|---|---|---|
| Illinois adopts like a typical state | State effects set to zero | Assumed | Illinois has no statewide record. Only seven states inform the comparison. |
| Differences between towns | A high-adoption town (one standard deviation up) has 2.2 times the typical rate | Estimated | Spread across the 305 markets. |
| Home values | Twice the value, about twice the permits | Estimated | Weakest below $200,000, which covers 38% of Illinois homes but only 44 of the observed permits. |
| Completion | 21% in the permit year, 70% by the next, 95% within five years | Estimated | Permit closeouts in Austin, Minneapolis, Portland and Seattle. |
| Every ADU adds a home | 100% | Assumed | Favorable to the reform. Tested below. |
| Homes torn down | None | Assumed | The existing home stays. |

<a id="sensitivity-and-limitations"></a>

### Sensitivity

| Change | Net permits | Finished |
|---|---:|---:|
| **Central** | **6,269** | **4,317** |
| Limited adoption: 10th percentile of simulated states (low end) | 2,642 | 1,819 |
| California-like adoption (high end) | 15,197 | 10,464 |
| Slow pace: rises evenly to full in year five | 4,415 | 2,705 |
| Fast pace: half in year one, full in year two | 6,622 | 4,643 |
| Only 75% of ADUs add a home | 4,702 | 3,238 |

<a id="share-of-adus-that-add-a-home"></a>**Does every ADU add a home?** Some become offices, guest rooms or short-term rentals, and some permits legalize a unit that already exists. Surveys found 80% used as a residence in Portland (2014) and 76% in Los Angeles (2020), with only the sections on use read. A California survey we could not access was reported secondhand at about 48%. We count 100%, reasoning that a homeowner who adds an office might otherwise have bought a larger home. That reasoning is untested, so the estimate is probably somewhat high.

### What to be careful about

- **Similar towns adopt at very different rates, and the model cannot fully explain why.** Left out of the fit, some places are far off: it predicts too many permits in Minneapolis and too few in Bend.
- **Rules are not measured one by one.** Setbacks, utility charges, permit review and homeowners' associations all affect adoption. Their effects are mixed into the differences between towns.
- **Lower-value areas are thinly covered.** Many owners there may lack the home equity to finance an ADU, so the estimate may be high in those areas.

Details: [model and validation](adu_pooled_model.md), [annual results](../prototypes/adu_uptake_benchmarks/output/statewide_scenarios.md).

<a id="transit-oriented-density"></a>

## 8. Transit-oriented density

**Result: 3,432 net homes finished** (range 1,414–8,412) at about 4–5 stories, from 7,124 net permits. At about 3–4 stories it is 1,446 homes (736–3,629), from 3,001 permits.

### Where it applies

Land within **half a mile** of a rail station or of a crossing of two frequent bus routes, or within **an eighth of a mile** of a frequent bus route. Frequent means at least every 15 minutes at rush hour. These distances follow Illinois's 2026 People Over Parking Act, so the reform uses a definition the state has already adopted. About 23% of Illinois homes are inside.

Some of that land gains nothing. In Chicago, we exclude land already zoned at or above the new limit. Elsewhere we have no zoning maps, so we guess current limits from how densely land is built. We exclude blocks with less than about 2,500 sq ft of land per home, the size of a standard single-family lot, because they probably already allow more than single-family homes. This is a judgment: some of those blocks could still gain under the new limit.

### How it works

1. **Measure what looser zoning does.** Compare Chicago land with different zoning **in the same census tract**, which holds the neighborhood roughly constant. Land zoned for about 4–5 stories got 4.27 times as many new homes per acre as standard single-family land (called RS-3, one home per 2,500 sq ft). Land zoned for 3–4 stories got 2.58 times as many. Land limited to large lots got 0.45 times as many. These rates use permits from 2021 to 2025. They count only homes the zoning already allowed, and leave out projects that needed a rezoning or planned development approval. Rezoning is endogenous: developers ask for it when a project already pencils out, so counting those homes would mistake demand for the effect of zoning. Each lot keeps its January 2016 zoning, so later rezonings do not move it between groups.
2. **Predict what would be built anyway** on eligible land, from zoning, home values and density: 2,398 homes over five years.
3. **Apply the multiplier:**

   `extra homes = homes expected anyway × ( rate at the new limit ÷ rate at today's limit − 1 )`
4. **Subtract demolitions,** then apply the pace and build times. We assume looser zoning never removes fewer homes than today.

### Worked example

Take RS-3 land where 100 homes would be built anyway.

| | Built | Existing homes torn down | Net |
|---|---:|---:|---:|
| Today's zoning | 100 | 50 | 50 |
| 4–5 stories allowed | 427 | 50 | 377 |
| **Gain at full pace** | | | **327** |

Chicago permits show about 10 teardowns per 100 new homes at 4–5 stories, or 42 here. That comes from comparing different projects, not from watching an upzoning, so we hold teardowns at today's 50.

Statewide, the same steps give about 13,100 net homes at full pace. The slow start leaves 54% of them permitted within five years (7,124), and 48% of those are finished in time (3,432). Chicago supplies about 55% of the gain, suburban Cook 30%, the collar counties 13% and the rest of Illinois 2%.

### Key assumptions

| Assumption | Value | Label | Rationale |
|---|---|---|---|
| Effect of zoning | 4.27 times at 4–5 stories (95% range about 2.9–6.3) | Estimated | Chicago comparisons within tracts. |
| The same multiplier applies outside Chicago | 100% carryover | Assumed | Local values and density set how much each block would build anyway. No suburb has enough building to test the multiplier. |
| Zoning outside Chicago | Inferred from existing density, then scaled by the share of similar land that maps from 17 suburbs show as eligible | Assumed, partly estimated | No statewide map exists. |
| Homes torn down, per 100 new | 50 on RS-3 land today; 10 at 4–5 stories | Estimated | Chicago permits, 2024–25. |
| Teardowns under looser zoning | Never fewer than today | Assumed | More building should not save existing homes. This lowers the result by about 2%. |
| Parking | No cost from minimums | Observed (law) | The 2026 law already ended them here. |

<a id="transit-tested-range"></a>

### Sensitivity

| Change | Net permits | Finished |
|---|---:|---:|
| **Central** | **7,124** | **3,432** |
| Bottom of the Chicago range, and half of it elsewhere (low end) | 2,936 | 1,414 |
| Twice the Chicago effect, and 1.5 times that elsewhere (high end) | 17,460 | 8,412 |
| Half the effect outside Chicago only | 5,519 | 2,659 |
| Slow / fast pace | 3,273 / 9,820 | 1,486 / 5,997 |
| Full pace from day one | 13,094 | 9,021 |
| Compare residential streets only, at full pace | 5,800 | — |
| 25% of added homes would have been built elsewhere in Illinois | 5,343 | 2,574 |

**Why the high end could be this high.** The high case doubles the gain that the Chicago comparison implies, and also raises the response outside Chicago by half, so the total is about 2.4 times the central estimate.

The reason to double is a possible flaw in the comparison. We count homes built from 2021 to 2025 per acre on land that already allowed apartments, much of it zoned that way for years. On that land, builders have had a long time to use the best sites. Many of those lots now hold apartment buildings and will not be rebuilt soon, but their acres still count in the building rate. This lowers the rate. An upzoning would open land where apartments have not been allowed, so its best sites are still unused, and it might see more building per acre in the first five years than long-zoned land sees now.

For example, the comparison says that where standard single-family land gets 100 new homes, land allowing 4–5 stories gets about 427, a gain of 327. Doubling the gain means newly upzoned land would get about 754 instead, before demolitions.

We cannot measure how large this effect is, or be sure of its direction. A version of the comparison that accounts for how each lot was used in 2020 gives a similar result (4.40 times against 4.27), but a lot's use does not show how much room it has left. The bias could also run the other way: apartment zoning may have been placed where builders already wanted to build, which would make the measured effect too large. The factor of two is our judgment, and no study gives it.

As a check on size, Auckland's 2016 upzoning added permits equal to about 4.1% of its homes in five years. The same share of the homes on eligible land in Illinois would be about 31,900 permits before demolitions. Our high case is 17,460 after demolitions, which change the total little. Auckland's housing market was much stronger than most of Illinois, so this shows only that the high case is not implausibly large.

### What to be careful about

- **The model compares places. It never observes an upzoning.** Looser zoning may sit on streets builders already prefer, which would make the estimate too high. Counting only residential streets cuts it by more than half. Chicago's own 2013 and 2015 transit rules showed no clear increase in permits. We do not use that result to set our estimate, for the reasons below.
- **About 45% of the gain is outside Chicago,** where zoning is inferred and the multiplier is borrowed. New York research (Rollet 2025) finds upzoning did little in cheaper neighborhoods.
- **Local errors cancel in the total.** Leaving out each of ten Chicago areas in turn, the model predicted 3,423 homes against 3,405 observed. Single areas ranged from half to nearly nine times the actual number.

### Why Chicago's 2013 and 2015 rules do not set our estimate

In 2013 and 2015 Chicago loosened rules on land near CTA and Metra stations. [Freemark (2019)](https://yonahfreemark.com/wp-content/uploads/2019/01/Freemark-Upzoning-Chicago.pdf) found no clear increase in permits from the extra density in the two to three years studied, with some weak positive evidence for 2015 when all eligible land is pooled. This is real local evidence and it counts against expecting much from small changes. We do not treat it as a measure of our proposal, for four reasons.

1. **Homes on single-family land were not tested.** The rules covered only business, commercial, downtown and manufacturing zoning. Residential-only land was excluded. Our proposal mainly changes what can be built on residential land that now allows one or two homes.
2. **The change was small.** Only about one-tenth of the eligible land (about half a square mile in each distance band) gained density: 33–50% more homes on sites that already allowed apartments. The rest gained only lower parking minimums. Our comparison is far larger. Where standard single-family land gets 100 new homes, land allowing 4–5 stories gets about 427.
3. **The permit results are too noisy to rule much out.** [We rebuilt the comparison](../replication/freemark/README.md) and followed it through 2025. For the land made eligible in 2015, the estimated change over 2015–22 is +43%, with a 95% range from −68% to +532%. That range includes no effect and also a very large one. A few buildings of 100–400 homes decide each district's yearly count.
4. **The comparisons are tangled with a building boom near stations.** Each one uses land farther from a station as the untreated group. The land closest to stations (eligible from 2013) later rose sharply, but in 2013–14 the next band out rose about as much before it was eligible. So the rise cannot be credited to the rules.

**What we did not dismiss.** A slow response does not obviously explain the result. Seven years after 2015, the newly eligible band had still not gained on the untreated band: it permitted 3.9 times as many homes per square mile before 2013 and 3.2 times as many in 2015–21. The reasons above explain why this is weak evidence about a large residential upzoning. They do not show that our upzoning would work. Looser zoning may still deliver much less than our comparison implies. The low case (2,936 net permits, against 7,124 centrally) shows part of that risk.

**Limits of this check.** Our rebuild only approximates the article's map and could not reproduce its sample sizes. The article's online appendix, which describes the ordinances, was not used. It is also unsettled how much of the 2015 parking reduction builders could use without extra city approval.

Details: [transit model](../prototypes/tod_il/README.md), [results and tests](../prototypes/tod_il/output/block_projection_summary.md), [evidence](transit_policy_and_evidence.md).

<a id="parking-requirement-reduction"></a>

## 9. Parking requirement reduction

**Result: 31 net homes finished** (range 8–105), from 49 net permits.

**Why so few?** Since June 2026, the People Over Parking Act has barred minimums near transit, where people drive least. The reform can only change what remains, mostly places where nearly everyone drives and builders would provide the parking anyway. If the state law had never passed, ending every minimum would add about 157 finished homes. Current law already allows that extra gain, so we do not credit it to a new reform.

### How it works

1. **Find the homes affected.** About 63,600 of the 95,900 baseline homes are outside the state law's area. Single-family homes are assumed to keep their garages, which leaves about 16,600 homes in buildings with two or more.
2. **Estimate today's parking:** 1.25 spaces for each vehicle that renter households own in the tract.
3. **Estimate how much builders drop.** The cut follows an S-shaped curve in the share of commuters who do not drive: 2% where 5% do not drive, 11% at 15%, 27% at 25%, and about 35% at 40% or more.
4. **Turn savings into homes, in two ways.** *Cheaper buildings:* half the cost of each dropped space counts as a gain, because residents valued the space. The response to costs is the same as in the fee model. *More room:* in dense areas, each dropped space frees 330 sq ft for more homes, in half of projects.
5. **Apply the pace and build times.**

### Worked example

Outside the Chicago region, about 3,970 homes in buildings of five or more are affected.

1. About 4% of commuters there do not drive, so builders cut parking by about 2%, from 1.65 to 1.61 spaces a home.
2. At about $16,200 a space, that saves about $530 a home. Half counts, or $265, roughly 0.16% of an apartment's value.
3. Building responds by 2.39 times as much, or about 0.4%.
4. That is about 16 homes at full pace, and 14 over five years after the slow start.

### Key assumptions

| Assumption | Value | Label | Rationale |
|---|---|---|---|
| How much parking builders drop | The curve above | Estimated | Seven cities that ended or cut minimums, compared with nearby areas that did not (Sohoni and Lee 2025). |
| Single-family homes keep their parking | No change | Assumed | About 97% of new single-family homes sold in the Midwest in 2025 had a garage for two or more cars. |
| Spaces per apartment today | 1.25 per renter vehicle | Estimated | 15 suburban rental projects. |
| Cost of a space | $8,000 on the surface plus land, or $35,000 in a garage, whichever is cheaper, plus soft costs | Assumed from published costs | Industry cost guides. |
| Value of a dropped space to residents | Half its cost | Assumed | Between nothing and its full cost, since builders drop only spaces worth less than they cost. |
| Projects where parking limits the number of homes | Half | Assumed | Between about one-third (Chicago and Seattle) and two-thirds or more (stricter rules in Seattle and New York) that built only what was required. |

### Sensitivity

| Change | Net permits | Finished |
|---|---:|---:|
| **Central** | **49** | **31** |
| Fewer spaces dropped, weak response (low end) | 13 | 8 |
| More spaces dropped, strong response (high end) | 162 | 105 |
| Every place cuts parking by 10% | 172 | 111 |
| Curve based on cars per household | 386 | 249 |
| Single-family homes cut parking too | 84 | 59 |
| All apartment parking in $35,000 garages | 114 | 74 |

Every case leaves parking last by a wide margin.

### What to be careful about

- **About 91% of the affected homes are in places more car-dependent than any city studied.** The curve is extended beyond its evidence.
- **The seven cities disagree.** Changes range from 8% more parking (Grand Rapids) to 49% less (Champaign), and some comparison areas are weak.
- **Today's parking rests on a small sample.** The 1.25 spaces per renter vehicle comes from 15 suburban projects. Local parking rules do not set the figure; they are used only to leave out towns that already ended minimums, and that list may be incomplete.
- **Parking reform may have benefits we do not count,** such as lower costs for residents and less paved land. We also do not count more cars parked on the street.

Details: [the parking model explained](parking_model_explained.md), [model](../prototypes/parking_il/README.md), [sources](parking_sources.md).

# Sensitivity Notes

## 10. If the building market changes

We scale single-family and apartment construction separately using historical permit volumes. For each market, add the change in projected gross completions relative to the current market to the ACS trend. Each market starts in 2027, so homes finished from earlier permits are the same in all four. Demolitions and other sources of stock change are assumed unchanged; this has not been tested.

| | Severe downturn (2009–13) | Weak (2010–14) | Current (2021–25) | Apartment boom (2015–19) |
|---|---:|---:|---:|---:|
| Single-family building, relative to current | 0.79 | 0.85 | 1.00 | 0.96 |
| Apartment building, relative to current | 0.53 | 0.69 | 1.00 | 1.35 |
| *Current-law net housing growth* | *61,839* | *68,915* | *85,118* | *93,945* |
| Development fees | 4,900 | 5,700 | 7,600 | 8,900 |
| Missing Middle | 4,300 | 4,600 | 5,500 | 5,300 |
| ADUs | 3,400 | 3,600 | 4,300 | 4,100 |
| Transit density | 1,800 | 2,400 | 3,400 | 4,600 |
| Parking reform | 17 | 22 | 31 | 42 |

The past permit counts are observed. We assume Missing Middle and ADUs move with single-family building, transit and parking with apartments, and fees with both. Fees lead in all four markets. Transit passes ADUs in an apartment boom. Rerunning the fee model in full for each market gives results within 0.7% of this shortcut. [Ranges for every market](../prototypes/market_environment/output/comparison_tables.md) are in the repository.

## 11. Which assumptions move the results most

Each row changes one input and holds the rest at their middle values. Results are net homes finished.

| Reform | Input | Less favorable | More favorable | Swing | In the range? |
|---|---|---:|---:|---:|---|
| Development fees | Response to a better margin | 4,291 | 11,044 | 6,800 | Yes |
| Development fees | Starting fee of $10,000, not $50,000 | 1,443 | — | 6,100 | No |
| Development fees | Pace | 3,922 | 9,000 | 5,100 | No |
| Missing Middle | Sale price ±10% and cost premium 26% to none, together | 906 | 15,051 | 14,100 | Yes |
| Missing Middle | Land's share of the price, ±25% | 3,483 | 7,275 | 3,800 | No |
| Missing Middle | Pace | 2,367 | 9,617 | 7,200 | No |
| ADUs | Adoption | 1,819 | 10,464 | 8,600 | Yes |
| ADUs | Share that adds a home, 75% | 3,238 | — | 1,100 | No |
| Transit density | Twice the zoning effect, or the bottom of its 95% range | 1,852 | 6,865 | 5,000 | Yes |
| Transit density | Pace | 1,486 | 5,997 | 4,500 | No |
| Parking reform | Spaces builders drop | 12 | 70 | 58 | Yes |

**The most useful new evidence** would be sale prices and construction costs for small multifamily buildings in Illinois, and a survey of actual development fees.

# Data Availability and Other States

## 12. Using the method where data are thinner

We rewrote the method so the state is a setting (`Rscript states/run_state.R in`) and ran it for **Indiana**, using mostly national data. These are first-pass results.

| Indiana, five years | Net permits | Net homes finished | Main gap |
|---|---:|---:|---|
| Baseline | — | 125,735 | Indiana ACS housing growth, 2022–25, projected for five years |
| Fee cut, $50,000 to $25,000 | 22,305 | 16,072 | Teardown rates borrowed from Illinois: 14 homes lost per 100 new single-family homes, 4.5 per 100 multifamily. Half or double the rates gives 16,853 or 14,486 homes |
| ADUs | 3,167 | 2,181 | Places that already allow ADUs are not subtracted. Range 816–6,352 |
| Transit density | 960 | 460 | Transit area comes from 2020-era national data. Chicago response borrowed |
| Parking reform | 343 | 214 | Today's parking is 1.25 spaces per renter vehicle, a ratio borrowed from Chicago-region projects. Local rules only mark places that already ended minimums. Costs are not Indiana data: $8,000 a surface space (assumed, within a national $5,000–10,000 range) or $35,000 in a garage (published Chicago figure), plus Illinois land prices outside Chicago and 18% soft costs |
| Missing Middle | 4,128 | 1,545 | Sale price ratios borrowed from Illinois. Only 5 of 91 counties respond. 10% lower or higher prices give 334–7,584 |

**Does the portable version work?** We ran it on Illinois, where we can compare it with our fuller Illinois model. The baseline and the parking permits (49) match. Transit does not.

Given the same transit area, the portable version finds **41% more transit homes outside Chicago** than the Illinois model does. The reason is one missing step. Neither version has zoning maps for most places, so both guess which land could gain from how densely it is built. That guess counts too much land. The Illinois model corrects it, using what zoning maps from suburbs show is actually eligible. The portable version has no maps to learn from and makes no correction.

Another state would also lack Illinois's detailed transit schedules and use the national transit file. With that file, the gap on Illinois is smaller, 23%, but still too high. So Indiana's transit estimate is probably too high as well.

**How accurate is Indiana's transit number?** Treat its 460 homes as a rough size, more likely high than low.

- **Transit area.** We did not process Indiana's current transit schedules. We used the Environmental Protection Agency's national Smart Location Database (2020-era schedules), calibrated on Illinois. In Illinois it covers about the same land as current schedules (145,000 against 143,000 acres) and gives 23% more homes than the Illinois model. Calibrated on Chicago and its suburbs and tested on the rest of Illinois, it gives 1.5 times the answer from real schedules, so error may be larger in smaller markets. It also misses service added or cut since 2020. A transit area half or one and a half times as large gives 230 or 690 homes.
- **Chicago response.** In Chicago, land allowing one home per 400 sq ft got 4.3 times as many homes as land in the same Census tract allowing one per 2,500 (95% range 2.9 to 6.3). Nothing tests whether Indiana builders would respond that way. The tested range, which mainly varies this response, is 130 to 1,390 homes.
- **Current zoning.** Indiana's zoning near transit was not collected. It is inferred from how densely land is already built.

**What another state needs**

| Piece | National data that exist everywhere | Local data that improve it |
|---|---|---|
| Baseline | ACS housing stock, permits and build times | Completion records |
| Fees | Census home values and rents, national supply estimates | Property sales, a fee survey |
| ADUs | Census neighborhood data and our 305-market model | Where ADUs are already legal |
| Transit | National transit file, Census blocks | Transit schedules, zoning maps |
| Parking | Census commuting and vehicles | Which places already ended minimums |
| Missing Middle | Census home values by building type | New-home sale prices, lot sizes |

**Why zoning maps matter for transit.** Without a map, the model guesses what each block allows today from how densely it is built. A map replaces that guess and answers three questions:

- **What is already legal?** Land that already allows apartments should get no credit for the reform.
- **Where is only a single-family home allowed?** This land gains the most. A block of large lots can look the same as a park edge, a campus or an industrial site without a map.
- **Does the Chicago effect hold here?** With maps and permits together, a state could compare building under different zoning itself, instead of borrowing Chicago's multiplier.

In Illinois, we tested the guess against maps from 17 suburbs, mostly in Cook County, leaving each out in turn. The adjusted guess was off by 14% for the average town and by 52% for the worst. A state does not need every map: maps for its largest transit towns would cover much of the affected land and give a check for the rest. The [National Zoning Atlas](https://www.zoningatlas.org/) is one place to look, though its coverage varies and maps should be checked against the local code.

Borrowed inputs are labeled in the [Indiana report](../states/in/output/summary.md). The [guide to adding a state](../states/README.md) lists what to replace, and [other states](OTHER_STATES_EVALUATION.md) reviews further candidates.

# How well do the models predict observed outcomes?

The [reform checks](reform_validation_results.md), [property value tests](../prototypes/fees_il/value_validation.md) and [ADU comparisons](adu_pooled_model.md) test individual steps. No comparison measures how many extra homes Illinois would finish under each reform.

| Model | What we checked | What we learned |
|---|---|---|
| Baseline | Used five years of Illinois permits to predict the next five at 37 historical starting dates. | The median absolute error was 15% of actual permits. It rose to 32% for the 18 most recent tests. |
| Development fees | Predicted new house prices and apartment rents in areas left out of the fit. | The average absolute error in the $25,000 cut as a share of property value was 1 percentage point for houses and 3.2 for apartments. We found no comparable fee cut to test how much construction would increase. |
| ADUs | Left cities out when estimating uptake and compared the assumed rollout with Seattle's permit history. | The model overpredicted Minneapolis and underpredicted Bend. Seattle's increase leveled off by year three. Whether it started more slowly than assumed depended on whether we counted ADUs built alongside new houses. |
| Transit density | Predicted construction in ten Chicago areas, leaving each out in turn. | The total was close (3,423 homes predicted, 3,405 observed). Errors canceled out. Individual predictions ranged from half to nearly nine times the observed count. |
| Transit density | Removed the largest one, five and ten projects from the Chicago comparison that accounts for prior lot use. | The construction ratio stayed between 4.4 and 4.6, compared with 4.4 before exclusions. The difference came mainly from larger projects on active lots. |
| Parking | Predicted each city's parking reduction from the other six reform cities. | The commuting curve missed by 18.0 percentage points on average, about the same as using the other cities' average reduction (18.2 points). |

**What the development fee test means.** The model turns the $25,000 cut into a share of each home's value, so an error in value is an error in the size of the cut. We predicted values for places the fit had not seen.

| | Typical miss in value | Typical size of the cut | Typical miss in the cut |
|---|---|---:|---:|
| Houses | $104,000 a home | 5% on a $500,000 house | 1 point, about a fifth of 5% |
| Apartments | $375 a month in rent | About 11% of an average apartment | 3.2 points, nearly a third of 11% |

For a house in the example, the true cut could typically be 4% or 6% where we estimate 5%. Apartment values are much less certain, partly because the rent sample is small. Predicting later years from earlier ones gave similar errors, and apartment rents came out $325 a month low on average, which would overstate the cut as a share of value. These are errors for single places. Some cancel in a statewide total, but we did not measure how much, and the test says nothing about how builders respond to the cut.

# Limitations and Known Edge Cases

## 13. Limits that apply to every reform

- **The reforms have not happened in Illinois.** Each estimate borrows from other places, from differences across Chicago neighborhoods, or from past price changes.
- **Results cannot be added.** Passing two reforms together could give less than the sum of their results, because the same project could count under both. It could also give more, because one reform can help the other: lower fees could make more transit apartments pay. The tool does not estimate which effect is larger.
- **Many homes arrive after 2031.** A five-year window favors fast reforms. About 62% of Missing Middle's permits and 52% of transit's would not be finished by then.
- **The ranges are partial.** Each moves one or two assumptions, while in reality several could be wrong at once.
- **Affordability is not measured.** We do not estimate rents, prices paid, or who would live in the homes.
- **Displacement is not measured.** We subtract homes torn down, but do not know who lived in them.
- **Infrastructure and housing need are not measured.**

**Known edge cases**

- *Small early losses.* Missing Middle slightly reduces finished homes in 2027 and 2028, because replacements take longer to build than the single-family homes they displace.
- *Duplex-only reform.* Extra redevelopment under a two-home limit finishes slightly fewer homes than it removes by 2031.
- *Six stories or more.* We do not report transit results at this height, because only 25 Chicago projects inform them.
- *Counties without their own estimates* borrow regional values in the fee model.

# Reproducing the Results

## 14. Code, tests and assumptions

The models are written in R, with package versions pinned to a dated snapshot. The app is plain JavaScript, needs no installation and works offline. AI tools wrote essentially all of the code under the author's direction ([disclosures](DISCLOSURES.md)).

| To do this | Run or open |
|---|---|
| Use the tool | `app/index.html` |
| See every model step in order | `bash scripts/rebuild.sh --list` |
| Check for missing inputs, then rebuild from public data | `bash scripts/rebuild.sh --check`, then `bash scripts/rebuild.sh` |
| Run the model tests | `Rscript scripts/test-r.R` |
| Change an assumption | The `assumptions.yml` file in a model's folder, or the labeled settings at the top of its script |

The tests check that the code does what this document says. For example, they check that permits are split correctly across year-ends, that no statewide prediction reads a parcel file, that the fee model changes nothing when there is no saving, and that the app's results match the models'. One input, Portland's ADU report, is a frozen copy in the repository because the city's download needs an API key. [Rebuilding the estimates](REBUILD.md) covers setup, run times and known gaps.
