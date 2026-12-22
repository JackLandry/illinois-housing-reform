# ADU policy documentation for every benchmark and candidate donor city

**Purpose.** The ADU donor model treats a legalization or reform as a "treatment" and uses permit rates in cities that already allowed ADUs to project Illinois. That only works if the rule change behind each city's rate is documented. This file records, per city, what the rule was, when it changed, and how confident we are in each fact.

**Read this first: source-reading status.** This was compiled from research passes where many primary pages (Municode, tempe.gov, chicago.gov rule pages, Durham PDFs) were blocked or returned only snippets. Every row below carries a status:

- **Read** = page or document read, or substantially (stated).
- **Partial** = part of a document read.
- **Snippet / secondary** = search snippet or third-party aggregator (adurulebook.com, aduwizard.com, seattleadubuilders.com, aduzoning.org). Not authoritative.
- **Not verified** = no source found. Do not use in the model without checking.

Detailed, quote-level timelines for **Portland, Minneapolis and Bend** (with primary-source quotes) are already in [ordinance_timelines.md](../prototypes/adu_uptake_benchmarks/ordinance_timelines.md); the state-level inventory is in [adu_rollout_inventory.md](adu_rollout_inventory.md). Those two are not repeated in full here. Eligible-home counts and rates are in [adu_donor_city_comparison.md](adu_donor_city_comparison.md).

## Summary table (what treatment each city represents)

| City | Modeled window | Treatment date (status) | Detached allowed after treatment | Owner occupancy | Parking | Documentation quality |
|---|---|---|---|---|---|---|
| Portland OR | 2018-2025 | 2010 SDC waiver, Aug 2018 conditional waiver, Aug 2021 two ADUs | Yes (since 1998) | None since 2004 | None (see timeline file) | **Good** (primary quotes) |
| Minneapolis MN | 2022-2025 | Mar 2021 owner-occupancy removal; May 2021 parking minimums repealed | Yes | None after 2021 | None after 2021 | **Good** (primary quotes) |
| Bend OR | 2020-2024 | See timeline file | Yes | See timeline file | See timeline file | **Good** (primary quotes); no inventory row |
| Seattle WA | 2020-2025 | Aug 2019 (CB 119544 / Ord. 125791); Jun 30 2025 | Yes | None after 2019 (secondary) | None after 2019 (secondary) | **Weak**: dates from city page, rules from secondary sources |
| Tacoma WA | 2019-2025 | Adopted Mar 19 2019; effective May 1 2019 (Ord. 28576); Feb 1 2025 (Home in Tacoma) | Yes | Removed 2019 | See below | **Partial**: effective date from official search excerpt |
| Raleigh NC | 2021-2025 | Jul 22 2020 (TC-16-19) | Yes | None | Exempt | **Good for 2020 rules** (ordinance read pp. 1-3 of 5) |
| Durham NC | 2020-2025 | Sep 3 2019 council / Oct 28 2019 county (EHC, TC1800007) | Yes | None (secondary) | None (secondary) | **Weak**: city page read, PDFs unreadable |
| Tempe AZ | 2025 only | Nov 21 2024 council; HB 2720 (signed May 21 2024) | Yes | None for the ADU (secondary) | Not verified | **Weak**: tempe.gov blocked |
| Chicago IL (pilot) | 2021-2025 | May 1 2021 pilot; Apr 1 2026 permanent | Coach houses yes | Zone-specific | See below | **Partial** (city press release read; ordinance text not) |
| Montgomery Co. MD (candidate) | 2020-2025 | ZTA 19-01, effective Dec 31 2019 | Yes | Not verified | Reduced near transit | **Partial** |
| Cary NC (candidate) | 2024-2026 | ACT 32, effective Jun 2 2025 | Yes | Not verified | 1 space | **Partial** |

## Why this matters for the model (what to take from the table)

1. **Two different "treatments" are mixed in the sample.** Some cities (Seattle 2019, Raleigh 2020, Durham 2019, Tacoma 2019, Chicago 2021, Minneapolis 2021) made ADUs newly legal or removed a binding restriction. Others (Portland, Bend) had ADUs legal for decades, and their rates reflect fee waivers and market conditions. Pooling them averages different things. A city's treatment type should be a model covariate or a sensitivity split.
2. **Fixed-effect approach: the rate for a year after a reform includes ramp-up.** Seattle's permits were 283 in 2019 and more than 900 a year in 2022-2024 (partial read of the 2024 annual report), so a year-1 rate understates steady state by roughly 3x.
3. **Where rules are only "snippet / secondary", the benchmark should not be tightened to one point estimate.** Keep these as ranges.

