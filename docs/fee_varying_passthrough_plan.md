# Plan: let the effect of a fee cut vary by place

**Status: built December 15, 2026.** The result is **8,872** net homes. Current methods and numbers are in the [fee README](../prototypes/fees_il/README.md#pass-through-by-area) and [results](../prototypes/fees_il/output/summary.md). The rough figures below are superseded. Changes from this plan: a curved adjustment for lot size, towns weighted by permits, Chicago split by ZIP code house values, and normal lot costs recalculated at about $8,000 (not $15,000) outside the nine-county Chicago area.

## The question

Cities charge builders fees for each new home, for things like roads, water and schools. The challenge asks what happens in Illinois if those fees fall from $50,000 to $25,000 per home.

Our [current model](../prototypes/fees_il/README.md) says 19,387 more homes would be permitted over five years, after subtracting homes demolished to make room. It works like this:

1. Start with the homes Illinois would permit anyway: 97,250 over five years.
2. Treat the $25,000 saving like a $25,000 increase in what the builder can sell the home for.
3. Assume that a 1% gain of this kind produces about 2% more homes. That 2 is called the *elasticity*, and it comes from published studies.

**The weakness is step 2.** It assumes the full $25,000 encourages building everywhere.

## Why the saving may not lead to homes

Picture two towns.

- **Town A has plenty of land where homes are allowed.** A cheaper home to build means more projects are worth doing. Builders build more.
- **Town B allows only a few more homes.** Builders already compete for those few lots. When fees fall by $25,000, each can afford to bid $25,000 more for a lot. The landowner gets the money and the number of homes stays the same, because zoning sets it.

So the plan estimates how much each part of Illinois resembles Town B, and counts less of the saving there. The portion counted is the **pass-through share**: 100% in Town A, 0% in Town B.

## How to tell the towns apart

We cannot see "tight zoning" directly, but it shows up in land prices. This idea comes from Gyourko and Krimmel (2021).

Compare two prices for the same piece of land:

- **As a building lot:** what a builder pays for a vacant lot where a home is allowed.
- **As extra yard:** what a homeowner pays for that much more yard.

If owners could freely split off land and sell it to builders, the two prices would end up about equal. A large gap suggests rules are preventing it. The authors call the gap a "zoning tax." Nobody pays it to a government. It is the extra price of permission to build.

### What the paper finds for Chicago

Median gap for a quarter-acre of land, from 2013–2018 sales:

| Distance from downtown | Gap | Sales used |
|---|---:|---:|
| Under 15 miles | $402,566 | 15 |
| 15–30 miles | $24,929 | 55 |
| Over 30 miles | $4,125 | 169 |

Reading the full paper changed the plan in four ways:

1. **Most of the Chicago area is not like San Francisco.** Outside the core the authors find "no strong evidence of economically high zoning taxes." They warn that the $402,566 figure rests on a few lots, mostly near downtown or in wealthy northern suburbs.
2. **Gaps vary widely within one metro.** At least a quarter of Chicago-area sales had a gap under $10,000. So we calculate a share for every sale and then average, instead of using one typical gap per area.
3. **There is a simpler way to value extra yard.** The paper estimates how much a larger lot raises a house's price. FHFA, a federal housing agency, already publishes that number for most Illinois counties.
4. **The paper does not study fees.** It measures the gap. Turning the gap into a pass-through share is our own step.

## The calculation

### 1. Price of a building lot (observed)

Use Illinois property transfer records, which are free and public domain. Keep 2021–2025 sales of one vacant parcel meant for a home. Remove family transfers, foreclosures, auctions, purchases by next-door neighbors, completed new homes, and lots priced at or above a typical local house. *Roughly* 3,800 sales remain with a usable lot size. The paper used 239 for the whole Chicago metro.

### 2. Value as extra yard (estimated from FHFA figures)

Multiply the local house price by the FHFA lot-size number. In DuPage County that number is about 0.12, meaning a lot 10% larger goes with a price about 1.2% higher. Adjust for lots larger or smaller than typical.

### 3. Normal cost of a ready-to-build lot (calibrated)

Many vacant lots already have streets, sewer and water. Part of the gap pays for those and has nothing to do with zoning. The paper makes no deduction for this.

Set the deduction at the typical gap outside the Chicago area, where land is generally plentiful: *roughly* **$15,000**. This assumes zoning adds nothing to the typical lot there.

### 4. Turn the gap into a pass-through share (assumed)

| Remaining gap per home | Share of the $25,000 that counts |
|---|---|
| $0 or less | 100% |
| Between $0 and $25,000 | Falls steadily from 100% to 0% |
| $25,000 or more | 0% |

The two ends follow your notes. The steady decline between them is my assumption.

### Worked example

A vacant lot in DuPage County sells for $70,000. Nearby houses sell for $400,000 on similar lots.

| Step | Amount |
|---|---:|
| Price as a building lot | $70,000 |
| Minus value as extra yard (0.12 × $400,000) | −$48,000 |
| Minus normal lot costs | −$15,000 |
| **Remaining gap** | **$7,000** |
| Share that counts (1 − 7,000 ÷ 25,000) | 72% |
| **Saving that encourages building** | **$18,000** |

The other $7,000 is assumed to raise the price of land.

### 5. Average by area and rerun the model

Average the shares for all sales in an area, then use that share of the $25,000 in the existing model. Use county averages where a county has at least 30 usable sales, and regional averages elsewhere. Nothing is predicted for individual lots. Setting every share to 100% must reproduce 19,387.

## What to expect

*Rough* shares with the $15,000 deduction, using four regions:

| Area | Sales | Share of the saving that counts |
|---|---:|---:|
| Chicago | 109 | 60% |
| Suburban Cook | 163 | 33% |
| Collar counties | 1,499 | 46% |
| Rest of Illinois | 2,009 | 69% |

*Rough* statewide results over five years, after demolitions:

| Version | Additional homes |
|---|---:|
| Current model: 100% counts everywhere | 19,387 |
| **Proposed main estimate** | **about 10,900** |
| No deduction for normal lot costs | about 8,000 |
| $25,000 deduction | about 12,400 |
| At least 25% counts even where zoning is tight | about 13,000 |
| Vary houses only, apartments stay at 100% | about 16,400 |

Publish the range with the main estimate, and keep the 100% version as a labeled benchmark.

## Main weaknesses

- **Apartments.** The gap is measured only on lots for houses. Apartments make up more than half of the added homes. I propose giving them their area's house-based share, because places that restrict houses usually restrict apartments too. That is an assumption, so show the 100% version beside it.
- **Chicago.** The 109 sales are few, and many are cheap lots in areas with little building. Their small gaps may not describe the places where homes are actually built. Test weighting sales toward areas with more permits.
- **Weak demand looks like loose zoning.** A small gap can mean building is allowed, or that few people want to build. Report how many added homes fall in places where a typical new home sells for less than it costs to build.
- **Possible double counting.** The elasticity of 2 comes from whole metros that include places like Town B, so it may already reflect some of this effect. Test a version that corrects for it fully. That keeps the statewide total near 19,387 and changes only where the homes go.
- **Data quality.** Lot sizes are typed by hand, often without units, and FHFA house values stop in 2022 and must be updated to the sale year. Good views, good schools and errors can also widen the gap.

The result will not show which sites can be built on, what a town's zoning says, or exactly how landowners and builders split the saving. No source here measures that split in Illinois.

## Work to do

1. Add a script that downloads the sales automatically, and one that calculates the gap and share by area.
2. Compare the gaps with the paper by distance from downtown, and with FHFA land values.
3. Update the fee model and its settings to use shares by area.
4. Update the results with the main estimate, the range, and a breakdown by area and by houses and apartments.
5. Add three small tests: shares at the cutoffs, 100% reproducing 19,387, and lot sizes such as "1/4", "50x125" and "3125" being read correctly.
6. Update the fee documentation and data sources, and note the pending change in [APP_PLAN.md](APP_PLAN.md). Leave the app alone.

**I will stop and check with you** if the main estimate falls outside 8,000–14,000, or if the gaps disagree badly with the paper beyond 15 miles from downtown.

## Sources and how much was read

- **Gyourko and Krimmel (2021), [NBER Working Paper 28993](https://www.nber.org/papers/w28993):** main text, footnotes and tables read. Charts were not examined, and the separate online appendix was not read in this version. Chicago appendix rows were read in the [June 2020 version](https://realestate.wharton.upenn.edu/wp-content/uploads/2020/06/Zoning-Tax-Paper-AER-Version-June-13-2020.pdf).
- **Davis, Larson, Oliner and Shui, FHFA Working Paper 19-01:** land value and lot-size methods read. Data file inspected directly.
- **[Illinois property transfer records](https://data.illinois.gov/d/it54-y4c6):** fields and extracts inspected. Filings are unverified by the state.
- **Not checked or used:** the Washington State figures, Burge (2014), Ihlanfeldt and Shaughnessy (2004), and Glaeser and Gyourko (2002) as described in your notes.
