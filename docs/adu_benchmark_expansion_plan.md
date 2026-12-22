# Plan for adding ADU permit benchmarks

## Scope for the Illinois Housing Challenge

The goal is to estimate how many additional ADUs Illinois would permit and complete over five years under the challenge scenario compared with existing law.

Consider owner-occupancy requirements, annual caps, parking rules, approval deadlines and fee limits only when they could change how we use an existing legalization example. Ask whether the difference affects which properties qualify, which permits count as additional, how quickly uptake develops or how much weight the example deserves in the Illinois estimate.

For example, if a local cap constrained permits, flag that city’s observed rate as a weaker guide to uptake under an Illinois scenario without a cap. Check how much the Illinois estimate changes when the city is excluded or given less weight. Estimating a separate causal effect for each policy provision is outside the project scope.

December 15, 2026

The initial benchmark expansion prioritized **Durham and Bend**, followed by **Minneapolis**; those cities are now included in the live benchmark work. The current six-place training panel adds Raleigh, Portland, and Chicago as documented in the [benchmark pipeline](../prototypes/adu_uptake_benchmarks/README.md). Treat the remaining sections below as the historical collection and screening plan, not as a statement that these cities are still pending.

## 1. Collect and check each city

| City and window | First steps |
| --- | --- |
| **Durham, NC · 2020–2025** | Pull [all building permits](https://webgis.durhamnc.gov/server/rest/services/PublicServices/Inspections/MapServer/12) from October 2019. Combine `BLD_Type = Accessory Dwelling`, EHC ADU project tags and description matches. Check city limits. Reconcile the preliminary 193 issued records from type and project tags with the [official report](https://www.durhamnc.gov/DocumentCenter/View/53660/Expanding-Housing-Choices-Final-Report-PDF) for Oct 1, 2019–Oct 1, 2023. It counts 232 standalone ADU permits, including 95 using the amended rules. Check for missing conversions and changes in coding. |
| **Bend, OR · 2020–2024** | Query [permit points](https://services5.arcgis.com/JisFYcK2mIVg9ueP/ArcGIS/rest/services/Permit_Applications_Point/FeatureServer/0) for ADUs and new single-family homes. Match by `TAXLOT` and issue date, allowing six months of data on either side of the study window. Of 297 initial ADU records, 239 remained after status exclusions and a ±180-day new-house screen. Check descriptions and repeat with ±90 days. Separate the [2025 two-ADU expansion](https://bendoregon.gov/wp-content/uploads/2025/12/NS-2532-Ordinance.pdf). |
| **Minneapolis, MN · 2022–2025** | Start with the 553 local [permit candidates](https://services.arcgis.com/afSMGVsC7QlRK1kZ/arcgis/rest/services/CCS_Permits/FeatureServer/0). Remove trade permits, repairs and negated mentions such as “not an ADU.” Review remaining descriptions, deduplicate by parcel and project, and separate internal units and duplex hosts. Add Minnesota to the ACS extract. |
| **Evanston, IL · 2021–2025** | Use the [permit portal](https://aca-prod.accela.com/EVANSTON/Default.aspx) to look for ADUs and coach houses. If bulk export is unavailable, prepare a records request for permit ID, address, issue date, status, work description and host type. Use annual totals for local validation. |
| **Tempe, AZ · 2025 onward** | Download [ADU permits](https://services.arcgis.com/lQySeXwbBg53XWDi/arcgis/rest/services/ADUPermits/FeatureServer/0). Check zoning and host type, then separate first ADUs from additional units. Report early uptake until more full years are available. |

## 2. Build comparable tract panels

- [ ] Save dated exports and query metadata under `data/raw/adu_benchmarks/<city>/`. Check pagination against source counts. Preserve existing snapshots.
- [ ] Confirm [challenge eligibility](CHALLENGE_SPEC.md#benchmark-policy-scenarios) for each year. Count the first qualifying issued permit per existing single-family site. Flag conversions, legalizations, new primary homes and unresolved matches separately.
- [ ] Join permits to tracts, restrict the single-family denominator to the same geography and include zero-permit years. Report exclusions, unmatched locations and annual permits per 1,000 eligible homes.

## 3. Decide what improves the model

Fit each city separately first. Compare a pooled model with city and year effects against Portland on the same Chicago North and Northwest sites. Use common years, report predictions by zone and check how often Chicago housing ages fall outside each training sample. Keep cities with unresolved coverage gaps as descriptive comparisons. Update the benchmark tests, report and README before considering changes to Illinois estimates.

*Source coverage.* The initial screen used permit queries, local extracts and selected sections of the linked reports and ordinances. Counts are provisional. Evanston bulk access remains unverified.