## Chicago, IL (the target state's own pilot)

| Date | Event | Source status |
|---|---|---|
| 1957 | Zoning code added parking requirements and banned secondary structures on a zoning lot, ending most ADUs | City press release and program page: **read** |
| Dec 16 2020 | Council passed the ADU ordinance; effective May 1 2021 in five pilot zones with a three-year evaluation | Press release: **read**. Ordinance number **not verified** |
| May 1 2021 | Pilot starts | Same |
| Sep 25 2025 | Council voted 46-0 for SO2024-0008918 (permanent, expanded) | Secondary (Cityscape FAQ, Block Club): **partial** |
| Apr 1 2026 | Permanent program replaces pilot | Block Club: **partial** |

**Pilot zones (press release, read):** North (West Ridge, Edgewater, Uptown, Lake View, North Center, Lincoln Square); Northwest (Albany Park, Irving Park, Avondale, Hermosa, Logan Square, West Town, Near West Side, East Garfield Park); West (East/West Garfield Park, North Lawndale, South Lawndale); South (Ashburn, Auburn Gresham, West Lawn, Chicago Lawn, Washington Heights, Roseland, Chatham, Greater Grand Crossing, Englewood, West Englewood, Washington Park, Woodlawn); Southeast (South Chicago, East Side, South Deering, Hegewisch). The pilot covered about 12% of land area (Cityscape FAQ, partial) and about 20% of residential and mixed-use land (Block Club, partial).

**Rules.**
- South, West and Southeast pilot zones: permit cap of 2 per block per year and owner occupancy for buildings of three or fewer units (press release, read). Cityscape's description of the *permanent* caps (RS-1: 1, RS-2: 2, RS-3: 3) was not reconciled with this.
- North and Northwest pilot zones: no owner-occupancy requirement and no cap.
- Buildings of six or more units adding two or more ADUs must restrict half the new units at 60% of AMI (press release, read).
- Third-party only (not verified): 700 sq ft coach-house cap, four-unit limit, neighbor affidavit, all said to be repealed in 2026; no accessory parking required; short-term rentals banned.
- The 2022-2025 amendment history is **not verified**; we assume the pilot rules were stable.

**Permit counts (not reconciled).** Chicago Cityscape: 511 new-ADU permits since May 2021 as of 2026-12-17 (140 coach houses, 371 interior), plus 31 legalizations (partial read). Keep Chicagoland Moving, counting a narrower set of permits from the Chicago permit dataset: 201 through late July 2026, with 45 (2022), 40 (2023), 33 (2024), 41 (2025). The two differ by about 2.5x, which is a real measurement-uncertainty band for the Chicago pilot benchmark.

**Illinois state law.** No statewide ADU mandate as of the research date. HB1709, HB1813 and the BUILD plan bills (HB 5626 / SB 4071) were seen only as snippets and aggregator text; status not verified against ilga.gov.

## Seattle, WA

| Date | Event | Source status |
|---|---|---|
| 1994 | Attached ADUs allowed in single-family zones | City page: **read** |
| 2010 | Detached ADUs allowed in single-family zones (the earlier 2006 pilot and the 2009 ordinance were **not verified**) | City page: read |
| Jul 2019 | Council adopted the reform (CB 119544 / Ord. 125791); effective about Aug 2019 (day **not verified**) | Month from city page; number from snippets |
| Sep 2020 | Pre-approved DADU plans (ADUniverse) | City page: read |
| Jun 30 2025 | Ord. 127211 (HB 1337 compliance) and Ord. 127219 (interim HB 1110 middle housing) effective | City page and blog snippet |

- **Before Aug 2019 (snippet):** one ADU per lot, DADU minimum lot 4,000 sq ft; owner occupancy and parking rules believed to apply but **not verified**.
- **Aug 2019 - Jun 2025 (secondary):** two ADUs per lot, no owner-occupancy, no ADU parking requirement. Adopted lot-size minimum and size cap **not verified**.
- **From Jun 30 2025 (snippet):** two ADUs on all lots, 1,000 sq ft cap, up to 32 ft.
- **Permits (partial read of the 2024 annual report):** 283 in 2019; "more than 900" each year 2022-2024; 798 in neighborhood-residential zones in 2024; applications down 32% year over year in 2024.
- The 2019 FEIS lot-eligibility share was **not retrieved**.

## Tacoma, WA

