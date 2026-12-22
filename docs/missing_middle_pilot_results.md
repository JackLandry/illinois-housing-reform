# Missing Middle revised plan: first-pass results

Written 2026-12-20. Records the first pass on the revised [missing_middle_data_plan.md](missing_middle_data_plan.md): the subdivision shortlist, a pilot sales link, the ACS cross-check and a first Lincoln Valley footprint overlay. Several plan tasks remain incomplete (see section 6). The headline model and app are unchanged.

## 1. Subdivision shortlist (plan section 1)

A first search for Illinois new-construction subdivisions where one builder offered duplexes and detached homes was **shallow**: many listing and builder pages failed to load, and comprehensive municipal plat, PUD and news archives were not searched. Targeted searches did not locate a relevant plat. A follow-up read archived Lennar pages for Creekside Crossing Duplexes and Raintree Village. This improves the candidate evidence but still does not establish parcel-level building form or comparable recorded sales.

| # | Subdivision (county) | Builder | Evidence status | Main issue | Verdict |
|---|---|---|---|---|---|
| 1 | Lincoln Valley, North Aurora (Kane) | D.R. Horton (Freedom Homes) | Snippets: 149 ranch detached, 63 two-home buildings (126 units), 33 three-unit townhome buildings; built 2017–24 | 55+ community; three-unit rows must be excluded | **Pilot** (best fit) |
| 2 | Creekside Crossing, Plainfield (Will) | Lennar confirmed | July 3, 2022 Lennar archive pages list detached and attached products at Creekside Crossing; the duplex page says “attached new homes,” with 92 homesites, and the single-family page lists 136 | No plat-level unit/address map or recorded sales linkage; advertised size ranges do not overlap (1,376–1,853 vs. 2,171–3,237 sq ft) | Candidate for building-to-lot research; not a same-size price comparison yet |
| 3 | Raintree Village, Yorkville (Kendall) | Lennar confirmed | 2021 Lennar page lists Duplex (57 homesites) and Single Family (126 homesites); 2022 pages show both product paths | Marketing overlap is not an as-built two-home configuration or proof that specific recorded sales are new Lennar homes; sizes do not overlap (1,376–1,768 vs. 1,866–3,146 sq ft) | Candidate for building-to-lot research; not a same-size price comparison yet |
| 4 | Hudson Pointe II, Oswego (Kendall) | Lennar | Duplex listing read; detached plans from a snippet | Mostly 2025–26, may fall outside the window | Pursue, late timing |
| 5 | Williams Ridge and Villas, Elburn (Kane) | Silverthorne | Detached read; duplex from a snippet | Same-subdivision link and two-home buildings not confirmed | Maybe |
| 6 | Stonewater, Wonder Lake (McHenry) | D.R. Horton | Duplex snippet | Detached side and timing unverified; 2026 | Weak |
| 7 | The Grasslands, Bartlett | D.R. Horton | Partial read | County, detached side and timing unverified; 2026 | Weak |

Rejected: Grand Reserve (Yorkville; a leasing office, not for-sale homes), The Preserve of Minooka (active-adult villas, 2026, no detached), Greenbriar (Plainfield; no duplexes found), Autumn Glen (Plainfield; marketed as townhomes), Whispering Meadows (Yorkville; detached only).

Lennar's archived 2021 Raintree page describes a Duplex collection with 57 homesites and links to a Single Family collection with 126 homesites in the same branded community. The page was captured on September 25, 2021; Lennar plan pages for a duplex and a single-family home were also captured in 2022. The advertised plan menus show a 98-square-foot gap between the largest duplex plan (1,768 sq ft) and the smallest detached plan (1,866 sq ft). This is evidence of overlapping builder offerings, not proof of exactly two homes per building, a completed sale or overlapping sale sizes. A Yorkville special-service-area FAQ search extract reports 200 single-family and 86 duplex units, but the PDF could not be read and those counts may cover a broader or different scope. The 2021 Lennar page and 2022 plan pages were read; the official FAQ was only read as a search-result summary, not as a full document.

For Creekside, archived Lennar pages captured July 3, 2022 directly show the single-family community and attached-home collection at the same Creekside Crossing community and sales-office address. The duplex page lists 92 homesites and plan sizes of 1,376–1,853 sq ft; the single-family page lists 136 homesites and 2,171–3,237 sq ft. The 318-square-foot gap means the observed plan menus do not support a direct same-size comparison. These marketing pages establish overlapping offerings, not how their homes map to recorded subdivision units or which transactions closed.

