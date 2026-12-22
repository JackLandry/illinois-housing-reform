# Missing Middle data plan for Illinois

**Data collection is paused.** Follow the [statewide model plan](missing_middle_statewide_model_plan.md) for the current work. The research steps below are retained for reference.

**Paused steps after the [subdivision pilot](missing_middle_pilot_results.md)**

1. **Verify the 14 Lincoln Valley sales flagged as possible duplex sides.**
2. Obtain interior areas and verify comparable detached sales.
3. Estimate the 2022–23 Lincoln Valley price difference where sizes overlap.
4. Replicate in Raintree Village, then Creekside Crossing.
5. Recalculate suburban profitability and housing production. Keep older resales as a fallback.

The [first round of public-record searches](missing_middle_data_results.md) verified no new duplex-side sales in Cook, Will, Kane or DuPage. Will's parcel layer lacked a usable building-type field. The searches tell us what the records could identify. They leave open how many duplexes actually sold.

This is a research plan. The goal is to estimate additional permits and finished homes in Illinois in 2027–31 under the [two-to-six-home benchmark](../project%20rules/Participant%20Handbook.md). Keep the app unchanged while testing the data.

## Why start with prices?

The [current suburban comparison](../prototypes/missing_middle/illinois/compare_sites.py) uses sales on lots of 800–3,000 square feet to price alternatives to houses on lots of 6,000–20,000 square feet. Those are land areas. They tell us neither the interior floor area nor how many homes share a building. Some of the smaller lots may already contain attached homes. Applying another blanket discount could count the same difference twice.

The [Will, Kane and DuPage exercise](../prototypes/missing_middle/illinois/collar.md) shows why this matters. At observed comparable prices, 42% of matched sites passed the duplex financial test. Reducing the assumed sale price by 10% brought that share to 18%, and a 20% reduction brought it to 7%. Those price cuts were assumptions. The next step is to measure the difference, allowing for a discount, no difference or a premium.

## 1. Verify Lincoln Valley sales and repeat the comparison elsewhere

### A. Verify the 14 candidate sales first

Joining the 126 screened new construction sales to the footprint review file by parcel number yields **14 transactions across 11 distinct footprints** that overlap two parcels. The table counts sales by the number of parcels touched by the associated footprint. Building form and ownership still need verification.

| Sale year | One parcel | Two parcels | Three parcels | No match | Total sales |
|---|---:|---:|---:|---:|---:|
| 2021 | 11 | 0 | 0 | 0 | 11 |
| 2022 | 29 | 2 | 3 | 0 | 34 |
| 2023 | 28 | 12 | 6 | 3 | 49 |
| 2024 | 1 | 0 | 0 | 26 | 27 |
| 2025 | 1 | 0 | 0 | 4 | 5 |
| **Total** | **70** | **14** | **9** | **33** | **126** |

- [x] Reproduce the join in R using the [sales screen](../prototypes/missing_middle/illinois/pilot_lincoln_valley.R) and `data/cache/missing_middle_collar/lincoln_valley_footprint_review.csv`. Check that each declaration appears once. Group records by footprint so both sides can be reviewed together.

**Reproduced:** `pilot_lincoln_valley_candidate_sales.R` links 165 screened
sales to the cached Lincoln Valley parcel list; 126 are flagged as new
construction. All declaration IDs are unique after the parcel and footprint
joins, and the normalized parcel and review PINs are unique. The 2022–23
two-parcel screen returns 14 transactions (12 from 2023 and 2 from 2022) across
11 footprints: eight footprints have one candidate transaction and three have
two. Current county legal-description text places 2 candidates in Phase 1, 10
in Phase 2 and 2 in Phase 3; this is a lead to the relevant plats, not a
verified phase or lot crosswalk. The latter grouping lets a reviewer inspect
records linked to the same mapped structure together; it does not establish
that either transaction is a duplex-side sale. Aggregate counts are written to
`prototypes/missing_middle/illinois/output/lincoln_valley_candidate_sales_by_year.csv`;
parcel- and transaction-level details remain in the ignored local review file.

