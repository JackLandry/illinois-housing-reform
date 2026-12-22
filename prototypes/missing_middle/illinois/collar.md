# Would builders put two homes on a one-home site?

**Will and Kane are mainly subdivision markets in the sales data.** In DuPage the prior use varies considerably. A duplex can plausibly compete on some of these sites, but a small discount on the second product changes the result substantially. These comparisons do not measure the response to a zoning change.

## What was there in 2020?

We linked 9,632 distinct parcel sales from 2021–25 to county boundaries and CMAP's map of prior uses. Here are the [results by county](collar_county.csv). The first four percentages use mapped sales as the denominator.

| County | Mapped / screened | Farm | Vacant | Prior housing | Other, including construction |
|---|---:|---:|---:|---:|---:|
| Will | 4,829 / 5,205 | 34% | 56% | 3.4% | 6% |
| Kane | 3,412 / 3,670 | 56% | 39% | 1.2% | 5% |
| DuPage | 1,391 / 1,474 | 2% | 25% | 26% | 48% |

Sales in larger developments can dominate a category. DuPage includes 250 sales with Aurora mailing addresses on former recreational open space and 217 Naperville sales on former office land. One former site can account for many sales. Prior housing includes detached, attached and multifamily classifications. A mapped detached use can include adjacent vacant land with the same owner. The counts cannot tell us how many houses were demolished.

**Vacancy is not enough to identify infill.** Of 4,045 vacant-site sales in Will and Kane, 3,507 (87%) had at least ten other mapped sales within 300 meters over the five years. Even among 1,154 vacant sites meeting the developed-neighborhood screen, 854 (74%) met that clustering test. Some of the apparent infill is likely subdivision buildout. Proximity alone does not establish a common project.

### Statewide sensitivity

Apply each county's observed sale mix to its 2021–25 permit count, keeping the [earlier estimates](README.md) everywhere else. The three counties account for 18,111 of 51,404 one-unit permits. Classify farmland as greenfield, and divide vacant sites at one 2020 home per land acre and 300 nearby homes within 500 m. Both conditions must be below the threshold for vacant land to count as greenfield. Construction already underway, nonresidential conversions and other uses stay separate.

| Five-year permits | Original | With three county samples |
|---|---:|---:|
| Greenfield or sparse expansion | 19,005 | 24,026 (47%) |
| Vacant infill proxy | 16,067 | 12,707 (25%) |
| Prior residential use | 10,105 | 7,991 (16%) |
| Other or unresolved | 6,227 | 6,680 (13%) |

[County substitutions and sensitivity](collar_update.csv) hold all other counties fixed. Rounded shares need not sum to 100%. The greenfield share in Will is 74% and Kane 84%, compared with 9% in DuPage. [Density variants](collar_density.csv) apply 0.5/150 or 2/500 instead. These are scenarios. Sales exclude owner-builds without a transfer, many custom homes, and some replatted properties. A 2021 sale may have been built before the inventory. The DuPage sample in particular covers far fewer properties than permits. The county boundaries used for sales and reporting jurisdictions for BPS can differ.

## Same land, one sale versus two

Compare a sale on a 6,000–20,000 sq ft parcel with two separately sold homes priced using 800–3,000 sq ft parcel sales. Parcel sizes are land areas. Neither group identifies building type conclusively. Small parcels can be townhouse footprints with shared amenities. We require at least ten small-parcel sales within 5 km and one calendar year either side of the sale, and room for twice their median parcel area. The location search crosses county lines within the sample. This leaves 3,192 of 7,356 larger parcels. It selects markets where small homes already sell. A comparable project can inform many nearby sales.

In 2024 dollars, let P be the larger parcel's sale price and Q the local median smaller parcel sale price. [Fee model assumptions](../../fee_proforma/assumptions.yml) reserve 10.8% of revenue for soft costs and 11% for profit. Allow one additional $50,000 fee. With the same land purchase, the amount left for all incremental non-fee construction and site costs is

    0.782 × (2 × Q − P) − $50,000