A Will County 2026 tax-map search extract lists Creekside Crossing Units 1, 2 and 4, recorded in 2004, plus a Unit 1 re-subdivision recorded in 2010. The official PDF returned 403 on direct access, so this is a search-result lead only; whether those recorded units include the Lennar homes is unresolved. Plainfield's official subdivision-map page also returned 403; its search result only says that an interactive map exists. The earlier Lincoln Valley size ranges (1,460–2,083 square feet for duplexes; 1,664–2,162 for detached homes) and sample prices—including $332,025 for Creekside (2022) and $302,410/$296,605 for Raintree (2022)—came from listing/search snippets, not verified building plans or closing records. Do not use them as a same-builder price comparison.

**Gate not yet met:** both candidates now have primary-source evidence of overlapping Lennar marketing, but neither has a verified building-to-lot map and linked recorded sales. Their advertised plan-size ranges also do not overlap, so a sale-price comparison would need verified sales that fill the gaps or a transparent size adjustment with uncertainty.

## 2. Pilot sales link: Lincoln Valley (Kane)

Script: `prototypes/missing_middle/illinois/pilot_lincoln_valley.R`. Output: `output/pilot_lincoln_valley.csv`. The Kane parcel layer lists 391 parcels whose legal description names Lincoln Valley, with street addresses. Those link to 165 screened 2021–25 sales (use B, single parcel, positive price, no exception flag): 126 are flagged new construction and 39 are resales.

| Year | New-construction sales | Median price | 25th–75th percentile |
|---|---:|---:|---:|
| 2021 | 11 | $409,990 | $380,485–$425,895 |
| 2022 | 34 | $422,510 | $392,490–$461,960 |
| 2023 | 49 | $398,990 | $334,990–$449,990 |
| 2024 | 27 | $469,990 | $426,490–$499,490 |
| 2025 | 5 | $474,990 | $473,090–$474,990 |

**What this shows and does not show.** The link works at the parcel level, which is the step the first round could not complete. But the parcel layer has no building form, so the prices above mix duplex sides, detached ranches and possibly three-unit townhomes. A site plan or lot-by-lot product list is needed to label each parcel. Until then, no duplex-versus-detached comparison exists. The spread across years also reflects phase and price changes, which a pooled median ignores. The Redfin snippet price for a 2024 duplex ($374,990) sits below the 2024 median, which is a hint, not a measurement.

## 3. Lincoln Valley footprint overlay (plan section 1B)

Script: `prototypes/missing_middle/illinois/pilot_lincoln_valley_footprints.R`; geometry logic: `lincoln_valley_footprint_lib.R`. Aggregate output: `prototypes/missing_middle/illinois/output/pilot_lincoln_valley_footprints.csv`. Parcel geometry, footprint geometry and the parcel-level review queue are cached locally under ignored `data/cache/missing_middle_collar/`; none of those records is published.

The Kane County parcel query returned 391 current parcel polygons matching the Lincoln Valley legal description. The county footprint service returned 199 features in the parcel bounding rectangle: 198 classed by Kane as `General/Residential` and one other class. A positive-area spatial overlay associated 194 residential footprint polygons with parcel boundaries. A visual check shows most footprints within current parcel outlines, but some overlap multiple properties and some features fall on common land or outside the matched parcel set. Among the 194 intersecting features, 114 had at least 10% of their footprint area on one parcel, 49 on two parcels and 31 on three or more. The 10% screen is only to reduce edge slivers; it does not prove a building spans those lots. Selecting each parcel's largest material overlap produced 305 parcel candidates and left 86 without a candidate. Eight parcels intersected multiple residential footprints; smaller structures remain in the local review queue as possible garages or other outbuildings.

**These are not verified building types.** The service has no PIN or address, so the join is spatial. A footprint on multiple parcels could be a duplex, a multi-home row, a mapping offset, a condo/common-area arrangement or another structure. The county's `General/Residential` label does not distinguish a house from a garage. The current parcel polygons are not historical subdivision-phase boundaries, so they cannot confirm original lot configuration.

The follow-on `pilot_lincoln_valley_candidate_sales.R` links the screened
transactions to the local footprint review by normalized PIN. It reproduces
126 new-construction sales across 2021–25 and flags 14 2022–23 transactions
whose selected footprint overlaps exactly two parcels: 12 from 2023 and 2 from
2022, grouped across 11 footprints. Three footprints have two candidate sale
records each; the other eight have one. The review queue with transaction IDs,
addresses and parcel identifiers stays in the ignored local cache; only
year-by-footprint counts are published. Current county legal-description text
places 2 candidates in Phase 1, 10 in Phase 2 and 2 in Phase 3; this is not yet
checked against recorded plats or approved phase maps. These are spatial and
filer-reported screening leads, not verified duplex sides, individual-home
transfers or usable floor areas. The 2024–25 sales without a selected footprint
are deferred while the 2022–23 candidates are checked against plats, permits,
assessor cards and transfer records.

