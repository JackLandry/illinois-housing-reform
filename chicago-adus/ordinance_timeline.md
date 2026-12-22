# Chicago ADU ordinance: rule changes since 2021

Initially compiled October 18, 2026 from secondary sources and the Councilmatic record. The denominator analysis subsequently inspected the original 2020 ordinance (a City document preserved by ProGov21) and the current Municipal Code. The verified housing-type and eligibility rules below use those primary texts; remaining items marked **[verify]** still need confirmation.

## Timeline

| Date | Event | Source |
|---|---|---|
| 1957 | New ADUs largely banned citywide | Chicago Cityscape |
| Dec 16, 2020 | City Council passes the pilot Additional Dwelling Unit ordinance (five pilot areas) | City press release (via search) |
| May 1, 2021 | Pilot takes effect: conversion units (§17-9-0131) and coach houses (§17-9-0201-F) | [Chicago Cityscape](https://help.chicagocityscape.com/aduordinancechicago) |
| May 24, 2023 | Proposed 2022 amendment (O2022-3473) fails to pass | [Councilmatic](https://chicago.councilmatic.org/legislation/o2022-3473/) |
| 2023-2024 | Citywide expansion bills introduced and revised | Search results |
| Sep 25, 2025 | SO2024-0008918 passes 46-0 and makes the program permanent. It requires aldermanic opt-in for RS areas and an apprenticeship requirement for coach-house contractors **[verify]** | [Chicago Cityscape](https://www.chicagocityscape.com/blog/what-to-know-about-chicago-s-permanent-adu-ordinance-9e9052e63a) |
| Dec 10, 2025 | SO2025-0020513 passes 49-0. It amends §17-7-0574 with a 12-zone RS opt-in table and a new map, and amends Chapter 17-9 regarding RS districts. It never took effect on its own | [Councilmatic](https://chicago.councilmatic.org/legislation/o2025-0020513/) |
| Feb 18, 2026 | SO2026-0022453 amends the December table: expands Zones 1 and 10 and deletes Zones 11 and 12 (leaving ten) | Chicago Cityscape |
| Apr 1, 2026 | Pilot ends and the permanent program begins. Eligibility rises from about 12% to about 60% of ADU-eligible land | Chicago Cityscape; Chicago press release (via search) |

## Rules by stage

| Rule | Pilot (May 2021 to Mar 2026) | Permanent (Apr 1, 2026 on) |
|---|---|---|
| Where allowed | Five pilot areas (North, Northwest, West, South, Southeast); RS2, RS3, RT and RM districts | RT, RM, B1–B3 and C1–C2 districts; RS1–RS3 only within the ten mapped RS opt-in areas. Project-specific B/C and other code conditions apply |
| Affordable units | Where two or more ADUs are added, half must be affordable at 60% AMI for 30 years | Continued: two or more ADUs means 50% affordable, 60% AMI, 30 years **[verify]** |
| Owner occupancy | West, South and Southeast areas: required for lots with three or fewer units, to add a conversion or coach house | In RS areas with limitation (2), the detached principal house must be owner-occupied at pre-certification; the current provision does not state a two-unit cutoff |
| Block limit | West, South, Southeast: no permit if two other lots on the block face and opposite face already had one that year | Annual cap of 1, 2 or 3 per block face for RS1, RS2 and RS3 zoning, in RS areas with limitation (1) |
| Buildings with five or more units | A coach house was prohibited where the principal building contained more than four lawful units. Conversion-unit allowance used the 33% density rule, rounded as specified in the code | The current coach-house section has no four-unit ceiling. The conversion-unit allowance retains the 33% rule and single-unit exception |
| Building age | At least 20 years of lawful existence for conversion units | The current conversion density provision retains the 20-year requirement; this is not a general age requirement for coach houses |
| Labor | None | Apprenticeship requirement for coach houses **[verify]** |
| Aldermanic role | Fixed pilot areas | Aldermen choose RS opt-in; they may waive some limits **[verify]** |

## Opt-in RS area limits (current code)

Taken from the repo's [ordinance-area report](processed_20261018/applications_by_ordinance_area_20261018.md):

| RS area | Annual cap | Owner occupancy | Admin adjustment |
|---|---|---|---|
| 1, 6, 7 | No | No | No |
| 2 | No | Yes | Yes |
| 3, 4, 5 | Yes | Yes | No |
| 8, 9 | Yes | Yes | Yes |
| 10 | Yes | Yes | No |

New RS opt-in areas require an amendment to §17-7-0574 covering at least one block face and its opposite face (§17-7-0575).

## What this means for the data

- **Denominators:** the [property denominator report](processed_20261018/property_denominators.md) counts sites rather than condo-unit PINs, distinguishes historical and current stock, and flags owner occupancy and project conditions that cannot be certified from the stock data. It also distinguishes the pilot's four-unit coach-house ceiling from the current rules.
- **Affordable requirement:** it is on two or more ADUs, not on building size. The repo's data match this (one ADU requires none, two or three require one, four or five require two).
- **Pilot results:** 533 permits and 595 units from May 2021 to Jan 2024; 49 units (about 8%) are legally restricted affordable. 37 of the 49 are in the North and Northwest areas ([Kreisman Initiative](https://kreismaninitiative.uchicago.edu/2024/03/21/wagner-adu-ordinance)).
- **Schema break:** the application feed changes at the March 2026 handoff, so the 2021-2026 pilot and the 2026 permanent program are compared across different fields and status vocabularies (see the README's measurement notes).

## Map check, December 16, 2026

The City's RS-area layer ([zoning map layer 17](https://gisapps.chicago.gov/arcgis/rest/services/ExternalApps/Zoning/MapServer/17), saved in `maps_20261216/`) has the same ten areas as the October 18 snapshot, with no land added or removed. A City Clerk legislative search of items introduced since December 1, 2025 for "ADU-allowed" found one passed map amendment, SO2026-0022453 (February 18, 2026), and one pending item, O2026-0026329 (minimum lot area, not the map). It also returned an unrelated item. The search matched record titles; ordinance texts were not read. The City's ADU web page refused the request (HTTP 403) and was not read. RT, RM, B and C rezonings were not rechecked. The eligible-site counts and ADU model are therefore unchanged.

## Open items

- Confirm the affordability trigger and the fee-in-lieu option, if one exists, in the enacted code.
- Confirm the labor rule and its implementation. Building-age and the pilot/current four-unit distinction were checked against the primary texts in the denominator work.
- Check whether any amendments were enacted between May 2021 and September 2025. Only the failed 2022 amendment was found.
- Retrieve the City's ADU ordinance PDF and the SO2024-0008918 text.

## Sources

- [Original 2020 City ordinance, preserved by ProGov21](https://progov21.org/Download/Document/Q3K913), locally saved as `denominator_sources_20261018/pilot_ordinance_2020.pdf`; relevant printed pages 9–15 were visually inspected.
- Current Municipal Code: [conversion density and building age, §17-2-0303-C](https://codelibrary.amlegal.com/codes/chicago/latest/chicago_il/0-0-0-2681113), [conversion units, §17-9-0131](https://codelibrary.amlegal.com/codes/chicago/latest/chicago_il/0-0-0-2682567), [coach houses, §17-9-0201-F](https://codelibrary.amlegal.com/codes/chicago/latest/chicago_il/0-0-0-2682847), and [RS area limitations, §§17-7-0573–0574](https://codelibrary.amlegal.com/codes/chicago/latest/chicago_il/0-0-0-2682215).
- [Chicago Cityscape ADU ordinance timeline](https://help.chicagocityscape.com/aduordinancechicago)
- [Councilmatic: SO2025-0020513](https://chicago.councilmatic.org/legislation/o2025-0020513/)
- [Kreisman Initiative: pilot analysis](https://kreismaninitiative.uchicago.edu/2024/03/21/wagner-adu-ordinance)
- [City press release on the April 2026 launch](https://www.chicago.gov/city/en/depts/mayor/press_room/press_releases/2026/april/adu-expansion-ordinance.html) (read via search summary only)
- [City ADU affordability page](https://www.chicago.gov/city/en/sites/additional-dwelling-units-ordinance/home/affordability0.html) (read via search summary only)
- [2020 pilot ordinance PDF](https://www.chicago.gov/content/dam/city/depts/doh/adu/adu_ordinance.pdf) (not retrieved)