- [ ] Start with the 12 sales from 2023, then the two from 2022. Match addresses to North Aurora phase plats, approved site plans or permits. Check Kane assessor cards and transfer records for exactly two side-by-side homes and a sale of one side. Look for three-home rows, shared land, garages and mapping errors.
- [ ] Mark each sale confirmed, excluded or unresolved with the reason and evidence reference. Keep parcel details local. Defer the 30 unmatched sales from 2024–25 while the 2022–23 comparison proceeds.

**First deliverable** — Account for all 14 transactions and report the verified sales, distinct buildings and usable interior areas by year.

### B. Match detached homes and estimate the price difference

- [ ] Screen the 28 one-parcel sales in 2023 and 29 in 2022 for verified detached homes. Collect finished living area, model, phase, builder, garage, basement and lot size for both groups. Confirm duplex floor area covers one side.
- [ ] Match within year and builder, starting with 2023. Use verified overlapping sizes and the method in section 2. Report matched homes and buildings, price differences in dollars and percent, and how results change when each paired building is removed. If no credible matches remain, document the gap and move to Raintree.
- [ ] Verify the reported 55+ restriction and report Lincoln Valley separately to show how much this community influences the estimate.

#### Footprint data and follow-up checks

The [Kane sales linkage](../prototypes/missing_middle/illinois/pilot_lincoln_valley.R) found 391 parcels and 165 screened transactions, including 126 flagged as new construction. Building types are still unknown. These 126 sales are distinct from the 126 older resale leads in section 3.

**Progress, 2026-12-20:** A first GIS overlay is implemented in [pilot_lincoln_valley_footprints.R](../prototypes/missing_middle/illinois/pilot_lincoln_valley_footprints.R). A visual check shows most mapped residential footprints sitting within current lot outlines, but it does not establish historical parcel alignment. The current Kane parcel layer returned 391 polygons; the county footprint service returned 199 features in their bounding rectangle, including 198 marked `General/Residential`. Of those, 194 intersect parcels; 114 have a material overlap with one parcel, 49 with two and 31 with three or more. A largest-footprint screening candidate exists for 305 parcels; the other 86 are unresolved. Eight parcels intersect multiple residential footprints, which may include garages or other outbuildings. These are geometry leads, not verified building types.

