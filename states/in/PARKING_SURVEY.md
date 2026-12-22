# Indiana parking minimums and state law: what was found (December 2026)

> **What the model uses (2026-12-21).** Only whether a place has ended its minimum (a zero rate) and the share of it not already exempt. Parking built today is 1.25 spaces per renter vehicle, so positive rates below do not change the result.

**Reliability.** Reading level varies by place. The [re-read of ordinances](../PARKING_ORDINANCE_REREAD.md) found the parking table itself for most of the largest places; five places still have no usable rate. `local_data/parking_survey_2026.csv` records the source and reading level for each. The enrolled state law was checked from a third-party copy. The scenario only matters where a minimum exists today, so errors here move the result directly.

## State law and preemption

| Question | Finding | Source and how read |
|---|---|---|
| Does Indiana set or cap local parking minimums? | None found in the 2026 housing law. | [Enrolled HEA 1001](https://billtexts.s3.amazonaws.com/_data/in/https-iga-in-gov-pdf-documents-124-2026-house-bills-HB1001-HB1001-06-ENRS-pdf.pdf): full text searched by keyword; zoning, fee, permitting and housing-hearing sections read; third-party copy of the enrolled act. Other Indiana statutes were not searched. |
| Earlier drafts of HB 1001 | A committee draft included a parking limit and a local opt-out by December 31, 2026. Neither appears in the enrolled act. | Draft: search snippet only. Enrolled act: as above. |
| What passed (HEA 1001, Public Law 73-2026) | By January 1, 2027, localities must hold a hearing that considers waiving rules such as off-street parking. They are not required to change them. Annual housing reports also begin January 1, 2027. | Enrolled act, sections 2 and 25; IHCDA reporting instructions read. |
| Does state law preempt local parking rules? | Not in this act. | As above. |

Model consequence: no state-law parking change is modeled, because none was found. `outside_share` is 1 except in the Monroe County pool, where it is 0.1 because Bloomington repealed its minimums.

## Local minimums

| Place | Finding | Used in the model |
|---|---|---|
| Bloomington (inside the Monroe County permit pool, 3,892 homes) | The council adopted Ordinance 2026-20 on September 16, 2026 (5-3), ending motor-vehicle minimums citywide. Mayoral approval and effective date not confirmed. | Monroe County pool: 1.4 spaces, applied to only 10% of homes (assumed county land). |
| South Bend | No minimum (table read in a third-party copy). | 0 spaces, but South Bend has no multi-unit rows in the permit file, so no effect. |
| Indianapolis | 1 space per apartment (search summary, not the code itself). None on parcels under 5,000 sq ft, in the Mile Square or in MU-4. A citywide repeal was proposed in 2026 but no adopted change was found. | 1 space. Sensitivity "Indianapolis already has no minimums" lowers the result by about 17 permits. |
| West Lafayette | 2 spaces for standard apartments; 1.0 to 3.0 by unit size near the university. Read in the Summer 2023 county ordinance, so later amendments may differ. | 2 spaces. |
| Lafayette, Carmel, Fishers, Noblesville, Westfield | 1.7, 2.14, 1.4, 1.58 and 2 spaces per apartment (parking tables read). | Same values. |
| Allen County, St. Joseph County, La Porte, Princeton, Plymouth | No usable rate found. | Treated as still having a minimum. |

## To finish the survey (hand work)

Check the current West Lafayette code for a repeal, because that city produces about two thirds of the result (232 of 343 permits) and the version read is from 2023. Then check whether any of the five missing places has ended its minimum, and confirm Bloomington's effective date.