For illustration, test $104,000 of additional non-fee costs. That is the scale of 1,000 extra square feet using the [project construction benchmark](../../cost_gap_il/assumptions.yml). The benchmark can include fees, so this is a stress test, not a measured marginal cost. The $79,000 test strips $50,000 across 2,000 square feet from the benchmark. The $154,000 test adds $50,000 for extra work. Utilities, fire separation, separate kitchens, garages, entitlement and subdivision work vary by project. No actual building sizes or bids are observed.

| County | Matched / larger sales | Median larger sale | Median local small-lot price | Clear $104k | At 10% lower unit price |
|---|---:|---:|---:|---:|---:|
| DuPage | 397 / 771 | $844,636 | $554,366 | 63% | 41% |
| Kane | 1,309 / 2,613 | $476,202 | $316,517 | 33% | 6% |
| Will | 1,486 / 3,972 | $656,050 | $420,000 | 44% | 22% |

[By market](collar_markets.csv), the median Plainfield comparison in Will needs about $416,000 per unit versus a $420,000 local median. South Elgin in Kane needs $360,000 versus $338,000. DuPage's Naperville sample needs $525,000 versus $566,000. These medians summarize site-level tests. [By prior use](collar_land.csv), 74% of matched DuPage vacant sites clear the threshold versus 34% of prior detached sites. High prices for the single house can make replacement hard to beat even where land is expensive.

Across matched sites, 42% clear the benchmark, falling to 18% at a 10% discount and 7% at 20%. At unchanged prices the lower and higher cost tests give 54% and 22%. [Full results](collar_economics.csv) include 2.5 and 10 km radii. Price differences can reflect school districts, size, finish, lot quality, ownership arrangements or selection into cheaper locations. The screen compares returns given a sale, not market absorption, legal eligibility, financing or the right to split and sell. No pass rate should be multiplied directly by statewide permits.

## Sources and rebuild

The repository's [state transfer extracts](../../new_construction_values_il/download.R) use [Illinois filings](https://data.illinois.gov/d/it54-y4c6). Keep [PTAX-203](https://tax.illinois.gov/content/dam/soi/en/web/tax/localgovernments/property/documents/ptax-203.pdf) use B, new construction, one parcel, positive consideration and the project's sales exclusions. Use the earliest screened declaration on a county PIN, and December CPI-U from the values model. Line 9 refers to recent changes since January of the previous year. Sale years do not directly identify construction years.

Use representative interior points from [Will 2024](https://gis.willcountyillinois.com/server/rest/services/HistoricParcels/Historic_Parcels/MapServer/0), [Kane v2025](https://gistech.countyofkane.org/arcgis/rest/services/KanePINList/MapServer/0) and [DuPage](https://gis.dupageco.org/arcgis/rest/services/DuPage_County_IL/ParcelsWithRealEstateCC/MapServer/0). Overlay [CMAP 2020](https://www.arcgis.com/home/item.html?id=c7959bd1c0084edba3264099deeaf365) using the [code definitions](https://www.arcgis.com/sharing/rest/content/items/28123067a9bf4d57ba5f495ddbd797c7/data). A point reflects one use on mixed or assembled sites. [Raw code counts](collar_codes.csv) use −1 for unmatched parcels. Other summaries group by [lot size](collar_lots.csv), [sale city](collar_city.csv) and [year](collar_year.csv).

From the repository root after the original block and place build, with the same sales snapshot, run the following. For a new snapshot use a fresh data/cache/il_collar directory because the parcel page offsets depend on the PIN list. County services can change. Only aggregates are saved with the code.

```sh
.venv/bin/python prototypes/missing_middle/illinois/collar.py
.venv/bin/python prototypes/missing_middle/illinois/prior.py
.venv/bin/python prototypes/missing_middle/illinois/compare_sites.py
.venv/bin/python prototypes/missing_middle/illinois/collar_update.py
```
