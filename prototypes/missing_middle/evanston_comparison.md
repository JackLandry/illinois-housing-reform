# A suburban lot comparison: Evanston

**Result: not enough reliable evidence to estimate a suburban zoning response.** This is a first attempt to apply the Chicago same-tract comparison outside the city, not a measure of reform's effect or a statewide forecast. The outcome is a flag for at least one Cook assessor "new building" permit on an original lot in 2021–25, not homes permitted or completed. The permit feed and assessor construction years disagree substantially.

## What is compared

Start with 2020 Cook assessor parcels classified as houses, including sites without a permit. Assign an existing zoning map by the parcel's historical center point. The lower-permission group is R1 or R2. The higher-permission group is R3 and at least 7,000 square feet: R3 nominally requires 3,500 square feet per home for two-family buildings. Other restrictions and exceptions are not checked. Smaller R3 lots and all other districts are excluded, not treated as controls. The map is contemporary, **not verified as of 2020**, and could incorporate changes after construction. Lot area comes from 2020 parcel geometry. One ten-digit parcel key represents a site; splits, mergers, condos and multiple permit records can break this correspondence.

The basic comparison mimics Chicago: same Census tract, adjusting for log lot size, with a Poisson model of the five-year permit flag and tract-clustered errors. Unlike Chicago, the outcome does not provide unit counts or identify by-right approvals. The nearby sensitivity keeps lots of 7,000–12,000 square feet only when an opposite-group lot lies within 200 meters in the same tract. It is a common-support restriction, **not** matched pairs or a causal design. All rates below are observed flags per 1,000 starting lots over five years.

| Sample | Zoning | Lots | Flagged lots | Rate per 1,000 |
|---|---|---:|---:|---:|
| All | R1/R2 | 7,709 | 9 | 1.17 |
| All | R3, duplex-sized | 327 | 3 | 9.17 |
| Nearby, similar-sized | R1/R2 | 447 | 3 | 6.71 |
| Nearby, similar-sized | R3, duplex-sized | 207 | 2 | 9.66 |

For example, 2 flagged R3 lots divided by 207 starting lots is 9.66 per 1,000. The proximity and size restriction changes both the lots and the observed gap; it does not establish that the lots have equal development potential. Median lot sizes in the nearby groups are 8,345 and 8,168 square feet. The fitted same-tract ratio is 9.83, with an approximate 95% interval of 0.88–110. The fit uses only six tracts with events, including **three** higher-permission events. Clustered uncertainty is unreliable with so few clusters. Do not interpret the ratio as a suburban multiplier.

## The critical outcome check

For the same original parcel keys, 2026 assessor records report 33 R1/R2 and 5 R3 parcels with a 2021–25 year built. All 38 have a recent record described as single-family; none has one described as multifamily. Only **12 of those 38** also have the new-building permit flag: 9 and 3, respectively. The two sources measure different things and missing permits are not proved by this mismatch, but it is too large to ignore. Among the nearby lots, assessor records indicate three recent single-family sites on each side, compared with three and two permit flags.

Assessor year built is not a permit date, does not cover every building or condominium, and may refer to a replacement or altered building on a surviving parcel ID. A new-building permit can cover work other than a primary home, may have multiple parcels, may be pending or later changed, and is not necessarily by right. Neither file yields a trustworthy count of new 2–6-unit projects in this sample. Earlier or subsequent parcel splits and unknown rezoning can cause missed events. The original property class and the current zoning are themselves proxies for prior use and rights.

## What this can and cannot tell us

These are associations in one mature, transit-served suburb. Tract and distance screens do not equalize prices, lot quality, streets, flood risk, infrastructure or builders' expectations; existing zoning could itself influence prices. They also cannot establish the timing of a response to legalization. The R3 comparison approximates duplex rights, **not** the benchmark's three-story, 2–6-home permission. It does not estimate displacement, baseline-relative statewide permits, completions, or a credible sensitivity range for those quantities. Do not add it to the Chicago or Portland estimates.

Next, obtain a dated 2020 zoning layer and complete Evanston issued residential project records with unit counts, statuses, dates and historical parcel crosswalks. Reconcile them against assessor years built and citywide permit totals, then repeat the same-tract and nearby comparisons. Multiple additional municipalities, including lower-demand and downstate areas, would be necessary before assessing transfer to Illinois.

## Sources and reproduction

- [Cook assessor historical parcel information](https://catalog.data.gov/dataset/assessor-parcel-universe): the descriptive metadata was read; the complete underlying parcel universe was not read manually. The local PTAXSIM snapshot supplies 2020 parcel classes and geometry.
- [Cook assessor permits metadata](https://catalog.data.gov/dataset/assessor-permits): the descriptive metadata was read; individual permit descriptions were **not** reviewed. The assessor warns that municipal reporting is incomplete and improvement codes are not always correct.
- [Cook residential characteristics](https://datacatalog.cookcountyil.gov/d/x54s-btds): the local 2026 extract supplies year built and building use. Its full source documentation was not reviewed for this analysis.
- [Evanston zoning map service](https://maps.cityofevanston.org/arcgis/rest/services/OpenData/ArcGISOpenData2Administrative/MapServer/11): the locally cached mapped geometries were analyzed; the full service documentation and historical vintage were not verified.
- [Evanston R1–R3 district summary](https://www.cityofevanston.org/Documents/Departments/Community%20Development/Planning%20and%20Zoning/Zoning/Zoning%20Districts/R1-R3%20DISTRICT%20REGS%20-%20NOV%202023.pdf): only a search summary was accessible; direct download returned HTTP 403. The two-family area rule is therefore provisional, not a full legal review. The summary is dated 2023 and cannot verify 2020 rights.

From the repository root, using the documented R setup and the existing 2020 Illinois TIGER blocks:

```sh
python scripts/download_data.py ptaxsim
python scripts/download_cook_assessor.py --year 2026
Rscript prototypes/tod_il/get_suburban_cook.R
Rscript prototypes/missing_middle/evanston_comparison.R
```

The third command downloads the current map and 2021–25 Cook permit PIN list; it also requires the Cook 2026 characteristics and writes other suburban validation inputs. Existing cached files are reused, so a later download may differ. The database is large and public feeds can change. Outputs contain aggregates only: [counts](evanston_counts.csv), [model fit](evanston_fit.csv), and [assessor check](evanston_assessor_check.csv). This analysis is exploratory and does not change the app snapshot.
