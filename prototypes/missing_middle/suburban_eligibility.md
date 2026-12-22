# Do recent suburban permit sites lack a duplex option?

The five largest suburbs in [2021–25 one-unit permits](anchor_places.csv) total 7,622. The evidence below cannot estimate a pooled eligibility rate. [Census explains](https://www2.census.gov/about/training-workshops/2024/2024-06-13-moving-markets-qa.pdf#page=4) why some attached units count as single-family. A townhome permit may already represent compact development.

## Naperville (1,144)

Run `python3 prototypes/missing_middle/naperville_eligibility.py` for a live city GIS join. The extract has 293 single-family home permits with issue dates, including four expired. Of these, 285 date to 2024–25. Count each parcel number once. Of 265, 258 match uniquely via address records. Seven remain unknown. Current parcels can differ from permit lots.

[Sections 6-6C-2 and 6-6C-5](https://www.zoneomics.com/code/naperville-IL/chapter_6) permit duplexes in R2 with a typical 6,000 square foot minimum per lot. Certain subdivisions require 4,000 per unit. Of 174 R2 parcels, 73 fall below 6,000 and 101 meet it. A simple screen counting 79 R1-family parcels plus the 73 small R2 parcels gives 152/258 (59%). Five other matched parcels remain unclassified by this rule. This is a diagnostic, subject to deviations and other constraints.

170 R2 parcels have planned development zoning, including 150 in [Polo Club](https://naperville.legistar.com/LegislationDetail.aspx?FullText=1&GUID=E1660DA9-0F0E-4041-B002-5BC56713414F&ID=6287552). If every R2 planned development lot is restricted and reform overrides those limits, R1 plus R2 planned development alone gives 249/258 (97%). Neither scenario establishes legal eligibility. A planned development may require an amendment even after a base zoning change.

## Subdivision checks

Project counts come from [CMAP](https://cmap.illinois.gov/data/land-use/development-database/) January 2025, field units in [the local download](../parking_il/download_cmap.R). They span entire projects and cannot be divided by five-year permits.

- Plainfield (2,365). Lansdowne (20984) includes 85 detached and 69 townhomes. The [planning report](https://d3n9y02raazwpg.cloudfront.net/plainfieldil/98c55f43-636f-11e8-8074-00505691de41-a802ee97-cced-4ca0-98e5-b7ba7d6db94a-1527883270.pdf#page=35) lists R-1 yet reviews townhomes under the planned development. Riverstone (29165) has 170 detached and 40 duplex units. Neither mix establishes interchangeability on individual lots.
- Yorkville (1,622). The [October 2025 report, p. 11](https://www.yorkville.il.us/ArchiveCenter/ViewFile/Item/6531#page=11) records 110 detached and 147 attached permits through October. Local categories may differ from Census. No parcel zoning match.
- Elgin (1,158). City reports identify planned single-family zoning for [Ponds of Stoney Creek](https://elginil.gov/Archive/ViewFile/Item/9762#page=78) and the detached sections of [Highland Woods](https://elginil.gov/Archive/ViewFile/Item/8932#page=8). CMAP lists 504 and 591 detached units respectively (15418 and 12047). Check plan amendment rules before treating them as affected.
- Aurora (1,333) remains unclassified.

The model assumes 75% eligibility and tests 50% to 100%. The midpoint allows for restrictions in suburban plans beyond the two local screens. Separate attached permits, lots limited to one primary home, and restrictions that would survive reform before recalibrating the model.