| Date | Event | Source status |
|---|---|---|
| Mar 19 2019; effective May 1 2019 | Ord. 28576: detached ADUs in R-1, R-2 etc.; owner-occupancy and recorded agreement removed; standard-lot size required for detached | Effective date from official-source search excerpt |
| Feb 1 2025 | Home in Tacoma: two ADUs per lot, no parking, 1,000 sq ft cap | **Partial** |
| mid 2025 | State HB 1337 compliance deadline (June 30 2025, secondary) | Secondary |

Tacoma's detached-ADU rule requiring a standard lot size means the 2019 treatment was not "all lots"; the single-family denominator in the comparison doc therefore overstates eligibility.

## Raleigh, NC

| Date | Event | Source status |
|---|---|---|
| Before Jul 2020 | ADUs only in the ADU Overlay District (UDO Art. 5.7) | Inferred from the repeal; text **not read** |
| Jul 7 2020 (adopted), Jul 22 2020 (effective) | Ordinance (2020) 117 TC 432, case TC-16-19: repealed the overlay; ADUs allowed on lots with detached or attached houses in R-1, R-2, R-4, R-6, R-10 and mixed-use districts | **Read** (pp. 1-3 of 5); dates confirmed on the Raleigh building-code page (partial) |
| Date not verified | Two ADUs in Frequent Transit Areas; 26 ft height cap; ban on flag lots | Snippets only |
| TC-1-25 | 2023/24 omnibus readoption renumbers ADU rules (Sec. 3.6.2) | Snippet only |

- Rules since 22 Jul 2020: detached allowed, one per lot, no owner-occupancy requirement, exempt from the Sec. 7.1.2.C parking rule, by right. Size 800 sq ft for 4,000-19,999 sq ft lots and 1,000 sq ft above 40,000 sq ft (20,000-40,000 band not read).
- No Raleigh ADU permit report or eligibility share found.
- **Raleigh's rate of 0.196-0.382 per 1,000 for 2021-25 is the first years after the 2020 reform**; the window starts after the effective date, so it is a post-treatment rate.

## Durham, NC

| Date | Event | Source status |
|---|---|---|
| Sep 3 2019 | City Council approved Expanding Housing Choices (TC1800007), 6-1 | City EHC page: **partial** |
| Oct 28 2019 | County commissioners approved 5-0 | Same |
| Oct 1 2019 | Start of the report's permit-tracking window; effective date **not verified** | Handout snippet |
| Dec 6 2023 | Final EHC metrics report | City page |

- Rules (secondary, UDO Sec. 5.4.2 via adurulebook.com): attached or detached ADUs, no owner occupancy, no parking, one per lot, 1,000 sq ft one-story / 1,200 sq ft total; the city page snippet says up to 800 sq ft at adoption (**conflict not reconciled**).
- Permit counts (handout snippet): ADU permits rose from 8 in 2018 to 71 so far in 2023; 95 of 232 ADU permits (40.9%) in 10/1/19-10/1/23 used EHC rules.
- Pre-2019 rules **not verified**.

## Tempe, AZ

| Date | Event | Source status |
|---|---|---|
| Earlier | Pre-2024 casita rules | **Not verified** |
| May 21 2024 | Arizona HB 2720 signed (cities over 75,000 must allow ADUs wherever single-family is allowed; deadline Jan 1 2025). Note: [adu_rollout_inventory.md](adu_rollout_inventory.md) says "Jan 2025"; that is the effective deadline, not the signing date | Tempe Independent article: **read** |
| Nov 21 2024 | Council approved zoning amendments and a short-term-rental owner-residency amendment, 6-0 | Same article: read |
| Dec 20 2024 | Short-term-rental residency amendment effective | Ordinance snippet |
| Dec 17 2025 | Use Permit required for two-story ADUs | tempe.gov snippet |

- Rules (snippets): allowed wherever single-family is allowed; size is the lesser of 1,000 sq ft or 75% of the main home on lots under one acre; no owner-occupancy requirement for the ADU; STR ADUs need on-site owner.
- Tempe's single-year rate (0.608 per 1,000, 2025) is one post-reform year with tempe.gov unreadable. **It should carry the least weight of any city.**

## Portland, Minneapolis and Bend

See [ordinance_timelines.md](../prototypes/adu_uptake_benchmarks/ordinance_timelines.md). Key dates: Portland SDC waiver Apr 24 2010, conditional waiver Aug 1 2018, two ADUs Aug 1 2021; Minneapolis owner-occupancy removal Mar 6 2021 and parking minimums repealed May 2021; Bend window starts 2020 because permit descriptions are blank before then. Bend has no row in the inventory; the timeline file is its record.

