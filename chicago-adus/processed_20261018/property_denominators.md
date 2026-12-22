# Eligible-property denominators by ADU area and housing type

## What the denominator means

These are **properties potentially eligible in principle under the observable area, zoning, and building-stock rules**. They are not a certification that every owner and proposed project currently qualifies. Owner occupancy, annual block caps, administrative adjustments, existing ADU capacity, lawful unit history, and physical/code feasibility are not fully observable citywide. Counts with those conditions remain flagged rather than being treated as proven eligible owners.

Count one property site, not one dwelling unit, condo-unit PIN, or building card. Group condo tax PINs by their ten-digit building/parcel identifier, then merge explicitly linked assessor tieback parcels so a prorated building is not counted repeatedly. Keep sites with several buildings as one property. Different lots can still form one legal zoning lot, which is not comprehensively recorded in these data.

**Single-family** means the assessor's detached single-family residence classes. **Multifamily** includes apartment properties and condo/cooperative sites. Townhomes/rowhouses and mixed-use properties are supplied separately; the wide CSV also gives a single-family-plus-rowhouse sensitivity count. These are tax classifications, not a zoning label or a guaranteed unit count. The property-type definition used in the rate numerator matches the stock denominator.

## Stage 1: original five pilot areas

Primary stock: tax year 2021, with the December 17, 2021 City zoning snapshot archived by Chicago Cityscape. This is a first-year denominator estimate, not a verified snapshot of every property on May 1. A second table applies the May 29, 2020 pre-pilot zoning snapshot to the same property stock; a separate sensitivity uses current stock in the old pilot footprints.

| Pilot area | Single-family sites | Multifamily sites | SFH sites subject to owner condition | MF sites subject to owner condition |
| --- | --- | --- | --- | --- |
| North | 9,045 | 13,352 | 0 | 0 |
| Northwest | 6,064 | 10,439 | 0 | 0 |
| West | 3,152 | 6,286 | 3,132 | 5,009 |
| South | 28,778 | 7,775 | 28,418 | 4,935 |
| Southeast | 8,158 | 1,700 | 8,050 | 1,246 |

The pilot screening requires a location in one of the five areas and RS2/RS3/RT/RM zoning. At least one possible route must remain: conversion in a building at least 20 years old, or a coach-house route where the principal building has no more than four established units. Missing age/unit information remains explicitly uncertain. Assessor age and unit counts are proxies for the legal/code quantities. In West, South and Southeast, the owner condition applied to lots with three or fewer units, and an annual block cap also applied. Existing coach-house/conversion combinations and remaining physical space are not fully observed.

Using the pre-pilot May 2020 zoning instead gives **55,195 single-family sites**, **39,553 multifamily sites**. This aggregate sensitivity is small; it does not establish that every individual parcel's zoning was unchanged at commencement.

## Stage 2: current expansion

Primary stock: tax year 2026 and the current City zoning/RS-area layers downloaded October 18, 2026. The numbered areas are geographic polygons containing both RS and non-RS zoning. Owner, cap, and adjustment restrictions apply to the relevant RS-zoned properties within them. The by-zoning CSV separates this explicitly.

| Expansion area | Single-family sites | Multifamily sites | SFH sites subject to owner condition |
| --- | --- | --- | --- |
| Zone 1 | 29,692 | 48,148 | 0 |
| Zone 2 | 5,207 | 8,273 | 3,738 |
| Zone 3 | 1,103 | 3,157 | 295 |
| Zone 4 | 34,486 | 10,882 | 32,954 |
| Zone 5 | 8,240 | 1,830 | 8,022 |
| Zone 6 | 6,102 | 3,286 | 0 |
| Zone 7 | 3,934 | 4,337 | 0 |
| Zone 8 | 2,913 | 2,897 | 2,080 |
| Zone 9 | 1,586 | 340 | 1,570 |
| Zone 10 | 10,644 | 6,478 | 10,548 |
| Outside RS areas: RT/RM | 6,409 | 14,351 | 0 |
| Outside RS areas: B/C | 977 | 2,296 | 0 |

The current screening allows RS1–RS3 only inside a mapped RS area, and RT/RM or B1–B3/C1–C2 citywide. Current coach-house rules do not retain the pilot's four-unit ceiling, so the observable any-ADU route is not subject to that pilot restriction. Conversion units still have a 20-year condition. B/C floor/frontage and coach-house placement conditions, RS administrative adjustments, and physical feasibility still matter. Planned developments and other districts needing individual review are outside this standard-use screening; exclusion is not a legal conclusion about every individual property.