The intersecting features have `FirstYear` field values of 2019–23 (6, 39, 40, 55 and 54 features respectively); none has a `LastYear` value. The layer describes footprints as constructed from aerial photos over time, but the service metadata does not define `FirstYear` or `LastYear`. I therefore do not interpret these fields as construction dates or use them to identify homes missing from earlier imagery. North Aurora's [GIS page](https://northaurora.org/departments/administration/gis/) lists general village maps, and its [Planning Division page](https://northaurora.org/departments/community-development/planning-division/) describes development review but does not link a project archive. The Village's [Plan Commission packet archive](https://northaurora.org/government/plan-commission-meeting-packets/) lists records back to 2017. I reviewed only pages 5–7 of the [June 18, 2018 Village Board packet](https://northaurora.org/wp-content/uploads/2021/01/2018%20Board%20Packets/2018.06.18%20VB%20PACKET.pdf): they describe the revised PUD/subdivision proposal, three neighborhoods, duplex units in the southeast, and the Plan Commission's recommendation on the special use, map amendment and subdivision plan. Page 3 of the [July 2, 2018 Village Board packet](https://northaurora.org/wp-content/uploads/2021/01/2018%20Board%20Packets/2018.07.02%20VB%20Packet.pdf) records an approved motion on an ordinance granting map amendments and a special use for the Lincoln Valley residential PUD. Neither packet was read, and these pages do not establish which current candidate parcels are duplex sides. The approved phase-specific plat and a lot-to-building map for the candidates have not yet been inspected. Kane County's indexed [2025 tax-map sheet 12-33](https://gistech.countyofkane.org/TaxMaps/2025Tax/LinePrints/12-33.pdf) names Lincoln Valley on the Fox Phase 1, but the map could not be fully extracted or checked against parcel geometry; this is a search extract, not a full map review. The [Building and Zoning page](https://northaurora.org/departments/community-development/building-and-zoning-division/) links to an [application portal](https://northaurora.org/departments/community-development/building-permit-and-zoning-applications/) that requires an account for permit application/status functions. No candidate-specific historical permit export or individual assessor card has been reviewed. The search was not exhaustive, and no account or records request was made.

Sources: [Kane County footprint service](https://services1.arcgis.com/oRKmdBXD6EbdmVgJ/ArcGIS/rest/services/KaneCo_IL_BuildingFootprints/FeatureServer/0), [Kane County parcel service](https://gistech.countyofkane.org/arcgis/rest/services/KanePINList/MapServer/0), and the County's [open-data guidance](https://gistech.countyofkane.org/img/AboutThisData.pdf). The service metadata, item disclaimer and County data guidance were read; no field-level definition for the year fields or explicit downstream reuse license was found. The County describes these layers as informational and “as is,” not a survey, and advises users to consult original recorded documents. Source reuse terms remain unresolved.

## 4. ACS cross-check (plan section 1A)

Script: `prototypes/missing_middle/illinois/acs_attached_detached.R`; PUMA-group logic: `acs_attached_detached_lib.R`. Data: Illinois ACS 1-year housing PUMS, 2022–24, weighted, joined to 2024 Census PUMA names. Outputs include `output/acs_attached_detached_raw.csv`, `acs_attached_detached_gap.csv`, `acs_puma_crosswalk.csv`, `acs_puma_weighted_totals.csv`, `acs_puma_unmatched.csv` and `acs_puma_reconciliation.csv`.

Sources: [ACS PUMS](https://www.census.gov/programs-surveys/acs/microdata.html) and [2024 TIGER/Line PUMA boundaries](https://www2.census.gov/geo/tiger/TIGER2024/PUMA20/). The downloaded microdata and boundary files were processed directly.

The corrected crosswalk assigns 18 Chicago PUMAs, 18 suburban Cook PUMAs, 7 DuPage PUMAs, 17 combined Kane/Kendall/Lake/McHenry/Will PUMAs and 28 remaining Illinois PUMAs. All 88 Illinois PUMAs matched. For each of 2022, 2023 and 2024, every PUMS housing record matched and the reporting-group weights sum exactly to the Illinois total: 5,452,461; 5,470,727; and 5,482,133, respectively. The old numeric filter `3000–3599` selected all Cook County PUMAs—including Chicago and suburban Cook—and excluded the rest of Illinois; it was not a Chicago-area-only sample.

The estimates compare owner-occupied homes with a reported value in a detached building, an attached one-unit building (which includes townhouses as well as possible sides of pairs), or a two-apartment building. Weighted regressions adjust for rooms, bedrooms, year built, survey year and PUMA. The estimate is `100 × (exp(coefficient) − 1)`. It describes owner-reported home values, not observed sale prices. Rooms are only a rough proxy for interior area. The 95% intervals resample complete PUMAs 100 times, so they reflect between-area variability but not the full ACS replicate-weight uncertainty within areas.

| Reporting group | All ages: attached vs. detached | Built 2010 or later: attached vs. detached |
|---|---|---|
| Chicago | −8.3% (−13.2% to −3.0%); 761 attached / 6,787 detached; 18 PUMAs | +10.8% (−23.4% to +39.4%); 61 / 254; 15 shared PUMAs |
| Suburban Cook | −20.5% (−25.4% to −14.9%); 1,675 / 14,122; 18 PUMAs | +2.6% (−21.1% to +30.0%); 105 / 316; 15 shared PUMAs |
| DuPage | −17.2% (−25.0% to −11.0%); 1,147 / 6,696; 7 PUMAs | −27.0% (−40.0% to −13.1%); 80 / 242; 7 shared PUMAs |
| Kane, Kendall, Lake, McHenry and Will | −19.1% (−23.3% to −14.7%); 2,268 / 17,646; 17 PUMAs | −11.6% (−20.2% to −1.2%); 243 / 1,103; 16 shared PUMAs |
| Rest of Illinois | −1.9% (−7.0% to +4.8%); 1,198 / 53,530; 28 PUMAs | +1.1% (−10.2% to +14.7%); 133 / 2,505; 27 shared PUMAs |

Two-apartment buildings remain a separate comparison and are not combined with attached one-unit homes. Their adjusted all-age gaps range from −13.2% in DuPage (23 homes; flagged thin) to +12.6% in the rest of Illinois (210 homes). The built-2010+ two-apartment counts are 21 in Chicago, 3 in suburban Cook, 0 in DuPage, 3 in the combined collar counties and 10 elsewhere; those estimates are thin or not estimable and should not be interpreted as stable price differences. The analysis flags comparisons with fewer than 30 homes of the comparison type or fewer than five PUMAs containing both types.

These are contextual sensitivity evidence only. Attached one-unit records do not identify two-home buildings, builders, subdivision, lot size or the scope of a sale, and the large regional differences show why one statewide discount is not supported. The ACS does not replace the same-builder comparison or establish a duplex-side price effect.

## 5. Earlier findings the plan builds on

DuPage (94) and Kane (32) resales on duplex-labeled parcels were not yet reviewed against assessor cards or permits (plan section 3A). Cook, Will, Kane and DuPage new-construction sales showed no verified duplex sides; see [missing_middle_data_results.md](missing_middle_data_results.md).

## 6. Not done

- Lot- and address-level labeling of Lincoln Valley's duplex, detached and three-unit parcels (needs a site plan or assessor cards).
- Checking the Kane footprint candidates against historical imagery, recorded plats, assessor cards or permits; the service's date fields and building-form classes are insufficient.
- Mapping Creekside's and Raintree's Lennar offerings to recorded subdivision units/phases; verifying the two-home configurations, lot identities and recorded sales rather than relying on overlapping marketing.
- Section 2 (size and housing-type regressions), 3A (assessor cards for DuPage and Kane resales), 3C (Lake, McHenry, Kendall and downstate), section 4 (costs, rents, legal eligibility, builder choice) and section 5 (sizes two through six carried to a five-year estimate).
- Reading the full Illinois transfer guidance and the county codebooks. Source terms for all county and portal data remain unverified.

## 7. Recommended next step

Start with the 14 2022–23 candidate transactions across 11 footprints. Obtain the relevant Lincoln Valley phase plats, site plans, permits, assessor cards and transfer records to verify each building's form and what each sale transferred; then collect finished interior area for any confirmed individual-home sales. If those records cannot resolve the candidates, retain the ACS comparison only as a clearly labeled sensitivity—not as a measured duplex price effect—and return to the wider set of 305 parcel links and 86 parcels without a material footprint candidate.