## Candidate donors (not in the training panel)

### Montgomery County, MD
- ZTA 19-01: introduced Jan 2019, approved July 2019, "Adopted July 23, 2019; Effective December 31, 2019" (county DPS/DHCA PDF excerpt and montgomeryplanning.org page, the latter read).
- Removed the detached-ADU ban on lots under one acre; detached size is the smaller of 10% of the lot, 50% of the principal footprint or 1,200 sq ft; extra parking removed within one mile of Metro, Purple Line or MARC stations (1 space within a mile, 3 outside otherwise); removed the 300-500 ft spacing rule; allowed ADUs in new construction. ADUs need a DHCA Class 3 license.
- Pre-2019 rules (including owner occupancy) **not verified**. County DPS permits only; Rockville, Gaithersburg and Takoma Park are excluded.
- Maryland HB 1466 state deadline is October 2026 (from the inventory).

### Cary, NC
- ADUs allowed since 2007 on large lots (54 permitted since 2007; 25 in the five years before ACT 32: 18 attached, 7 detached).
- ACT 32: adopted April 10 2025, effective June 2 2025; detached ADUs in all single-unit detached districts regardless of lot size; size cap raised from 33% to 50% of the primary dwelling (800 sq ft maximum); 1 parking space per ADU. Source: Cary housing page (read) and a council agenda excerpt.
- The 2026 permits (14 partial year) are the first post-reform signal; 2025 is mostly pre-reform.

### Apex, NC
- No permit feed found. Third-party zoning sites only (unread): "accessory apartment," Sec. 4.5.6, permitted in all residential districts, detached cap 40% of the principal home (50% / 1,000 sq ft in the Small Town Character Overlay). **Not verified.** An ArcGIS "Development" layer was not examined.

### Chapel Hill, NC
- June 21 2023 amendments allow one accessory apartment (attached or detached, max 1,000 sq ft) per lot, but most Neighborhood Conservation Districts still prohibit them. The only open permit layer covers 2013-2016, before the reform. No usable series.

### Bellevue, WA (not selected)
- Ord. 6746 (7/17/2023) removed owner occupancy for attached ADUs; Ord. 6851 (6/24/2025) allowed detached ADUs. Only 2021+ data is reliable. The user chose Tacoma as the Washington donor.

## State law context

- **Washington HB 1337:** signed April 6 2023, state compliance deadline June 30 2025 (secondary).
- **Arizona HB 2720:** signed May 21 2024.
- **North Carolina:** a 2026 act (S.L. 2026-59 / SB 445, per an aggregator; **not verified against the session law**) would require one ADU per single-family detached home in cities of 50,000 or more from January 15 2027 and bar parking minimums. If correct, it is a state-mandate precedent for Illinois but post-dates every NC permit year in our data.
- **Illinois:** no statewide mandate verified.

## Ordinance text actually read (Dec 20 2026 pass)

These are primary texts I downloaded and read. They supersede the snippet-based rows above where they conflict.

**Chicago, permanent ordinance (SO2024-0008918, 14 pages, read; strikethrough checked visually on pages 7, 8 and 11).**
- Effective April 1 2026 (Section 9).
- Replaces Sec. 17-7-0570. The five original zones stay as named "Additional Dwelling Unit-Allowed RS Areas": North, Northwest, West, South, Southeast (the text lists street boundaries and a map).
- Limitations are now a menu, applied per zone in a table. **North and Northwest have no limitations. West, South and Southeast have limitations (1) and (2).**
  - (1) Annual cap of conversion units and coach houses combined per block face and opposite block face: RS1 = 1, RS2 = 2, RS3 = 3.
  - (2) Detached house must be owner-occupied at pre-certification.
  - (3) An administrative adjustment requirement exists as an option but no listed area uses it.
- New areas are added only by later ordinance, covering at least one block face and the opposite face (17-7-0575). The opt-in areas themselves are not in this text.
- Repealed (struck through on page 11): the 700 sq ft coach-house cap, the four-unit principal-building limit, the ban on a coach house and a conversion unit on the same lot (conversion rule and coach rule), the old zone-specific coach-house owner/cap paragraph (moved into the table), and the RS2/RS3/RT/RM limit on the lot-area exemption.
- Still in place: conversion units need no accessory parking; coach houses may not reduce existing required parking (can be waived by administrative adjustment); 15 ft rear-wall separation (10 ft on lots under 125 ft deep, by adjustment); short-term rental banned for conversion units and for coach houses established after May 1 2021 ($1,500-$3,000 per offense, per day); coach houses and conversion units can be built before or without the main-house restriction changes noted on page 11 (a coach house may not be built before the principal building, with an exception for the rear setback).
- Affordability: Sec. 2-44-106 keeps the 60% AMI requirement where a building of six or more units adds two or more ADUs; affordable registration fee $500.
- **Not in this PDF:** the original 2020 pilot ordinance, so pilot-era text (2021 to March 2026) is read only from the struck text here and the city press release.

