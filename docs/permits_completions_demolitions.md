# From permits to finished homes: how every model gets there

*Updated 2026-12-19. Explains how each model turns permits into the headline outcome, net homes finished by the end of 2031. Definitions and the reasons for this outcome are in [What we count](MODEL_AND_ASSUMPTIONS.md#what-we-count); the numbers are in the [outcome summary](../prototypes/outcomes_il/output/summary.md).*

Every model follows the same three steps:

1. Estimate the **extra permits** a reform causes.
2. Subtract the **existing homes the reform causes to be demolished**, which gives **net permits**.
3. Work out what share of those net permits is **finished by the end of 2031**, which gives **net homes finished**.

The models differ in where the permits and demolitions come from. For step 3, every model now says how fast builders respond (a **ramp**) and follows each year's permits to completion. ADUs use their own closeout records; the other three share one calculation.

## Why everything starts from permits

Permits are the step the data actually records. City and Census permit records count authorizations: the city records behind ADUs and transit, and the Census Building Permits Survey counts that the fee and parking models start from. None of the evidence follows individual buildings to completion at a scale we could model from. So each model predicts extra permits first (mostly from observed data) and gets to finished homes afterward (estimated).

## Step 2: subtract demolitions

A new home that replaces an old one adds nothing to the stock, so each model subtracts the demolitions *caused by the reform*. Teardowns that would happen anyway are already in the baseline.

| Model | Demolition rule | Where it comes from |
|---|---|---|
| **ADUs** | None | Assumed: an ADU is added to a lot whose single-family home stays. ADUs built alongside a new house are left out of the training data for this reason. |
| **Transit** | Extra demolitions on the same sites, depending on density; central case "the same mix of lots as today" | Chicago permits 2024–25, demolitions linked to new buildings at the same address or parcel (observed) |
| **Parking** | 24 per 100 extra homes in 2–4 unit buildings, 0.6 per 100 in 5+ unit buildings | Chicago: 713 homes removed per 2,979 new in 1–4 unit buildings, and 52 per 8,908 in 5+ (observed; `prototypes/parking_il/assumptions.yml`). Applying Chicago's rate statewide is an assumption, and the assumptions file notes it is too high for new subdivisions. |
| **Fees** | Chicago's rate, lowered where more building happens on open land | Chicago linked demolitions (observed), adjusted by area using national land-cover maps of land newly built on in 2014–2024 (estimated). Cook single-family homes come out around 26 per 100 and apartments around 4 per 100 ([method](../prototypes/fees_il/README.md)). |

## Step 3: turn net permits into finished homes

### Method A: ADUs follow each year's permits

The updated analytical ADU model predicts permits **year by year**. Permits start at 44.6% of the full pace in year 1 and 81.4% in year 2, based on phase observations from Raleigh, Durham and Tacoma. Tacoma's phase observations use full May-to-May policy years from May 1, 2019. Each year's permits are then followed through a closeout schedule built from 3,995 ADU permits in Austin, Minneapolis, Portland and Seattle ([validation](permit_to_completion_validation.md)). The schedule is the share of permits closed out in the same calendar year, one year later, and so on:

| Years after the permit | 0 | +1 | +2 | +3 | +4 |
|---|---:|---:|---:|---:|---:|
| Share closed out | 20.9% | 48.9% | 15.9% | 5.8% | 3.1% |

Homes finished in a given year are the sum, over every earlier year's permits, of those permits times the share that closes out at that lag. With the updated central path:

- Year 1 yields about 138 finished homes from 657 permits.
- Year 2 yields about 572 from 1,197 new permits and the prior cohort.
- Years 3 through 5 add about 998, 1,257 and 1,352. Totals use unrounded values.

Over five years that is 6,269 permits and **4,317 finished (69%)** ([ADU results](../prototypes/adu_uptake_benchmarks/output/statewide_scenarios.md)).

What is observed and what is assumed:

- **Observed:** the closeout dates, in four non-Illinois cities.
- **Assumed:** that a closeout means the home is finished. It is an administrative proxy.
- **Not counted:** about 5% of permits had no closeout four years on. They might be late, missing from the records or abandoned, and are simply not counted as finished.

### Method B: a ramp, then Census build times (transit, parking and fees)

*Since 2026-12-17. Code: [`prototypes/completion_timing/timing_lib.R`](../prototypes/completion_timing/timing_lib.R).*

These models estimate a **full yearly pace** of extra permits. Builders do not reach that pace on the first day: sites, designs, financing and approvals take time. So each model has a ramp, the share of the full pace reached in each forecast year from 2027 through 2031. Then:

1. Permits arrive evenly within each year.
2. Each permit is finished a fixed build time later: the Census Survey of Construction average for the Midwest, 2021–25 (estimated by Census).
3. Only the share of permits ever built is counted: Chicago new-construction permits 2016–2020, followed to December 2026 (estimated).

| Building type | Months from permit to finished | Ever built | Finished by 2031 at full pace from day one |
|---|---:|---:|---:|
| Single-family | 9.1 | 97.7% | **83%** |
| 2–4 units | 13.3 | 93.2% | **73%** |
| 5+ units | 17.2 | 96.6% | **69%** |

The last column is what the old shortcut used, `(1 − months ÷ 60) × share ever built`. The shared calculation reproduces it when the ramp is full pace from day one, which the code checks.

- **Build times:** Census Survey of Construction averages for the Midwest, 2021–25 (estimated by Census). A fixed build time for every project is an assumption; slow projects finish later.
- **"Ever built":** Chicago new-construction permits issued 2016–2020, grouped into 3,923 projects and followed to their status in December 2026, counting homes ([Chicago estimate](../prototypes/completion_timing/output/chicago_ever_built.md)). A home counts as built if a permit for its site is complete or occupancy was approved (observed). Homes on permits that expired before the final inspection count as not built, which is the cautious reading. Counting them as built gives about 99.7% for every size.
- **What it replaced:** national completions divided by permits, 2010–24, from FRED: 98.6% single-family and 83.9% for apartments, giving shares of 84%, 65% and 60%. That was a ratio of totals, not permits followed one by one. Census completions also include homes built where no permit is needed, which pushed the single-family ratio up. It is kept as a low sensitivity.
- **Chicago stands in for Illinois (assumed).** Large buildings dominate Chicago's apartment total, and 99% of their homes were built; in 5–49 unit buildings it was 87–89%. If Illinois apartments are smaller on average, the true share is lower. At 88%, the apartment share at full pace would be 63% instead of 69%.
- **Source note:** the Census average tables, the FRED series and the Chicago permit status records were read; the survey's methodology page was not ([completion rates](../prototypes/completion_timing/output/summary.md)). The city portal notes that status is not available for every permit type; it was present for every new-construction permit used.

The app uses the same ramps since its 2026-12-17 refresh, and offers the transit and fee speeds as choices ([app plan](APP_PLAN.md)).

**The ramps, and where they come from:**

| Reform | Ramp, 2027–2031 (share of full pace) | Source | Kind |
|---|---|---|---|
| Fees, and parking's cost savings | 42%, 96%, 100%, 100%, 100% | [Mayer and Somerville (2000)](https://realestate.wharton.upenn.edu/wp-content/uploads/2017/03/331.pdf): quarterly permits in 44 US metros respond to a price rise over the current and the next five quarters. We read that as the pace rising evenly to full over six quarters. | Estimated in the source; the six-quarter reading is ours |
| Transit, and parking's extra homes per site | 3%, 35%, 50%, 84%, 100% | Average of two permit series measured after large upzonings, read from published charts: Auckland attached homes (7%, 28%, 43%, 68%, 100%) and São Paulo (0%, 41%, 57%, 100%, with year five assumed equal to year four) ([timing note](transit_response_timing.md)) | Estimated from charts; year five of São Paulo assumed |

**Why the ramps differ.** A fee cut makes an existing project cheaper. A project that was almost worth building can go ahead with the land and design it already has. A zoning change needs new sites, new designs and often land assembly before the first permit, and the studies show almost nothing in year one. Parking does both: dropping required spaces makes a project cheaper (fee-like), and on some sites it frees room for more homes (zoning-like).

**Worked example, fees.** At full pace from day one the fee model gives **12,117** net permits and **9,000** finished by 2031. The central ramp reaches 42% of the full yearly pace in 2027, 96% in 2028, and full pace from 2029 through 2031. After price feedback is re-solved, the model estimates **10,639 net permits** (about 88% of the immediate response) and **7,558 net homes finished by 2031**. The baseline uses 95,947 permits from 2021–2025 as the assumed five-year pace; it is not the earlier 97,250 baseline ([fee results](../prototypes/fees_il/output/summary.md)).

## Each model, start to finish

| Model | Extra permits | − Demolitions | = Net permits | × Share finished | = **Net homes finished by 2031** |
|---|---:|---:|---:|---|---:|
| ADUs | 6,269 | 0 | 6,269 | year by year, about 69% | **4,317** |
| Transit, 4–5 stories | 13,581 at full pace | 487 at full pace | 13,094 at full pace, **7,124** after the ramp | year by year, about 48% of ramped permits | **3,432** |
| Parking | — | subtracted by type | 49 after the ramps (38 in 5+, 11 in 2–4) | year by year, about 64% | **31** |
| Fees | 11,656 after the ramp | 1,018 | 10,639 | Census build times and ramp | **7,558** |

<a id="transit-worked-through"></a>**Moderate transit comparison worked through.** At full pace, allowing about 3–4 stories adds 6,451 permits beyond what would happen anyway. 935 more existing homes are torn down than without the reform, which leaves 5,516 net, or about 1,103 a year. The central ramp gives 3%, 35%, 50%, 84% and 100% of that pace in 2027–2031 (37, 382, 553, 925 and 1,103), which totals about 3,000 net permits. Demolitions follow the same schedule. These are almost all apartments, which take 17.2 months, so only permits issued by about month 43 finish by 2031: 0, 20, 225, 463 and 738 finished, or about **1,450** ([timing table](../prototypes/tod_il/output/block_projection_summary.md#timing)). At full pace from day one, about 69% of 5,516, or 3,800 homes, would finish by 2031.

**Fees worked through.** See the worked example above. The model also uses the finished-home figure for its price feedback: more homes by 2031 lower prices a little (0.169% statewide), which trims the gain ([fee results](../prototypes/fees_il/output/summary.md)). With fewer homes finished by 2031 than under full pace from day one, the price falls less (0.202%).

**Parking.** Under the central ramps, the model gives about **49 net permits** and **31 finished by 2031**. Its cost channel follows the fee ramp and its density channel follows the transit ramp. Almost all are in apartment buildings; single-family homes add none, by assumption ([parking model](../prototypes/parking_il/README.md)).

## Current-law construction and housing growth

1. **Permits:** the outcome window is illustratively **2027–2031**. The baseline uses 95,947 permits, the observed Illinois BPS total for 2021–2025, as its assumed five-year pace for 2027–2031 (19,189 a year). The 2025 observed cohort and a 2026 pre-window cohort assumed at the same annual pace enter the starting pipeline; a complete 2026 annual BPS file is not yet available.
2. **Finished:** follow each annual cohort, using the same fixed Midwest times as the non-ADU reforms, then apply Chicago's shares ever built. This estimates **92,763** completions, including **19,459** from pre-2027 permits. For example, 7,730 homes were permitted in 2+ unit buildings in 2025; with permits evenly distributed over that year and a 17.2-month lag, 5.2 months of that cohort would finish after the start of 2027: 7,730 × 5.2/12 × 96.6% ≈ **3,236**. See the [cohort table](../prototypes/outcomes_il/output/baseline_cohorts.csv) and [yearly totals](../prototypes/outcomes_il/output/baseline_completions_by_year.csv).
3. **Net growth.** Illinois added an estimated 51,071 homes from 2022 to 2025 (ACS one-year table B25001). Extending that three-year trend for five years gives **85,118 net homes**. The change in stock already reflects losses. For each market, add the change in projected gross completions relative to the current market to the ACS trend. Other sources of stock change stay fixed.

Both baseline and reform share the pre-reform pipeline, so it cancels from the difference. Extra permits generated by a new reform start in year 1; some finish after year 5. The previous steady-pipeline shortcut gave 82,548 net homes, 552 more, by assuming the pre-window completions equal the late permits that finish afterward. The fixed build times and uniform monthly distribution are assumptions, not observed project-level schedules; long delays or already-abandoned permits can change the result. Census state annual rows and timing tables were read, not the complete survey methodology.

## Where the chain is weakest

1. **The ramps are thin evidence.** The fee ramp rests on one metro panel from 1985–96 (Mayer and Somerville), read as a six-quarter rise, with Topel and Rosen (1988, abstract only) agreeing. A slower US estimate (Caldera and Johansson 2011, 7.2% of the gap closed each quarter) would give 5,700 fee homes finished, or 4,000 if the model's pace is treated as mature. The transit ramp rests on two cities' charts. Each model reports these cases ([fee timing](../prototypes/fees_il/output/summary.md#response-timing), [transit timing](../prototypes/tod_il/output/block_projection_summary.md#timing)).
2. **The completion data come from elsewhere.** ADU closeouts come from four cities outside Illinois. The other build times are Midwest averages, and the "ever built" shares come from Chicago alone.
3. **Demolitions are counted when the replacement is finished.** In reality the old home comes down first, so for projects still under construction in year five, the stock is briefly lower than these numbers say.
4. **Chicago's demolition rates stand in for the whole state.** Transit and parking apply them directly. Fees lower them for open land, but how often already-built land gets rebuilt outside Chicago is assumed.
5. **ADU permits that only legalize an existing unit** count as new homes at the 100% central "adds a home" estimate ([share of ADUs that add a home](MODEL_AND_ASSUMPTIONS.md#share-of-adus-that-add-a-home)). They add no stock, so under the finished-homes headline ADUs may be overstated. The app's slider ranges from 75% to 100% to test this assumption.
6. **Finished homes are not quite stock growth.** Conversions of existing buildings and informal units are outside every model, and the ACS and address-count ranges show the baseline itself is uncertain by about a factor of two.
