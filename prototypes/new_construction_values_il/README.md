# Illinois new construction values

[Results and sample sizes](output/summary.md)

This standalone analysis asks what recently built homes are worth. It uses recorded transfers, initial assessor valuations and household reports. It does not allocate county permits to neighborhoods, write app inputs, or change the fee or transit models.

## Reproduce

From the repository root with R 4.2+, tidyverse (dplyr 1.1+, readr 2+, purrr 1+), scales, sf, httr2 and testthat installed, run

```sh
Rscript prototypes/new_construction_values_il/download.R
Rscript prototypes/new_construction_values_il/run.R
Rscript -e 'testthat::test_dir("prototypes/new_construction_values_il/tests")'
```

The download uses public endpoints without keys. Files are cached in `data/raw/new_construction_values_il`. Set `REFRESH=1` for a new snapshot. The queries use narrow extracts and stop the analysis if a Socrata result reaches 50,000 rows. If that happens, split the affected request into smaller date ranges. The output folder contains the tracked summary, local CSV tables and an input checksum list. Tests use synthetic fixtures. No names or parcel-level data are published.

One optional check uses `data/cache/tod_il/project_lots.csv` if present. Without it the script reports that the permit check was unavailable. None of the value estimates depends on it.

## What I would use

- **Houses.** Compare regional one-unit owner medians with transfer prices. Cook County has a narrower assessor-linked house sample. Elsewhere residence sales still mix property types. Avoid substituting the broad sale median for a detached house price without checking the local mix.
- **Apartments.** Start with the four pooled regional Census estimates for occupied rentals in buildings with two or more units. Vary the capitalization and tax rates. Compare Chicago against the screened residential assessment sample. Then compare both with the later building sales. Treat a difference between them as uncertainty in the value. Do not apply Chicago's assessment values to the rest of the state.
- **Uncertainty.** Every regional 2–4 and 5–19 unit rent sample has fewer than 30 records in this run. A separate model for those categories needs more evidence. Cook assessments also show substantial differences by size. The residential screen can select a very different mix of buildings from the overall sample.
- **Future fee analysis.** Apply a response separately by supported geography and structure group, then weight the responses by baseline permitted units. Test the regional estimates against the existing stock-weighted inputs. This analysis supplies value evidence only.

## Sales and assessments