**Raleigh, Ord. (2020) 117 TC 432 / TC-16-19 (5 pages, read).** Adopted Jul 7 2020, effective Jul 22 2020 (15 days after adoption). Repeals the ADU Overlay District (-ADUOD, Art. 5.7). Allows one ADU per lot with a Detached House (single-unit) or Attached House (two-unit), detached, attached or internal, including above a garage. Must be smaller than the principal dwelling, on a permanent foundation (no manufactured homes), separately entered, and may not be sold apart. Exempt from the UDO accessory-use article 6.7 and from the Sec. 7.1.2.C parking table. Size table: 800 sq ft for lots of 4,000-5,999, 6,000-9,999 and 10,000-19,999 sq ft; 1,000 sq ft above 40,000 sq ft (the 20,000-40,000 band is not stated in the ordinance text, the table was "revised as follows" and the table itself is not reproduced); 26 ft height; detached setback 2 ft without parking, 20 ft with parking. Plot plan review required. No owner-occupancy rule appears. District list is not in the ordinance (the table is referenced, not shown). The earlier overlay rules are repealed text not shown.

**Tempe, Ord. O2024.51 (zoning) and O2024.52 (short-term rentals) (OCR of scanned PDFs, read; some words garbled by OCR).** Passed Nov 21 2024; ordinances take effect 30 days after passage under the City Charter. Replaces Sec. 3-402 in its entirety. ADUs allowed in all residential districts where the property has a single-family dwelling. One attached and one detached ADU on any lot under one acre; one additional on lots of one acre or more only if one ADU is restricted-affordable. Size: lesser of 1,000 sq ft or 75% of the main home (lots of one acre or more: 2,000 sq ft or 75%). **No additional parking required.** Max 3 bedrooms in an ADU limited to 1,000 sq ft. Rear/side setbacks follow accessory-building rules; no ADU subdivision or separate sale; short-term rental permitted subject to the STR code, which requires an owner on site for ADUs built after the state effective date (HB 2720 effective Sep 14 2024 per the ordinance's findings). This repealed the old 3-402 and guest-quarters rules (Sec. 3-411); the old text is not in the PDF, so **pre-2024 rules remain unverified**.

**Portland, Minneapolis, Bend.** Earlier sessions read primary quotes from Portland BPS's *Accessory Structures As-Adopted Report* (Ord. 187471), Minneapolis planning commission and zoning board annual reports and the city's ADU application packet, and the Oregon enrolled bills and Bend code. The Minneapolis ordinance PDFs themselves return HTTP 403.

## Sources I could not read (please add to the repo, see reply)

- Seattle Ord. 125791 (the downloaded PDF is a corrupt/truncated 19.8 MB file), Ord. 127211, Ord. 127219.
- Tacoma Ord. 28576 and the Home in Tacoma ordinance (403 / error page).
- Durham EHC ordinance (TC1800007) and UDO Sec. 5.4.2 (403 on the city document center).
- Chicago's original 2020 pilot ordinance.
- Minneapolis Ord. 2021-009 and 2021-023 (403).
- Bend Ord. NS-2308 / NS-2389 (403).

## Follow-up needed to finish this documentation

1. Read Seattle Ord. 125791, 127211 and 127219 (linked on the Seattle OPCD page) for adopted lot size, size cap and parking.
2. Pull the Durham EHC Final Report and ordinance text in a browser.
3. Read Raleigh UDO Sec. 2.6.3 and TC-16-19 pp. 4-5, plus the Frequent Transit Area case.
4. Read the Chicago ordinance text (SO2024-0008918 PDF, compressed) and the pilot evaluation.
5. Pull Tempe Municode Sec. 4-203 and the ordinance PDFs.
6. Read Tacoma Ord. 28576 and the Home in Tacoma ordinance text in full; verify the precise eligible zones, prior rights and other provisions used in the model. The May 1, 2019 effective date is presently based on an official-source excerpt, not a full-text review.
