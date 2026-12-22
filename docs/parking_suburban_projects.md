# Do suburban parking minimums hold apartment builders back? A first project check (2026-12-15)

> **Note (2026-12-21).** Comparisons with the model's "parking before" of 1.75 to 2 spaces refer to the earlier rule-based version. The model now uses [1.25 spaces per renter vehicle](parking_model_explained.md#step-4-estimate-how-much-parking-is-built-today).

**Question.** If a minimum is higher than what builders want, we should see projects built exactly at the minimum, or asking permission to build less.

**Answer so far.** Some do ask for less, but the examples found are mostly downtown sites, many next to Metra, where the state law now bars minimums anyway. They say little about the car-dependent areas that drive the model's scenario. This is a convenience sample from web searches, not a survey: projects that need an exception are more likely to make the news.

## Projects found

"Read" means: **page** = the news story or village page was read by a fetch tool (summarized to me, not read by me line by line); **filing** = village document, searched by keyword after text extraction or OCR; **search** = search summary only, the source was not opened.

| Project | Units | Spaces (per unit) | Rule | What it shows | Read |
|---|---:|---:|---|---|---|
| Des Plaines, Ellinwood & Graceland (2018), downtown by Metra | 212 | 330 for residents (1.56) | 2.0 | Got an exception to build less | [page](https://johlerdemolition.com/64-million-downtown-des-plaines-development-clears-major-hurdle/) (repost of a newspaper story) |
| Naperville, Main Street Promenade III (2019), downtown | 72 | 120 (1.67) | 162 spaces (2.25) | Asked for less; this story does not give the outcome. Building includes retail | [page](https://www.dailyherald.com/news/20190618/neighbors-fear-parking-issues-cramped-views-from-downtown-naperville-development/) |
| Arlington Heights, Arlington 425 (approved; year likely 2019), downtown | 361 | 565 (1.57) | 455 spaces (1.26) | Built **more** than required. Mixed use | search (the story opened does not give parking) |
| Downers Grove, 20-unit building (2025) | 20 | 27 (1.35) | 28 (1.4) | Asked for one space less; outcome not checked | search |
| Tinley Park, Bremen Station (year not stated), downtown by Metra | 39 | 41 (1.05) | Described as meeting code | **Conflicts with our survey's 2.5** | [page](https://edition.pagesuite.com/tribune/article_popover.aspx?guid=b420e305-cd75-4d70-9a98-ad7da02adfba) |
| Naperville, Weston Ridge (2026) | about 65 (story is inconsistent) | 73 (about 1.1) | not stated | No parking variance reported; unexplained if the rule is 2.0 | [page](https://www.nctv17.org/news/micro-unit-apartment-development-planned-at-former-naperville-commuter-parking-site/) |
| Des Plaines, Graceland & Webford (2022-23), downtown | 131 | 179 (1.37) | not stated | Garage may also serve other uses | [page](https://www.dailyherald.com/news/20220801/des-plaines-council-clears-the-way-for-controversial-apartment-building/) |
| Naperville, Gorman senior and disability housing (2024) | 71 | not stated | not stated | Parking reduction approved | [page](https://www.dailyherald.com/20241109/news/naperville-backs-affordable-housing-development/) |
| Naperville area, McDowell Grove Place (Nov. 2026) | 39 | not stated | not stated | Asked for a parking reduction among about eight approvals; commission did not recommend it | [page](https://www.nctv17.org/news/naperville-commission-denies-recommendation-for-raymond-drive-apartment-development-proposal/) (the parking request is from the search summary of the city case page) |
| Wheaton, 300 S. Main (2026), veterans housing | 20 | 20 (1.0) | not checked | Variation reported is for lot area, not parking | filing |
| Arlington Heights, Grace Terrace (2025), supportive housing | 25 | 51 (2.0) | not stated | Ample parking | [page](https://www.vah.com/government/departments/planning___community_development/developments___projects_/full_circle_communities.php) |
| Palatine, apartments over shops (2025) | 3 | 6 (mixed uses) | 20 | Asked for much less; too small and mixed to count | [filing](https://www.palatine.il.us/ArchiveCenter/ViewFile/Item/1727) |

## What this means for the survey of minimums

- Downtown districts often have lower rules than the townwide apartment rule in `il_municipal_parking_minimums.csv` (Arlington 425 works out to 1.26 against our 1.75).
- Tinley Park's 2.5 needs checking against the code table before it is quoted.

## Not done

No project was found that clearly built exactly the minimum. Several village files could not be opened (over the size limit or refused), including Downers Grove and Naperville staff reports. A proper test would take every apartment approval in two or three suburbs, outside the half-mile rail areas, from the plan commission records, and record units, spaces and the rule for each.

## Second search: larger suburban projects before June 2026, away from transit

This search looked for projects approved or proposed before the state law took effect on 2026-06-01. Sites were placed against the regional transit agency's map of the law's area (`data/raw/rta_people_over_parking/impact_area.geojson`), using Census geocoder points. Addresses for large or unbuilt sites are approximate, and distances below are to the edge of that area.

| Project (article date) | Status | Units | Spaces (per unit) | Rule | Result | Miles outside the law's area |
|---|---|---:|---:|---|---|---:|
| Naperville, Belvedere, 111th & Rt. 59 (2022), [story](https://www.dailyherald.com/20220620/news/naperville-commission-recommends-apartment-complex-despite-traffic-concerns/) | Commission recommended | 212, townhouse style | 480 (2.26) | 2.25 if the apartment rate applies (search summary) | **About at the minimum** (477) | 6.3 |
| Arlington Heights, International Plaza (2022), [story](https://www.dailyherald.com/20220621/business/7-4-story-apartment-buildings-proposed-for-stalled-international-plaza-redevelopment-in-arlington-h/) | Proposal | 302 | 465 (1.54) | about 453 | **Just above the minimum** (12 spaces) | 0.3 |
| Buffalo Grove, Dundee Road (likely 2023), [story](https://www.journal-topics.com/articles/buffalo-grove-oks-dealership-mixed-use-dundee-road-development/) | Approved | 224 | 359 (1.60) | 381 (1.7) | **Variance to build 6% less** | 1.5 |
| Naperville, Rt. 59 & Ferry Road (year not checked), [city story map](https://storymaps.arcgis.com/stories/2cb9751a28d345718fc8bcddf93a5d0b) | Deviation granted | 420 | 1.66 per unit | 2.25 | **Variance to build 26% less** | not checked |
| Schaumburg, Algonquin Road (2019), [story](https://www.dailyherald.com/20190612/news/4-story-apartment-building-coming-to-office-park-across-from-former-motorola-campus) | Approved | 373 | 802 in the garage (2.15) | about 639, worked out from our survey's formula | Built **above** the minimum | 1.7 |
| Plainfield, The Nook (2025), [story](https://patch.com/illinois/plainfield/288-more-apartment-units-approved-near-downtown-plainfield) | Approved, with unnamed variances | 288 | 436 (1.51) | 1.5 in our survey | Unclear: matches our figure but a variance was granted | 7.5 |
| Tinley Park, Brookside Glen (year not stated), [story](https://edition.pagesuite.com/tribune/article_popover.aspx?guid=5ff32d3a-d19a-44d5-937c-1ea5cfd815dc) | Approved | 144 | 296 (2.06) | 2.0 (search summary) or 2.5 (our survey) | Unclear until the code is checked | not checked |

How well each was read: the Belvedere, International Plaza, Algonquin, Nook and Brookside stories were read by a fetch tool and summarized. **All Buffalo Grove and Rt. 59 & Ferry figures are search summaries** (both pages refused or returned nothing), including the Buffalo Grove unit count and rule.

Also found but not usable: The Atlas in Naperville (236 units, approved 2026, 1.5 miles outside; no parking figure in either story); Schaumburg's Loeber farm proposal (357 homes including townhouses, 477 spaces; no rule stated). Yorktown Reserve in Lombard and Woodfield Apartments in Schaumburg fall inside the law's area.

**Reading.** Of five projects with a rule to compare against, two sought to build less, two built at or just above it, and one built well above. That suggests suburban minimums do hold some large projects back, which the central model (parking 1.78 to 1.74 spaces in buildings with 2+ homes) barely allows for. It is too small and hand-picked a set to give a rate. The model's existing test in which every tract cuts parking by 10% (206 homes against 69, buildings with 2+ homes) is a better-grounded high case than one space per renter vehicle.

## Third check: CMAP's project database (2026-12-15)

**Source.** The [Northeastern Illinois Development Database](https://cmap.illinois.gov/data/land-use/development-database/), kept by the Chicago Metropolitan Agency for Planning (CMAP) for the seven-county region. It lists projects with units, location, dates, a senior flag and often a parking-space count. The January 2025 map layer was downloaded whole (19,111 records, 5.6 MB) with `prototypes/parking_il/download_cmap.R`. This is a systematic source, unlike the two news searches above.

**What was compared.** New-construction multifamily projects with 20+ units, outside Chicago, starting 2015 or later, with parking recorded: 78 projects. Spaces per home were divided by the town's typical apartment rule from our survey (60 places, 44 with a numeric ratio) (`prototypes/parking_il/compare_cmap.R`). Only 44 of the 78 are in a surveyed town. "Below" means under 95% of the rule, "at" 95-110%, "above" more than 110%.

| Projects with a surveyed rule | Projects | Below | At | Above |
|---|---:|---:|---:|---:|
| All | 44 | 33 | 7 | 4 |
| Not senior housing | 39 | 29 | 6 | 4 |
| ...and outside the state law's transit area | 9 | 8 | 1 | 0 |

Outside the transit area, non-senior projects (15, including towns not surveyed) average 1.60 spaces per home.

**Reading.** Apartment projects commonly have less parking than the townwide rule would suggest. This does **not** show that the rules hold builders back, or that they don't:

- A project below the townwide rule either had a lower rule for its district (downtown, planned development, bedroom mix) or got permission to build less. We have not checked which for any project.
- If builders can already get relief this way, ending minimums changes **less** than the townwide rule implies, and the model's "parking before" (1.75 to 2 spaces) is too high.
- If they had to negotiate for it, or built fewer homes to avoid doing so, the rules do matter.

**Limits.**

- Only 9 projects are both outside the transit area and in a surveyed town. Most of the sample is near transit, where the state law already applies.
- Parking is recorded for 81 of 198 suburban multifamily projects with 20+ units (all construction types). The blanks may not be random.
- The space count can include commuter, public or shop parking (for example Des Plaines' Welkin and Roselle's Metro 19), which pushes spaces per home **up**.
- It does not always match news accounts: Naperville's Main Street Promenade III is 47 homes and 128 spaces here, 72 and 120 in the story above.
- The web map's data dictionary does not define the parking column. Its terms of use were not checked. The landing page was read through a fetch tool's summary.
- The survey rules come from search summaries.
- Seven counties only; nothing downstate.

**Next.** Look up the required number of spaces for each of the 15 non-senior projects outside the transit area in plan commission records. That answers whether they stopped at their actual minimum.

## Why are projects below the minimum? First lookups (2026-12-15)

**Short answer.** Both explanations show up, once each with good evidence. Most of the 15 projects away from transit could not be resolved.

**Schaumburg's rule** ([third-party copy](https://www.zoneomics.com/code/schaumburg-IL/chapter_10), verbatim text read by a fetch tool; official code refused access): 1.5 spaces for the first bedroom plus 0.5 for each more, plus 1 guest space per 20 required. Our survey turned this into 1.84 per home by averaging the one- and two-bedroom rates, as if half of homes had two bedrooms. It assumes studios need 1.5.

| Project | Finding | Verdict |
|---|---|---|
| The Lofts, 850 E. Algonquin (411 homes: 51 studio, 260 one-bed, 92 two-bed, 8 three-bed; 702 spaces; [Daily Herald 2022](https://www.dailyherald.com/20220511/news/411-unit-apartment-building-replacing-four-schaumburg-office-buildings/)) | Code works out to about 703. CMAP's 702 / 411 = 1.71 looked below 1.84. | **Built at the minimum. Our number was too high.** |
| 680 E. Algonquin | In 2014 the developer proposed 192 homes and 224 spaces, "179 parking spaces short" of code; the zoning board asked for about 50 more ([Daily Herald](https://www.dailyherald.com/20141208/news/parking-spaces-still-an-issue-for-schaumburg-apartment-plan/)). CMAP has 180 homes, 275 spaces. | **Minimum relaxed** (inferred: the final approval was not found) |
| Element at Veridian | A [sales flyer](https://res.cloudinary.com/jll-global-cmg/image/upload/v1754580496/Prod/DealX/Doc/b08593d8-6f81-414a-9ec4-84792e9ecb09/Element_at_Veridian_Flyer_Secured.pdf) has 268 homes and 368 spaces (code about 463); CMAP has 260 and 437; a contractor page mentions a 384-space deck (search summary). | Unresolved: sources disagree |
| Hope Manor Joliet (veterans' housing; 32 one-bed, 18 two-bed, 17 three-bed, 67 spaces) | Our survey's 1.5 would need about 101. Unit mix from a search summary. No approval record found. It is supportive housing and should be flagged like senior projects. | Unresolved |
| River East, St. Charles | CMAP's 48 homes and 62 spaces is an early concept. The plan recommended in July 2022 had 42 homes and 60 spaces, 24 of them on the street ([Daily Herald](https://www.dailyherald.com/business/20220721/revised-apartment-complex-plans-clear-st-charles-plan-commission)). | CMAP record out of date; rule not checked |
| Panton Mill (South Elgin), Buckingham Place (Des Plaines), Torrence Place (Lansing) | News stories give units but no parking rule or variance. Panton Mill and Torrence had public funding or affordable status. | Unresolved |
| Aurora, Plainfield, Mundelein, unincorporated DuPage, Huntley, McHenry, East Dundee | No approval record or rule found. | Unresolved |

**What this changes.** For rules that vary by bedroom, the survey's single number can be too high when most new homes are studios and one-bedrooms (about 75% in The Lofts and Element). For a 1.5 / 2.0 rule, that mix gives about 1.63 rather than 1.75, roughly 7% lower. The model uses these numbers as parking before reform. Two projects are too few to set a mix, and the model is unchanged.

**Why so much is unresolved.** The sites hosting most city codes (American Legal, Municode) and several agenda systems refused automated access or could not be reached. These need a person with a browser or a records request.

**Later the same week (2026-12-16).** Rates for McHenry, Crystal Lake and Lockport were added to the survey. The comparison now covers 46 projects with a rule (34 below, 7 at, 5 above); away from transit and excluding senior housing, 8 of 10 are below. The table in the third check above shows the earlier 44.
