# Will, Kane and DuPage: can records identify duplex sales?

Generated 2026-12-20. Parcel-level records remain local.

## Result

DuPage and Kane parcel tables name duplex subdivisions in their legal descriptions; Will's public parcel service carries only PIN and geometry. A legal-description label is a lead: it shows the assessor or plat names a duplex area, not that the sold parcel is one side of a two-home building, what the deed transferred, or the home's floor area. None of the three public parcel services publishes building area, so no size-matched price comparison is possible from these layers.

| County | Parcels with a duplex label | Distinct plat names |
|---|---:|---:|
| DuPage | 399 |  6 |
| Kane | 231 | 95 |
| Will | no field available | — |

## Linked 2021–25 use-B sales (single parcel, positive price, no reported exception)

| County | Sale type | Screened sales | Duplex-labeled | Plats | Median duplex-labeled | Median other |
|---|---|---:|---:|---:|---:|---:|
| DuPage | new construction |  1,725 |  0 | 0 | n<10 | $575,201 |
| DuPage | resale | 65,367 | 94 | 5 | $253,750 | $353,000 |
| Kane | new construction |  4,217 |  0 | 0 | n<10 | $427,490 |
| Kane | resale | 35,999 | 32 | 22 | $274,000 | $305,000 |
| Will | new construction |  5,791 |  0 | 0 | n<10 | $496,022 |
| Will | resale | 49,562 |  0 | 0 | n<10 | $296,720 |

Medians are descriptive only: they are not adjusted for size, age, location or lot, and are suppressed below 10 sales.

## What this does not establish

- A legal description naming a duplex plat does not identify building form of each parcel or whether one dwelling or a package sold.
- Kane's `SUBDIVISION: Duplexes - ...` text appears to be an assessor grouping label that spans several plats; it was inferred from a sample of records, and its definition has not been confirmed from county documentation.
- Resales of duplex-labeled parcels may be old buildings. Only new-construction filings (MyDec line 9) bear on new homes, and that flag is a filer-reported checkbox, not a build year.
- Will County: no building, subdivision-name or use field was found in its public GIS parcel layer. A search summary (not a page read) said a commercial aggregator reports no building-area coverage for Will; it is not used as evidence.
