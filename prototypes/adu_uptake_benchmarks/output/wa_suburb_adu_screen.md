# Bellevue and Tacoma ADU permit screen (exploratory)

Observed: municipal permit records (Bellevue ArcGIS ADU permit layer; Tacoma Accela export) retrieved by `collect_wa_suburbs.R`. Classification below is assumed/estimated by simple text and type rules, not audited. Sources were queried by API, not from documentation; field definitions were inferred from field names and samples.

## Rules

- **Bellevue:** permit types limited to single-family categories (Single Family New/Addition/Remodel, SF Remodel, Middle Housing New), so the host is single-family by construction. Kept if the city's `ADU` flag is Yes or the description names an ADU/DADU/accessory dwelling (negations removed). `Single Family New` is tagged new-home ADU; additions and remodels are existing-home ADU.
- **Tacoma:** Building/Residential permits in New Building or Alteration categories whose description names an ADU/DADU/accessory dwelling, excluding trade-code permits (MEC, PLM, ELE, FPS, DEM), install/repair-only text and negations. Host is single-family only if the Pierce County parcel's assessor land-use code (statewide parcel layer `LANDUSE_CD`) is 11. New-home tagging uses description wording only, so co-built ADUs are likely undercounted.
- Both: drop canceled/voided/expired/denied/withdrawn permits; keep the first permit per parcel; date is the issue date, falling back to the application date when Tacoma's issue date is blank (flagged in the CSV).

## First-ADU-per-parcel counts by year

| yr | Bellevue_existing_home_adu | Bellevue_new_home_adu | Tacoma_existing_home_adu | Tacoma_new_home_adu |
|---|---|---|---|---|
| 2006 | 0 | 0 | 1 | 0 |
| 2007 | 0 | 0 | 2 | 0 |
| 2009 | 0 | 0 | 6 | 0 |
| 2010 | 0 | 0 | 7 | 0 |
| 2011 | 0 | 0 | 10 | 0 |
| 2012 | 0 | 0 | 5 | 0 |
| 2013 | 0 | 0 | 10 | 0 |
| 2014 | 0 | 0 | 5 | 0 |
| 2015 | 0 | 0 | 4 | 0 |
| 2016 | 0 | 0 | 5 | 0 |
| 2017 | 0 | 0 | 8 | 0 |
| 2018 | 0 | 0 | 10 | 0 |
| 2019 | 0 | 0 | 33 | 0 |
| 2020 | 0 | 0 | 52 | 5 |
| 2021 | 7 | 3 | 86 | 1 |
| 2022 | 12 | 5 | 89 | 1 |
| 2023 | 19 | 5 | 93 | 2 |
| 2024 | 16 | 10 | 62 | 0 |
| 2025 | 26 | 24 | 65 | 0 |
| 2026 | 32 | 95 | 161 | 1 |

## Existing-home single-family ADU permits per 1,000 single-family homes (complete years only)

Bellevue: 2021+ only; Tacoma: parcels with land-use code 11 only. Denominator is all ACS 1-unit homes in the place, so it is an upper bound on eligible homes (no zoning or lot screen yet). Counts include ADUs permitted in the year, not completions.

| city | yr | permits | sf_homes | per_1k_sf |
|---|---|---|---|---|
| Bellevue | 2021 |  7 | 34,363 | 0.204 |
| Bellevue | 2022 | 12 | 34,363 | 0.349 |
| Bellevue | 2023 | 19 | 34,363 | 0.553 |
| Bellevue | 2024 | 16 | 34,363 | 0.466 |
| Bellevue | 2025 | 26 | 34,363 | 0.757 |
| Tacoma | 2006 |  1 | 61,789 | 0.016 |
| Tacoma | 2007 |  2 | 61,789 | 0.032 |
| Tacoma | 2009 |  4 | 61,789 | 0.065 |
| Tacoma | 2010 |  6 | 61,789 | 0.097 |
| Tacoma | 2011 | 10 | 61,789 | 0.162 |
| Tacoma | 2012 |  4 | 61,789 | 0.065 |
| Tacoma | 2013 | 10 | 61,789 | 0.162 |
| Tacoma | 2014 |  5 | 61,789 | 0.081 |
| Tacoma | 2015 |  4 | 61,789 | 0.065 |
| Tacoma | 2016 |  5 | 61,789 | 0.081 |
| Tacoma | 2017 |  7 | 61,789 | 0.113 |
| Tacoma | 2018 |  9 | 61,789 | 0.146 |
| Tacoma | 2019 | 31 | 61,789 | 0.502 |
| Tacoma | 2020 | 47 | 61,789 | 0.761 |
| Tacoma | 2021 | 81 | 61,789 | 1.311 |
| Tacoma | 2022 | 81 | 61,789 | 1.311 |
| Tacoma | 2023 | 87 | 61,789 | 1.408 |
| Tacoma | 2024 | 57 | 61,789 | 0.922 |
| Tacoma | 2025 | 54 | 61,789 | 0.874 |

## Tacoma host land-use codes (11 = single-family household unit)

| land_use_cd | host_class | n |
|---|---|---|
| 11 | existing_home_adu | 631 |
| NA | existing_home_adu |  29 |
| 12 | existing_home_adu |  26 |
| 91 | existing_home_adu |  21 |
| 11 | new_home_adu |   9 |
| 14 | existing_home_adu |   3 |
| 18 | existing_home_adu |   3 |
|  0 | existing_home_adu |   1 |
| 91 | new_home_adu |   1 |

Rows after status filter: 1092 (Bellevue 265, Tacoma 827); after parcel dedupe: 978.
Tacoma rows with issue date blank (dated by application): 138. Tacoma rows with no parcel match: 29.

## Not yet done

- Denominators (eligible single-family homes) for Bellevue and Tacoma; both need ACS/assessor counts as for the other donor cities.
- Policy-stage dates (Bellevue ADU rule changes; Tacoma 2019–2020 DADU liberalization), city-limit checks, and comparison of counts with city reports.
- Bellevue is limited to 2021+ because the city's `ADU` flag is populated only from then; 2026 is excluded from rates (year not complete at retrieval).
