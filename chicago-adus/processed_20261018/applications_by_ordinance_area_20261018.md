# ADU applications by ordinance area

The current City feed was fetched on October 18, 2026. It contains 553 records, with submission dates through October 16. Counts include all application statuses, including canceled and denied records; they count applications, not completed ADUs or building permits.

## Original pilot areas

The first ordinance took effect May 1, 2021. Through March 31, 2026, the five named pilot areas have these counts:

| Pilot area | Applications |
|---|---:|
| North | 409 |
| Northwest | 421 |
| South | 131 |
| Southeast | 9 |
| West | 60 |
| Other historical area labels | 9 |
| **Total records in the period** | **1,039** |

The historical feed supplies the area labels and has submissions through March 16, 2026. The replacement feed has one March 31 submission before the expansion took effect; its property coordinates place it in North. The nine other historical records are labeled “No Restrictions” (8) or “Restrictions 1 & 2” (1), rather than one of the five pilot-area names.

## 2026 expansion: mapped RS areas

The expansion took effect April 1, 2026. Between then and the latest submission date in the refreshed feed, October 16, 2026, 552 applications were submitted.

| RS area | Applications |
|---|---:|
| Zone 1 | 296 |
| Zone 2 | 34 |
| Zone 3 | 11 |
| Zone 4 | 55 |
| Zone 5 | 6 |
| Zone 6 | 22 |
| Zone 7 | 13 |
| Zone 8 | 25 |
| Zone 9 | 0 |
| Zone 10 | 26 |
| **Inside the ten mapped RS areas** | **488** |

The remaining 64 records comprise 50 with reported RT/RM zoning and 11 with B1-B3/C1-C2 zoning outside the RS polygons, 2 with RS zoning outside the mapped polygons, and 1 without a usable location. The RT/RM and B/C groupings use the application feed's reported zoning; they are not parcel-level eligibility determinations.

The 552 application count includes 14 canceled and 5 denied records. The other 533 records have statuses such as pre-certified, submitted, in review, or awaiting documentation.

## What the counts measure and how restrictions differ

These are counts of application records, not completed ADUs, issued building permits, or a measure of how many properties were eligible to apply. Counts include every recorded status, including canceled and denied applications. They are raw totals: they are not adjusted for the number of eligible properties, zoning mix, building type, or the different restrictions below. Treat comparisons between areas as application volume, not as comparable take-up rates or policy effects.

### Stage 1: five pilot areas

The 2020 pilot ordinance added area-specific restrictions in the West, South, and Southeast areas. For lots with three or fewer established dwelling units, the principal building had to be owner-occupied for a conversion unit or coach house. In those areas, a building permit could not be issued once two other lots on the same block face and opposite block face combined had already received an ADU permit during that calendar year. North and Northwest did not have these added pilot-area restrictions. Baseline zoning and building-code requirements still applied throughout the pilot.

These were owner-occupancy and permit-stage restrictions. They do not make an application count equivalent to an eligible-property count or a completed-construction count.

### Stage 2: ten RS areas

The current code assigns additional limitations by RS area. The labels below refer to the limitation numbers in Municipal Code §17-7-0574:

| Stage 2 RS area(s) | Area-specific limitations |
|---|---|
| Zones 1, 6, and 7 | No additional limitation markers listed |
| Zone 2 | (2) Owner-occupancy; (3) administrative adjustment |
| Zones 3, 4, and 5 | (1) Annual cap; (2) owner-occupancy |
| Zones 8 and 9 | (1) Annual cap; (2) owner-occupancy; (3) administrative adjustment |
| Zone 10 | (1) Annual cap; (2) owner-occupancy |

The numbered limitations mean:

1. **Annual cap:** in areas where limitation (1) applies, no more than 1, 2, or 3 conversion units and coach houses combined may be pre-certified on the same block face and opposite block face combined in a calendar year, for RS1, RS2, or RS3 zoning respectively.
2. **Owner-occupancy:** when the principal building is a detached house, it must be owner-occupied at pre-certification.
3. **Administrative adjustment:** a conversion unit or coach house requires approval of an administrative adjustment.

The current code applies these limits at pre-certification (and the stated annual cap counts pre-certifications), so the application totals above do not show how many projects ultimately met the requirements. These area-specific RS limits should not be assumed to describe every non-RS area included in the broader Stage 2 map.

## Owner occupancy recorded in the applications

Both City feeds record whether the **property** is owner-occupied: historical `OWNER_OCC` and current `property_owner_occupied`. The October 18 snapshots show:

| Source feed | Yes | No | Missing | Yes among known |
|---|---:|---:|---:|---:|
| Historical | 536 | 502 | 0 | 51.6% |
| Current | 349 | 201 | 3 | 63.5% |

These are application records of all statuses, including repeat filings, not unique properties. The current feed includes one March 31 pilot-stage filing marked owner-occupied. Among approvals only, 371 of 816 historical issued records (45.5%) and 326 of 509 current pre-certified records (64.0%) are marked owner-occupied.

The current feed separately asks whether the applicant is the owner (`property_owner_yn`). Of the 349 owner-occupied records, 274 were filed by an applicant identified as the property owner and 75 were filed by someone else. The public field `proof_of_residency_yn` only indicates whether documentation was attached. These fields do not independently verify the applicant's residence or tell us who lives there today.

| Application group | Yes | No | Missing |
|---|---:|---:|---:|
| Historical North and Northwest | 351 | 478 | 0 |
| Historical West, South and Southeast, reported three or fewer established units | 170 | 0 | 0 |
| Historical West, South and Southeast, reported four or more established units | 9 | 21 | 0 |
| Expansion: reported RS1–RS3 inside owner occupancy zones 2, 3, 4, 5, 8, 9 and 10 | 84 | 0 | 0 |
| Expansion: reported RS1–RS3 inside zones 1, 6 and 7 | 131 | 91 | 0 |

Historical area groups use `ADU_ZONE`, and their unit counts use `CURRENT_DUS`; the three-or-fewer group includes five records with zero units reported. The expansion comparison uses submissions from April 1 onward, the feed's reported zoning, and the application coordinates intersected with the October 16 RS polygons. Two records with reported RS zoning outside the mapped areas have missing occupancy and are not in these overlay groups. The expansion rule applies to detached principal houses; the table includes all recorded applications in the specified zoning and area groups and does not establish individual legal eligibility or a causal policy effect.

## Method and sources

- Original pilot counts use the historical feed's `ADU_ZONE` field; the March 31, 2026 record is assigned to a pilot area by its property coordinates because the replacement feed has no ADU-area field.
- The ten 2026 RS counts use point-in-polygon matching between property coordinates and the final City RS-area boundaries. Boundaries are the October 16, 2026 snapshot.
- [Historical application feed](https://data.cityofchicago.org/Buildings/Additional-Dwelling-Unit-Preapproval-Applications-/xbwc-ntpx)
- [Current application feed](https://data.cityofchicago.org/Buildings/Additional-Dwelling-Unit-Preapproval-Applications/j4h8-ug9m)
- [Original pilot area boundaries](https://data.cityofchicago.org/d/ttjb-ayff)
- [Final RS-area boundaries](https://gisapps.chicago.gov/arcgis/rest/services/ExternalApps/Zoning/MapServer/17)
- [2020 ADU pilot ordinance](https://www.chicago.gov/content/dam/city/depts/doh/adu/adu_ordinance.pdf)
- [Current Chicago Municipal Code, §§17-7-0573–0574](https://codelibrary.amlegal.com/codes/chicago/latest/chicago_il/0-0-0-2682215)