The [Illinois MyDec extract](https://data.illinois.gov/d/it54-y4c6) covers 2021–25 recording dates. Use current use on [form PTAX-203](https://tax.illinois.gov/content/dam/soi/en/web/tax/localgovernments/property/documents/ptax-203.pdf), the line 9 construction flag and line 13 net consideration. The flag covers changes since January 1 of the previous year. It does not identify every first sale. MyDec coverage and reporting can vary across places. The [state data notes](https://tax.illinois.gov/localgovernments/property/mydecdatafiles.html) caution that filings are unverified.

Keep positive single-parcel transactions. Exclude reported major remodeling, related parties, partial interests, court or distressed sales, condemnation, auction, sale-leasebacks and explicit negative market-value responses. This approximates an arm's-length screen. Require plausible unit counts for apartment classes D and E. The local apartment transfer table withholds medians below ten filings. For class B, report filing-level quartiles, medians and the share below $50,000 in the county file. Low counts warrant pooling. A filing is not necessarily a unique dwelling.

The Cook house subset matches the 14-digit primary parcel number to one [2025 residential characteristics](https://datacatalog.cookcountyil.gov/d/x54s-btds) single-family record built since 2020. The sale must be recorded in the build year or the next two years. This screen can miss parcel changes and later builds. It does not identify all condos or prove other sales were condos.

The [Cook commercial file](https://datacatalog.cookcountyil.gov/d/csik-bsws) contains initial valuations and rotates reassessment areas. The 2024 township sheets cover Chicago. The 2023 sheets cover part of suburban Cook. In this extract 2021–22 lack reported units and 2025 records have zero units. Exclude same-year builds, buildings below seven units, missing or repeated key PINs and rows whose per-unit value times count differs from total by 2% or more. Use 2020 onward for the comparison. A key PIN can represent multiple parcels.

Special includes affordable, mixed-income, SAP, senior and student labels. A nonzero permit or partial demolition field is a caution flag, not proof of incomplete construction. Mixed use includes reported commercial area. The remaining residential proxy may still include unlabelled subsidies, commercial income or incomplete lease-up. Cap rates and vacancy are assessor assumptions. The NOI diagnostic is in nominal assessment-year dollars. The summary weights values by units and also reports the median building value per apartment.

### Later sales of recent buildings

The new-construction flag finds only 17 large-apartment deeds statewide in 2021–25, because developers often lease a building before selling it. The analysis therefore starts from Cook assessor buildings with a construction year of 2018 or later and downloads every deed since 2019 whose primary parcel is any of their parcels, whatever its use code or flag.

- **Timing.** The sale must be recorded after the construction year. This removes land purchases and most sales of unfinished buildings. Use each building's first usable sale. A separate row tests the latest sale.
- **Arm's length.** Use the same exclusions as above.
- **Whole building.** A deed in this extract lists one parcel and a count of parcels, so the other parcels cannot be confirmed. Accept the deed if its unit count is within 10% of the assessor's. If either count is missing, require the number of parcels to agree. For example, a deed for 120 apartments on a building assessed with 70 is dropped, because it may cover a second property. The 10% tolerance is an assumption.
- **Units.** Use the assessor's count, or the deed's when the assessor's is missing (the 2021, 2022 and 2025 files).
- **Plausible values.** Require at least seven units and $25,000–$2 million per unit.
- **Use codes.** Report deeds filed as apartments (E) separately from those filed as office, retail, commercial or other (F, G, H, K). The second group may include shops, parking or offices in the price. Residence deeds (B) are excluded as likely single condominiums.

The result is selective. It omits buildings that never sold and any sale of the owning company that was not filed as an ordinary deed. Assessor construction years can also reflect a conversion or major renovation. Prices for 2026 use the November 2026 price index because December was not available. These sales check the rent and assessment estimates. They are parcel-based, so they are not an input to any Illinois prediction. No address or parcel is published.

### Permit link

Match cached Chicago permits to the first ten digits of the key PIN with identical unit counts and construction zero to four years after authorization. A lot match can miss splits and assembly. It does not verify the construction cost or sale price.

## Census comparisons

Pool [ACS one-year housing microdata](https://www.census.gov/programs-surveys/acs/microdata/access.2024.html) for 2022–24 using the 2020 [PUMA geography](https://www2.census.gov/geo/tiger/TIGER2024/PUMA20/). Use [YRBLT](https://api.census.gov/data/2024/acs/acs1/pums/variables/YRBLT.json) from 2020 through the survey year. Classify PUMA names into Chicago City, other Cook County, the five collar counties (DuPage, Kane, Lake, McHenry and Will), and the remainder. Transfers use reported county and city. PUMA and mailing boundaries may differ. Both urban and rural areas occur in the remainder.

Use [housing variables](https://api.census.gov/data/2024/acs/acs1/pums/variables.html) for paid contract rent (TEN 3, BLD 4–9, RNTP times ADJHSG divided by one million), and owner estimates (TEN 1–2, BLD 2–3, VALP). Include only positive amounts. Pool housing weights WGTP. The median is the first value at 50% of cumulative weight. For the standard error of each pooled mean, vary one survey year's weights at a time using its 80 replicate weights, multiply the sum of squared changes by 4/80, add independent annual variances and take the square root. Thin means fewer than 30 observations or a relative standard error above 20%, a diagnostic choice. The imputation check excludes allocated rent and year built. Year, size and bedroom detail are separate CSVs. Three bedrooms includes larger units.

Convert nominal annual amounts to approximate December 2024 purchasing power using [December CPI-U](https://fred.stlouisfed.org/series/CPIAUCNS). This is general inflation, not local housing appreciation. A common rent valuation uses 12 months, 5% vacancy and 24% non-tax expenses. Divide income by a 5.75% capitalization rate plus a 2.2% tax rate. The low and high values use 7% plus 3% and 5% plus 1.5%. These are controlled scenarios from the project's [fee](../fees_il/README.md) and [rental](../tod_il/assumptions.yml) assumptions. They do not measure local operating costs. Contract rent excludes separately paid utilities and can include subsidized units. No estimate identifies the value of a specific marginal project.

## Construction cost check

[Results](output/cost_check.md). Run `Rscript prototypes/new_construction_values_il/costs.R` after `run.R`. It also needs the [fee model's](../fees_il/README.md) local inputs, `data/cache/il_bps_places_2021_2025.csv` and the Census tract file in `data/raw/tiger`.

The fee model divides the $25,000 saving by the value of an apartment. A low value therefore produces a large percentage response. If the value is below construction cost, an unsubsidized developer would not build, so the large response is suspect.

- **Cost (assumed).** Use the [transit model's](../tod_il/assumptions.yml) hard cost per square foot, local labor factor, land and 18% soft costs. The four regional costs average tract costs, weighted by permitted 2+ unit homes by county and by renter households within each county. Fees carry the same 18% soft-cost loading.
- **Region (estimated).** Permits are county totals. Chicago's share of Cook is Cook's 5+ unit permits less suburban places. In a one-time check, the resulting 2+ unit count was within 1% of Chicago's own Census record.
- **Rent needed (estimated).** Cost times the 6.5% required yield plus the local tax rate, divided by the share of rent left after vacancy and operating costs. Value uses a 5.75% capitalization rate and a flat 2.2% tax rate, so a value equal to cost still leaves no development margin.
- **Cost floor (assumed).** Replace any regional value below the walk-up cost with that cost. Permits are issued in every region, so the projects behind them presumably cover their costs through higher rents, sale as condominiums, cheaper construction or subsidy. The floor is a lower bound under the cost assumptions.

Survey rents exclude separately paid utilities and cannot identify subsidized homes. Survey apartments may also be smaller or larger than 850 square feet. Regional averages hide better locations within each region.

**Source review.** Reviewed the relevant transfer form sections, portal metadata, Census variable definitions, geographic labels, December index observations and downloaded data extracts. The full manuals and individual underlying declarations, appraisals and leases were not reviewed.
