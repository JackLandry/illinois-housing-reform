# Plan: car ownership and land cost in car-dependent places

Status, 2026-12-15: **plan only.** The parking model is unchanged by this plan. Its parking curve has since switched to difference-in-differences estimates (and houses now keep their parking; current-law result 69, not 151), so the sizes below predate that change. The sizes below come from rough scratch runs and should not be quoted as results.

## The idea

The model now says ending parking minimums does almost nothing where nearly everyone drives. There, 92% of the affected homes gain very little, because the model predicts builders would keep about 98% of required parking. Two things are missing:

1. **The rules may ask for more parking than residents own cars.** Those extra spaces would sit empty. A builder would gladly skip them, even in a place where everyone drives.
2. **Parking may be cheap there.** Land costs less, so each skipped space saves less and frees less valuable room. Builders also have less reason to skip it.

The first pushes the estimate up. The second pushes it down.

## What our data already shows

### Rules exceed car ownership

New apartments outside Chicago (renters, buildings with 5+ homes, built since 2010):

| Area | Average rule, spaces per home | Cars per home | Gap | Households in sample |
|---|---:|---:|---:|---:|
| Downstate | 1.69 | 0.93 | 0.77 | 435 |
| Suburban Cook | 1.79 | 0.99 | 0.80 | 270 |
| Collar counties | 1.87 | 1.15 | 0.72 | 470 |

- *Rules* are the model's: your survey, or 1.75 where a city was not surveyed. They come from search summaries.
- *Cars* are survey estimates from Census microdata (ACS PUMS 2022, 2023 and 2024). They include senior and student housing, which have fewer cars.
- Only about 22% of these households own two or more cars.
- Cars are not the same as spaces needed. Visitors, vacant homes and spaces tied to one household all add to it.

**Houses are different.** Owners of newer houses have 2.1 to 2.3 cars outside Chicago, so on average the two-space rule does not ask for more than they own. The new logic should cover apartments only.

### The model overprices land

The model prices a lot as if the builder bought a house and tore it down. That price is higher than the federal (FHFA) land estimate in 99% of collar-county tracts and all downstate tracts that have one.

| | Land per sq ft in the model | FHFA land estimate |
|---|---:|---:|
| Downstate | $19 | $4 |
| Cook, outside the state-law area | $30 | $18 |
| Collar counties | $27 | $11 |

That looks wrong for much of the growth. Outside Chicago, about 60% of the homes added on blocks that gained five or more went to blocks that more than doubled in size (Census address counts, 2020-2026). That suggests open land or former commercial sites, not house-by-house replacement, though address counts cannot prove it.

With FHFA land prices, a surface space in car-dependent places costs about $12,300 instead of $17,400. It does not get close to free, because paving and fees are still $9,440.

FHFA has no estimate for about a quarter of the affected homes. The rough runs used the middle value there.

## The evidence against a big effect

In the [reform study](https://doi.org/10.1177/0739456X251343047) (how much we read is in [parking_sources.md](parking_sources.md)), Grand Rapids, Hartford and Buffalo builders were already putting in **more** parking than required (127%, 110% and 108%). When the rules ended, parking fell only 3% to 14%. If suburban Illinois builders also go over the minimum by choice, for tenants or lenders, removing it changes little.

So the question that matters most is: **do suburban builders stop at the minimum, or go past it?** Car ownership alone cannot answer it.

## How the model would change

### Part 1. Split required parking into two piles

For apartments outside Chicago:

- **Needed spaces** = cars per home x a cushion for visitors and vacancies.
- **Extra spaces** = the rule minus needed spaces, never below zero.

| | Extra spaces | Needed spaces |
|---|---|---|
| Worth to residents | Almost nothing | Up to their full cost or more |
| Share of their cost saved | All of it | Half, as now |
| Who drops them | Builders who are held at the minimum | Builders in places where people can live without a car, using the present curve |

The **share of builders held at the minimum** is a new input. Start with 34% (Chicago and Seattle overall) and 77% (New York, at or close to the minimum) as the ends, then replace them with suburban evidence.

**Avoid counting twice.** The curve was fitted to total drops, which already include some extra spaces. It should apply only to needed spaces, and be refitted if the seven cities' car ownership allows it.

### Part 2. Let land cost matter in three places

1. **Price.** Use the FHFA land price where homes are going on empty land, and the teardown price where they replace something. Block-level address counts can tell these apart.
2. **Choice.** Where a space is cheap, builders keep more of it. Make the drop in needed spaces depend on the cost of a space compared with what it is worth.
3. **Room.** On cheap land, a builder can often buy a bigger lot, so parking limits the number of homes less often. Let the "half of buildings" figure fall with land price, unless zoning sets a fixed lot size per home.

### Worked example: a collar-county apartment

| Step | Now | With both changes |
|---|---:|---:|
| Rule | 1.87 spaces | 1.87 spaces |
| Cars per home | Not used | 1.15 |
| Needed, with a 25% cushion | Not used | 1.43 |
| Spaces dropped, if held at the minimum | about 0.04 | 0.44 |
| Cost of a space | about $18,300 | about $12,900 |
| Saved per home | about $700, half kept | about $5,700, all kept |

## How much it could move the result

Option A is **151** homes today. These rough runs change only 5+ unit buildings outside Chicago. They use FHFA land prices.

| Cushion above cars owned | Parking limits the lot in | 34% held at the minimum | 77% held |
|---|---|---:|---:|
| 10% | a quarter of buildings | 551 | 1,107 |
| **25%** | **a quarter of buildings** | **438** | **851** |
| 50% | a quarter of buildings | 274 | 480 |
| 25% | none | 312 | 603 |
| 25% | half | 565 | 1,099 |

- **Car ownership matters far more than land price.** With today's land prices, the bold row would be 510 and 1,002. Changing only land prices moves 151 to 142.
- Even the top of this table is about 1% of the homes Illinois permits in five years.
- Every row rests on the share held at the minimum, and we have not found a measurement for Illinois suburbs.

## Steps, in order

1. **Collect 30 to 50 suburban and downstate apartment projects** from 2021-2025: homes, spaces built, spaces required. City council and plan commission packets list all three. Start with the cities at the top of `prototypes/parking_il/output/by_place.csv`. This settles the biggest unknown, so do it first. Note any project that got permission to build less.
2. **Find counts of how full apartment parking is** in car-dependent suburbs, to set the cushion. The CNT counts we have are from Chicago buildings.
3. **Build cars per home** by area and bedroom count from the Census microdata, then adjust for each tract.
4. **Test the idea on the seven reform cities.** Compare car ownership with their old rules. If it predicts a big drop in Grand Rapids, where parking barely moved, the idea needs work before it goes in.
5. **Split land prices** into empty land and teardown, using the block address counts.
6. **Add both parts to the model,** keeping today's version as a test.
7. **Update the docs.** Leave the app alone until you ask for a refresh.

**Stop rule:** if step 1 finds most suburban projects well above the minimum, keep the current small estimate and report that as the reason.

## Choices to make

- **Which projects count as "held at the minimum"?** Suggested: within 10% above it, plus any that won permission to go below.
- **Should senior and student housing be separate?** Suggested: no at first, but record it in step 1.
- **Should land prices change in the transit model too?** It shares the teardown assumption. Suggested: no, since its sites are mostly built up.
