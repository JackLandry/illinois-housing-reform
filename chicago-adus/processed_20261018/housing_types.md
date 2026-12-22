# Housing type of Chicago ADU application properties

Application snapshot: 20261018; assessor tax year: 2026; assessor retrieval: 2026-10-18T19:31:19.386455+00:00.

## Results in plain language

All **1,591 application records** have a classification row. The applications report **352 one-unit lots** (22.1%), **1,210 lots with two or more units**, **25 with zero reported units**, and **4 with no unit count**.

Use one reported unit as the single-family proxy for the property's situation when applying. Two reported units do not establish a two-flat: they could be in one building or separate buildings. Zero legally reported units does not prove a vacant lot.

The latest assessor match covers **1,514 applications (95.2%)**. **320 application records** match a single-family tax classification; **43** of these have multiple building cards. There are **86 records requiring review for an unresolved current type**, including unmatched addresses and ambiguous/unknown class codes. Tax-exempt and ancillary classifications can also leave housing form unspecified.

### Units reported on the lot when applying

| Reported units | Applications | Share | Properties assumed constructed | ADUs assumed constructed |
|---|---:|---:|---:|---:|
| 1 unit (single-family proxy) | 352 | 22.1% | 53 | 53 |
| 2 units | 588 | 37.0% | 127 | 128 |
| 3 units | 289 | 18.2% | 78 | 78 |
| 4 units | 92 | 5.8% | 30 | 30 |
| 5–6 units | 137 | 8.6% | 52 | 70 |
| 7+ units | 104 | 6.5% | 34 | 85 |
| 0 reported units | 25 | 1.6% | 4 | 4 |
| Unknown | 4 | 0.3% | 0 | 0 |

The construction columns retain the permit-based construction assumption and application-based ADU quantities. They classify the selected application for each property; completion evidence is not required. Counts remain gross assumed delivery, including legalizations.

### Latest assessor property classification

| Assessor classification | Applications |
|---|---:|
| Apartment building: 2–6 units | 1,023 |
| Single-family residence | 320 |
| Apartment building: 7+ units / corridor apartments | 103 |
| No assessor match | 77 |
| Mixed residential / commercial | 22 |
| Townhome / row house | 13 |
| Multiple property types; review | 9 |
| Vacant / supporting land | 7 |
| Condominium | 7 |
| Tax-exempt; housing form unspecified | 5 |
| Ancillary structure / minor improvement | 3 |
| Commercial / industrial / other nonresidential | 2 |

## Method and interpretation

1. Combine both application feeds and retain the source-plus-ID key, including denied, pending, and repeated applications. Historical `CURRENT_DUS` means legally established dwelling units on the lot. Current `dwelling_units_in_lot` includes existing units **or units planned for a principal building**, excluding proposed ADUs. Thus the current-feed measure is not always existing physical housing.
2. Use the latest tax year common to the assessor's address, parcel, and residential-building datasets. Retrieve situs-address candidates by street prefix, normalize street abbreviations and Saint/St, and remove apartment suffixes after recognized street suffixes. Require an exact normalized base address. Match all PINs at the address, including condos and supporting side lots; keep ambiguity flags. Do not assign the nearest parcel.
3. Where the assessor base address does not match, use a City permit PIN recorded at an exact normalized application address. Expand its ten-digit parcel number to current fourteen-digit PINs. Keep the alternate assessor address, permit number, and matching method for audit.
4. Map official assessor class codes to single-family, row house, small apartment building, larger apartment building, mixed use, condo/cooperative, and other categories. When an address has both a residential PIN and a supporting land/garage PIN, retain the residential category and keep both PINs. Conflicting improved uses remain unresolved. Flag application coordinates more than 150 metres from every matched parcel centroid for review.
5. Retain residential-building cards and the assessor's single/multi-family use and apartment count fields. A PIN may contain several buildings. Sum building-unit counts only for one PIN with a complete observed set of cards and known counts; do not sum across condo/tieback PINs. Single-family class codes can coexist with another building on the parcel, so the class is not proof of a one-unit lot.
6. Keep application-time unit counts and latest assessor classifications in separate columns. The assessor can lag construction; legally recognized units, physical units, and tax classifications can differ. A difference is a review flag, not proof that either record is wrong. Do not use zoning as housing type, and do not relabel old application counts as verified present-day stock.

There are **1,424 distinct nonblank normalized addresses**. The all-application tables count repeat applications separately. `housing_unique_properties.csv` instead keeps the latest application at each address and flags changing reported counts; one application without an address is excluded from that property table.

## Saved files

- `application_housing_types.csv`: every application, source fields, current assessor class, PINs, match method, building cards, and construction flags.
- `housing_type_summary.csv`, `housing_type_assessor_summary.csv`, `housing_type_by_vintage.csv`, `housing_type_crosscheck.csv`: summary tables.
- `housing_type_review.csv`: missing/ambiguous matches, multiple PINs/cards, or differing unit counts; these are review flags rather than automatic exclusions.
- `housing_unique_properties.csv`: latest application per normalized address, with repeat/conflict flags.
- `construction_assumed_housing.csv`: the existing selected construction properties joined to housing classifications, preserving the ADU count.

Source bundle: `housing_sources_20261018/`; metadata preserves the selected columns, exact queries, tax year, refresh timestamps, and SHA-256 hashes.

## Sources

- [Historical ADU applications](https://data.cityofchicago.org/d/xbwc-ntpx) and [current ADU applications](https://data.cityofchicago.org/d/j4h8-ug9m): lot-unit definitions are retained in `source_metadata_20261018.json`.
- [Assessor Parcel Addresses](https://datacatalog.cookcountyil.gov/d/3723-97qp), [Parcel Universe](https://datacatalog.cookcountyil.gov/d/nj4t-kc8j), and [Single and Multi-Family Improvement Characteristics](https://datacatalog.cookcountyil.gov/d/x54s-btds).
- [Official assessor class definitions, revised December 16, 2024](https://prodassets.cookcountyassessoril.gov/s3fs-public/form_documents/Class_codes_definitions_12.16.24_0.pdf). Codes 202–209, 234, and 278 identify single-family residence categories; 210/295 identify row houses; 211 identifies apartments with two to six units; 212/318 identify mixed use. Other codes are mapped explicitly in the script, with unknown codes flagged.