The footprint service has `FirstYear` values from 2019–23 for the 194 intersecting residential features and no populated `LastYear` values. Its metadata does not define either field as construction or imagery dates, and the layer does not distinguish garages. The parcel layer is current rather than a historical phase plat. The overlay therefore does not complete the first two tasks below. The County's data disclaimer and portal guidance were read; they describe the data as informational and “as is,” retain County ownership, and provide no explicit downstream reuse license. North Aurora's [Planning Division page](https://northaurora.org/departments/community-development/planning-division/) describes approved planned developments, and its [Board Packets page](https://northaurora.org/government/board-packets/) lists meeting packets back to 2016. I reviewed pages 5–7 only of the [June 18, 2018 Village Board packet](https://northaurora.org/wp-content/uploads/2021/01/2018%20Board%20Packets/2018.06.18%20VB%20PACKET.pdf); they describe the revised PUD/subdivision proposal, duplex units in the southeast, and the Plan Commission's recommendation. Page 3 only of the [July 2, 2018 Village Board packet](https://northaurora.org/wp-content/uploads/2021/01/2018%20Board%20Packets/2018.07.02%20VB%20Packet.pdf) records an approved motion on an ordinance granting map amendments and a special use for the Lincoln Valley residential PUD. Neither packet was read. These establish project-level approval and planned product mix, not the building form or sale scope of any candidate parcel. A [Municode 2020 index result](https://library.municode.com/il/north_aurora/ordinances/code_of_ordinances?nodeId=2020) lists Resolution R20-08-17-01, adopted August 17, 2020, approving the Phase 3 final plat; this search excerpt was not a full resolution review, and its plat exhibit has not been inspected. No Phase 1 or 2 recorded plat, nor any candidate-to-lot crosswalk, has been reviewed. Current legal-description text puts the 14 candidate sales in Phases 1 (2), 2 (10) and 3 (2), but these are leads rather than verified historical plat assignments. Kane County's indexed [2025 tax-map sheet 12-33](https://gistech.countyofkane.org/TaxMaps/2025Tax/LinePrints/12-33.pdf) names Lincoln Valley on the Fox Phase 1; the map could not be fully extracted or checked against parcel geometry. North Aurora's Building & Zoning page directs permit applicants to an account-based portal, not a public historical-record export. No records request was made. No geometry or parcel-level record is committed. See the [pilot report](missing_middle_pilot_results.md#3-lincoln-valley-footprint-overlay-plan-section-1b).

- [ ] Obtain dated residential building footprints and parcel boundaries covering the completed phases. Check alignment and construction dates. Exclude garages and other outbuildings. Mark homes missing from older imagery as unresolved.
- [ ] Flag a main building spanning two adjacent residential lots as a possible duplex. Check for footprints split at a shared wall, slight mapping offsets, three-home rows and condo ownership on shared land. Keep ambiguous cases separate. A parcel count alone cannot confirm building form.
- [ ] Seek North Aurora subdivision approvals, plats and site plans, then Kane assessor cards or permits. Match lot numbers to addresses. Verify the number of homes per building, builder, sale of one side and finished interior area per home. Check examples from every predicted class against independent records and report disagreements.
- [ ] Tabulate verified sales by type, year and floor area. The earlier 1,664–2,083 sq ft overlap was based on search snippets. The archived Lennar plan menus located so far show no advertised size overlap in either Creekside or Raintree: the duplex ranges end 98–318 sq ft below the detached ranges. Confirm finished interior area in actual sales before comparing prices. If credible sales still do not overlap in size, do not extrapolate a same-size duplex premium from the plans; use a clearly labeled size model or choose another development. Check the reported 55+ restriction and show this development separately.

### C. Replicate in Raintree Village, then Creekside Crossing

Start with Raintree because its advertised size gap is smaller (98 versus 318 square feet). Check actual sold sizes in both developments. If they still do not overlap, test a size adjustment using nearby detached sales covering the relevant range. Report adjusted estimates and their uncertainty separately from direct matches.

**Progress, 2026-12-20:** Archived Lennar pages now establish overlapping marketing for both candidates. For Creekside, the [single-family community page](https://web.archive.org/web/20220703150718/https://www.lennar.com/new-homes/illinois/chicago/plainfield/creekside-crossing) and the [duplex collection page](https://web.archive.org/web/20220703160709/https://www.lennar.com/new-homes/illinois/chicago/plainfield/creekside-crossing-duplexes), both captured July 3, 2022, place the products at the Creekside Crossing community and the same sales-office address. The duplex page calls them “attached new homes” and lists 92 homesites; the single-family page lists 136. These are marketing counts, not a plat-based unit or building count. For Raintree, Lennar's [2021 archived duplex page](https://web.archive.org/web/20210925161118/https://www.lennar.com/new-homes/illinois/chicago/yorkville/raintree-village/duplex) links to a 126-homesite Single Family collection and lists 57 Duplex homesites; archived 2022 pages show a [duplex plan](https://web.archive.org/web/20220925091841/https://www.lennar.com/new-homes/illinois/chicago/yorkville/raintree-village/duplex/christie/floorplan) and a [single-family plan](https://web.archive.org/web/20220816182904/https://www.lennar.com/new-homes/illinois/chicago/yorkville/raintree-village/single-family/auburn/floorplan). The archived community pages were read; the 2022 plan pages contain little beyond model names and product paths.

The advertised plan sizes do **not** overlap in either candidate: Creekside duplexes run 1,376–1,853 sq ft versus 2,171–3,237 sq ft for detached plans (a 318 sq ft gap); Raintree duplexes run 1,376–1,768 sq ft versus 1,866–3,146 sq ft detached (a 98 sq ft gap). These are plan-menu ranges, not verified finished areas of closed homes. The City of Yorkville's [Raintree special-service-area FAQ](https://www.yorkville.il.us/DocumentCenter/View/6591/Raintree-Village-SSA-No-2003-100-FAQs) search extract reports 200 single-family and 86 duplex units, but the PDF was not readable and may cover a different scope than Lennar's later phase. Plainfield's [subdivision-map page](https://www.plainfieldil.gov/community/subdivision) returned 403. A Will County [2026 tax-map PDF](https://www.willcountysoa.com/section/TaxMaps/26_03-17C-E.pdf) search extract lists Creekside Crossing Units 1, 2 and 4 (2004 recordings) and a Unit 1 re-subdivision (2010), but a direct read returned 403 and it is not established whether these recorded units cover the Lennar marketing area. Keep the candidate-verification task open pending accessible plats/site plans and sales records. See the [updated shortlist](missing_middle_pilot_results.md#1-subdivision-shortlist-plan-section-1).

- [x] Confirmed from dated Lennar archive pages that the same builder marketed duplex/attached and single-family products concurrently at Creekside Crossing (July 3, 2022) and Raintree Village (2021 pages; 2022 plan pages). This verifies overlapping marketing, not recorded sales; see the progress note above.
- [ ] For Creekside and Raintree, verify plats/site plans identify the exact two-home buildings, phases and lot addresses. Link those addresses to recorded individual-home sales and confirm the sale periods overlap. Check age restrictions and whether actual sold-home areas fill the plan-menu size gaps before using either as a price comparison.
- [ ] If either candidate fails, check Hudson Pointe II for later closings and Williams Ridge for matching product lines. Record why each candidate qualifies or fails.
- [ ] If either fails, check Hudson Pointe II for later closings and Williams Ridge for matching product lines. Record why each candidate qualifies or fails.

### Checklist for additional developments

- [ ] Search builder community pages, archived floor plans, municipal development approvals and subdivision maps. Try “paired villas,” “twin homes,” “duplexes” and “attached ranch homes” alongside “detached” or “single-family.” Start in Will, Kane, DuPage and suburban Cook, favoring projects with closings in 2021–25. Follow strong leads elsewhere in Illinois.
- [ ] Confirm that both products were offered in the same subdivision during overlapping periods. Check site plans or permits for exactly two side-by-side homes per building. A villa may be detached, and an attached row may have three or more homes. Track townhouses separately. Record whether the homes share a builder, phase, age restrictions and amenities.
- [ ] For each product collect model name, finished interior area per home, bedrooms, bathrooms, garage, basement, lot size, ownership, association fees and included services. Save dated sources for each claim. Distinguish standard plans from features confirmed at a particular address.
- [ ] Rank candidates by verified building form, overlap in floor area and closing dates, common builder and availability of lot numbers or addresses. Flag developments where one product is age-restricted or the sizes never overlap. Use nearby same-builder developments as a separate fallback.

**Update the pilot shortlist** with one row per subdivision. Include municipality, builder, evidence links for both products, dates, overlapping size range, address availability and reason to pursue or exclude it. Document rejected leads.

### Link known homes to actual sales

- [ ] Map each plan to lots and street addresses using site plans, permits or assessor cards. Link addresses to county parcel identification numbers (PINs), then to Illinois MyDec transfers. Trace lot splits and condo unit numbers. Keep advertised base prices, upgrades and incentives separate from recorded closing prices. If only asking prices are available, report them separately.
- [ ] Check the [existing Illinois sales extracts](../prototypes/new_construction_values_il/download.R) for 2021–25. Check known addresses against a broader transfer search if the extract misses them. Its filters and the filer-reported new construction flag can exclude relevant sales. Log later projects separately until their closing records are available.
- [ ] Link suburban Cook sales to assessor records by county, full parcel identification number (PIN) and year. Keep leading zeros. Check the sale year and following assessment for newly completed homes. Use the wider Cook characteristics file for building area, land area, year built, class, apartment count and garage. Verify definitions against the county codebook before using them. Track multiple assessment cards, parcel splits and unmatched sales. A single current assessment can describe a later building.
- [ ] Check permits, subdivision plats, condo declarations or public property cards for shared walls, number of homes in the building and separate ownership. Two neighboring parcels with similar prices are a clue. Require evidence that they share a two-home building. Check whether reported floor area covers one unit or the whole structure.
- [ ] Assign separate fields for **building form** (detached, side-by-side pair, stacked two-flat, row of three or more, other three-to-six-unit building, unknown) and **what sold** (individual home on its own lot, condo unit, whole building, package, unknown). Preserve the evidence for each label. Keep whole-building transactions for a separate rental analysis. Dividing a two-flat price by two cannot establish what either home would sell for separately.
- [ ] Review a sample from every proposed group, including ambiguous cases and apparent detached homes. Record misclassifications and revise the rules. Retain ordinary market sales with positive prices, remove duplicate filings and flag related-party transfers, distress sales and packages. Count a sale once even if it links to multiple records.

**Pilot output** — For each subdivision and product, count identified homes, linked sales, verified individual sales, usable floor areas and comparable pairs. Apply the comparison in section 2. Show how many independent developments support each finding. If no credible pairs survive, document where the links failed and proceed to the resale study.

## 2. Measure size and housing type separately

Use the [prototype's assumed home sizes](../prototypes/missing_middle/suburban_options.py) as a starting point. Estimate three local sale prices in the same year and comparable neighborhoods.

| Comparison | Question |
|---|---|
| 2,000 sq ft detached versus 1,500 sq ft detached | How much does a smaller interior change the price? |
| 1,500 sq ft detached versus one 1,500 sq ft duplex side | How much does the duplex side sell for relative to a similar-sized detached home? |
| One duplex side versus a similar-sized townhouse or condo in a three-to-six-home building | Can we use the duplex price for larger projects? |

- [ ] Start with nearby sales in the same development or school district and sale period. Compare similar ages, finished living areas, bedrooms, bathrooms, basements, garages and finishes where observed. Report how many homes lack a credible comparison. Avoid extrapolating to 1,500 square feet where local sales do not cover that size.
- [ ] Report the typical matched price difference in dollars and percent. Calculate the percentage as 100 × (duplex-side price / comparable detached price − 1). Estimate once with the yard and ownership differences buyers actually face, then again accounting for lot size, ownership and association fees where available. The first helps forecast sale proceeds. The second helps explain the difference. Neither isolates a buyer's preference for sharing a wall.
- [ ] Check results with a sale-price regression allowing prices to vary by neighborhood, year and interior area. Show uncertainty by resampling entire developments. Repeat leaving out each large development and test predictions in places withheld from estimation. If the result depends on one project or weak matches, keep it local and show scenarios elsewhere.

**Decision** — Use directly estimated sale prices for each product where supported. Otherwise apply a clearly labeled range to a comparable detached price. Keep the old compact-lot method as a comparison. Report each method's effect on the share of sites that can support two through six homes.

### Recalculate suburban profitability

- [ ] Rerun the [duplex calculation](../prototypes/missing_middle/suburban.md) with the matched prices. For comparison, test 0%, 10% and 20% discounts against a same-sized detached home. These are provisional assumptions. Do not apply a second discount to mixed compact-lot sales.
- [ ] Hold costs, builder uptake and timing fixed to isolate the price effect. Report changes in qualifying sites, net permits and finished homes by market and in total. Compare with the previous results and show how much depends on Lincoln Valley.
- [ ] Repeat the [two-to-six-home scenarios](../prototypes/missing_middle/options.md) with separate assumptions for larger buildings. Avoid extending a duplex estimate to condos or rentals without supporting evidence.

## 3. Fallback evidence and wider coverage

### Completed American Community Survey cross-check

The [updated results](missing_middle_pilot_results.md) show an 11.6% lower adjusted owner-reported value for newer attached homes in the five outer counties. Use this to check the plausibility of the provisional 0%, 10% and 20% scenarios in those markets. Further Census work can wait until the sales pilot is complete.

The [ACS script](../prototypes/missing_middle/illinois/acs_attached_detached.R) used codes 3000–3599 as an approximation for the Chicago area. Checking the local 2024 Census geography file shows that this selects **Cook County PUMAs only**, including Chicago and suburban Cook. The preliminary 8.3% lower value came from that pooled Cook sample; the preliminary 9.1% lower value for homes built since 2010 was statewide. The corrected regional results are in the [pilot report](missing_middle_pilot_results.md). These are owner-reported values, not duplex sale prices.

- [x] Join the 2022–24 housing records to the Census public use microdata area (PUMA) names in `data/raw/new_construction_values_il/puma.zip`. Preserve leading zeros. Verify the groups below, list unmatched codes and reconcile weighted totals to Illinois.

| Reporting group | Illinois PUMA codes |
|---|---|
| Chicago | 03151–03168 |
| Suburban Cook | 03101–03118 |
| DuPage | 04301–04307 |
| Kane, Kendall, Lake, McHenry and Will combined | 08901–08904, 09300, 09701–09705, 11101–11102, 19701–19705 |
| Rest of Illinois | All other verified Illinois codes |

- [x] Report weighted differences in owner-reported values for attached versus detached one-unit homes, first for all ages and then for homes built since 2010. Adjust for rooms, bedrooms, year and PUMA. Show unweighted counts by type, number of areas and uncertainty. Flag thin groups and avoid precise claims from a handful of areas.
- [x] Correct the geography and the “sell for” wording in the pilot report when refreshing the tables. Rooms only approximate interior area, and attached homes include townhouses. Keep two-apartment buildings separate.

### A. Match DuPage and Kane resales if new sales are insufficient

- [ ] Start with the 94 DuPage and 32 Kane transactions on duplex-labeled parcels in the [first search](missing_middle_data_results.md). Verify the building and what sold before including any of the 126 leads. A subdivision name alone cannot establish either.
- [ ] Pilot assessor cards and municipal permits in both counties. Collect interior area per home, year built, renovations, garage, lot size and amenities for confirmed duplex sides and nearby detached sales. Use section 2 with additional matching on age and condition. Show results by development and check whether one large plat drives the result.
- [ ] Keep resale estimates separate from new construction. Treat transferring an older-home price difference to new homes as an assumption. The raw county medians compare different mixes of homes and cannot establish a discount.

### B. Expand the tested method

- [ ] Extend the most reliable identification method to Lake, McHenry and Kendall, then to downstate markets with different prices and construction volumes. Prioritize places where building characteristics and transactions can be linked. Record source coverage, access terms, dates and missing fields.
- [ ] If verified sales remain too sparse, retain a clearly labeled price sensitivity range. Show how the resale and Census checks inform its plausibility and where evidence is still missing.

## 4. Collect the remaining inputs for builder decisions

1. **Costs and rents.** Look for local construction budgets, fee schedules and rents by building size. Account for shared stairs, common areas, parking and saleable floor area within three stories. Value rental buildings separately using rents, vacancy, expenses and observed returns. Keep unsupported costs and rents explicit.
2. **Legal eligibility.** Link historical zoning maps and ordinances to original lots before development. Identify where only one primary home was legal and where two through six were already permitted. Record exceptions, later rezonings and unknowns. A single-house permit alone cannot establish eligibility.
3. **What builders actually choose.** In places already allowing multiple homes, count projects by size from one to six on comparable sites. Compare predicted profitable alternatives with what was built. Separately track sites with no construction to estimate whether permission changes how often development happens. Keep subdivisions, vacant neighborhood lots and occupied sites separate. Use permit and demolition histories to distinguish replacement from new construction.
4. **Statewide coverage.** Report the share of baseline construction covered by local evidence, borrowed estimates and unresolved cases. Test how the statewide result changes when poorly measured areas have weaker or stronger responses.

## 5. Carry every feasible size through to the five-year estimate

Evaluate **two, three, four, five and six homes on every eligible site type**, including replacements, vacant lots and subdivisions. Keep the current-law choice available. Compare alternatives on the original site before any split. Count only one chosen project per site.

For example, a six-flat replacing a house creates five net homes. If a new detached house would have replaced the old house anyway, the reform adds five permits and five net homes relative to that baseline. If the old house would have stayed, the reform adds six permitted homes and removes one existing home. On a vacant lot that would have stayed empty, all six are additional. Track permits, demolitions and completions separately.

Reconcile annual results with the statewide baseline. Show how much each change in prices, costs, eligibility and builder choices moves five-year totals. Keep the results separate from overlapping transit reforms.

## Reproduction and scope

Use R and the tidyverse for new work. Keep transaction records and manual checks local. Publish scripts, source notes, aggregate coverage, price comparisons and sensitivity tables.

This plan draws on selected sections of the linked project files, the local sales and assessor headers and the Line 8 excerpt of the [Illinois transfer guidance](https://tax.illinois.gov/content/dam/soi/en/web/tax/localgovernments/property/documents/ccaoprocedures.pdf#page=8). The full guidance and county codebooks still need review before classification.
