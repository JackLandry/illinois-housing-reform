# Where Illinois builds one-unit homes

[Follow-up with direct parcel evidence from Will, Kane and DuPage](collar.md) revises the statewide mix and tests the economics of two homes on one site. The original estimates below remain for comparison.

**Only 3.5% of 2021–25 one-unit permits came from Chicago.** Five outer counties account for 47.5%. A statewide missing middle model needs to consider lots with no prior house, including subdivision lots. This investigation leaves the app unchanged.

## Permit geography

[Place totals](places.csv) come from the Census Building Permits Survey annual place series, including estimated reports. One-unit includes qualifying attached townhouses. These are permitted units, not lots, detached houses alone or completions. The 51,404 place total differs by one from the sum of the state files. The app's prospective baseline uses a different period for the overall pace.

| Reporting area | One-unit permits | State share |
|---|---:|---:|
| Will, Kane, McHenry, Lake, Kendall | 24,424 | 47.5% |
| DuPage | 3,985 | 7.8% |
| Suburban Cook | 3,928 | 7.6% |
| Chicago | 1,812 | 3.5% |
| Madison and St. Clair | 3,399 | 6.6% |
| Other Illinois | 13,856 | 27.0% |

Will (7,516) and Kane (6,610) each exceeded all of Cook (5,740). The largest reporting places were Plainfield (2,365), Chicago (1,812), Yorkville (1,622), Aurora (1,333), Elgin (1,158), Naperville (1,144) and Joliet (1,006). The top ten reported 13,001. County assignments follow BPS reporting offices. Some jurisdictions cross county lines. Unincorporated areas are pooled into county reporting areas.

## What occupied the site before construction?

Cook's 2026 residential characteristics contain 8,197 distinct single-family PINs with reported construction years 2021–25. Of these, 7,938 had 2025 coordinates matched to a Cook block. Use 2020 property class on the same ten-digit parcel or, for a changed ID, the parcel containing the later center point. This is a separate sample from BPS. Years built, permitted years, PINs and structures are not interchangeable.

| Assessor sample | Properties | Prior residential | Vacant infill proxy | Greenfield proxy | Other or unclear |
|---|---:|---:|---:|---:|---:|
| Chicago | 2,384 | 48% | 41% | 0% | 11% |
| Suburban Cook | 5,554 | 30% | 41% | 18% | 12% |

[Cook counts](cook_area.csv) and [local breakdown](cook_place_key.csv). Glenview had 172 prior residential sites among 212 observations. Lynwood had two among 189, with 164 likely greenfield. Even inside Cook a common substitution rate would overlook substantial variation.