### RS-zoned properties within the ten expansion areas

Use this subset when studying the area-specific RS limitations. The broader geographic table above also includes RT/RM and B/C properties inside those same polygons, which do not acquire the RS limitations merely by being inside a numbered area.

| RS area | RS-zoned single-family sites | RS-zoned multifamily sites |
| --- | --- | --- |
| Zone 1 | 23,145 | 25,200 |
| Zone 2 | 3,738 | 3,076 |
| Zone 3 | 295 | 575 |
| Zone 4 | 32,954 | 6,368 |
| Zone 5 | 8,022 | 1,425 |
| Zone 6 | 5,808 | 2,562 |
| Zone 7 | 3,584 | 3,954 |
| Zone 8 | 2,080 | 1,237 |
| Zone 9 | 1,570 | 311 |
| Zone 10 | 10,548 | 6,136 |

## Application rates using these denominators

The rate file counts distinct application property sites, not repeated applications, divided by the corresponding potentially eligible property sites. It retains all application statuses in the application numerator and provides an approved-only numerator separately. A site is counted once per ordinance stage. The numerator uses 2021 stock type for the pilot and 2026 stock type for the expansion. An applicant's reported one-unit count is not silently mixed with an assessor-class denominator.

Applications need a unique site link in the same stage's stock and must pass the same screening to enter a rate. Unlinked or out-of-screen applications are shown in the coverage table. The reported rate is therefore a matched application-site rate, not a complete take-up estimate or a causal policy effect. The pilot spans May 2021–March 2026; the expansion spans April–October 2026, so the cumulative rates also have different exposure periods.

### Pilot: application sites per 1,000 properties

| Area | SFH application sites | SFH rate / 1,000 | MF application sites | MF rate / 1,000 |
| --- | --- | --- | --- | --- |
| North | 55 | 6.08 | 290 | 21.72 |
| Northwest | 53 | 8.74 | 297 | 28.45 |
| West | 11 | 3.49 | 38 | 6.05 |
| South | 35 | 1.22 | 65 | 8.36 |
| Southeast | 6 | 0.74 | 2 | 1.18 |

### Expansion: application sites per 1,000 properties

| Area | SFH application sites | SFH rate / 1,000 | MF application sites | MF rate / 1,000 |
| --- | --- | --- | --- | --- |
| Zone 1 | 50 | 1.68 | 204 | 4.24 |
| Zone 2 | 8 | 1.54 | 15 | 1.81 |
| Zone 3 | 3 | 2.72 | 7 | 2.22 |
| Zone 4 | 14 | 0.41 | 31 | 2.85 |
| Zone 5 | 4 | 0.49 | 1 | 0.55 |
| Zone 6 | 10 | 1.64 | 12 | 3.65 |
| Zone 7 | 4 | 1.02 | 7 | 1.61 |
| Zone 8 | 7 | 2.40 | 15 | 5.18 |
| Zone 9 | 0 | 0.00 | 0 | 0.00 |
| Zone 10 | 7 | 0.66 | 16 | 2.47 |
| Outside RS areas: RT/RM | 6 | 0.94 | 30 | 2.09 |
| Outside RS areas: B/C | 1 | 1.02 | 4 | 1.74 |

### Application coverage

| Stage | Coverage status | Application records |
| --- | --- | --- |
| Expansion | Included in matched numerator | 502 |
| Expansion | Linked site outside denominator screening | 2 |
| Expansion | No unique property-site link | 48 |
| Pilot | Included in matched numerator | 982 |
| Pilot | Linked site outside denominator screening | 2 |
| Pilot | No unique property-site link | 55 |

## Property and eligibility method

1. Download the assessor's same-year Chicago Parcel Universe, residential-building cards, and condo-building/unit characteristics. Use the parcel file's spatial municipality label to select Chicago. Records with missing or conflicting coordinates/zoning cannot enter the mapped denominator and remain in site-level outputs.
2. Use fourteen-digit PINs only as source identifiers. Collapse condo units to PIN10 building sites, remove sites consisting solely of identified parking/common-space condo records, and merge explicit tieback links across PIN10s. Retain all member PINs and original PIN10s. No sites are merged merely because their addresses resemble one another.
3. Classify sites from residential tax classes. Multiple conflicting broad residential types remain separate/ambiguous. A single-family class can have another building on the parcel; that condition is retained. Condo ownership is not treated as hundreds of separate ADU-eligible buildings.
4. Use the largest residential building card as the principal-building proxy (lowest card if floor area is missing). Use condo building age when applicable. Supplement missing ages with the latest commercial valuation year not later than the stock year, only where the key site's recorded years agree. Chicago commercial records here are 2021 and 2024, so 2026 supplemental ages can be older observations. Do not sum valuation portfolio unit counts.
5. Assign the representative site centroid to zoning and area polygons in StatePlane coordinates. A single distinct polygon value is required; conflicting matches are flagged. Centroids and tax sites approximate legal zoning lots; boundaries and complex parcels need individual review.
6. Apply stage-specific zoning/building screens and retain condition flags. Known failures are excluded; missing necessary age/unit information stays in an uncertain component of the potential pool. This is not a count of currently available permit slots after annual caps, nor a count of owners whose occupancy has been verified. Existing ADU status, unit age/lawful recognition, planning approvals, setbacks, interior space and code compliance remain unverified.

### Site collapse audit

| Tax year | Distinct tax PIN10s | Sites after explicit tiebacks | Tieback edges collapsed |
| --- | --- | --- | --- |
| 2021 | 605,526 | 600,137 | 5,389 |
| 2026 | 604,843 | 599,241 | 5,602 |

These audit counts include all property classes in the raw parcel universe. Residential screening is applied afterward.

## Saved outputs

- `eligible_properties_by_area_housing_type.csv`: the compact area-by-type denominator table and condition counts.
- `eligible_property_denominators.csv`: all residential housing categories and known/unknown rule components.
- `eligible_property_denominators_by_zoning.csv`: separates RS from RT/RM and B/C within each geographic area.
- `eligible_property_denominators_detail.csv`: apartment versus condo/cooperative details.
- `property_sites_2021.csv`, `property_sites_2026.csv`, `property_eligibility_by_stage.csv`: site identifiers, member PINs, type, age, zoning, area, and eligibility/condition flags.
- `applications_per_eligible_property.csv`, `denominator_application_crosswalk.csv`, `denominator_application_coverage.csv`: matched site rates and numerator audit.
- `eligible_property_denominators_2020_zoning_sensitivity.csv`: same 2021 stock under the pre-pilot zoning snapshot.
- `pilot_footprint_current_stock_sensitivity.csv`: current property stock under the old pilot footprint/rules, kept separate from the first-year denominator.

## Sources and dates

Source bundle: `denominator_sources_20261018/`; main source retrieval completed 2026-10-18T19:56:35.701766+00:00. Query, row-count, and file-hash manifests are retained there.

- [Cook County Parcel Universe](https://datacatalog.cookcountyil.gov/d/nj4t-kc8j), [Single and Multi-Family Improvement Characteristics](https://datacatalog.cookcountyil.gov/d/x54s-btds), [Condominium Unit Characteristics](https://datacatalog.cookcountyil.gov/d/3r7i-mrz4), and [Commercial Valuation Data](https://datacatalog.cookcountyil.gov/d/csik-bsws).
- [Original pilot polygons](https://data.cityofchicago.org/d/ttjb-ayff), [current City zoning layer](https://gisapps.chicago.gov/arcgis/rest/services/ExternalApps/Zoning/MapServer/15), and [current RS-area layer](https://gisapps.chicago.gov/arcgis/rest/services/ExternalApps/Zoning/MapServer/17).
- [Archived City zoning snapshots distributed by Chicago Cityscape](https://github.com/ChicagoCityscape/gis-data/tree/master/zoning_chicago): May 29, 2020 and December 17, 2021.
- [Original 2020 City ordinance, preserved by ProGov21](https://progov21.org/Download/Document/Q3K913), locally saved as `pilot_ordinance_2020.pdf`; relevant printed pages 9–15 were visually inspected.
- Current code: [conversion density/age §17-2-0303-C](https://codelibrary.amlegal.com/codes/chicago/latest/chicago_il/0-0-0-2681113), [conversion-unit conditions §17-9-0131](https://codelibrary.amlegal.com/codes/chicago/latest/chicago_il/0-0-0-2682567), [coach houses §17-9-0201-F](https://codelibrary.amlegal.com/codes/chicago/latest/chicago_il/0-0-0-2682847), and [RS-area restrictions §17-7-0570](https://codelibrary.amlegal.com/codes/chicago/latest/chicago_il/0-0-0-2682215).