- Prior residential means a residential building class in 2020. Only 714 Chicago and 1,554 suburban records had prior house classes 202–209, 234 or 278. The rest can include two-flats or other housing. A prior residential assessment does not prove demolition. Subdivision, demolition before 2020, reclassification and parcel assembly can all distort the inference. One existing house can generate several new PINs.
- Greenfield means agricultural land or vacant land on a block with fewer than one 2020 home per land acre and fewer than 300 homes within 500 meters, counted using block internal points. This includes scattered rural building and unfinished subdivisions. Vacant infill is the remaining vacant land. Neither label establishes the history of grading, utilities or platting.
- Other includes commercial or industrial sites, golf courses, exempt parcels, garages and missing prior classes. Some are redevelopment without a housing loss. See [Cook class definitions](https://prodassets.cookcountyassessor.com/s3fs-public/form_documents/classcode.pdf).
- Among 2,588 properties on blocks with no positive address growth, 1,779 had prior residential use. Among 2,533 on blocks gaining at least ten, 130 did. [Growth check](cook_growth.csv). A growth-only method misses many replacements.

## Statewide scenario, with substantial uncertainty

| Inferred prior site | Five years | Share |
|---|---:|---:|
| Greenfield or sparse expansion | 19,005 | 37% |
| Vacant infill | 16,067 | 31% |
| Residential redevelopment | 10,105 | 20% |
| Other or unresolved | 6,227 | 12% |

These are allocations of permits, not a statewide parcel survey. Only 5,733 permits use local Cook parcel proportions. The model extrapolates 45,666, with five unresolved. **Do not use the 10,105 as a teardown count or a zoning eligibility estimate.** Read [regional results](regions.csv) and [sensitivity runs](sensitivity.csv) together.

1. Measure the share of positive address growth in sparse blocks for each reporting area. Use the final 2020 Census address list (published in 2022) through July 2026, combining lettered split blocks. This wider window captures lagged deliveries and some unrelated activity. Freeze place boundaries at 2020, so annexations may be assigned to unincorporated areas. Cap gains at 40 per block to limit large apartment projects. Weight by the tract one-unit share of recently built occupied homes (ACS 2020–24 B25127, built since 2020), falling back to all vintages, then half. Use unweighted gains if necessary.
2. Group Cook suburbs by that share. [Prior residential rates](cook_band.csv) are 36%, 40%, 8% and 12% in the respective 0–10%, 10–30%, 30–60% and 60–100% groups. Apply those rates to places without a local Cook mix. Reserve the pooled suburban share of other sites (12.2%) because individual former uses cluster heavily. Palos Park alone supplies 142 of the highest group's 188 other records. Divide the remaining permits between greenfield and infill using the local sparse growth share.
3. [Holding out each suburb](validation.csv) covers 104 areas and 5,550 records. Weighted actual versus predicted shares were 29.5% versus 30.0% residential, 17.6% versus 14.5% greenfield and 40.6% versus 43.3% infill. Mean absolute local errors were 21, 11 and 20 percentage points. Aggregate agreement within the calibration county is weak evidence for transfer elsewhere. Local scenario counts are diagnostics only.
4. Tightening the density limits to 0.5 homes per acre and 150 nearby homes gives 24% greenfield and 43% infill. Broadening to two and 500 gives 49% and 18%. Halving transferred residential rates reduces statewide redevelopment to 12%. These are sensitivity cases, not confidence bounds. Cook has few analogues for rural Illinois or rapidly growing outer suburbs.

For missing middle, investigate substitution on vacant lots separately from existing houses. A planned house replaced in the plans by a duplex adds one unit without a demolition. Neither the permit data nor this location screen identifies which sites are single-family-only, whether a subdivision can change its lot plan, or how many buyers would switch. Direct parcel checks in Will and Kane would be especially valuable.

## Reproduction

From the repository root, use the existing parking model inputs from build_places.R and build_new_homes.R, Cook PTAXSIM and residential characteristics, Illinois TIGER blocks, redistricting geography and Census address lists. Intermediate records stay in data/cache. Only aggregates are published.

```sh
.venv/bin/python prototypes/missing_middle/illinois/cook.py
.venv/bin/python prototypes/missing_middle/illinois/blocks.py
.venv/bin/python prototypes/missing_middle/illinois/estimates.py
```

In places.csv and regions.csv, one, small and large are BPS units in 1, 2–4 and 5+ unit buildings in places with one-unit activity. The last four site counts allocate only one-unit permits. In Cook tables n counts properties and house is a subset of residential. Validation predictions are fractions.

## Cook County Missing Middle sales check

The initial test of the [Missing Middle data plan](../../../docs/missing_middle_data_plan.md)
asks whether a deed can be shown to have sold one side of a newly built duplex,
then compared with a similarly sized detached sale nearby. Run the first data
check from the repository root:

```sh
Rscript prototypes/missing_middle/illinois/cook_sales.R
Rscript -e 'testthat::test_file("prototypes/missing_middle/illinois/tests/test_cook_sales.R")'
```

The script downloads 2025 Cook residential-characteristics records with
reported 2020–25 build years, a grouped inventory of Cook MyDec use-code B, D
and E filings from 2021–25, sale filings for those assessor PINs, and matching
2025 parcel-location fields. It retrieves Cook permit years, statuses, codes
and work descriptions for the full recent-build class 2-11/2-12 PIN cohort,
without requesting owner or applicant names. Permit-text keywords identify
leads for manual review only: wording can refer to an internal layout or a
larger building and does not establish a duplex, completion or deed scope. The
report links keyword leads to sale records but does not treat them as verified
individual-home sales. It uses existing `tidyverse` and `httr2` dependencies.
`REFRESH=1` replaces the cached source extracts. PINs, sale IDs, permit text and
the manual-review file remain in gitignored `data/raw/missing_middle_cook` and
`data/cache/missing_middle_cook`; no transaction-level identifiers are
published.

The committed outputs are `output/cook_assessor_inventory.csv`,
`output/cook_sale_inventory.csv`, `output/cook_sale_linkage.csv`,
`output/cook_source_manifest.csv`, and `output/cook_first_check.md`. The review
queue samples up to 20 positive-price, single-parcel filings with no known
exception per Chicago/suburban Cook and assessor/use group, including records
outside the build-year window for diagnostic review; only in-window records are
price candidates. Chicago is based only on the MyDec reported city field, not a
municipal-boundary lookup. Records with incomplete exclusion flags remain
marked for review. Review candidates against public permit, plat,
condo-declaration or property-card evidence, and enter the building form,
what sold, floor-area scope and evidence reference in
`data/cache/missing_middle_cook/cook_manual_reviews.csv`. A record counts as a
verified duplex-side sale only when all three scopes identify one side/one
dwelling and a supporting reference is supplied. The first run has no manual
review and therefore reports no valid duplex-versus-detached price comparison.

The Cook Assessor classification page describes broad classes such as two to
six apartments; it does not identify side-by-side versus stacked form or what a
deed transferred. The linked full classification schedule has not been read in
full. This screening also uses only selected MyDec residential
use codes and a 2025 assessor snapshot, so linked rows do not measure total
market coverage. The wider permit scan found text-keyword leads, but none has
yet established a suburban Cook individual duplex-side sale or supported a
detached-home price comparison. Source terms remain to be checked; see
[Data Provenance](../../../docs/DATA_PROVENANCE.md#cook-missing-middle-source-check-december-20-2026).

## Will, Kane and DuPage duplex check

Because suburban Cook gave no duplex-side sale candidates, the plan's next step
is these three counties. `collar_duplex.R` (tests: `tests/test_collar_duplex.R`)
pulls parcels whose legal description contains "duplex" from the DuPage and
Kane public ArcGIS parcel layers and links them by digit-only PIN to the 2021–25
MyDec use-B filings already in `data/raw/new_construction_values_il/`. Output:
[collar_duplex_check.md](output/collar_duplex_check.md) plus aggregate CSVs.

Result: DuPage has 399 duplex-labeled parcels (6 plat names) and Kane 231 (95
names); Will's public parcel service carries only PIN and geometry. Among the
screened sales, **none of the duplex-labeled parcels has a new-construction
filing**. Only resales appear (DuPage 94, Kane 32), so these parcels are
mostly older stock and cannot support a new-duplex versus new-detached
comparison. None of the three parcel services publishes floor area or year
built, so building characteristics would need assessor record cards or permits,
which were not checked. Web results for these counties were search summaries,
not pages read. Source terms are unverified; see
[Data Provenance](../../../docs/DATA_PROVENANCE.md).

## Revised plan, first pass

To reproduce the corrected ACS/PUMA cross-check from the repository root:

```sh
Rscript prototypes/missing_middle/illinois/acs_attached_detached.R
Rscript -e 'testthat::test_file("prototypes/missing_middle/illinois/tests/test_acs_attached_detached.R")'
```

The script uses the existing 2022–24 PUMS and 2024 PUMA extracts in
`data/raw/new_construction_values_il/`. It writes only aggregate counts,
weighted totals, the public PUMA crosswalk, and adjusted estimates to
`output/`. The regression controls for rooms, bedrooms, year built, survey year
and PUMA; the uncertainty interval resamples PUMAs. This is an owner-reported
value comparison, not a transaction-price estimate or a verified duplex-side
comparison.

`pilot_lincoln_valley.R` (one candidate subdivision linked to MyDec sales) and
the corrected ACS findings are described in
[missing_middle_pilot_results.md](../../../docs/missing_middle_pilot_results.md),
which also holds the subdivision shortlist and remaining work. Neither yields
a verified duplex-side price comparison.

The first parcel/footprint overlay is reproducible with:

```sh
Rscript prototypes/missing_middle/illinois/pilot_lincoln_valley_footprints.R
Rscript -e 'testthat::test_file("prototypes/missing_middle/illinois/tests/test_lincoln_valley_footprints.R")'
```

The script queries the current Kane County parcel and building-footprint
services. `REFRESH=1` replaces the local GeoJSON caches and parcel-level review
queue in ignored `data/cache/missing_middle_collar/`; the committed CSV is
aggregate counts only. The County's footprint date fields are undocumented and
its parcel layer is current, not a historical subdivision plat. Spatial links
are screening candidates only, not verified building types or construction
dates. The County says the data are informational and “as is”; an explicit
downstream reuse license was not found. See the source limitations in
[the pilot report](../../../docs/missing_middle_pilot_results.md#3-lincoln-valley-footprint-overlay-plan-section-1b)
and [Data Provenance](../../../docs/DATA_PROVENANCE.md).

To reproduce the Lincoln Valley sale-to-footprint screen and create the first
local review queue, run:

```sh
Rscript prototypes/missing_middle/illinois/pilot_lincoln_valley_candidate_sales.R
Rscript -e 'testthat::test_file("prototypes/missing_middle/illinois/tests/test_lincoln_valley_candidate_sales.R")'
```

This step requires the existing 2021–25 sales extracts in
`data/raw/new_construction_values_il/`, plus the parcel and footprint-review
caches created by the two Lincoln Valley scripts above. It makes no network
requests. The join normalizes PINs, limits the screened sales to the cached
Lincoln Valley parcels, and checks that declarations and parcel/review PINs
remain unique. The aggregate year-by-footprint counts are written to
`output/lincoln_valley_candidate_sales_by_year.csv`; the 14 candidate
transactions, including parcel identifiers and addresses, remain in the ignored
`data/cache/missing_middle_collar/lincoln_valley_candidate_sales_review.csv`.
That local worksheet is grouped by footprint, includes the phase text in the
current parcel legal description, and retains its manual review fields when
regenerated; the script stops rather than discard annotations if a previously
listed declaration disappears. The phase text is only a lead, not a verified
plat crosswalk. Two-parcel overlap is only a lead for public-record review, not
proof of a duplex, a separate-side sale or a usable interior area.
